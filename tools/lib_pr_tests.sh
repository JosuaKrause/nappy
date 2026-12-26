# How a pull request's tests at GitHub stand, for the tools that ask for them or wait on them
# (tools/request-ci.sh, tools/land-prs.sh, tools/await-merge.sh). Sourced, never run. Needs jq.
#
# A run of .github/workflows/ci.yml on a pull request into main starts only when the label `run-tests`
# is put on it, and reports its checks on the commit that was the head then. **Only the newest run of a
# workflow counts**, for GitHub ("required status checks only evaluate the latest check suite for each
# workflow") and so here. The checks of an older run of the same commit stay beside it for good, a
# canceled run's `shards` (whose twelve were never opened) among them, and a canceled run's closing
# `test` may start later than the newer run's first job, so the runs are told apart by the number in each
# check's link and never by when a check started. Any other label starts a run too, with every job skipped
# but one named "no tests asked for": put on after the ask, it takes the asked run's place.

# Over a list of checks with `flow` and `link`: the checks of each workflow's newest run, and every check
# that belongs to no run. `asked` is false for what a run nobody asked for leaves.
NEWEST_RUNS_JQ='
def with_run:
    map(. + {run: ([(.link // "") | capture("/actions/runs/(?<id>[0-9]+)") | .id | tonumber] | first)});
def newest_runs:
    with_run
    | [.[] | select(.run == null)]
      + (map(select(.run != null)) | group_by(.flow) | map(([.[].run] | max) as $newest | .[] | select(.run == $newest)));
def asked: .conclusion != "SKIPPED" and .name != "no tests asked for";
'

# How the head commit stands, from the JSON of `gh pr view --json statusCheckRollup`:
#   none      no run was asked for on this commit
#   replaced  one was, and a label put on since started a newer run without tests: ask again
#   running   one is under way, or waits for a machine
#   green     its `test` check passed, which is what main's ruleset asks for
#   red       its `test` check ended any other way
pr_tests_state() {
    jq -r "$NEWEST_RUNS_JQ"'
        [.statusCheckRollup[]? | select(.workflowName == "ci")
            | {flow: "ci", name, link: .detailsUrl, status, conclusion}] as $all
        | ($all | newest_runs) as $newest
        | ([$newest[] | select(.name == "test")] | first) as $test
        | if ($newest | any(asked)) | not then (if $all | any(asked) then "replaced" else "none" end)
          elif $test == null or $test.status != "COMPLETED" then "running"
          elif $test.conclusion == "SUCCESS" then "green"
          else "red" end' <<<"$1"
}

# The failed and canceled checks that count, one "name  link" line each, from the JSON of
# `gh pr checks --json name,bucket,link,workflow`.
pr_red_checks() {
    jq -r "$NEWEST_RUNS_JQ"'
        [.[]? | {flow: .workflow, name, link, bucket}]
        | newest_runs[] | select(.bucket == "fail" or .bucket == "cancel") | "\(.name)  \(.link)"' <<<"$1"
}

# All the checks that count in one word, from the same JSON as pr_tests_state: `no checks` (nobody asked
# for any), `fail`, `pending` or `pass`. Reads a commit status (`state`) beside the check runs.
pr_checks_word() {
    jq -r "$NEWEST_RUNS_JQ"'
        [.statusCheckRollup[]? | . + {flow: .workflowName, link: .detailsUrl}] | newest_runs
        | map(select(asked)
            | if has("conclusion") and .status != "COMPLETED" then "pending"
              else (.conclusion // .state) as $end
                | if $end == "SUCCESS" or $end == "NEUTRAL" then "pass"
                  elif $end == "PENDING" or $end == "EXPECTED" then "pending"
                  else "fail" end end)
        | if length == 0 then "no checks"
          elif any(. == "fail") then "fail"
          elif any(. == "pending") then "pending"
          else "pass" end' <<<"$1"
}
