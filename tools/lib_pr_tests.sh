# How a pull request's tests at GitHub stand, for the tools that ask for them or wait on them
# (tools/request-ci.sh, tools/land-prs.sh, tools/await-merge.sh). Sourced, never run. Needs jq.
#
# A run of .github/workflows/ci.yml on a pull request starts only when the label `run-tests` is put
# on it, and reports its checks on the commit that was the head then. **Only the newest run of a
# workflow counts, and only one that ran something**: GitHub keeps the checks of an older run of the
# same commit beside the newer one's, a canceled run's `shards` (whose twelve were never opened) for
# good and its closing `test` with a start later than the newer run's first job. And any label but
# `run-tests` starts a run too, with every job skipped but one named "no tests asked for". So the runs
# are told apart by the number in each check's link, never by when a check started.

# For both answers below, over a list of checks with `flow`, `name`, `link` and `idle` (skipped, or the
# job of a run nobody asked for): the checks of each workflow's newest run that ran something, and
# every check that belongs to no run.
NEWEST_RUNS_JQ='
def newest_runs:
    map(. + {run: ([(.link // "") | capture("/actions/runs/(?<id>[0-9]+)") | .id | tonumber] | first)})
    | [.[] | select(.run == null)]
      + (map(select(.run != null)) | group_by(.flow)
          | map(([.[] | select(.idle | not) | .run] | max) as $newest | .[] | select(.run == $newest)));
'

# How the head commit stands, from the JSON of `gh pr view --json statusCheckRollup`:
#   none     no run was asked for on this commit
#   running  one is under way, or waits for a machine
#   green    its `test` check passed, which is what main's ruleset asks for
#   red      its `test` check ended any other way
pr_tests_state() {
    jq -r "$NEWEST_RUNS_JQ"'
        [.statusCheckRollup[]? | select(.workflowName == "ci")
            | {flow: "ci", name, link: .detailsUrl, status, conclusion,
               idle: (.conclusion == "SKIPPED" or .name == "no tests asked for")}]
        | newest_runs
        | ([.[] | select(.name == "test")] | first) as $test
        | if length == 0 then "none"
          elif $test == null or $test.status != "COMPLETED" then "running"
          elif $test.conclusion == "SUCCESS" then "green"
          else "red" end' <<<"$1"
}

# The failed and canceled checks that count, one "name  link" line each, from the JSON of
# `gh pr checks --json name,bucket,link,workflow`.
pr_red_checks() {
    jq -r "$NEWEST_RUNS_JQ"'
        [.[]? | {flow: .workflow, name, link, bucket,
                 idle: (.bucket == "skipping" or .name == "no tests asked for")}]
        | newest_runs[] | select(.bucket == "fail" or .bucket == "cancel") | "\(.name)  \(.link)"' <<<"$1"
}
