#!/usr/bin/env bash
# Exercises how tools/await-merge.sh and tools/land-prs.sh read the GitHub CLI's JSON, with a stub
# `gh` on PATH and no network.
#
#   tools/test_gh_json_stderr.sh
#
# GitHub CLI 2.107 prints a "hint:" block on standard error after a successful `gh pr view`. The
# merge tools take the JSON from standard output alone, so a stub that prints good JSON on
# standard output and that hint on standard error must still be read right:
#   - await-merge --estimate-only and land-prs --dry-run report an approved pull request whose
#     auto-merge is on as it is (land-prs: its title, branch and auto-merge)
#   - a failing `gh pr view` still has its own message shown, by both
#   - output that is not JSON is a failed read, by name, and never "not approved"
#   - await-merge's poll loop polls an unreadable pull request again instead of failing it
#
# Needs nothing but bash, git and jq. Bash 3.2-safe, like the rest of tools/.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

usage() {
    cat <<'USAGE'
usage: tools/test_gh_json_stderr.sh [--help|-h]

Runs tools/await-merge.sh and tools/land-prs.sh against a stub gh that prints JSON on standard
output and a hint on standard error, a failing gh and a gh whose output is not JSON, and checks
what each tool reports. Takes no other argument.
USAGE
}
case "${1:-}" in
    -h|--help) usage; exit 0 ;;
    "") ;;
    *) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
esac

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
work="$(cd "$work" && pwd -P)"

failures=0
check() {
    if [[ "$2" == ok ]]; then echo "ok   $1"; else echo "FAIL $1"; failures=$((failures + 1)); fi
}
# has <name> <text> <needle>: ok when the text holds the needle. lacks: ok when it does not.
has() { if [[ "$2" == *"$3"* ]]; then check "$1" ok; else check "$1" bad; echo "     in: $2" >&2; fi; }
lacks() { if [[ "$2" != *"$3"* ]]; then check "$1" ok; else check "$1" bad; echo "     in: $2" >&2; fi; }

# The stub (it prints the hint first, as a pipe can deliver it): GH_STUB_MODE picks what `pr view` does. Every other call fails, or prints an empty
# list, which both tools treat as "nothing more to know".
mkdir -p "$work/bin"
cat > "$work/bin/gh" <<'STUB'
#!/usr/bin/env bash
if [[ "$1 $2" == "pr view" ]]; then
    case "${GH_STUB_MODE:-good}" in
        good)
            if [[ "$*" == *" -q "* ]]; then echo abc123; exit 0; fi
            {
                echo "hint: if you need to wait for this pull request to be reviewed, merged, or closed before continuing, use this instead of polling:"
                echo "    gh event listen --resource https://example.test/pull/7"
            } >&2
            cat <<JSON
{"state":"${GH_STUB_STATE:-OPEN}","headRefName":"stub-branch","url":"https://example.test/pull/7","mergeable":"MERGEABLE","mergeStateStatus":"BLOCKED","autoMergeRequest":{"enabledAt":"2026-12-13T00:00:00Z"},"reviewDecision":"APPROVED","title":"A stub title"}
JSON
            exit 0 ;;
        fail)
            echo "stub-gh: could not resolve to a PullRequest" >&2
            exit 1 ;;
        garbage)
            echo "<html>502 Bad Gateway</html>"
            exit 0 ;;
    esac
fi
if [[ "$1 $2" == "pr checks" ]]; then echo "[]"; exit 0; fi
exit 1
STUB
chmod +x "$work/bin/gh"

# A second stub for the poll loop: the first `pr view` read is the real stub's, every later one
# prints output that is not JSON.
mkdir -p "$work/flipbin"
cat > "$work/flipbin/gh" <<'FLIP'
#!/usr/bin/env bash
if [[ "$1 $2" == "pr view" && "$*" != *" -q "* ]]; then
    n="$(cat "$GH_FLIP_COUNT" 2>/dev/null || echo 0)"
    echo $((n + 1)) > "$GH_FLIP_COUNT"
    if [[ "$n" -ge 1 ]]; then echo "<html>garbage</html>"; exit 0; fi
fi
exec "$GH_STUB_REAL" "$@"
FLIP
chmod +x "$work/flipbin/gh"

