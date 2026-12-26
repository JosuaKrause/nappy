#!/usr/bin/env bash
# Exercises tools/agent-setup.sh against a scratch clone: a throwaway "origin" (a bare repository)
# holding a few files, a small .github/workflows/ci.yml with a known gates list, and the script
# itself, cloned to a main checkout the script then runs from.
#
#   tools/test_agent_setup.sh
#
# Asserts:
#   - --help/-h print usage and exit 0; an unknown flag, a missing value, a stray word and a bad
#     name are rejected before any worktree, branch or brief exists
#   - a setup makes the worktree on a new branch with no upstream, sparse by the gates job's list
#     (the evidence SVG and the two experiment runners kept, other evidence, docs/reference/ and
#     docs/style-references/ left out), writes the brief's header (branch, worktree, spawned, then
#     a blank line) and prints a spawn prompt naming the worktree, the brief and the contract
#   - the gates list is read exactly: a job header with a trailing comment ends the job before it,
#     a second sparse-checkout block in the job is ignored, and no gates block refuses
#   - this repository's own ci.yml gives a gates list that starts with /* and keeps evidence SVGs
#   - a second setup of the same worktree, of the same branch and onto an existing brief is refused
#     and changes nothing
#   - --include brings a left-out folder back
#   - --detach makes the same sparse checkout at a commit with no branch and no brief, and refuses
#     an unknown ref and an existing path, and lands on the named branch's head even when another
#     fetch writes FETCH_HEAD between its fetch and its read, and prints the --remove line for it
#   - --detach reads a ref as a commit hash first (never fetched as a branch of that name; one
#     that resolves nowhere is refused as neither a branch of origin nor a commit here), then as a
#     branch of origin, then as a tag or local ref, and says which; a fetch that stalls ends within
#     AGENT_SETUP_FETCH_TIMEOUT with a message naming the ref and the stall, before any worktree
#   - --remove removes a clean detached checkout, regenerable ignored caches and all, and refuses,
#     leaving the worktree as it stands: a path in place of a name, a name nothing is at, a
#     worktree with a branch, a locked one, the caller's own, one with a changed or an untracked
#     file, one holding an ignored file that is not a regenerable cache, a folder that is not a
#     worktree, and a link under .claude/worktrees/ to a worktree elsewhere
#   - --remove refuses a detached checkout that was committed in, naming the commit and the branch
#     that keeps it, and still refuses once HEAD has stepped back off the commit; it passes once a
#     branch holds the commit; it removes a stale checkout whose HEAD never moved though no ref
#     reaches its commit; and a checkout moved to another commit goes only when a ref reaches that
#   - a headroom shortfall refuses before anything is made
#   - every setup and --detach writes an override.cfg that gives the worktree a user:// folder of its
#     own (Nappy-agent-<name>, the repository's .gitignore ignores the file), --user-dir writes it
#     into an existing worktree, --remove deletes that folder with the checkout, only a folder
#     named Nappy-agent-<words>, and nothing in the player's default folder is touched
#   - the delete takes its folder from the worktree's own name: a crafted, copied or empty name in
#     override.cfg deletes nothing, and tools/lint.sh fails a project.godot that sets the keys
#   - --agent appends one line per agent, newest last, and not the same id twice; --release adds
#     "cleanup: ready" once, both even when the line already sits early in a header longer than a
#     pipe holds; both refuse a branch with no brief
#
# Needs nothing but bash and git. Bash 3.2-safe, like the rest of tools/.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root" || exit 1

usage() {
    cat <<'EOF'
usage: tools/test_agent_setup.sh [--help|-h]

Runs tools/agent-setup.sh against a scratch clone and checks the worktree, the brief header and
the refusals. Takes no other argument.
EOF
}
case "${1:-}" in
    -h|--help) usage; exit 0 ;;
    "") ;;
    *) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
esac

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# Every case runs with a HOME of its own and no XDG_DATA_HOME, so the user:// folders the tool makes
# and removes are the scratch's and the real ones are never read or written, and the folder it
# names does not depend on the runner's environment. Git takes its identity from the environment.
export HOME="$work/home"
unset XDG_DATA_HOME
mkdir -p "$HOME"
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
case "$(uname -s)" in
    Darwin) base="$HOME/Library/Application Support"; player="$base/Godot/app_userdata/Nappy" ;;
    *)      base="$HOME/.local/share"; player="$base/godot/app_userdata/Nappy" ;;
esac

checks=0
failures=0
ok() { checks=$((checks + 1)); echo "ok   $1"; }
fail() { checks=$((checks + 1)); failures=$((failures + 1)); echo "FAIL $1" >&2; }
# $1 label  then a command that must succeed
check() {
    local label="$1"; shift
    if "$@" >/dev/null 2>&1; then ok "$label"; else fail "$label"; fi
}
# $1 label  then a command that must fail
refuse() {
    local label="$1"; shift
    if "$@" >/dev/null 2>&1; then fail "$label"; else ok "$label"; fi
}
# $1 label  $2 expected  $3 actual
same() { if [[ "$2" == "$3" ]]; then ok "$1"; else fail "$1 (wanted '$2', got '$3')"; fi; }
has() { grep -qF -- "$2" <<<"$1"; }

export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com
export GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null

