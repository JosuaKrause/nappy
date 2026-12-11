#!/usr/bin/env bash
# Sets an implementation agent up: the sparse worktree, its brief's header, and the prompt that
# spawns it -- the sequence the orchestrating skill used to ask for by hand, every time.
#
#   tools/agent-setup.sh <name> <branch> [--include <path>...]
#   tools/agent-setup.sh --agent <branch> <id>
#   tools/agent-setup.sh --release <branch>
#   tools/agent-setup.sh --detach <ref> <name> [--include <path>...]
#   tools/agent-setup.sh --remove <name>
#   tools/agent-setup.sh --user-dir <name>
#
# A --detach <ref> is read as, in order: a commit hash this checkout holds (never fetched as a
# branch), a branch of origin (fetched first, bounded by AGENT_SETUP_FETCH_TIMEOUT seconds, 60 by
# default, a stall refusing before any worktree), or a tag or local ref. It prints which it took.
#
# Bash 3.2-safe, like the rest of tools/. Run it from any checkout of the repository; the
# worktree and the brief always go to the main checkout (the first entry of `git worktree list`),
# where tools/agent-status.sh and tools/prune-merged.sh look for them.
set -uo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=tools/lib_disk_headroom.sh
source "$script_dir/lib_disk_headroom.sh"
# godot_user_dir, write_agent_override, remove_agent_user_dir: each worktree's own user:// folder.
# shellcheck source=tools/lib_user_dir.sh
source "$script_dir/lib_user_dir.sh"
# REGENERABLE_IGNORED and classify_ignored, for --remove.
# shellcheck source=tools/lib_regenerable_ignored.sh
source "$script_dir/lib_regenerable_ignored.sh"

usage() {
    cat <<'EOF_USAGE'
usage: tools/agent-setup.sh <name> <branch> [--include <path>...]
       tools/agent-setup.sh --agent <branch> <id>
       tools/agent-setup.sh --release <branch>
       tools/agent-setup.sh --detach <ref> <name> [--include <path>...]
       tools/agent-setup.sh --remove <name>
       tools/agent-setup.sh --user-dir <name>
       tools/agent-setup.sh --help|-h

Sets up an implementation agent. With a name and a branch it:
  - checks disk headroom (tools/lib_disk_headroom.sh) before writing anything;
  - refuses a worktree, local or remote branch, or brief that already exists;
  - makes .claude/worktrees/<name> on a new <branch> from origin/main, sparse, with no upstream
    (the branch does not track origin/main; the first push sets its own);
  - writes the brief's header to .claude/briefs/<branch with / as ->.md in the main checkout
    (branch, worktree, spawned) for the orchestrator to append the task to;
  - writes the worktree's override.cfg (git-ignored), which gives its Godot runs a user:// folder
    of their own, Nappy-agent-<name> beside Godot's default one, so nothing an agent runs touches
    the player's logs, telemetry or save (tools/lib_user_dir.sh says where that is);
  - prints the prompt that starts the agent.

The sparse patterns are the gates job's sparse checkout in .github/workflows/ci.yml on
origin/main (one list, so the checks that read docs/evidence/ keep what they read), then
!/docs/reference/ and !/docs/style-references/. --include <path> adds a repository path back
(docs/reference/ for a task that needs the photographs); it may be repeated.

  --agent <branch> <id>   appends "agent: <id>" to the brief's header, the newest last. Do it the
                          moment a spawned or replacement agent's id is known.
  --release <branch>      adds "cleanup: ready" to the header, which tools/prune-merged.sh needs
                          before it removes the worktree. Only after the agent's processes stop.
  --detach <ref> <name>   a review agent's scratch checkout: the same sparse worktree under
                          .claude/worktrees/<name>, detached at <ref>, with no branch and no
                          brief, so agent-status.sh never counts it as an agent. The ref is
                          read in this order, and the one taken is printed: a commit hash (4-40
                          hex digits) naming a commit this checkout holds, detached at with no
                          fetch of a branch of that name; a branch of origin (origin/<branch>
                          or a bare name), fetched first so the remote's head wins over a
                          stale tracking ref; a tag or local ref. A hash that resolves nowhere
                          is refused as neither a branch of origin nor a commit here, and a short
                          hash that is also a branch only origin has as ambiguous. Every
                          fetch is bounded by AGENT_SETUP_FETCH_TIMEOUT seconds (default 60):
                          a stall is refused with a message before any worktree is made.
                          Remove it with --remove <name>.
  --remove <name>         removes a --detach checkout, .claude/worktrees/<name>, with a plain
                          `git worktree remove`, never forced. Refuses one that has a branch
                          (tools/prune-merged.sh retires those), is locked, is the caller's own,
                          has a changed or untracked file, holds an ignored file other than
                          the regenerable caches tools/prune-merged.sh --help lists, or holds
                          a commit nothing else does: one its HEAD is at or has been at that no
                          ref reaches, as a commit made in the checkout is. The commit the
                          checkout was made at is exempt, so a stale review checkout whose
                          branch is gone is still removed. That refusal names each commit; a
                          branch at one (git branch <name> <commit>) keeps it. Takes a name,
                          never a path, so nothing outside .claude/worktrees/ is reached.
  --user-dir <name>       writes override.cfg into the existing worktree .claude/worktrees/<name>,
                          for one made before the file existed (and repairs a deleted one), and
                          prints the folder. --remove and tools/prune-merged.sh delete that folder
                          with the worktree. Never touches the player's folder.
  --help, -h              print this and do nothing else.

  tools/agent-setup.sh jolly-bunny feature-jolly-bunny-agent-setup
  tools/agent-setup.sh quiet-yak feature-quiet-yak --include docs/reference/
  tools/agent-setup.sh --agent feature-quiet-yak a1b2c3d4e5f60789
  tools/agent-setup.sh --release feature-quiet-yak
  tools/agent-setup.sh --detach origin/feature-quiet-yak review-quiet-yak
  tools/agent-setup.sh --remove review-quiet-yak
  tools/agent-setup.sh --user-dir quiet-yak
EOF_USAGE
}

