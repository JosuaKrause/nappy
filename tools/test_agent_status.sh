#!/usr/bin/env bash
# Exercises tools/agent-status.sh against a throwaway repository with two worktrees and a fake
# Claude Code transcripts directory under a throwaway HOME.
#
#   tools/test_agent_status.sh
#
# Asserts that the meta-file fallback credits an agent for a worktree whose only evidence is an
# agent-<id>.meta.json naming it: two such files with no trailing newline (the shape Claude Code
# writes, which a `jq -R` over several files would join into one line and drop), one of them for
# a worktree whose path holds a backslash, beside a malformed meta file that must not stop the
# others from being read; and that a worktree no meta file names is reported with no agent.
#
# Needs nothing but bash, git, jq and awk; gh is stubbed to fail, so no network is touched.
# Bash 3.2-safe, like the rest of tools/.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

usage() {
    cat <<'EOF'
usage: tools/test_agent_status.sh [--help|-h]

Runs tools/agent-status.sh against a scratch repository and checks which worktrees it credits an
agent for. Takes no other argument.
EOF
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
checks=0
check() {
    checks=$((checks + 1))
    if [[ "$2" == "ok" ]]; then echo "ok   $1"; else echo "FAIL $1"; failures=$((failures + 1)); fi
}

repo="$work/repo"
mkdir -p "$repo/tools" "$work/bin" "$work/home"
cp "$root/tools/agent-status.sh" "$root/tools/lib_platform.sh" "$repo/tools/"
printf '#!/bin/sh\nexit 1\n' > "$work/bin/gh"
chmod +x "$work/bin/gh"
(
    cd "$repo" || exit 1
    git init -q . && git config user.email t@example.com && git config user.name t
    git add tools && git commit -q -m init
    git worktree add -q -b feature-one .claude/worktrees/one
    git worktree add -q -b feature-two '.claude/worktrees/two\back'
    git worktree add -q -b feature-three .claude/worktrees/three
) || { echo "FAIL fixture repository"; exit 1; }

sub="$work/home/.claude/projects/${repo//\//-}/session/subagents"
mkdir -p "$sub"
# No trailing newline, as Claude Code writes them.
printf '{"worktreePath":"%s"}' "$repo/.claude/worktrees/one" > "$sub/agent-aaa111.meta.json"
printf '{"worktreePath":"%s"}' "$repo/.claude/worktrees/two\\\\back" > "$sub/agent-bbb222.meta.json"
printf '{"worktreePath":' > "$sub/agent-ccc333.meta.json"
for id in aaa111 bbb222 ccc333; do printf '{}\n' > "$sub/agent-$id.jsonl"; done

out="$(cd "$repo" && HOME="$work/home" CODEX_HOME="$work/none" PATH="$work/bin:$PATH" \
    tools/agent-status.sh --no-fetch 2>&1)"

block() { printf '%s\n' "$out" | HEADER="== $1 ==" awk '$0 == ENVIRON["HEADER"] { on = 1; next } /^== / { on = 0 } on'; }

block "$repo/.claude/worktrees/one" | grep -q '^agent: *aaa111 — last write' \
    && check "a newline-less meta file credits its worktree" ok \
    || check "a newline-less meta file credits its worktree" bad
block "$repo/.claude/worktrees/two\\back" | grep -q '^agent: *bbb222 — last write' \
    && check "a worktree path with a backslash is credited" ok \
    || check "a worktree path with a backslash is credited" bad
block "$repo/.claude/worktrees/three" | grep -q '^agent: *no agent found' \
    && check "a worktree no meta file names has no agent" ok \
    || check "a worktree no meta file names has no agent" bad

[[ "$failures" -eq 0 ]] || printf "%s\n" "$out" >&2
echo "$checks checks, $failures failures"
[[ "$failures" -eq 0 ]]
