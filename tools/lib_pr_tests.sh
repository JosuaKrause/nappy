# How a pull request's tests at GitHub stand, for the tools that ask for them or wait on them
# (tools/request-ci.sh, tools/land-prs.sh, tools/await-merge.sh). Sourced, never run. Needs jq.
#
# A run of .github/workflows/ci.yml on a pull request starts only when the label `run-tests` is put
# on it, and reports its checks on the commit that was the head then. Any other label starts the
# workflow too, with every job skipped but one named "no tests asked for", so a skipped `classify`
# is no run that was asked for.

# The newest answer for the head commit, from the JSON of `gh pr view --json statusCheckRollup`:
#   none     no run was asked for on this commit
#   running  one is under way, or waits for a machine
#   green    its `test` check passed, which is what main's ruleset asks for
#   red      its `test` check ended any other way
pr_tests_state() {
    jq -r '
        [.statusCheckRollup[]? | select(.workflowName == "ci")] as $ci
        | ([$ci[] | select(.name == "classify" and .conclusion != "SKIPPED")]
            | sort_by(.startedAt // "") | last) as $first
        | ([$ci[] | select(.name == "test")] | sort_by(.startedAt // "") | last) as $test
        | if $first == null and $test == null then "none"
          elif $test == null or $test.status != "COMPLETED" then "running"
          elif $first != null
            and ($first.status != "COMPLETED" or ($first.startedAt // "") > ($test.startedAt // ""))
          then "running"
          elif $test.conclusion == "SUCCESS" then "green"
          else "red" end' <<<"$1"
}