# A workflow with the shapes the parse must survive: another job with its own block before
# gates, a commented header after it, and a second block inside gates.
write_ci() {
    cat > "$1" <<'EOF'
jobs:
  classify:
    steps:
      - with:
          sparse-checkout: |
            tools

  gates:
    steps:
      - with:
          sparse-checkout-cone-mode: false
          sparse-checkout: |
            /*
            !/docs/evidence/
            /docs/evidence/**/*.svg
            /docs/evidence/a/measure-native.py
            /docs/evidence/b/measure-native.py

      - with:
          sparse-checkout: |
            /*
            !/docs/evidence/

  cost-table:  # the one Godot gate
    steps:
      - with:
          sparse-checkout: |
            /*
            !/docs/evidence/
EOF
}

seed="$work/seed"
mkdir -p "$seed/tools" "$seed/.github/workflows" "$seed/docs/evidence/run" \
    "$seed/docs/evidence/a" "$seed/docs/evidence/b" "$seed/docs/reference" \
    "$seed/docs/style-references" "$seed/src"
git init -q -b main "$seed"
cp "$root/tools/agent-setup.sh" "$root/tools/lib_disk_headroom.sh" \
    "$root/tools/lib_regenerable_ignored.sh" "$root/tools/lib_user_dir.sh" "$root/tools/lib_platform.sh" "$seed/tools/"
chmod +x "$seed/tools/agent-setup.sh"
write_ci "$seed/.github/workflows/ci.yml"
echo claude > "$seed/CLAUDE.md"
echo /override.cfg > "$seed/.gitignore"
echo code > "$seed/src/a.gd"
echo big > "$seed/docs/evidence/run/log.txt"
echo '<svg/>' > "$seed/docs/evidence/run/keep.svg"
echo run > "$seed/docs/evidence/a/measure-native.py"
echo run > "$seed/docs/evidence/b/measure-native.py"
echo photo > "$seed/docs/reference/photo.txt"
echo style > "$seed/docs/style-references/s.txt"
git -C "$seed" add -A && git -C "$seed" commit -q -m seed
git clone -q --bare "$seed" "$work/origin.git"
git clone -q "$work/origin.git" "$work/main"
main="$(cd "$work/main" && pwd -P)"
tool="$main/tools/agent-setup.sh"
briefs="$main/.claude/briefs"
count_worktrees() { git -C "$main" worktree list --porcelain | grep -c '^worktree '; }
sparse_line() { sed -n 's/^sparse:   //p' <<<"$1"; }

# --------------------------------------------------------------- help and rejection, no work ---
check "--help exits 0 with usage" bash -c "'$tool' --help | grep -q usage"
check "-h exits 0 with usage" bash -c "'$tool' -h | grep -q usage"
refuse "unknown flag rejected" "$tool" --not-a-flag
refuse "--include missing its path rejected" "$tool" a feature/a --include
refuse "--include on --agent rejected" "$tool" --agent feature/a id --include x
refuse "stray word rejected" "$tool" only-one
refuse "bad name rejected" "$tool" 'Bad Name' feature/a
refuse "bad branch rejected" "$tool" a 'bad..branch'
refuse "--agent and --release together rejected" "$tool" --agent --release feature/a id
refuse "--include of an absolute path rejected" "$tool" a feature/a --include /etc
refuse "--detach without a name rejected" "$tool" --detach HEAD
refuse "--remove without a name rejected" "$tool" --remove
refuse "--remove with two names rejected" "$tool" --remove one two
refuse "--remove with --include rejected" "$tool" --remove one --include docs/reference/
refuse "--remove and --detach together rejected" "$tool" --remove --detach HEAD one
refuse "--remove of an absolute path rejected" "$tool" --remove "$work/main"
refuse "--remove of a path that climbs out rejected" "$tool" --remove ../../main
refuse "--remove of a path under the worktrees folder rejected" "$tool" --remove a/b
if [[ "$(count_worktrees)" -eq 1 && ! -e "$briefs" && ! -e "$main/.claude/worktrees" ]]; then
    ok "rejections made no worktree and no brief"
else
    fail "rejections made no worktree and no brief"
fi

# -------------------------------------------------------------------------------------- setup ---
out="$("$tool" alpha feature/alpha 2>&1)"; status=$?
if [[ $status -eq 0 ]]; then ok "setup exits 0"; else fail "setup exits 0"; echo "$out" >&2; fi
wt="$main/.claude/worktrees/alpha"
same "worktree is on the new branch" feature/alpha "$(git -C "$wt" branch --show-current)"
same "worktree starts at origin/main" "$(git -C "$main" rev-parse origin/main)" \
    "$(git -C "$wt" rev-parse HEAD)"
refuse "branch has no upstream" git -C "$wt" rev-parse --abbrev-ref 'feature/alpha@{upstream}'
check "tracked code is present" test -f "$wt/src/a.gd"
check "evidence SVG kept by the gates list" test -f "$wt/docs/evidence/run/keep.svg"
check "first experiment runner kept" test -f "$wt/docs/evidence/a/measure-native.py"
check "second experiment runner kept" test -f "$wt/docs/evidence/b/measure-native.py"
check "other evidence left out" test ! -e "$wt/docs/evidence/run/log.txt"
check "docs/reference left out" test ! -e "$wt/docs/reference/photo.txt"
check "docs/style-references left out" test ! -e "$wt/docs/style-references/s.txt"
want='/* !/docs/evidence/ /docs/evidence/**/*.svg '
want="$want/docs/evidence/a/measure-native.py /docs/evidence/b/measure-native.py "
want="$want!/docs/reference/ !/docs/style-references/ "
same "the pattern list is exactly the first gates block, then the two exclusions" \
    "$want" "$(sparse_line "$out")"
brief="$briefs/feature-alpha.md"
check "brief header has branch" grep -qx 'branch: feature/alpha' "$brief"
check "brief header has worktree" grep -qxF "worktree: $wt" "$brief"
check "brief header has spawned date" grep -qE '^spawned: [0-9]{4}-[0-9]{2}-[0-9]{2}$' "$brief"
same "brief header ends with a blank line" "" "$(sed -n 4p "$brief")"
check "prompt names the worktree" has "$out" "Your worktree is $wt"
check "prompt names the brief" has "$out" "Read your brief at $brief"
check "prompt names the contract" has "$out" "references/agent-contract.md"

# ---------------------------------------------------------------------------------- refusals ---
cp "$brief" "$work/brief-before"
refuse "same worktree refused" "$tool" alpha feature/other
refuse "same branch refused" "$tool" beta feature/alpha
check "refusals left the brief alone" cmp -s "$brief" "$work/brief-before"
same "refusals made no other worktree" 2 "$(count_worktrees)"
git -C "$main" push -q origin HEAD:refs/heads/feature/remote-only
refuse "existing remote branch refused" "$tool" gamma feature/remote-only
check "remote refusal made no worktree" test ! -e "$main/.claude/worktrees/gamma"
mkdir -p "$briefs" && echo "branch: feature/delta" > "$briefs/feature-delta.md"
refuse "existing brief refused" "$tool" delta feature/delta
check "brief refusal made no worktree" test ! -e "$main/.claude/worktrees/delta"
check "brief refusal made no branch" \
    bash -c "! git -C '$main' show-ref --verify --quiet refs/heads/feature/delta"
NAPPY_HEADROOM_PEAK_MIB_WORKTREE_SPARSE=999999999 refuse "headroom shortfall refused" \
    "$tool" eps feature/eps
check "headroom refusal made no worktree" test ! -e "$main/.claude/worktrees/eps"
check "headroom refusal made no brief" test ! -e "$briefs/feature-eps.md"

# ------------------------------------------------------------------------------------ include ---
"$tool" zeta feature/zeta --include docs/reference/ >/dev/null 2>&1
check "--include brings docs/reference back" \
    test -f "$main/.claude/worktrees/zeta/docs/reference/photo.txt"
check "--include leaves docs/style-references out" \
    test ! -e "$main/.claude/worktrees/zeta/docs/style-references/s.txt"

# ------------------------------------------------------------------------------------- detach ---
head_sha="$(git -C "$main" rev-parse origin/main)"
dout="$("$tool" --detach origin/main review-one 2>&1)"; status=$?
if [[ $status -eq 0 ]]; then
    ok "--detach exits 0"
else
    fail "--detach exits 0"; echo "$dout" >&2
fi
dwt="$main/.claude/worktrees/review-one"
same "--detach leaves HEAD detached" "" "$(git -C "$dwt" branch --show-current)"
same "--detach is at the ref" "$head_sha" "$(git -C "$dwt" rev-parse HEAD)"
check "--detach keeps the evidence SVG" test -f "$dwt/docs/evidence/run/keep.svg"
check "--detach leaves docs/reference out" test ! -e "$dwt/docs/reference/photo.txt"
same "--detach uses the same patterns" "$(sparse_line "$out")" "$(sparse_line "$dout")"
check "--detach writes no brief" test ! -e "$briefs/review-one.md"
check "--detach writes override.cfg too" test -f "$dwt/override.cfg"
check "--detach names the folder after its name" \
    grep -qx 'config/custom_user_dir_name="Nappy-agent-review-one"' "$dwt/override.cfg"
# A stale local tracking ref must not win: push a new commit to origin from another clone.
git clone -q "$work/origin.git" "$work/pusher"
git -C "$work/pusher" checkout -q -b feature/live
echo more > "$work/pusher/src/b.gd"
git -C "$work/pusher" add -A && git -C "$work/pusher" commit -q -m live
git -C "$work/pusher" push -q origin feature/live
git -C "$main" fetch -q origin feature/live:refs/remotes/origin/feature/live
echo newer > "$work/pusher/src/c.gd"
git -C "$work/pusher" add -A && git -C "$work/pusher" commit -q -m newer
git -C "$work/pusher" push -q origin feature/live
new_sha="$(git -C "$work/pusher" rev-parse HEAD)"
stale_sha="$(git -C "$main" rev-parse origin/feature/live)"
"$tool" --detach origin/feature/live review-live >/dev/null 2>&1
same "--detach origin/<branch> lands on the remote's current head, not the stale ref" \
    "$new_sha" "$(git -C "$main/.claude/worktrees/review-live" rev-parse HEAD 2>/dev/null)"
check "the stale local ref was behind" test "$stale_sha" != "$new_sha"
"$tool" --detach feature/live review-bare >/dev/null 2>&1
same "--detach of a bare branch name lands on the remote's head" \
    "$new_sha" "$(git -C "$main/.claude/worktrees/review-bare" rev-parse HEAD 2>/dev/null)"
"$tool" --detach "$head_sha" review-sha >/dev/null 2>&1
same "--detach of a SHA lands on it" \
    "$head_sha" "$(git -C "$main/.claude/worktrees/review-sha" rev-parse HEAD 2>/dev/null)"
# Another agent's fetch lands between ours and our read: a git wrapper that fetches a decoy branch
# after every fetch the tool makes leaves FETCH_HEAD naming the decoy, so a read of FETCH_HEAD
# detaches at the wrong commit.
git -C "$work/pusher" checkout -q -b feature/decoy origin/main
echo decoy > "$work/pusher/src/d.gd"
git -C "$work/pusher" add -A && git -C "$work/pusher" commit -q -m decoy
git -C "$work/pusher" push -q origin feature/decoy
decoy_sha="$(git -C "$work/pusher" rev-parse HEAD)"
real_git="$(command -v git)"
mkdir -p "$work/racebin"
cat > "$work/racebin/git" <<EOF
#!/usr/bin/env bash
"$real_git" "\$@"; rc=\$?
for a in "\$@"; do
    if [[ \$a == fetch ]]; then "$real_git" -C "$main" fetch -q origin feature/decoy; break; fi
done
exit \$rc
EOF
chmod +x "$work/racebin/git"
PATH="$work/racebin:$PATH" "$tool" --detach origin/feature/live review-race >/dev/null 2>&1
same "--detach ignores a fetch another agent makes in between" \
    "$new_sha" "$(git -C "$main/.claude/worktrees/review-race" rev-parse HEAD 2>/dev/null)"
check "the race wrapper left FETCH_HEAD on the decoy" \
    test "$(cut -c1-40 "$main/.git/FETCH_HEAD" | head -1)" = "$decoy_sha"
refuse "--detach of an unknown ref refused" "$tool" --detach no-such-ref review-two
check "--detach refusal made no worktree" test ! -e "$main/.claude/worktrees/review-two"
refuse "--detach onto an existing path refused" "$tool" --detach origin/main review-one

# A commit hash is a commit, never a branch of that name, and a fetch that stalls ends with a message.
# A git stub in front of the real one records every fetch's arguments and hangs on a fetch of the
# branch named in STALLREF, the way a network or credential stall would.
mkdir -p "$work/fetchbin"
cat > "$work/fetchbin/git" <<EOF
#!/usr/bin/env bash
for a in "\$@"; do
    if [[ \$a == fetch ]]; then
        echo "\$*" >> "\$FETCHLOG"
        for b in "\$@"; do
            if [[ -n "\${STALLREF:-}" && \$b == "+refs/heads/\$STALLREF:"* ]]; then sleep 600 & echo \$! > "\${CHILDPID:-/dev/null}"; wait; fi
        done
        break
    fi
done
exec "$real_git" "\$@"
EOF
chmod +x "$work/fetchbin/git"
export FETCHLOG="$work/fetch.log"
# Runs a command for at most $1 seconds (a script that hangs fails the case instead of the run),
# its output in $work/bounded.out and its status in $bounded_status (124 when it was cut off).
run_bounded() {
    local secs="$1" pid ticks=0; shift
    "$@" > "$work/bounded.out" 2>&1 &
    pid=$!
    while kill -0 "$pid" 2>/dev/null; do
        if [[ $ticks -ge $((secs * 10)) ]]; then
            pkill -9 -P "$pid" 2>/dev/null; kill -9 "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
            bounded_status=124; return
        fi
        sleep 0.1; ticks=$((ticks + 1))
    done
    wait "$pid"; bounded_status=$?
}
short_sha="$(git -C "$main" rev-parse --short=9 origin/main)"
: > "$FETCHLOG"
PATH="$work/fetchbin:$PATH" run_bounded 30 "$tool" --detach "$short_sha" review-short
same "--detach of a short hash lands on its commit" \
    "$head_sha" "$(git -C "$main/.claude/worktrees/review-short" rev-parse HEAD 2>/dev/null)"
check "--detach of a hash says it took a commit hash" \
    grep -qF "read as a commit hash" "$work/bounded.out"
check "--detach of a hash never fetches it as a branch" \
    bash -c "! grep -qF 'refs/heads/$short_sha' '$FETCHLOG'"
: > "$FETCHLOG"
PATH="$work/fetchbin:$PATH" run_bounded 30 "$tool" --detach "$head_sha" review-full
check "--detach of a full hash never fetches it as a branch" \
    bash -c "! grep -qF 'refs/heads/$head_sha' '$FETCHLOG'"
PATH="$work/fetchbin:$PATH" run_bounded 30 "$tool" --detach abcdef012345 review-nohash
check "--detach of an unresolvable hash is refused" test "$bounded_status" -ne 0
check "that refusal says it is neither a branch of origin nor a commit here" \
    grep -qF "neither a branch of origin nor a commit here" "$work/bounded.out"
check "that refusal made no worktree" test ! -e "$main/.claude/worktrees/review-nohash"
git -C "$main" tag review-tag origin/main
PATH="$work/fetchbin:$PATH" run_bounded 30 "$tool" --detach review-tag review-tagged
same "--detach of a tag lands on its commit" \
    "$head_sha" "$(git -C "$main/.claude/worktrees/review-tagged" rev-parse HEAD 2>/dev/null)"
check "--detach of a tag says so" grep -qF "read as a tag or local ref" "$work/bounded.out"
git -C "$work/pusher" push -q origin "$decoy_sha:refs/heads/cafe1234"
: > "$FETCHLOG"
PATH="$work/fetchbin:$PATH" run_bounded 30 "$tool" --detach cafe1234 review-hexbranch
same "--detach of a branch whose name looks like a hash fetches the branch" \
    "$decoy_sha" "$(git -C "$main/.claude/worktrees/review-hexbranch" rev-parse HEAD 2>/dev/null)"
check "--detach of a branch of origin says so" grep -qF "read as a branch of origin" "$work/bounded.out"
git -C "$work/pusher" push -q origin "$new_sha:refs/heads/feature/stall"
before_worktrees="$(count_worktrees)"
STALLREF=feature/stall AGENT_SETUP_FETCH_TIMEOUT=2 PATH="$work/fetchbin:$PATH" \
    run_bounded 30 "$tool" --detach origin/feature/stall review-stall
check "a stalled fetch ends the script within the bound" test "$bounded_status" -ne 124
check "a stalled fetch exits non-zero" test "$bounded_status" -ne 0
check "a stalled fetch names the ref and the stall" \
    bash -c "grep -qF 'origin/feature/stall' '$work/bounded.out' && grep -qF 'no answer within 2s' '$work/bounded.out'"
check "a stalled fetch made no worktree" test ! -e "$main/.claude/worktrees/review-stall"
same "a stalled fetch registered no worktree" "$before_worktrees" "$(count_worktrees)"
# The kill reaches git's own children, prints no job line of its own, and leaves nothing behind.
same "a stalled fetch prints only the refusal (no job-control line)" 0 \
    "$(grep -c -i 'terminated\|killed' "$work/bounded.out")"
STALLREF=feature/stall CHILDPID="$work/child.pid" AGENT_SETUP_FETCH_TIMEOUT=1 PATH="$work/fetchbin:$PATH" \
    run_bounded 30 "$tool" --detach origin/feature/stall review-stall-child
check "a stalled fetch's child process is killed with it" \
    bash -c "! kill -0 \$(cat '$work/child.pid') 2>/dev/null"
# An interrupt (TERM here, as INT is ignored by a background job) stops the fetch and removes its files.
mkdir -p "$work/tmpd"
STALLREF=feature/stall CHILDPID="$work/child2.pid" AGENT_SETUP_FETCH_TIMEOUT=100 TMPDIR="$work/tmpd" \
    PATH="$work/fetchbin:$PATH" "$tool" --detach origin/feature/stall review-intr >"$work/intr.out" 2>&1 &
intr_pid=$!
for i in $(seq 1 100); do [[ -s "$work/child2.pid" ]] && break; sleep 0.1; done
check "a running fetch keeps its scratch folder under TMPDIR" \
    bash -c "ls '$work/tmpd' | grep -q '^agent-setup\.'"
kill -TERM "$intr_pid" 2>/dev/null
wait "$intr_pid" 2>/dev/null
check "an interrupted run kills the fetch and its child" \
    bash -c "! kill -0 \$(cat '$work/child2.pid') 2>/dev/null"
same "an interrupted run leaves no temporary file" "" "$(ls -A "$work/tmpd")"
check "an interrupted run made no worktree" test ! -e "$main/.claude/worktrees/review-intr"
# A short hash that is also a branch only origin has is ambiguous; the full hash is the commit.
amb="$(git -C "$main" rev-parse --short=8 "$new_sha")"
git -C "$work/pusher" push -q origin "$decoy_sha:refs/heads/$amb"
PATH="$work/fetchbin:$PATH" run_bounded 30 "$tool" --detach "$amb" review-ambiguous
check "a short hash that is also a branch of origin is refused" test "$bounded_status" -ne 0
check "that refusal says it is ambiguous and how to choose" \
    bash -c "grep -qF 'ambiguous' '$work/bounded.out' && grep -qF 'origin/$amb' '$work/bounded.out'"
check "that refusal made no worktree" test ! -e "$main/.claude/worktrees/review-ambiguous"
PATH="$work/fetchbin:$PATH" run_bounded 30 "$tool" --detach "$new_sha" review-ambiguous-full
same "the full hash of the same commit is the commit" \
    "$new_sha" "$(git -C "$main/.claude/worktrees/review-ambiguous-full" rev-parse HEAD 2>/dev/null)"
refuse "a bad AGENT_SETUP_FETCH_TIMEOUT is refused" \
    env AGENT_SETUP_FETCH_TIMEOUT=soon "$tool" --detach origin/main review-badtimeout

# ------------------------------------------------------------------------------------- remove ---
check "--detach prints the --remove line for its checkout" \
    has "$dout" "remove:   tools/agent-setup.sh --remove review-one"
registered() { git -C "$main" worktree list --porcelain | grep -qxF "worktree $main/.claude/worktrees/$1"; }
# $1 label  $2 the worktree's name  $3 the words the refusal must hold
remove_refused() {
    local out status
    out="$("$tool" --remove "$2" 2>&1)"; status=$?
    if [[ $status -ne 0 ]] && has "$out" "$3" && [[ -d "$main/.claude/worktrees/$2" ]]; then
        ok "$1"
    else
        fail "$1 (exit $status: $out)"
    fi
}
# The ignore rules every worktree of the scratch clone reads: a cache the repository regenerates,
# and a build folder whose content it does not.
mkdir -p "$main/.git/info"
printf '.venv/\nbuild/\ngame/target/\n' >> "$main/.git/info/exclude"

refuse "--remove of a name nothing is at exits non-zero" "$tool" --remove no-such-checkout
remove_refused "--remove of an agent's worktree (it has a branch) refused" alpha "has the branch feature/alpha"
check "the refused agent's worktree is still registered" registered alpha

echo edited >> "$dwt/src/a.gd"
remove_refused "--remove with a changed file refused" review-one "changed or untracked files"
git -C "$dwt" checkout -q -- src/a.gd
echo notes > "$dwt/review-notes.txt"
remove_refused "--remove with an untracked file refused" review-one "changed or untracked files"
rm "$dwt/review-notes.txt"
mkdir -p "$dwt/build"
echo capture > "$dwt/build/capture.txt"
remove_refused "--remove with an ignored file that is no cache refused" review-one \
    "ignored files that are not regenerable caches"
rm -r "$dwt/build"
git -C "$main" worktree lock "$dwt"
remove_refused "--remove of a locked worktree refused" review-one "is locked"
git -C "$main" worktree unlock "$dwt"
if (cd "$dwt/src" && "$tool" --remove review-one) >/dev/null 2>&1; then
    fail "--remove from inside the worktree refused"
else
    ok "--remove from inside the worktree refused"
fi
check "the worktree outlived every refusal" registered review-one

mkdir -p "$main/.claude/worktrees/plain-folder"
remove_refused "--remove of a folder that is no worktree refused" plain-folder "is not a worktree of this repository"
rmdir "$main/.claude/worktrees/plain-folder"
git -C "$main" worktree add -q --detach "$work/elsewhere" origin/main
ln -s "$work/elsewhere" "$main/.claude/worktrees/linked-out"
remove_refused "--remove of a link to a worktree elsewhere refused" linked-out "resolves outside .claude/worktrees/"
check "the worktree elsewhere is untouched" test -f "$work/elsewhere/CLAUDE.md"
rm "$main/.claude/worktrees/linked-out"

# Clean, with a regenerable cache in it: removed, by git's own unforced removal.
mkdir -p "$dwt/.venv"
echo cache > "$dwt/.venv/pyvenv.cfg"
mkdir -p "$dwt/game/target/debug"
echo cache > "$dwt/game/target/debug/libbase.rlib"
rout="$("$tool" --remove review-one 2>&1)"; status=$?
if [[ $status -eq 0 ]] && has "$rout" "removed: $dwt"; then
    ok "--remove of a clean detached checkout exits 0 and says so"
else
    fail "--remove of a clean detached checkout exits 0 and says so (exit $status: $rout)"
fi
check "--remove took the directory" test ! -e "$dwt"
refuse "--remove unregistered the worktree" registered review-one
check "--remove touched no other worktree" registered review-live
check "--remove deleted no branch" git -C "$main" show-ref --verify --quiet refs/heads/feature/alpha
refuse "a second --remove of the same name refused" "$tool" --remove review-one

# A commit made in a detached checkout is on no branch, and git calls the checkout clean: the
# worktree's own HEAD reflog is all that names the commit, and a removal takes that log with it.
cwt="$main/.claude/worktrees/committed-in"
git -C "$main" worktree add -q --detach "$cwt" origin/main
echo work > "$cwt/src/review-fix.gd"
git -C "$cwt" add -A && git -C "$cwt" commit -q -m "work made on the detached head"
made_sha="$(git -C "$cwt" rev-parse HEAD)"
same "the committed-in checkout is clean to git status" "" "$(git -C "$cwt" status --porcelain)"
remove_refused "--remove of a detached checkout that was committed in refused" committed-in \
    "holds commits that are on no branch and under no other ref"
remove_refused "that refusal names the commit" committed-in "$made_sha work made on the detached head"
remove_refused "that refusal says how to keep it" committed-in "branch <name> <commit>"
check "the refused checkout is still registered" registered committed-in
# Stepping HEAD back to where the checkout was made leaves the commit in the reflog alone.
git -C "$cwt" checkout -q --detach origin/main
remove_refused "--remove after HEAD stepped back off the commit still refused" committed-in "$made_sha"
check "the commit outlived every refusal" git -C "$main" cat-file -e "$made_sha^{commit}"
# A branch at the commit keeps it, as the refusal says, and then nothing is lost with the checkout.
git -C "$main" branch kept-work "$made_sha"
check "--remove passes once a branch holds the commit" "$tool" --remove committed-in
check "the removal took the checkout" test ! -e "$cwt"
same "the branch still holds the commit" "$made_sha" "$(git -C "$main" rev-parse kept-work)"

# A stale review checkout: made at a pull request's head whose branch is since deleted, so no ref
# reaches its commit, and HEAD never moved. Nothing was made in it, so it goes.
git -C "$work/pusher" checkout -q -b feature/gone origin/main
echo gone > "$work/pusher/src/e.gd"
git -C "$work/pusher" add -A && git -C "$work/pusher" commit -q -m gone
git -C "$work/pusher" push -q origin feature/gone
"$tool" --detach origin/feature/gone review-gone >/dev/null 2>&1
gone_sha="$(git -C "$main/.claude/worktrees/review-gone" rev-parse HEAD 2>/dev/null)"
git -C "$work/pusher" push -q origin :feature/gone
git -C "$main" update-ref -d refs/remotes/origin/feature/gone
same "the stale checkout is at the deleted branch's head" "$(git -C "$work/pusher" rev-parse feature/gone)" "$gone_sha"
same "no ref reaches the stale checkout's commit" "" "$(git -C "$main" for-each-ref --contains "$gone_sha")"
check "--remove of a stale review checkout whose HEAD never moved passes" "$tool" --remove review-gone
check "the removal took the stale checkout" test ! -e "$main/.claude/worktrees/review-gone"

# HEAD moved by a checkout (a later review in the same one), to a commit that was not made here.
# Whether a ref reaches it is what decides: git cannot tell a commit fetched and then left without
# a ref from one made in the checkout, so with no ref it is refused like one, and with one it goes.
git -C "$main/.claude/worktrees/review-sha" checkout -q --detach origin/feature/live
git -C "$main" update-ref -d refs/remotes/origin/feature/live
remove_refused "--remove of a checkout moved to a commit no ref holds refused" review-sha "$new_sha"
git -C "$main" update-ref refs/remotes/origin/feature/live "$new_sha"
check "--remove of a checkout moved to a commit a ref holds passes" "$tool" --remove review-sha

# ------------------------------------------------------------------- --agent and --release ---
"$tool" --agent feature/alpha id-one >/dev/null 2>&1
"$tool" --agent feature/alpha id-two >/dev/null 2>&1
"$tool" --agent feature/alpha id-two >/dev/null 2>&1
same "agent lines are one per id, newest last" '4:agent: id-one 5:agent: id-two ' \
    "$(grep -n '^agent: ' "$brief" | tr '\n' ' ')"
same "agent lines stay in the header" "" "$(sed -n 6p "$brief")"
"$tool" --release feature/alpha >/dev/null 2>&1
"$tool" --release feature/alpha >/dev/null 2>&1
same "cleanup: ready added once" 1 "$(grep -c '^cleanup: ready$' "$brief")"
same "the header still ends at the first blank line" 6 "$(sed '/^$/q' "$brief" | grep -c .)"
# A header far larger than a pipe holds, its agent and cleanup lines first: a search piped from
# sed that matches and leaves while sed still writes would fail the pipe and read as a miss.
big_brief="$briefs/feature-big.md"
{
    printf 'branch: feature/big\nagent: id-big\ncleanup: ready\n'
    for i in $(seq 1 20000); do printf 'note-%05d: padding\n' "$i"; done
    printf '\n# Task\n'
} > "$big_brief"
check "--agent with its line early in a long header says it is already there" \
    bash -c "'$tool' --agent feature/big id-big | grep -q 'already in'"
same "--agent does not add that line twice" 1 "$(grep -c '^agent: id-big$' "$big_brief")"
check "--release with its line early in a long header says it is already there" \
    bash -c "'$tool' --release feature/big | grep -q 'already says'"
same "--release does not add that line twice" 1 "$(grep -c '^cleanup: ready$' "$big_brief")"
refuse "--agent with no brief refused" "$tool" --agent feature/nothing id
refuse "--release with no brief refused" "$tool" --release feature/nothing

# ------------------------------------------------------------ the gates list, as the file is ---
# Each case edits origin's ci.yml on main and sets up a worktree from it.
publish_ci() {
    local clone="$work/edit"
    rm -rf "$clone"
    git clone -q "$work/origin.git" "$clone"
    "$1" "$clone/.github/workflows/ci.yml"
    git -C "$clone" commit -q -am "$2" && git -C "$clone" push -q origin HEAD:main
}
no_gates_block() { sed -i.bak 's/^  gates:$/  other:/' "$1"; rm -f "$1.bak"; }
publish_ci no_gates_block "no gates job"
refuse "no gates block refused" "$tool" noblock feature/noblock
check "no gates block made no worktree" test ! -e "$main/.claude/worktrees/noblock"
check "no gates block made no branch" \
    bash -c "! git -C '$main' show-ref --verify --quiet refs/heads/feature/noblock"
commented_gates() { sed -i.bak 's/^  other:$/  gates:  # the checks/' "$1"; rm -f "$1.bak"; }
publish_ci commented_gates "commented gates header"
cout="$("$tool" commented feature/commented 2>&1)"
check "a gates header with a trailing comment still gives its list" \
    has "$cout" '/* !/docs/evidence/ /docs/evidence/**/*.svg'

# This repository's own ci.yml: its gates list opens with /* and keeps the evidence SVGs.
real="$work/real"
mkdir -p "$real/tools" "$real/.github/workflows"
git init -q -b main "$real"
cp "$root/tools/agent-setup.sh" "$root/tools/lib_disk_headroom.sh" \
    "$root/tools/lib_regenerable_ignored.sh" "$root/tools/lib_user_dir.sh" "$root/tools/lib_platform.sh" "$real/tools/"
cp "$root/.github/workflows/ci.yml" "$real/.github/workflows/ci.yml"
echo claude > "$real/CLAUDE.md"
echo /override.cfg > "$real/.gitignore"
git -C "$real" add -A && git -C "$real" commit -q -m real
git clone -q --bare "$real" "$work/real-origin.git"
git clone -q "$work/real-origin.git" "$work/real-main"
rout="$("$work/real-main/tools/agent-setup.sh" real feature/real 2>&1)"
check "this repository's gates list opens with /*" \
    has "$(sparse_line "$rout")" '/* !/docs/evidence/'
check "this repository's gates list keeps evidence SVGs" \
    has "$rout" '/docs/evidence/**/*.svg'

# ------------------------------------------------------------ the worktree's own user:// folder ---
mkdir -p "$player/telemetry"
echo save > "$player/save.json"
echo log > "$player/telemetry/run.log"
mine() { "$tool" "$@"; }

same "setup names the worktree's folder in its output" \
    "user://:  $base/Nappy-agent-alpha" "$(grep -F 'user://:' <<<"$out")"
check "setup writes override.cfg turning the custom folder on" \
    grep -qx 'config/use_custom_user_dir=true' "$wt/override.cfg"
check "setup names the folder after the worktree" \
    grep -qx 'config/custom_user_dir_name="Nappy-agent-alpha"' "$wt/override.cfg"
check "the repository ignores override.cfg" git -C "$root" check-ignore -q override.cfg
check "--detach prints the folder" has "$dout" "user://:  $base/Nappy-agent-review-one"

# --user-dir repairs a worktree made before the file existed, and refuses what is not one.
rm -f "$wt/override.cfg"
uout="$(mine --user-dir alpha 2>&1)"; status=$?
same "--user-dir exits 0" 0 "$status"
check "--user-dir writes the file back" \
    grep -qx 'config/custom_user_dir_name="Nappy-agent-alpha"' "$wt/override.cfg"
check "--user-dir prints the folder" has "$uout" "user://:  $base/Nappy-agent-alpha"
refuse "--user-dir of a name nothing is at is refused" mine --user-dir nothing-here
refuse "--user-dir of a path is refused" mine --user-dir ../../main
refuse "--user-dir without a name is refused" mine --user-dir
refuse "--user-dir with two names is refused" mine --user-dir alpha beta
refuse "--user-dir with --include is refused" mine --user-dir alpha --include docs/reference/
check "--user-dir --help does nothing" bash -c "'$tool' --help | grep -q -- --user-dir"

# --remove takes the folder with the checkout, and only a folder of the Nappy-agent- kind.
mine --detach origin/main review-ud >/dev/null 2>&1
udwt="$main/.claude/worktrees/review-ud"
mkdir -p "$base/Nappy-agent-review-ud/telemetry" "$base/Elsewhere"
echo log > "$base/Nappy-agent-review-ud/telemetry/run.log"
rout2="$(mine --remove review-ud 2>&1)"; status=$?
same "--remove of a checkout with a user:// folder exits 0" 0 "$status"
check "--remove deletes the checkout" test ! -e "$udwt"
check "--remove deletes its user:// folder" test ! -e "$base/Nappy-agent-review-ud"
check "--remove says it removed the folder" has "$rout2" "removed user:// folder $base/Nappy-agent-review-ud"
check "--remove leaves the player's save" test "$(cat "$player/save.json")" = save
check "--remove leaves the player's telemetry" test "$(cat "$player/telemetry/run.log")" = log
check "--remove leaves another folder beside it" test -d "$base/Elsewhere"
# A hand-edited override.cfg cannot aim the delete at anything else.
mine --detach origin/main review-bad >/dev/null 2>&1
badwt="$main/.claude/worktrees/review-bad"
printf '%s\n' '[application]' 'config/use_custom_user_dir=true' 'config/custom_user_dir_name="Elsewhere"' \
    > "$badwt/override.cfg"
mine --remove review-bad >/dev/null 2>&1
check "--remove deletes a folder only when it is named Nappy-agent-<words>" test -d "$base/Elsewhere"
check "--remove of that checkout still removed it" test ! -e "$badwt"
# No override.cfg at all (a checkout from before the file existed): the player's folder stays.
mine --detach origin/main review-old >/dev/null 2>&1
rm -f "$main/.claude/worktrees/review-old/override.cfg"
mine --remove review-old >/dev/null 2>&1
check "--remove of a checkout with no override.cfg leaves the player's folder" \
    test "$(cat "$player/save.json")" = save

# A name the override.cfg holds that is not exactly this worktree's own deletes nothing: crafted
# names, the player's folder, and another agent's folder (a copied override.cfg).
# shellcheck source=tools/lib_user_dir.sh
source "$root/tools/lib_user_dir.sh"
mkdir -p "$base/Nappy" "$base/Nappy-agent-other" "$base/Nappy-agent-mine"
for crafted in "" Nappy Nappy-agent- Nappy-agent-.. "Nappy-agent-../Godot" "Nappy-agent-a/../../x" \
    "../Godot/app_userdata/Nappy" "Nappy-agent-other" "Nappy-agent-ok/../Nappy"; do
    remove_agent_user_dir "$crafted" mine >/dev/null
    check "crafted name '$crafted' keeps the player's save" test "$(cat "$player/save.json")" = save
    check "crafted name '$crafted' keeps a neighbour's folder" test -d "$base/Nappy-agent-other"
    check "crafted name '$crafted' keeps a sibling folder" test -d "$base/Nappy"
done
remove_agent_user_dir "Nappy-agent-mine" "../Godot" >/dev/null
check "a worktree name that is not a plain name deletes nothing" test -d "$base/Nappy-agent-mine"
remove_agent_user_dir "Nappy-agent-mine" mine >/dev/null
check "the worktree's own folder goes when the name agrees" test ! -e "$base/Nappy-agent-mine"
# --remove with a copied override.cfg naming a neighbour's folder.
mine --detach origin/main review-copy >/dev/null 2>&1
printf '%s\n' '[application]' 'config/use_custom_user_dir=true' \
    'config/custom_user_dir_name="Nappy-agent-other"' > "$main/.claude/worktrees/review-copy/override.cfg"
mine --remove review-copy >/dev/null 2>&1
check "--remove of a checkout whose override.cfg names a neighbour keeps the neighbour" \
    test -d "$base/Nappy-agent-other"
check "--remove of that checkout still removed it" test ! -e "$main/.claude/worktrees/review-copy"

# tools/lint.sh fails a project.godot that sets a custom user:// folder, which only a worktree's
# override.cfg may (a project-settings save can copy the keys into project.godot).
pg="$work/pg"
mkdir -p "$pg"
printf '%s\n' '[application]' 'config/name="Nappy"' > "$pg/project.godot"
check "lint.sh passes a project.godot with no custom user:// folder" "$root/tools/lint.sh" "$pg/project.godot"
printf '%s\n' 'config/use_custom_user_dir=true' >> "$pg/project.godot"
refuse "lint.sh fails a project.godot that sets use_custom_user_dir" "$root/tools/lint.sh" "$pg/project.godot"
printf '%s\n' '[application]' 'config/custom_user_dir_name="Nappy-agent-x"' > "$pg/project.godot"
refuse "lint.sh fails a project.godot that sets custom_user_dir_name" "$root/tools/lint.sh" "$pg/project.godot"
check "the repository's own project.godot sets neither" "$root/tools/lint.sh" "$root/project.godot"

# tools/telemetry.sh finds the folder of the checkout it belongs to: a worktree's own, the player's
# in a checkout with no override.cfg.
tt="$work/tt"
mkdir -p "$tt/tools"
cp "$root/tools/telemetry.sh" "$root/tools/lib_user_dir.sh" "$root/tools/lib_platform.sh" "$tt/tools/"
same "telemetry.sh -d in a checkout with no override.cfg is the player's folder" \
    "$player/telemetry" "$("$tt/tools/telemetry.sh" -d)"
printf '%s\n' '[application]' 'config/use_custom_user_dir=true' \
    'config/custom_user_dir_name="Nappy-agent-tt"' > "$tt/override.cfg"
same "telemetry.sh -d in an agent worktree is its own folder" \
    "$base/Nappy-agent-tt/telemetry" "$("$tt/tools/telemetry.sh" -d)"

echo
echo "$checks checks, $failures failed"
[[ $failures -eq 0 ]]