# land-prs.sh finds its repository from its own location, so it runs from a scratch copy: its
# fetch of the pull request's head has no remote to reach.
repo="$work/repo"
mkdir -p "$repo/tools"
cp "$root/tools/land-prs.sh" "$root/tools/await-merge.sh" "$root/tools/lib_agent_role.sh" \
    "$root/tools/lib_old_queue.sh" "$repo/tools/"
git -C "$repo" init --quiet

# run_tool <mode> <stub dir> <tool> <args...>: stdout and stderr together, then "exit=<status>".
run_tool() {
    local mode="$1" bin="$2"; shift 2
    (
        cd "$repo" || exit 1
        unset NAPPY_AGENT_ROLE
        GH_STUB_MODE="$mode" GH_STUB_REAL="$work/bin/gh" GH_FLIP_COUNT="$work/flip-count" \
            PATH="$bin:$PATH" "$@" 2>&1
        echo "exit=$?"
    )
}

# ---- await-merge --estimate-only ----
out="$(run_tool good "$work/bin" tools/await-merge.sh --estimate-only 7)"
has "await-merge reads JSON beside a hint on stderr" "$out" "PR #7: no estimate; polling from now"
lacks "await-merge does not call an approved pull request not approved" "$out" "not approved"
has "await-merge --estimate-only exits 0 beside a hint" "$out" "exit=0"

out="$(run_tool fail "$work/bin" tools/await-merge.sh --estimate-only 7)"
has "await-merge shows a failing gh's own message" "$out" "gh pr view 7 failed: stub-gh: could not resolve to a PullRequest"
has "await-merge stops on a failing first read" "$out" "exit=1"

out="$(run_tool garbage "$work/bin" tools/await-merge.sh --estimate-only 7)"
has "await-merge names JSON that does not parse a failed read" "$out" "gh pr view 7 failed: its output is not JSON"
lacks "await-merge never says not approved for it" "$out" "not approved"
has "await-merge stops on it" "$out" "exit=1"

# The poll loop: a read that does not parse is polled again, so with a cap of 0 minutes the pull
# request ends as "not merged within the cap", not as a failed read or "not approved".
rm -f "$work/flip-count"
out="$(run_tool good "$work/flipbin" tools/await-merge.sh --max-poll 0 7)"
has "await-merge polls an unreadable pull request again, to the cap" "$out" "failed #7 not merged within the cap"
lacks "await-merge's poll never calls it not approved" "$out" "not approved"

# ---- land-prs --dry-run, and the real run up to its first merge call ----
out="$(run_tool good "$work/bin" tools/land-prs.sh --dry-run 7)"
has "land-prs reads JSON beside a hint on stderr: title" "$out" "title:      A stub title"
has "land-prs reads JSON beside a hint on stderr: branch" "$out" "branch:     stub-branch"
has "land-prs reads JSON beside a hint on stderr: state" "$out" "state:      OPEN"
has "land-prs reads JSON beside a hint on stderr: mergeable" "$out" "mergeable:  MERGEABLE (BLOCKED)"

out="$(run_tool fail "$work/bin" tools/land-prs.sh --dry-run 7)"
has "land-prs shows a failing gh's own message" "$out" "gh pr view 7 failed: stub-gh: could not resolve to a PullRequest"

out="$(run_tool garbage "$work/bin" tools/land-prs.sh --dry-run 7)"
has "land-prs names output that is not JSON a failed read" "$out" "gh pr view 7 failed: output is not JSON"
lacks "land-prs does not print a pull request from it" "$out" "title:"

out="$(run_tool fail "$work/bin" tools/land-prs.sh 7)"
has "land-prs's real run shows a failing gh's own message" "$out" "refusing: gh pr view 7 failed: stub-gh: could not resolve to a PullRequest"
# A merged pull request read right is "already merged"; a mangled read has no state and walks on.
out="$(GH_STUB_STATE=MERGED run_tool good "$work/bin" tools/land-prs.sh 7)"
has "land-prs's real run acts on the state it read beside a hint" "$out" "already merged"

if [[ "$failures" -gt 0 ]]; then
    echo "$failures check(s) failed" >&2
    exit 1
fi
echo "all gh JSON stderr checks passed"