bad() { echo "tools/agent-setup.sh: $*" >&2; usage >&2; exit 2; }

mode=setup
positional=()
includes=()
expect_include=0
for arg in "$@"; do
    if [[ $expect_include -eq 1 ]]; then
        [[ "$arg" != -* ]] || bad "--include needs a path, got: $arg"
        includes+=("$arg")
        expect_include=0
        continue
    fi
    case "$arg" in
        -h|--help) usage; exit 0 ;;
        --agent|--release|--detach|--remove|--user-dir)
            [[ $mode == setup ]] || bad "only one of --agent, --release, --detach, --remove, --user-dir"
            mode="${arg#--}" ;;
        --include) expect_include=1 ;;
        -*)        bad "unknown flag: $arg" ;;
        *)         positional+=("$arg") ;;
    esac
done
[[ $expect_include -eq 0 ]] || bad "--include needs a path"
[[ $mode == setup || $mode == detach || ${#includes[@]} -eq 0 ]] \
    || bad "--include belongs to the setup and --detach forms"
case "$mode" in
    setup)   [[ ${#positional[@]} -eq 2 ]] || bad "expected <name> <branch>" ;;
    agent)   [[ ${#positional[@]} -eq 2 ]] || bad "--agent expects <branch> <id>" ;;
    release) [[ ${#positional[@]} -eq 1 ]] || bad "--release expects <branch>" ;;
    detach)  [[ ${#positional[@]} -eq 2 ]] || bad "--detach expects <ref> <name>" ;;
    remove)  [[ ${#positional[@]} -eq 1 ]] || bad "--remove expects <name>" ;;
    user-dir) [[ ${#positional[@]} -eq 1 ]] || bad "--user-dir expects <name>" ;;
esac

if [[ $mode == setup || $mode == detach || $mode == remove || $mode == user-dir ]]; then
    if [[ $mode == setup ]]; then
        name="${positional[0]}" branch="${positional[1]}"
    elif [[ $mode == detach ]]; then
        ref="${positional[0]}" name="${positional[1]}"
        [[ "$ref" != -* ]] || bad "invalid ref: $ref"
    else
        name="${positional[0]}"
    fi
    # A name has no "/" in it, so it is one folder under .claude/worktrees/ and never a path.
    [[ "$name" =~ ^[a-z0-9][a-z0-9._-]*$ ]] \
        || bad "invalid name (lowercase words and dashes): $name"
else
    branch="${positional[0]}"
fi
if [[ $mode != detach && $mode != remove && $mode != user-dir ]]; then
    git check-ref-format "refs/heads/$branch" >/dev/null 2>&1 || bad "invalid branch: $branch"
fi
if [[ $mode == agent ]]; then
    agent_id="${positional[1]}"
    [[ "$agent_id" =~ ^[A-Za-z0-9._-]+$ ]] || bad "invalid agent id: $agent_id"
fi
for inc in "${includes[@]+"${includes[@]}"}"; do
    [[ "$inc" != /* && "$inc" != *..* && "$inc" != *' '* ]] \
        || bad "--include takes a repository-relative path: $inc"
done

git -C "$script_dir" rev-parse --git-dir >/dev/null 2>&1 \
    || { echo "tools/agent-setup.sh: not inside the repository" >&2; exit 1; }
first_worktree="$(git -C "$script_dir" worktree list --porcelain \
    | awk '/^worktree /{print substr($0, 10); exit}')"
main="$(cd "$first_worktree" && pwd -P)"
slug="${branch:-}"; slug="${slug//\//-}"
brief="$main/.claude/briefs/$slug.md"

# Whether the brief's header (up to its first blank line) has the line $1. The header is read
# whole before it is searched, never piped into a search: under pipefail, a search that matches
# and leaves fails the pipe when sed is still writing, so a match would read as a miss.
header_has() {
    local header
    header="$(sed '/^$/q' "$brief")" || return 1
    grep -qxF -- "$1" <<<"$header"
}

# Inserts "KEY: VALUE" at the end of the brief's header (before its first blank line, or at the
# end of a file with none), then proves the line is there.
header_add() {
    local key="$1" value="$2" tmp
    tmp="$(mktemp)" || return 1
    awk -v line="$key: $value" '
        !done && /^$/ { print line; done = 1 }
        { print }
        END { if (!done) print line }' "$brief" > "$tmp" || { rm -f "$tmp"; return 1; }
    cat "$tmp" > "$brief"
    rm -f "$tmp"
    header_has "$key: $value" \
        || { echo "tools/agent-setup.sh: $key line did not land in $brief" >&2; return 1; }
}

if [[ $mode == agent || $mode == release ]]; then
    [[ -f "$brief" ]] || { echo "tools/agent-setup.sh: no brief at $brief" >&2; exit 1; }
    if [[ $mode == agent ]]; then
        if header_has "agent: $agent_id"; then
            echo "agent $agent_id is already in $brief"
            exit 0
        fi
        header_add agent "$agent_id" || exit 1
        echo "appended agent: $agent_id to $brief"
    else
        if header_has "cleanup: ready"; then
            echo "$brief already says cleanup: ready"
            exit 0
        fi
        header_add cleanup ready || exit 1
        echo "released: cleanup: ready in $brief"
    fi
    exit 0
fi

worktree="$main/.claude/worktrees/$name"
err() { echo "tools/agent-setup.sh: $*" >&2; }

# --- --remove ---------------------------------------------------------------------------------
# A review checkout has no branch and no pull request, so tools/prune-merged.sh never takes it.
# This removes one, and only one that nothing can be lost with, a file or a commit: every refusal
# below leaves the worktree as it stands, and the removal itself is git's own unforced one, which
# refuses a changed or untracked file a second time.
if [[ $mode == remove ]]; then
    [[ -d "$worktree" ]] || { err "no worktree at $worktree"; exit 1; }
    real="$(cd "$worktree" && pwd -P)"
    [[ "$real" == "$main/.claude/worktrees/$name" ]] \
        || { err "$worktree resolves outside .claude/worktrees/, to $real"; exit 1; }
    entry="$(git -C "$main" worktree list --porcelain | awk -v p="$real" '
        /^worktree / { mine = (substr($0, 10) == p) }
        mine { print }')"
    [[ -n "$entry" ]] || { err "$worktree is not a worktree of this repository"; exit 1; }
    held="$(sed -n 's#^branch refs/heads/##p' <<<"$entry")"
    [[ -z "$held" ]] || {
        err "$worktree has the branch $held; tools/prune-merged.sh retires a branch's worktree"
        exit 1
    }
    grep -qx 'detached' <<<"$entry" \
        || { err "$worktree is not a detached checkout"; exit 1; }
    ! grep -q '^locked' <<<"$entry" || { err "$worktree is locked"; exit 1; }
    case "$(pwd -P)/" in
        "$real"/*) err "the caller is inside $worktree"; exit 1 ;;
    esac
    status="$(git --no-optional-locks -C "$real" status --porcelain --untracked-files=all)" \
        || { err "cannot read the status of $worktree"; exit 1; }
    [[ -z "$status" ]] || {
        err "$worktree has changed or untracked files:"
        printf '%s\n' "$status" | head -5 >&2
        exit 1
    }
    ignored="$(classify_ignored "$real" "")" \
        || { err "cannot list the ignored files of $worktree"; exit 1; }
    kept="$(printf '%s\n' "$ignored" | awk -F'\t' '$1 == "keep" {print $2}')"
    [[ -z "$kept" ]] || {
        err "$worktree holds ignored files that are not regenerable caches:"
        printf '%s\n' "$kept" | head -5 >&2
        exit 1
    }
    # A commit made in the checkout is on no branch, and `git status` calls a checkout with one
    # clean. The worktree's own HEAD reflog is all that names such a commit, and it goes with the
    # worktree, so every commit that log names, HEAD's first, must be reachable from a ref
    # (refs/ only: a worktree's HEAD is not one). The one exception is the commit the checkout
    # was made at, the entry that follows no other: it was there before the checkout was, and a
    # review checkout of a pull request whose branch is since deleted has to stay removable.
    head_commit="$(git -C "$real" rev-parse --verify --quiet 'HEAD^{commit}')" \
        || { err "cannot read the HEAD of $worktree"; exit 1; }
    head_log="$(git -C "$real" rev-parse --git-path logs/HEAD)" \
        || { err "cannot find the HEAD reflog of $worktree"; exit 1; }
    [[ "$head_log" == /* ]] || head_log="$real/$head_log"
    made_at=""
    visited="$head_commit"
    if [[ -f "$head_log" ]]; then
        made_at="$(awk 'NR == 1 && $1 ~ /^0+$/ { print $2 }' "$head_log")" \
            || { err "cannot read the HEAD reflog of $worktree"; exit 1; }
        visited="$visited
$(awk '$2 !~ /^0+$/ { print $2 }' "$head_log")" \
            || { err "cannot read the HEAD reflog of $worktree"; exit 1; }
    fi
    candidates=()
    while IFS= read -r commit; do
        [[ -n "$commit" && "$commit" != "$made_at" ]] && candidates+=("$commit")
    done < <(printf '%s\n' "$visited" | awk '!seen[$0]++')
    if [[ ${#candidates[@]} -gt 0 ]]; then
        unheld="$(git -C "$main" rev-list "${candidates[@]}" --not --glob='refs/*')" \
            || { err "cannot tell whether a ref holds the commits of $worktree"; exit 1; }
        only_here=()
        for commit in "${candidates[@]}"; do
            ! grep -qxF -- "$commit" <<<"$unheld" || only_here+=("$commit")
        done
        if [[ ${#only_here[@]} -gt 0 ]]; then
            err "$worktree holds commits that are on no branch and under no other ref, so" \
                "removing it would lose them:"
            git -C "$main" log --no-walk=unsorted --format='  %H %s' "${only_here[@]}" \
                | head -5 >&2
            err "keep one with a branch at it (git -C $main branch <name> <commit>);" \
                "--remove passes once each is on a branch"
            exit 1
        fi
    fi
    user_dir_name="$(agent_user_dir_name "$real")"
    git -C "$main" worktree remove "$real" || { err "git refused to remove $worktree"; exit 1; }
    echo "removed: $worktree"
    remove_agent_user_dir "$user_dir_name" "$name"
    exit 0
fi

# --- --user-dir -------------------------------------------------------------------------------
# A worktree made before override.cfg existed has no folder of its own: its Godot runs write into
# the player's. This gives it one; a run already going keeps the folder it started with.
if [[ $mode == user-dir ]]; then
    [[ -d "$worktree" ]] || { err "no worktree at $worktree"; exit 1; }
    real="$(cd "$worktree" && pwd -P)"
    [[ "$real" == "$main/.claude/worktrees/$name" ]] \
        || { err "$worktree resolves outside .claude/worktrees/, to $real"; exit 1; }
    git -C "$main" worktree list --porcelain | grep -qxF "worktree $real" \
        || { err "$worktree is not a worktree of this repository"; exit 1; }
    write_agent_override "$real" "$name" || { err "cannot write $real/override.cfg"; exit 1; }
    echo "user://:  $(godot_user_dir "$real") (override.cfg in $real)"
    exit 0
fi

# --- setup and --detach -----------------------------------------------------------------------
# Every fetch is bounded: a network or credential stall ends with a message naming it, never a
# silent hang. $fetch_err holds git's own words (or the stall) for the caller to tell.
fetch_timeout="${AGENT_SETUP_FETCH_TIMEOUT:-60}"
[[ "$fetch_timeout" =~ ^[1-9][0-9]*$ ]] \
    || { err "AGENT_SETUP_FETCH_TIMEOUT must be a whole number of seconds, got: $fetch_timeout"; exit 2; }
fetch_err=""
git_out=""
fetch_pid=""
fetch_dir=""
# Ends the bounded git command still running, its whole process group (git's ssh or credential
# helper included), and removes its scratch files. Also the INT, TERM and EXIT trap, so an
# interrupted run leaves nothing behind.
stop_fetch() {
    if [[ -n "$fetch_pid" ]]; then
        kill -TERM -- "-$fetch_pid" 2>/dev/null
        sleep 0.2
        kill -KILL -- "-$fetch_pid" 2>/dev/null
        { wait "$fetch_pid"; } 2>/dev/null
        fetch_pid=""
    fi
    [[ -z "$fetch_dir" ]] || rm -rf "$fetch_dir"
    fetch_dir=""
}
trap stop_fetch EXIT
trap 'stop_fetch; exit 130' INT
trap 'stop_fetch; exit 143' TERM
# Runs git -C "$main" "$@" for at most $fetch_timeout seconds in a process group of its own:
# stdout in $git_out, stderr in $fetch_err, git's status returned, 124 for a stall.
bounded_git() {
    local ticks=0 limit=$((fetch_timeout * 10)) rc
    fetch_dir="$(mktemp -d "${TMPDIR:-/tmp}/agent-setup.XXXXXX")" || { fetch_err="cannot make a temporary folder"; return 1; }
    set -m
    git -C "$main" "$@" >"$fetch_dir/out" 2>"$fetch_dir/err" &
    fetch_pid=$!
    set +m
    while kill -0 "$fetch_pid" 2>/dev/null; do
        if [[ $ticks -ge $limit ]]; then
            git_out=""
            fetch_err="git $1 origin gave no answer within ${fetch_timeout}s (a network, ssh or credential stall)"
            stop_fetch
            return 124
        fi
        sleep 0.1
        ticks=$((ticks + 1))
    done
    { wait "$fetch_pid"; } 2>/dev/null; rc=$?
    fetch_pid=""
    git_out="$(cat "$fetch_dir/out")"
    fetch_err="$(cat "$fetch_dir/err")"
    stop_fetch
    return $rc
}
bounded_fetch() { bounded_git fetch --quiet "$@"; }

bounded_fetch origin main || { err "cannot fetch origin main: $fetch_err"; exit 1; }
git -C "$main" rev-parse --verify --quiet origin/main >/dev/null \
    || { err "no origin/main"; exit 1; }

# The patterns come from the gates job, so there is one list; refuse rather than guess if the
# workflow no longer has the block. Only the first sparse-checkout block of that job is read.
ci_yml="$(git -C "$main" show origin/main:.github/workflows/ci.yml)" \
    || { err "origin/main has no .github/workflows/ci.yml"; exit 1; }
gates_patterns="$(printf '%s\n' "$ci_yml" | awk '
    /^  [A-Za-z0-9_-]+:[[:space:]]*(#.*)?$/ { injob = ($1 == "gates:"); inblock = 0; next }
    injob && !found && /^[[:space:]]+sparse-checkout:[[:space:]]*\|/ {
        inblock = 1; found = 1; indent = -1; next
    }
    inblock {
        if ($0 ~ /^[[:space:]]*$/) next
        match($0, /^[[:space:]]*/)
        if (indent < 0) indent = RLENGTH
        if (RLENGTH < indent) { inblock = 0; next }
        sub(/^[[:space:]]+/, ""); print
    }')"
[[ -n "$gates_patterns" ]] \
    || { err "no sparse-checkout block in the gates job of .github/workflows/ci.yml on origin/main"
         exit 1; }

failures=0
if [[ -e "$worktree" ]] \
    || git -C "$main" worktree list --porcelain | grep -qxF "worktree $worktree"; then
    err "worktree already exists: $worktree"; failures=1
fi
if [[ $mode == setup ]]; then
    if git -C "$main" show-ref --verify --quiet "refs/heads/$branch"; then
        err "local branch already exists: $branch"; failures=1
    fi
    if git -C "$main" show-ref --verify --quiet "refs/remotes/origin/$branch"; then
        err "remote branch already exists: origin/$branch"; failures=1
    fi
    if [[ -e "$brief" ]]; then
        err "brief already exists: $brief"; failures=1
    fi
else
    # A ref is read in this order, and the one taken is printed:
    #   1. a commit hash (4-40 hex digits) that names a commit this checkout holds and is no
    #      branch or tag name here: that commit, with no fetch of a branch of that name; a short
    #      one that is also a branch only origin has is refused as ambiguous;
    #   2. a branch of origin (`origin/<branch>` or a bare name): fetched first, so the remote's
    #      current head wins over a stale local tracking ref; a fetch that stalls refuses;
    #   3. anything else that resolves here: a tag, a local branch.
    # A hash that resolves nowhere is refused as neither a branch of origin nor a commit here.
    commit=""
    ref_kind=""
    hexish=0
    [[ "$ref" =~ ^[0-9a-fA-F]{4,40}$ ]] && hexish=1
    if [[ $hexish -eq 1 ]] \
        && ! git -C "$main" show-ref --verify --quiet "refs/heads/$ref" \
        && ! git -C "$main" show-ref --verify --quiet "refs/remotes/origin/$ref" \
        && ! git -C "$main" show-ref --verify --quiet "refs/tags/$ref"; then
        commit="$(git -C "$main" rev-parse --verify --quiet "$ref^{commit}")" || commit=""
        [[ -z "$commit" ]] || ref_kind="a commit hash"
        # A short hash that is also a branch only origin has is ambiguous: refused, never guessed
        # (the full 40 digits can only be the commit). ls-remote asks origin, bounded, and fetches
        # nothing; an answer it cannot get (offline) leaves the commit.
        if [[ -n "$commit" && ${#ref} -lt 40 ]]; then
            bounded_git ls-remote --heads origin "refs/heads/$ref"
            ls_rc=$?
            if [[ $ls_rc -eq 124 ]]; then
                err "cannot read $ref: $fetch_err; no worktree was made"
                exit 1
            fi
            if [[ $ls_rc -eq 0 && -n "$git_out" ]]; then
                err "$ref is ambiguous: a commit here and a branch of origin; give the full hash for the commit or origin/$ref for the branch"
                exit 1
            fi
        fi
    fi
    if [[ -z "$commit" ]]; then
        # The fetch lands in the branch's own remote-tracking ref and that ref is read back:
        # FETCH_HEAD is one file in the shared .git, so another agent's fetch between the two
        # commands would change what it names.
        fetched="${ref#origin/}"
        bounded_fetch origin "+refs/heads/$fetched:refs/remotes/origin/$fetched"
        fetch_rc=$?
        if [[ $fetch_rc -eq 0 ]]; then
            commit="$(git -C "$main" rev-parse --verify --quiet \
                "refs/remotes/origin/$fetched^{commit}")" || commit=""
            [[ -z "$commit" ]] || ref_kind="a branch of origin"
        elif [[ $fetch_rc -eq 124 ]]; then
            err "cannot read $ref: $fetch_err; no worktree was made"
            exit 1
        fi
    fi
    if [[ -z "$commit" ]]; then
        commit="$(git -C "$main" rev-parse --verify --quiet "$ref^{commit}")" || commit=""
        [[ -z "$commit" ]] || ref_kind="a tag or local ref"
    fi
    if [[ -z "$commit" ]]; then
        if [[ $hexish -eq 1 ]]; then
            err "cannot resolve $ref: it is neither a branch of origin nor a commit here (git said: ${fetch_err:-nothing})"
        else
            err "cannot resolve $ref to a commit (git said: ${fetch_err:-nothing})"
        fi
        failures=1
    fi
fi
[[ $failures -eq 0 ]] || exit 1

job=worktree-sparse
[[ ${#includes[@]} -eq 0 ]] || job=worktree-full
headroom_preflight tools/agent-setup.sh "$main/.claude/worktrees" "" "$job" || exit 1

patterns="$gates_patterns
!/docs/reference/
!/docs/style-references/"
for inc in "${includes[@]+"${includes[@]}"}"; do
    patterns="$patterns
/${inc#./}"
done

# Nothing is materialized until the sparse patterns are set.
if [[ $mode == setup ]]; then
    git -C "$main" worktree add --quiet --no-checkout --no-track -b "$branch" "$worktree" \
        origin/main || exit 1
else
    git -C "$main" worktree add --quiet --no-checkout --detach "$worktree" "$commit" || exit 1
fi

fail_cleanup() {
    err "$1; removing the half-made worktree"
    git -C "$main" worktree remove --force "$worktree" >/dev/null 2>&1
    [[ $mode != setup ]] || git -C "$main" branch -D "$branch" >/dev/null 2>&1
    exit 1
}
printf '%s\n' "$patterns" \
    | git -C "$worktree" sparse-checkout set --no-cone --stdin >/dev/null 2>&1 \
    || fail_cleanup "git sparse-checkout failed"
git -C "$worktree" checkout --quiet -f HEAD 2>/dev/null || fail_cleanup "checkout failed"
[[ -f "$worktree/CLAUDE.md" ]] || fail_cleanup "the checkout is empty"

write_agent_override "$worktree" "$name" || fail_cleanup "cannot write override.cfg"

if [[ $mode == detach ]]; then
    echo "worktree: $worktree (detached at $commit; no branch, no brief)"
    echo "ref:      $ref read as $ref_kind"
    echo "user://:  $(godot_user_dir "$worktree")"
    echo "sparse:   $(printf '%s\n' "$patterns" | tr '\n' ' ')"
    echo "remove:   tools/agent-setup.sh --remove $name"
    exit 0
fi

# --no-track leaves the branch without an upstream; the first push sets its own.
[[ -z "$(git -C "$worktree" config --get "branch.$branch.merge")" ]] \
    || fail_cleanup "the branch has an upstream"

mkdir -p "$main/.claude/briefs"
{
    echo "branch: $branch"
    echo "worktree: $worktree"
    echo "spawned: $(date +%Y-%m-%d)"
    echo
} > "$brief"
grep -qxF "worktree: $worktree" "$brief" \
    || { err "brief header did not land in $brief"; exit 1; }

echo "worktree: $worktree"
echo "brief:    $brief (header only; append the task under it)"
echo "user://:  $(godot_user_dir "$worktree")"
echo "sparse:   $(printf '%s\n' "$patterns" | tr '\n' ' ')"
echo
echo "spawn prompt (start the agent with no worktree isolation, then run"
echo "tools/agent-setup.sh --agent $branch <its id>):"
echo
cat <<PROMPT
You are an implementation agent in the repository at $main. Your worktree is $worktree (already \
on branch $branch from origin/main, sparse). cd there first and use absolute paths under it.

Read your brief at $brief, then the agent contract at \
$worktree/.claude/skills/orchestrating/references/agent-contract.md, and follow both exactly. \
Open a ready PR when done, as the GitHub identity your brief names. Your final message is the \
report the contract asks for.
PROMPT
