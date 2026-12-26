#!/usr/bin/env bash
# Exercises .claude/hooks/project-rules.sh, session-rules.sh, lint-docs.sh, git-grep-guard.sh and
# github-write-guard.sh directly, feeding them the same synthetic hook JSON on stdin the harness
# would, under a private TMPDIR so no run of this script ever touches a real session's markers.
#
#   tools/test_rules_hooks.sh
#
# A case that holds a time bound (the "decided quickly" ones) asserts it only where CI=true, which
# GitHub Actions sets; a local run prints the time as an information line and never fails on it.
#
# Asserts:
#   - project-rules.sh refuses the first edit of an area with the index of the skills that govern
#     it (each one's name, path, size and the opening of its description, never its text), and
#     lets the same edit through once it is made again where the payload carries no transcript;
#     a second area in the same session is refused in its turn, naming only the skills not named
#     before
#   - the retry, where the payload carries a transcript_path: it passes where the transcript shows,
#     for each skill the refusal named, a tool call that reads it (a Read of its file, the Skill
#     tool, a shell command or a script naming its file), a read before the refusal included and
#     the refusal's own index (a tool result) not; a Read with an offset or a limit, and a Write,
#     Edit, NotebookEdit, Agent or SendMessage naming the file, are no read; a skill let through
#     at its third attempt in a call that refuses another is named in that refusal; where a skill shows none it is refused again,
#     naming that skill alone, and what the hook looks for; the third attempt passes with context
#     saying no read was seen; a transcript that cannot be read passes with context saying so; a
#     sub-agent's own transcript (beside the parent's, by agent_id) is the one read, and a payload
#     naming the sub-agent's file itself is read as it is; a cut last line hides nothing, and a
#     60 MB transcript is searched in well under the hook's timeout
#   - the work items a brief names, in a repository of its own with a worktree and a brief: every edit
#     of any file there is refused, at any attempt, naming each unread item with its path, size and
#     title beside the skills, which keep their own rule; it passes once the transcript shows the
#     item as it stands now returned by a Read, whole or in parts that cover it, or by a plain cat;
#     not by a part, a failed read, a cut output, or a command with a pipe, a redirection, an
#     option or another program; where the result is not in the transcript the read's time is held against the
#     file's; an item that changed is asked for again and the agent's own edit of it is not; an
#     absolute path to a file outside the repository is held the same way; a read made before a
#     compaction counts no more, for a session and for a sub-agent; the line is read bold, as a bullet,
#     indented, with a list below it or a file's name alone, every such line counts, and one that names
#     nothing that can be found is refused with the right form; an item that is no file is refused,
#     naming the files that hold what it held; a transcript that cannot be read lets the edit through
#     with a line said once; a brief with no Items line refuses a model's source (art/, assets/atlases/, a Blender script
#     under docs/evidence/) at every attempt and nothing else, and "Items: none" refuses nothing; with
#     no brief, in the main checkout and in a detached checkout, nothing is said, and the Codex
#     adapter is never refused. Every other case here runs the hook where git has no answer, so that
#     a brief for the branch under test changes none of them
#   - the window after a refusal, with the hook's clock set to the second: an edit in the same
#     second or one second after is refused in one line that is true of a call of the same message
#     and of an edit made again too soon, and is not counted from; from two seconds after, the same
#     edit passes, and so does an edit elsewhere in the area that nothing was read for, where the
#     payload carries no transcript to look in; a marker stamped in the future (the clock
#     stepped back) lets the edit pass and is emptied, so it refuses nothing when the clock
#     reaches it
#   - the refusal, the context beside a spawn and the context where no marker can be written all
#     say whose reading counts: the reader's own, in this context
#   - where the hook cannot write its markers it refuses nothing and gives the index as context
#   - the main session and each sub-agent (same session_id, different agent_id) are refused on
#     their own first .gd edit, and a sub-agent's edit under src/ or tests/ never names orchestrating
#   - session-rules.sh names orchestrating as context at the start of a session and refuses nothing;
#     a spawn (the Agent or Task tool) is named it as context where the session was not, and is
#     never refused
#   - after a SessionStart with source compact, resume, clear or fork, the session is named
#     orchestrating again and each area is refused once more, while a sub-agent's own markers from
#     before are untouched; a SessionStart carrying an agent_id, which the harness is not
#     documented to send (a sub-agent gets SubagentStart), clears that agent's markers alone
#   - for the Codex adapter (a session named codex-...), both hooks still print the skills' text as
#     context and refuse nothing
#   - each path of the mapping brings its skills, in the table's order: the files that draw the cues,
#     the files that hold the balance numbers, the reference and sound tools, the atlas membership
#     file, docs/evidence/**, a workflow, the settings file, a decision record, a scene, a shader
#     and the project file among them; a hook script has no row and gets nothing; src/visuals/**
#     gets no illustrated-png; a row's path starts at the checkout's root, an agent's worktree is a
#     checkout like the main one, and a path outside the repository gets nothing
#   - a path is matched with its "." and ".." parts and doubled slashes taken out, so a detour
#     through another folder is named what the file it reaches is, and one that climbs out of the
#     repository gets nothing
#   - CLAUDE.md's path table and project-rules.sh's rows agree, row for row, and every path of
#     every row is refused with the row's skills among those named
#   - every crate of game/ a row names has its folder there
#   - no answer of the rule hooks or the lint hook exceeds 9,000 bytes, no rule hook's index
#     reaches 2,000, and a guard's answer over 9,000 bytes fails its case
#   - lint-docs.sh ignores a doc under docs/evidence/ and still lints a top-level docs/*.md
#   - lint-docs.sh lints an edited file of the queue, the review items, the records and the
#     playtests (the last two for the duplicate-name check only)
#   - lint-docs.sh takes the checkout from the edited file: a governed doc in a worktree under
#     .claude/worktrees/ is linted by that worktree's tools/lint.sh, the main checkout's by the main
#     checkout's, and the same file name in another repository by nobody
#   - lint-docs.sh and tools/lint.sh's default set both govern every Markdown file under
#     .claude/skills/, a skill's reference files included, at any depth
#   - lint-docs.sh cuts a list of hits too long for a hook's answer and says where the rest are
#   - git-grep-guard.sh reads the whole command text, quotes and heredoc bodies included, and
#     denies any git followed by grep as a word of its own with neither -I nor a text-only
#     pathspec: behind a wrapper (timeout, sudo, env, find | xargs), inside a heredoc or quoted
#     code an interpreter runs (bash <<EOF, bash -c, python3 -c, an f-string, VAR="..."; $VAR,
#     bash <<<"..."), and as a mere mention; git log --grep=..., git log -S grep, the bare word
#     git-grep and prose "git, grep" allow
#   - the same denies survive a line continuation, a full path, upper case, a backslash or quote
#     mark inside the word, a quoted -C/-c/--git-dir argument (a space in it included), $'git',
#     $(which git), git${IFS}grep, g$'i't, a path to git's own git-grep program, a redirect or a
#     newline between git and grep, and a Python list, black-formatted or not; -I stays its own
#     flag, never folded together with -i, a quoted "gcc -I" pattern or an -e argument (-eImport,
#     -e -I) is not the flag, and a later -a/--text cancels it
#   - an exclusion-only pathspec (:!*.json, :/!*.json, :(exclude)*.md) denies, and a redirect
#     after a text pathspec (2>/dev/null, 2>&1, > file) is not a pathspec entry, while a quoted or
#     escaped '>' is
#   - a Monitor script is guarded like a Bash command
#   - 31 KB of the densest text, ending in a git grep only the third reading sees, is read in
#     full in under half the hook's 10-second timeout, and a command over
#     32 KB holding both words is denied at once without being read
#   - a chain of git words whose options swallow the next one (git -c git -c ..., git > git > ...),
#     at 10 KB and at the 32 KB bound, is decided in under half the timeout too, and so is a
#     quoted script of git -C "a b" at the bound
#   - inside a quoted script (bash -c '...' or "..."), a -C/-c argument quoted with a space is one
#     word and a quoted pattern holding -I is not the flag, so the search still denies
#   - past 32 KB (too_long), one regex decides rather than the three readings: an obscured pair
#     (g\it, g"r"ep, g$'i't, a backslash-newline between two letters) still denies, "git" alone
#     (no "grep" anywhere) allows, and so does prose whose lines end in "g" and start with "it" or
#     "rep", since only a backslash joins two lines; 1 MB of a' and 1 MB of backslash-newlines,
#     both holding neither word and dense in the characters the readings drop, allow in under a
#     second; past 1 MB (hard_cap) every command denies without being read
#   - github-write-guard.sh denies an unwrapped git push and every commit-making git verb (commit;
#     cherry-pick/revert/am unless --abort/--quit; merge/rebase unless --abort/--no-commit/
#     --ff-only; pull unless --ff-only), any gh noun's verb unless it is on the shared read list
#     (view, list, status, diff, checks, checkout, watch, download, clone, token) -- every noun,
#     not only pr/issue/release (workflow run, run rerun/cancel, repo edit, label/secret/variable/
#     cache/gist writes all deny too; browse and search are read nouns whole) -- a gh api call with
#     a non-GET method or -f/-F/--input (attached or not, wherever the flag falls relative to the
#     endpoint: --field=, --raw-field=, --input=, -XPOST, -X=POST, a lowercase method, a flag
#     before the endpoint the way gh itself accepts it) or a GraphQL mutation (a query-only
#     GraphQL call reads even through -f), and a tools/ script that pushes or posts internally
#     (release.sh only with its own push argument, land-prs.sh and update-pr.sh only without their
#     own --dry-run, prune-merged.sh always) in command position only -- past an assignment or a
#     wrapper word's own options/duration, never where its name is merely a read's argument (cat,
#     sed, git log/diff/show --, rg); each as a real invocation and as a mention (an echo, a commit
#     message) alike, outside three shapes whose text is told apart for certain: cat > FILE <<'EOF'
#     (the delimiter quoted, or bare over a body with no $, backtick or backslash; the file plain
#     or behind one variable), a coder's or the orchestrator's wrapped git commit -F - <<'EOF' as
#     the whole command, and rg or grep with one quoted pattern, the first and the third alone or
#     in a sequence of plain reads (cd first, pwd, echo, ls, wc, head, tail, cat, cut, mkdir) --
#     each allows with prose naming gh issue comment, git push and tools/prune-merged.sh, and each
#     near miss (a bare delimiter over a $(...) or a backtick, <<-, a second command that writes
#     or runs the file, a pipe to a shell, a reviewer's commit, rg --pre, a $ in the pattern) and
#     every reproduction from PR #429's three reviews denies. A flag between a gh noun and its own verb (gh pr -R O/R merge, gh pr --repo
#     O/R comment) does not skip the check, and neither does a noun/verb landing on a separator
#     (gh status | head) or an endpoint/value merely ending in /gh or /git. A read (git status/
#     log/fetch/diff, gh pr view/list/checks/diff/status/checkout, gh issue/release list/view, gh
#     search, gh browse, a GET gh api, a GraphQL query with no mutation) allows, and so does the
#     same write wrapped in tools/agent-identity.py run <role> -- ..., with or without uv run
#     python in front and with or without run's own --repo before the role -- but only a write
#     inside that wrapper's own -- ... span, never one before it or on a different
#     ;/&/|/newline-separated command, and never a git push, a pushing tools/ script or a
#     merge-type gh write (gh pr merge/update-branch, a gh api write to /merge, /merges,
#     /update-branch, /contents/ or /git/refs) when the wrapping role is a reviewer
#     (claude-reviewer/codex-reviewer), whatever GitHub's own contents:write permission allows --
#     only a coder identity or claude-orchestrator pushes or merges by those routes, and
#     claude-orchestrator, a wrapping role like the coders, gets every write through (push, commit,
#     gh pr create/merge, gh label create, gh run rerun, a pushing tools/ script); unwrapped, each
#     of those still denies, and both deny messages name it. A gh issue write verb (create, close,
#     reopen, comment, edit) denies wrapped or not, and so does a gh api write to an issue
#     endpoint (repos/o/r/issues or repositories/<id>/issues, issues/N, its labels/assignees/lock,
#     issues/comments/N, the owner and repository in a variable or a substitution) or a GraphQL
#     issue mutation (closeIssue, addLabelsToLabelable, ..., compact or in a variable the same
#     command sets), since tools/inbox.py is the one way an agent writes an issue, and its message
#     names the script; a comment POST to issues/N/comments and GraphQL's addComment, which pull
#     requests share, stay allowed. Every
#     scan (gh api's, a git verb's abort-flag check) runs to the next separator or the end of the
#     command either way, so many such calls glued with no separator between them stay linear
#     rather than quadratic, and so do the shapes where a walk from each word would reach the end
#     of the command (git -c git -c ..., ; env -c ; env -c ..., gh pr -R gh -R ..., a pushing
#     script rewrapped before each repeat, a heredoc naming gh api on every line), at 16 KB and at
#     the 64 KB bound; a gh api mentioned inside another call's scan still denies on a write flag
#     of its own before its next separator. An option's argument is one shell word however it
#     is quoted, escaped or joined by a comma (git -C "/x y" push, git -c 'a=b c' push, git -c
#     k=a,b push, FOO="a b" tools/release.sh patch push, the same inside bash -c '...', and in an
#     unsure command), a wrapper option's argument (sudo -u, nice -n, timeout -s, xargs -n) is
#     skipped before the command word, and the script after bash -c is a command of its own; the
#     wrapped forms and the reads through the same wrappers still allow.
#   - where no identity can work (a cloud session, or no identity directory) and the player's
#     NAPPY_ASK_FOR_PLAYER_WRITES=1 is set, github-write-guard.sh asks about a commit or local
#     history step, a branch push (to a remote whose name starts with v too, past an option's own
#     value or a --, a quoted separator that belongs to another command or to the push's own
#     quoted script) and gh pr create/comment/edit/ready, and still denies a push of a tag, of
#     every branch or of a * pattern (in a refspec, a git -c before push or a push refspec set by
#     one), a forced, deleting, mirroring or pruning push in any prefix of its long option or
#     through a git -c, a push with a $ or a backtick among its words or in a git -c push refspec,
#     a push whose own quoted word holds a separator, a git or gh whose options hold an unquoted
#     command substitution, a gh issue write bare or wrapped, a merge, a release, a gh api write
#     and a pushing script, while git tag, a read, a search for a write's words and a
#     tools/inbox.py call allow; with the switch unset every one of those writes denies, and with
#     0 or yes, which the guard turns down by the same comparison with 1, one of each list does;
#     each case runs once per distinct way the guard's closing ask condition reads it (the comment
#     above that block says which)
#   - a failure of github-write-guard.sh's own machinery denies: the payload failing to read, the
#     program failing, any one of the flags its answer turns on failing to read back (a reviewer's
#     push is denied, not asked about), the answer failing to print or printing and then failing
#     (one deny, never two answers), and, with no jq, a tr that fails, whether it strips its text
#     first or leaves at once; with no jq and a working tr, a command naming git or gh in any case
#     denies and brew install jq allows; and git-grep-guard.sh's answer failing to print denies
#     too, while a guarded search still needs no answer
#   - xargs/gxargs and parallel/env_parallel input makes an unwrapped push or missing/nonliteral
#     git subcommand or gh noun/verb unreadable; pushing scripts behind their options are guarded;
#     input can append tools/release.sh's own push, so release.sh under one is a write without it;
#     a custom replacement token remains unreadable even when it is lowercase or spells a known
#     read; the wrappers' documented value-taking options do not hide a pushing script; reads,
#     later separate branch pushes and coder identity wrappers keep their existing behavior
#   - a backslash-escaped separator given as an input-wrapper option's value (xargs -d \;,
#     parallel --colsep \|) is that value, not the end of the wrapper's command
#   - an input-supplied git subcommand or gh noun/verb is unreadable only for a git or gh the
#     wrapper runs in command position, never one that is an argument (xargs grep -l git, rg
#     'xargs git') or that carries --version/--help; git p4 is a plain subcommand
#   - GNU parallel with no command of its own (parallel ::: cmd) runs its arguments as commands,
#     so a pushing script or git/gh among them is unreadable
#   - a gh api call under xargs or parallel is a write unless its every flag is written: input
#     placed only at a replacement token inside a word of the call; a GraphQL call there writes
#   - input that reaches an issue write (a verb input supplies to gh issue, a noun input supplies
#     to gh, flags input adds to a written issue endpoint, a written gh issue under unreadable
#     wrapper options) is denied wrapped or not, like a written gh issue write; a gh issue read
#     and the shared issues/N/comments path under input keep their behavior
#   - common no-value options (parallel --tag, --pipe, -X, -m, --xargs; xargs -o) and value options
#     (parallel --tagstring, xargs --process-slot-var) leave a read under them a read
#   - input-wrapper clusters and values share one parser: flag-shaped values never select a new
#     replacement token, unknown option arity fails closed, and a long chain of consumed values
#     named xargs stays bounded; the corresponding known reads and identity controls still pass
#   - every write-guard case runs in a repository of its own under a global git config this suite
#     writes and no system config, so the machine's own aliases never change a result; with
#     aliases configured, a git alias is read as the command it stands for (ci = commit denies,
#     a chain is followed, an alias's own refspec is read, a lone ; in it stays a word), a ! alias,
#     a looping one, one with no value and one starting with git's own options deny, an alias to
#     a read and a built-in an alias cannot shadow allow, a built-in write an alias is named after
#     stays the write even where git's list of its built-ins cannot be read, a command naming git
#     denies where git's aliases cannot be listed in the session's directory or outside any
#     repository (git config failing other than with its exit 1 and nothing listed, which still
#     reads as no alias), while a session whose directory is a pruned worktree or was deleted reads
#     the global aliases instead (reads elsewhere allow, a global alias for a write denies), a
#     coder's wrapper
#     exempts each and a reviewer's does not exempt a push or an unreadable one, and where no
#     identity can work an
#     alias is asked about or denied as what it stands for; an alias set on the command line
#     (-c alias.*, attached, any case, quoted, --config-env either way) denies wrapped as a reviewer
#     or unwrapped; and the longest alias chains are decided well inside the timeout
#   - an approving review (gh pr review --approve/-a, a gh api review POST or pending review's
#     events with event=APPROVE, an unreadable event or an --input body, a GraphQL
#     addPullRequestReview/submitPullRequestReview naming APPROVE) denies unwrapped and under
#     claude-coder, claude-orchestrator and codex-coder, and allows under claude-reviewer and
#     codex-reviewer; a COMMENT, REQUEST_CHANGES or pending review allows under every role; input
#     that can add a flag to a review counts as an approval, and on the API's review endpoint
#     refuses a reviewer too
#   - a git whose options hold an unquoted substitution is a write only when a write's name stands
#     inside its own command (git -C $(...) log | grep merge allows; the substitution's own words,
#     a backtick, a quoted script and an unmatched parenthesis still deny), decided quickly behind
#     30 000 open parentheses and through 64 KB of such gits; git rebase --show-current-patch
#     reads, and git push --dry-run and git commit --dry-run stay accepted false denies
#   - #736's review: an alias behind an unquoted substitution in git's options, and an inline alias
#     setting past one, deny (a reviewer's unreadable git subcommand too); a gh pr review word an
#     expansion can make an approving flag counts as one, and a ; inside a substitution ends
#     nothing; unpaired parentheses fall back to the whole command; --show-current-patch reads
#     only as rebase's one argument; an alias set by a GIT_CONFIG_* assignment denies; a gh alias
#     set naming a review, gh alias import, a GraphQL review whose event is read from a file or an
#     expansion, and a percent-encoded review path count as approvals
#
# Needs nothing but bash and the hooks under test -- no uv, no Godot -- so it can run anywhere
# tools/test_cli_help.sh does, right beside it in CI.
#
# Bash 3.2-safe (no associative arrays, no globstar) -- the same reason the rest of tools/ stays
# this side of bash 4; see tools/lint.sh's own header.
#
# The guard cases run in parallel, --jobs at a time (the CPU count unless the flag or
# TEST_RULES_HOOKS_JOBS says otherwise; 1 runs them one after another in this shell, the way the
# suite ran before). Each guard case (assert_guard, assert_write_guard, assert_write_guard_reason,
# assert_write_guard_nojq) forks a subshell that carries the suite's variables as they stand at
# that call, so a case's verdict never depends on what the script sets after it or on which case
# finishes first; a timed case waits for those before it and runs alone, so its bound measures the
# hook and not the suite. What the cases share on disk (the throwaway repository, the git configs,
# the jq and git shims, the agents directory) is written before the first case that reads it and
# never rewritten while cases run. Each case's output, and its checks and failures, are printed and
# added in the order the cases are written, so the count is the serial run's. The marker and
# lint-docs cases at the top read files the hooks write as they go, in order, so they stay serial.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root" || exit 1

usage() {
    cat <<'EOF'
usage: tools/test_rules_hooks.sh [--jobs N|-j N] [--help|-h]

Exercises .claude/hooks/project-rules.sh, session-rules.sh, lint-docs.sh, git-grep-guard.sh and
github-write-guard.sh with synthetic hook JSON on stdin, under a private TMPDIR, and asserts the
refusal of an area's first edit and its retry, the per-agent marker keying, the compaction/resume
reset, every row of the skill mapping against CLAUDE.md's path table, the size of every hook
answer, the lint-docs.sh governed set in the main checkout and in a worktree, and every
git-grep-guard.sh and github-write-guard.sh deny/allow shape.

  --jobs N, -j N  run up to N guard cases at once (a positive whole number; default the
                  TEST_RULES_HOOKS_JOBS environment variable, else the CPU count); 1 runs every
                  case one after another
  --help, -h      print this and exit

  tools/test_rules_hooks.sh --jobs 4
EOF
}

usage_error() {
    echo "$1" >&2
    echo >&2
    usage >&2
    exit 2
}

case_jobs="${TEST_RULES_HOOKS_JOBS:-}"
case_jobs_from="TEST_RULES_HOOKS_JOBS"
while [ "$#" -gt 0 ]; do
    case "$1" in
        --help|-h) usage; exit 0 ;;
        --jobs|-j)
            [ "$#" -ge 2 ] || usage_error "$1 needs a value"
            case_jobs="$2"
            case_jobs_from="$1"
            shift 2
            ;;
        --jobs=*) case_jobs="${1#--jobs=}"; case_jobs_from="--jobs"; shift ;;
        *) usage_error "unknown option: $1" ;;
    esac
done
if [ -z "$case_jobs" ]; then
    case_jobs_from=""
    case_jobs="$(getconf _NPROCESSORS_ONLN 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 4)"
fi
case "$case_jobs" in
    ''|*[!0-9]*|0*) usage_error "${case_jobs_from:-the CPU count} is not a positive whole number: '$case_jobs'" ;;
esac

work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT
TMPDIR="$work_dir"
export TMPDIR

state_root="$TMPDIR/claude-nappy-rules"

checks=0
failures=0

fail() {
    echo "FAIL $1" >&2
    failures=$((failures + 1))
}

# The time in seconds, to the millisecond: bash 3.2's own $SECONDS counts whole seconds, which
# turns a 5-second bound into one that can fail from 4.0 s.
now() { perl -MTime::HiRes=time -e 'printf "%.3f\n", time'; }

# ------------------------------------------------------------------------ parallel cases -----
# run_case runs one case: inline when --jobs is 1, otherwise in a background subshell, which takes
# a copy of every variable as it stands now (the write guard's mode, switch, git config and PATH
# included), so nothing the script assigns later reaches a case already started. The subshell
# counts its own checks and failures from zero and leaves them, with its stdout and stderr, in
# files numbered in call order; case_print_ready prints and adds them in that order, a case only
# once every case before it has been printed. A case that ends without leaving its counts (killed,
# or the subshell itself broke) is a failure, never a silent pass, and is named by its label (the
# first argument after the case's function, cut at 200 characters) as well as its place in the
# queue.
#
# At most --jobs cases run at once. When that many are running, the script blocks reading the
# wake-up pipe on fd 9, where every case writes one byte as it ends, and counts again; a byte is
# only a wake-up, so a stale one costs a recount, and the one-second timeout recovers from a case
# that died before writing its byte.
case_dir="$work_dir/cases"
mkdir -p "$case_dir"
case_head=0
case_tail=0
case_running=0
if [ "$case_jobs" -gt 1 ]; then
    mkfifo "$case_dir/wake"
    exec 9<>"$case_dir/wake"
fi

run_case() {
    if [ "$case_jobs" -le 1 ]; then
        "$@"
        return
    fi
    local f="$case_dir/$case_tail"
    (
        checks=0
        failures=0
        "$@" >"$f.out" 2>"$f.err"
        printf '%s %s\n' "$checks" "$failures" >"$f.n"
        printf . >&9
    ) &
    case_pids[$case_tail]=$!
    case_labels[$case_tail]="${2:0:200}"
    case_tail=$((case_tail + 1))
    case_count_running
    while [ "$case_running" -ge "$case_jobs" ]; do
        read -r -t 1 -n 1 case_wake <&9 || true
        case_count_running
    done
    case_print_ready
}

# Sets case_running to the number of started cases still running, and marks each that has ended:
# it left its counts, or its process is gone.
case_count_running() {
    local i="$case_head" running=0
    while [ "$i" -lt "$case_tail" ]; do
        if [ -z "${case_ended[$i]:-}" ]; then
            if [ -s "$case_dir/$i.n" ] || ! kill -0 "${case_pids[$i]}" 2>/dev/null; then
                case_ended[$i]=1
            else
                running=$((running + 1))
            fi
        fi
        i=$((i + 1))
    done
    case_running=$running
}

# Prints and adds every ended case at the head of the queue, in call order.
case_print_ready() {
    local f n_checks n_failures
    while [ "$case_head" -lt "$case_tail" ] && [ -n "${case_ended[$case_head]:-}" ]; do
        f="$case_dir/$case_head"
        wait "${case_pids[$case_head]}" 2>/dev/null
        cat "$f.out" 2>/dev/null
        cat "$f.err" >&2 2>/dev/null
        if read -r n_checks n_failures <"$f.n" 2>/dev/null \
                && [ -n "$n_checks" ] && [ -n "$n_failures" ]; then
            checks=$((checks + n_checks))
            failures=$((failures + n_failures))
        else
            checks=$((checks + 1))
            fail "case $case_head, ${case_labels[$case_head]:-(no label)}: ended without leaving its counts"
        fi
        rm -f "$f.out" "$f.err" "$f.n"
        unset "case_pids[$case_head]" "case_ended[$case_head]" "case_labels[$case_head]"
        case_head=$((case_head + 1))
    done
}

# Waits for every started case and prints the rest, in call order.
cases_finish() {
    while [ "$case_head" -lt "$case_tail" ]; do
        wait "${case_pids[$case_head]}" 2>/dev/null
        case_ended[$case_head]=1
        case_print_ready
    done
}

# $1 label  $2 decision function (guard_decision or write_guard_decision)  $3 expected decision
# $4 command  $5 bound in seconds (default 8)
#
# Asserts the decision and, on CI, that the hook reached it inside the bound; a local run prints the
# time as one information line and neither fails nor counts a check on it, since a time is read from
# CI's run (GitHub Actions sets CI=true) and a loaded machine slows any run. A timing check guards two
# things: a hook that runs past its 10-second timeout lets the command through, and a reading that
# walks again from every word costs the square of the command's length. The default bound, 8
# seconds, keeps the first with a margin, and a run past a bound is timed once more before it
# fails, since a loaded machine slows one run by well under twice while a quadratic walk is slower
# by ten times or more on both.
# A timed case runs alone: it waits for every case started before it and runs in this shell, with
# nothing of the suite's own beside it, since a bound measured next to --jobs other cases measures
# their load rather than the hook's walk.
assert_decided_in_time() {
    cases_finish
    assert_decided_in_time_now "$@"
}
assert_decided_in_time_now() {
    local label="$1" decide="$2" want="$3" cmd="$4" bound="${5:-8}" started secs got try
    for try in 1 2; do
        started=$(now)
        got="$("$decide" "$cmd")"
        secs=$(perl -e 'printf "%.2f", $ARGV[1] - $ARGV[0]' "$started" "$(now)")
        [ "${CI:-}" = true ] || break
        perl -e 'exit($ARGV[0] < $ARGV[1] ? 0 : 1)' "$secs" "$bound" && break
    done
    checks=$((checks + 1))
    if [ "$got" = "$want" ]; then
        echo "ok   $label"
    else
        fail "$label: expected $want, got $got"
    fi
    if [ "${CI:-}" != true ]; then
        echo "info $label: decided in ${secs}s (bound ${bound}s, asserted on CI only)"
        return
    fi
    checks=$((checks + 1))
    if perl -e 'exit($ARGV[0] < $ARGV[1] ? 0 : 1)' "$secs" "$bound"; then
        echo "ok   $label: decided in ${secs}s, under ${bound}s"
    else
        fail "$label: took ${secs}s on its second try too, past ${bound}s"
    fi
}
assert_guard_timed() { assert_decided_in_time "$1" guard_decision "$2" "$3" "${4:-8}"; }
# The write guard's timed cases are its long commands, so each runs with jq and git behind the
# shims below, which refuse an argument over 128 KB the way Linux does.
assert_write_guard_timed() {
    local write_guard_path="$write_guard_shims"
    assert_decided_in_time "$1" write_guard_decision "$2" "$3" "${4:-8}"
}

# ------------------------------------------------------------------- the two rule hooks -----
# No hook's answer may reach the size at which the harness stops placing it in context: past
# 10,000 characters it is saved to a file and replaced by its first 2,000 and a path. The bound
# here leaves a margin under that, and the rule hooks' own index is held to the 2,000 that would
# survive even so.
hook_output_max=9000
index_max=2000
hook_sizes="$work_dir/hook-sizes"
: > "$hook_sizes"

# Prints the size of $1 in bytes.
byte_size() {
    local LC_ALL=C
    printf '%s' "${#1}"
}

# Notes one hook answer for the size checks below: $1 what was asked, $2 the raw answer, $3 the
# text it carries (its reason or its context; "" where there is none to hold to the index bound).
note_hook_size() {
    printf '%s\t%s\t%s\n' "$(byte_size "$2")" "$(byte_size "${3:-}")" "$1" >> "$hook_sizes"
}

# Reads one rule-hook answer ($1 what was asked, $2 the raw answer) into:
#   rules_verdict  "deny" (the call was refused), "context" (it was let on, with context beside
#                  it) or "none" (the hook printed nothing)
#   rules_text     the reason or the context
#   rules_names    the skills its index names, in the index's order, each followed by a comma
rules_read() {
    rules_raw="$2"
    rules_verdict="none"
    rules_text=""
    rules_names=""
    if [ -n "$rules_raw" ]; then
        rules_verdict=$(printf '%s' "$rules_raw" \
            | jq -r '.hookSpecificOutput | .permissionDecision // (if .additionalContext then "context" else "none" end)')
        rules_text=$(printf '%s' "$rules_raw" \
            | jq -r '.hookSpecificOutput | .permissionDecisionReason // .additionalContext // empty')
        rules_names=$(printf '%s\n' "$rules_text" | sed -n 's/^- \([A-Za-z0-9./_-]*\) (.*/\1/p' | tr '\n' ',')
    fi
    [ -n "$rules_unbounded" ] || note_hook_size "$1" "$rules_raw" "$rules_text"
}
# Set while the caller asked is the Codex adapter, whose answers are the skills' text and are not
# what the size bounds are about.
rules_unbounded=""

# The checkout whose hook the rule cases call, and whose files they name. The hook looks for the
# brief of the branch checked out there; with $root that is whatever branch this suite runs on, so
# git is given no repository to answer from. The work items' cases point it at a repository of
# their own.
rules_root="$root"
# Runs that checkout's project-rules.sh on the payload on stdin.
project_rules() {
    if [ "$rules_root" = "$root" ]; then
        GIT_DIR="$work_dir/no-repository" "$rules_root/.claude/hooks/project-rules.sh"
    else
        "$rules_root/.claude/hooks/project-rules.sh"
    fi
}

# One call of project-rules.sh: $1 session, $2 agent ("" for the main session), $3 tool, $4 the
# file's path under $rules_root ("" for a call that names no file), $5 the payload's transcript_path
# (the payload has none when it is empty).
rules_call() {
    local payload
    payload=$(jq -n --arg s "$1" --arg a "$2" --arg t "$3" --arg p "${4:+$rules_root/$4}" --arg tp "${5:-}" \
        '{session_id: $s, tool_name: $t, tool_input: (if $p == "" then {} else {file_path: $p} end)}
         + (if $a == "" then {} else {agent_id: $a} end)
         + (if $tp == "" then {} else {transcript_path: $tp} end)')
    rules_read "project-rules.sh, $3 ${4:-(no file)}" \
        "$(printf '%s' "$payload" | project_rules)"
}

# One call of session-rules.sh: $1 session, $2 agent ("" for the main session), $3 source.
session_call() {
    local payload
    payload=$(jq -n --arg s "$1" --arg a "$2" --arg src "$3" \
        '{session_id: $s, source: $src} + (if $a == "" then {} else {agent_id: $a} end)')
    rules_read "session-rules.sh, $3" \
        "$(printf '%s' "$payload" | "$root/.claude/hooks/session-rules.sh")"
}

# The hook's clock, for the cases that are about the window after a refusal: a `date` first on
# PATH that answers `+%s` with $TEST_RULES_CLOCK and is the real one for anything else. With it a
# case says to the second how long after a refusal an edit arrives, whatever the machine's load.
real_date="$(command -v date)"
clock_bin="$work_dir/clock-bin"
mkdir -p "$clock_bin"
cat > "$clock_bin/date" <<CLOCK
#!/bin/sh
if [ "\$#" -eq 1 ] && [ "\$1" = "+%s" ] && [ -n "\${TEST_RULES_CLOCK:-}" ]; then
    echo "\$TEST_RULES_CLOCK"
else
    exec "$real_date" "\$@"
fi
CLOCK
chmod +x "$clock_bin/date"

# rules_call with the hook's clock at $1 (seconds since the epoch); the rest as rules_call takes.
rules_call_at() {
    local at="$1" saved_path="$PATH"
    shift
    PATH="$clock_bin:$PATH"
    export TEST_RULES_CLOCK="$at"
    rules_call "$@"
    PATH="$saved_path"
    unset TEST_RULES_CLOCK
}

# A refusal stamps its markers with the time, and an edit that follows within the window is refused
# with it. This makes every marker of session $1 (agent $2) a minute old, which is what a session
# that went and read the skills looks like to the hook. The cases about the window itself do not
# use it: they set the clock (rules_call_at).
rules_age() {
    local dir="$state_root/$1${2:+-$2}" marker
    for marker in "$dir"/*; do
        [ -s "$marker" ] && printf '%s\n' "$(($(date +%s) - 60))" > "$marker"
    done
}

# $1 label  $2 expected  $3 actual
assert_eq() {
    checks=$((checks + 1))
    if [ "$2" = "$3" ]; then
        echo "ok   $1"
    else
        fail "$1: expected [$2], got [$3]"
    fi
}

# $1 label  $2 expected verdict  $3 expected names -- of the answer rules_call or session_call
# just read.
assert_rules() {
    assert_eq "$1" "$2 $3" "$rules_verdict $rules_names"
}

# $1 label  $2 the words the answer's text must hold
assert_rules_say() {
    checks=$((checks + 1))
    if [ "${rules_text#*"$2"}" != "$rules_text" ]; then
        echo "ok   $1"
    else
        fail "$1: no [$2] in [$rules_text]"
    fi
}

# The first edit of a file by a session that has been named nothing: $1 label, $2 the skills the
# refusal must name, $3 the file's path, $4 the agent ("" for the main session). Each call is a
# session of its own.
fresh_session=0
assert_first_edit() {
    fresh_session=$((fresh_session + 1))
    rules_call "fresh-$fresh_session" "${4:-}" Edit "$3"
    if [ -z "$2" ]; then
        assert_rules "$1" none ""
    else
        assert_rules "$1" deny "$2"
    fi
}

# ------------------------------------------------------------- refused once, then let through ---
# A synthetic top-level .gd file: not under src/, tests/ or tools/, so the only row that can
# match is the `*.gd` one, godot's. Isolates the sequence from every other row.
gd_file="zz_test_rules_hooks_probe.gd"

# The hook's clock stands at $clock for the refusal and is moved by the second from there.
clock=1000000000
window_text="was sent in the same message as the one refused then, or it was made again within 2 seconds of the refusal. If you have not read the skills that refusal names, read each one whole first; if you have read the skills named, make it again."
whose_reading="unless you have read it whole in this context"

rules_call_at "$clock" main-session "" Edit "$gd_file"
assert_rules "main session, first .gd edit -> refused, naming godot" deny "godot,"
assert_rules_say "the refusal says the edit passes when made again" "Then make this edit again: it passes once the session transcript shows a tool call that reads each skill named here."
assert_rules_say "the refusal says an edit made within the window does not" \
    "(One made within 2 seconds of this refusal is refused as a call of the same message.)"
assert_rules_say "the refusal says whose reading counts" "$whose_reading"
assert_rules_say "the refusal names the skill's file" "(.claude/skills/godot/SKILL.md, "
assert_rules_say "the refusal says where the skills are" "under $root)"
assert_rules_say "the refusal names the file it refused" "$gd_file is governed by"
godot_description="$(sed -n 's/^description: *//p' "$root/.claude/skills/godot/SKILL.md" | head -n 1)"
assert_rules_say "the refusal carries the opening of the skill's own description" "KB): ${godot_description:0:20}"
checks=$((checks + 1))
if [ "$(byte_size "$rules_text")" -lt 1000 ]; then
    echo "ok   the refusal carries the index, not the skill's text"
else
    fail "the refusal carries more than the index: $(byte_size "$rules_text") bytes"
fi

rules_call_at "$clock" main-session "" Edit "$gd_file"
assert_rules "an edit in the same second as the refusal (the same message's next call) -> refused too, in one line" deny ""
assert_rules_say "the refusal inside the window is true of a call of the same message and of an edit made again too soon" \
    "$window_text"
assert_rules_say "the refusal inside the window names the file" "the skills that govern $gd_file was given less than 2 seconds ago"
rules_call_at "$((clock + 1))" main-session "" Write "zz_test_rules_hooks_other.gd"
assert_rules "one second after the refusal, an edit elsewhere in the area -> refused the same way" deny ""
assert_rules_say "and told the same" "$window_text"
assert_eq "a refusal inside the window does not move the marker's time, so the window is not extended" \
    "$clock" "$(cat "$state_root/main-session/godot")"
rules_call_at "$((clock + 2))" main-session "" Edit "$gd_file"
assert_rules "two seconds after the refusal, the same edit made again -> let through" none ""
rules_call_at "$((clock + 2))" main-session "" Write "$gd_file"
assert_rules "every later edit of the area -> let through" none ""

# A payload with no transcript_path gives the hook nothing to look in, so once the window is over
# any edit of the area passes, the refused one never having been made again.
rules_call_at "$clock" unread-session "" Edit "$gd_file"
assert_rules "another session's first .gd edit -> refused" deny "godot,"
rules_call_at "$((clock + 2))" unread-session "" Edit "zz_test_rules_hooks_other.gd"
assert_rules "an edit elsewhere in the area after the window -> let through, read or not" none ""

# A marker stamped in the future, which is what a refusal's marker is once the clock has stepped
# back: it counts as old, so the edit passes, and it is emptied, so it refuses nothing when the
# clock reaches its time again.
rules_call_at "$clock" clock-back-session "" Edit "$gd_file"
assert_rules "a session refused before its clock steps back" deny "godot,"
rules_call_at "$((clock - 3600))" clock-back-session "" Edit "$gd_file"
assert_rules "the clock an hour behind the marker -> the edit is let through" none ""
checks=$((checks + 1))
if [ -f "$state_root/clock-back-session/godot" ] && [ ! -s "$state_root/clock-back-session/godot" ]; then
    echo "ok   the marker from the future is emptied, not removed"
else
    fail "the marker from the future still holds [$(cat "$state_root/clock-back-session/godot" 2>&1)]"
fi
rules_call_at "$clock" clock-back-session "" Edit "$gd_file"
assert_rules "when the clock reaches the marker's old time -> still let through" none ""
rules_call_at "$clock" one-second-session "" Edit "$gd_file"
rules_call_at "$((clock - 1))" one-second-session "" Edit "$gd_file"
assert_rules "a marker one second ahead of the clock is from the future too" none ""

# A second area in the same session is refused in its turn, and its refusal names only what the
# session has not been named: godot is not repeated.
rules_call main-session "" Edit "src/city/zz_probe.gd"
assert_rules "a second area in the same session -> refused, naming only the new skills" \
    deny "city,designing-classes,orchestrating,"
rules_age main-session ""
rules_call main-session "" Edit "src/city/zz_probe.gd"
assert_rules "the second area's edit made again -> let through" none ""

# Where the hook cannot write its markers it cannot remember a refusal, so it refuses nothing:
# the index goes beside the edit as context, every time, and the edit is let through.
printf 'a file where the state directory would be\n' > "$work_dir/not-a-directory"
unwritable_call() {
    rules_read "project-rules.sh, no writable state directory" \
        "$(printf '{"session_id":"unwritable","tool_name":"Edit","tool_input":{"file_path":"%s"}}' "$root/$gd_file" \
            | TMPDIR="$work_dir/not-a-directory" project_rules 2>/dev/null)"
}
unwritable_call
assert_rules "no writable state directory, first .gd edit -> context naming godot, not a refusal" context "godot,"
assert_rules_say "that context says whose reading counts" "$whose_reading"
unwritable_call
assert_rules "no writable state directory, the next edit -> context again, still not a refusal" context "godot,"

# ------------------------------------------------- the retry passes after the reads are seen ---
# The retry of a refused edit is judged by the transcript the payload points at: each skill the
# refusal named has to show a tool call that reads it. Fixture transcripts, one JSON line per
# message, the shapes the harness writes.
tx_dir="$work_dir/transcripts"
mkdir -p "$tx_dir/sub-session/subagents" "$tx_dir/tx-part2/subagents"
# $1 file  $2 tool name  $3 the input as JSON
tx_call() {
    jq -nc --arg n "$2" --argjson i "$3" \
        '{type: "assistant", message: {content: [{type: "text", text: "going on"}, {type: "tool_use", name: $n, input: $i}]}}' >> "$1"
}
godot_skill="$root/.claude/skills/godot/SKILL.md"
# The refusal's own index sits in the transcript as a tool result and names the path too: it is no read.
tx_refusal() {
    jq -nc --arg t "- godot (.claude/skills/godot/SKILL.md, 17 KB): Godot traps" \
        '{type: "user", message: {content: [{type: "tool_result", content: $t}]}}' >> "$1"
}
tx_read="$tx_dir/read.jsonl"
tx_call "$tx_read" Read "$(jq -nc --arg p "$godot_skill" '{file_path: $p}')"
tx_skill="$tx_dir/skill.jsonl"
tx_call "$tx_skill" Skill '{"skill":"godot"}'
tx_shell="$tx_dir/shell.jsonl"
tx_call "$tx_shell" Bash "$(jq -nc --arg c "cat $godot_skill" '{command: $c}')"
tx_repl="$tx_dir/repl.jsonl"
tx_call "$tx_repl" REPL "$(jq -nc --arg c "await file('$godot_skill').text()" '{code: $c}')"
tx_none="$tx_dir/none.jsonl"
tx_refusal "$tx_none"
tx_call "$tx_none" Read '{"file_path":"/somewhere/else/SKILL.md"}'
tx_call "$tx_none" Skill '{"skill":"city"}'

# A retry with the read shown by a Read, by the Skill tool, by a shell command and by a script
# passes; the refusal of the first edit is the same with or without a transcript.
for read_kind in read skill shell repl; do
    rules_call "tx-$read_kind" "" Edit "$gd_file" "$tx_dir/$read_kind.jsonl"
    assert_rules "a $read_kind in the transcript, first .gd edit -> still refused (the read before it counts at the retry)" deny "godot,"
    assert_rules_say "the refusal says what the retry is judged by" "it passes once the session transcript shows a tool call that reads each skill named here"
    rules_age "tx-$read_kind" ""
    rules_call "tx-$read_kind" "" Edit "$gd_file" "$tx_dir/$read_kind.jsonl"
    assert_rules "the retry with the skill read by a $read_kind -> let through" none ""
    assert_eq "a skill shown read is marked, so a later edit of the area is not judged again" \
        ok "$(cat "$state_root/tx-$read_kind/godot")"
done

# What does not count as a read: a Read with a limit or an offset (a partial read), and the input
# of a tool that writes a text or sends one, though it names the skill's file.
tx_limit="$tx_dir/limit.jsonl"
tx_call "$tx_limit" Read "$(jq -nc --arg p "$godot_skill" '{file_path: $p, limit: 50}')"
tx_offset="$tx_dir/offset.jsonl"
tx_call "$tx_offset" Read "$(jq -nc --arg p "$godot_skill" '{file_path: $p, offset: 10}')"
tx_writes="$tx_dir/writes.jsonl"
tx_call "$tx_writes" Write "$(jq -nc --arg p "$godot_skill" '{file_path: "/tmp/brief.md", content: ("read " + $p + " first")}')"
tx_call "$tx_writes" Edit "$(jq -nc --arg p "$godot_skill" '{file_path: "/tmp/doc.md", old_string: "a", new_string: $p}')"
tx_call "$tx_writes" Agent "$(jq -nc --arg p "$godot_skill" '{description: "x", prompt: ("Read " + $p)}')"
tx_call "$tx_writes" SendMessage "$(jq -nc --arg p "$godot_skill" '{to: "x", message: ("read " + $p)}')"
tx_call "$tx_writes" NotebookEdit "$(jq -nc --arg p "$godot_skill" '{notebook_path: "/tmp/n.ipynb", new_source: $p}')"
for not_read in limit offset writes; do
    rules_call "tx-$not_read" "" Edit "$gd_file" "$tx_dir/$not_read.jsonl"
    rules_age "tx-$not_read" ""
    rules_call "tx-$not_read" "" Edit "$gd_file" "$tx_dir/$not_read.jsonl"
    assert_rules "the retry whose transcript holds only a $not_read naming the skill's file -> refused again" deny "godot,"
done

# No read in the transcript: refused again, naming the skill, saying what the hook looks for; the
# third attempt passes with a line of context; the fourth is nothing.
rules_call tx-none "" Edit "$gd_file" "$tx_none"
assert_rules "no read, first .gd edit -> refused" deny "godot,"
rules_age tx-none ""
rules_call tx-none "" Edit "$gd_file" "$tx_none"
assert_rules "no read, the retry -> refused again, naming godot" deny "godot,"
assert_rules_say "the second refusal says what the hook looks for" "shows no tool call that reads them: the hook looks for a Read of a skill's whole file (no offset or limit), the Skill tool naming it, or another tool call, a shell command or a script, that names its file"
assert_rules_say "the second refusal names the transcript it looked in" "the transcript at $tx_none"
assert_rules_say "the second refusal says the third attempt passes" "is let through at the third attempt"
rules_call_at "$(($(cat "$state_root/tx-none/godot") + 1))" tx-none "" Edit "$gd_file" "$tx_none"
assert_rules "the edit within the window after the second refusal -> refused in one line" deny ""
rules_age tx-none ""
rules_call tx-none "" Edit "$gd_file" "$tx_none"
assert_rules "no read, the third attempt -> let through with context" context ""
assert_rules_say "the context says no read was seen" "shows no tool call reading"
assert_rules_say "the context says the third attempt passes" "The edit passes at the third attempt"
rules_call tx-none "" Edit "$gd_file" "$tx_none"
assert_rules "the attempt after that -> nothing" none ""

# A second area is judged on its own skills: a sub-agent (city, godot, designing-classes) whose
# transcript shows godot and the Skill call for city is refused for designing-classes alone.
tx_part="$tx_dir/part.jsonl"
tx_call "$tx_part" Read "$(jq -nc --arg p "$godot_skill" '{file_path: $p}')"
tx_call "$tx_part" Skill '{"skill":"city"}'
cp "$tx_part" "$tx_dir/tx-part2/subagents/agent-sub-agent-p.jsonl"
rules_call tx-part2 sub-agent-p Edit "src/city/zz_probe.gd" "$tx_dir/tx-part2.jsonl"
assert_rules "a sub-agent's first edit under src/city/ -> refused" deny "city,godot,designing-classes,"
rules_age tx-part2 sub-agent-p
rules_call tx-part2 sub-agent-p Edit "src/city/zz_probe.gd" "$tx_dir/tx-part2.jsonl"
assert_rules "only designing-classes missing from the sub-agent's transcript -> refused naming it alone" deny "designing-classes,"

# A skill let through at its third attempt in the call that refuses another for the first time is
# named in that refusal, so the session is told it went through unread.
mkdir -p "$tx_dir/tx-mix/subagents"
cp "$tx_none" "$tx_dir/tx-mix/subagents/agent-sub-agent-m.jsonl"
rules_call tx-mix sub-agent-m Edit "$gd_file" "$tx_dir/tx-mix.jsonl"
rules_age tx-mix sub-agent-m
rules_call tx-mix sub-agent-m Edit "$gd_file" "$tx_dir/tx-mix.jsonl"
rules_age tx-mix sub-agent-m
rules_call tx-mix sub-agent-m Edit "src/city/zz_probe.gd" "$tx_dir/tx-mix.jsonl"
assert_rules "a second area's first edit, the first area's skill refused once already -> refused for the new skills" deny "city,designing-classes,"
rules_age tx-mix sub-agent-m
rules_call tx-mix sub-agent-m Edit "src/city/zz_probe.gd" "$tx_dir/tx-mix.jsonl"
assert_rules "the retry: godot at its third attempt, designing-classes for the first time (city is read) -> refused naming designing-classes" deny "designing-classes,"
assert_rules_say "that refusal says godot went through unread at the third attempt" "Let through unread, at the third attempt after one refusal each: godot."

# A transcript that is not there cannot be checked: the edit passes, with context saying so.
rules_call tx-gone "" Edit "$gd_file" "$tx_dir/not-there.jsonl"
rules_age tx-gone ""
rules_call tx-gone "" Edit "$gd_file" "$tx_dir/not-there.jsonl"
assert_rules "the retry with a transcript that is not there -> let through with context" context ""
assert_rules_say "that context says the transcript could not be read" "could not read the transcript at"

# A sub-agent's payload carries the parent's transcript_path: its own transcript is read, beside
# it, at <session>/subagents/agent-<agent_id>.jsonl, and the parent's reads do not count for it.
cp "$tx_read" "$tx_dir/sub-session/subagents/agent-sub-agent-q.jsonl"
cp "$tx_none" "$tx_dir/sub-session.jsonl"
rules_call sub-session sub-agent-q Edit "$gd_file" "$tx_dir/sub-session.jsonl"
assert_rules "a sub-agent's first .gd edit -> refused" deny "godot,"
rules_age sub-session sub-agent-q
rules_call sub-session sub-agent-q Edit "$gd_file" "$tx_dir/sub-session.jsonl"
assert_rules "the retry, the read in the sub-agent's own transcript only -> let through" none ""
cp "$tx_read" "$tx_dir/sub-session.jsonl"
cp "$tx_none" "$tx_dir/sub-session/subagents/agent-sub-agent-r.jsonl"
rules_call sub-session sub-agent-r Edit "$gd_file" "$tx_dir/sub-session.jsonl"
rules_age sub-session sub-agent-r
rules_call sub-session sub-agent-r Edit "$gd_file" "$tx_dir/sub-session.jsonl"
assert_rules "the retry, the read in the parent's transcript only -> refused again" deny "godot,"
cp "$tx_read" "$tx_dir/sub-session/subagents/agent-sub-agent-s.jsonl"
rules_call sub-session sub-agent-s Edit "$gd_file" "$tx_dir/sub-session/subagents/agent-sub-agent-s.jsonl"
rules_age sub-session sub-agent-s
rules_call sub-session sub-agent-s Edit "$gd_file" "$tx_dir/sub-session/subagents/agent-sub-agent-s.jsonl"
assert_rules "a payload whose transcript_path is the sub-agent's own file is read as it is -> let through" none ""

# A transcript ending in a line cut short hides nothing.
printf '{"type":"assistant","message":{"content":[{"type":"tool_use","na' >> "$tx_read"
rules_call tx-torn "" Edit "$gd_file" "$tx_read"
rules_age tx-torn ""
rules_call tx-torn "" Edit "$gd_file" "$tx_read"
assert_rules "a transcript ending in a cut line is still read -> let through" none ""

# The search stays quick on a big transcript: 60 MB of messages that hold neither string, one read.
tx_big="$tx_dir/big.jsonl"
yes '{"type":"assistant","message":{"content":[{"type":"text","text":"padding padding padding padding padding padding padding padding"}]}}' \
    | head -c 60000000 > "$tx_big"
echo >> "$tx_big"
tx_call "$tx_big" Read "$(jq -nc --arg p "$godot_skill" '{file_path: $p}')"
rules_call tx-big "" Edit "$gd_file" "$tx_big"
rules_age tx-big ""
tx_start=$(now)
rules_call tx-big "" Edit "$gd_file" "$tx_big"
tx_took=$(awk -v a="$tx_start" -v b="$(now)" 'BEGIN { printf "%.2f", b - a }')
assert_rules "the retry over a 60 MB transcript -> let through" none ""
echo "info the retry's check of a 60 MB transcript took $tx_took s"
if [ "${CI:-}" = true ]; then
    checks=$((checks + 1))
    if awk -v t="$tx_took" 'BEGIN { exit !(t < 5) }'; then
        echo "ok   the retry's check of a 60 MB transcript took under half the hook's timeout"
    else
        fail "the retry's check of a 60 MB transcript took $tx_took s"
    fi
fi

# ------------------------------------------------------- the work items a brief names --------
# A repository of its own: the hooks under test, one entry with items, a worktree on a branch and
# that branch's brief in the main checkout, which is where tools/agent-setup.sh puts them.
items_main="$work_dir/items-repository"
items_tree=".claude/worktrees/some-model"
mkdir -p "$items_main/.claude/briefs" "$items_main/docs/todo/2026-01-01-quiet-crab" \
    "$items_main/docs/evidence/quiet-crab-a-model"
cp -R "$root/.claude/hooks" "$root/.claude/skills" "$items_main/.claude/"
crash_item="docs/todo/2026-01-01-quiet-crab/the-crash.md"
truck_item="docs/todo/2026-01-01-quiet-crab/the-fire-truck.md"
crash_text='# The crash with its people

## What the player said of it

- "thicker arms" (inbox #1 in quiet-crab)
'
printf '%s' "$crash_text" > "$items_main/$crash_item"
printf '# The fire truck\n' > "$items_main/$truck_item"
printf 'import math\nimport bpy\n' > "$items_main/docs/evidence/quiet-crab-a-model/model.py"
printf 'import math\n' > "$items_main/docs/evidence/quiet-crab-a-model/measure.py"
printf '.claude/\n' > "$items_main/.gitignore"
git -C "$items_main" init -q -b main
git -C "$items_main" add .
git -C "$items_main" -c user.name=t -c user.email=t@example.com commit -q -m base
git -C "$items_main" worktree add -q -b art/some-model "$items_main/$items_tree" main
git -C "$items_main" worktree add -q --detach "$items_main/.claude/worktrees/a-review" main
items_brief="$items_main/.claude/briefs/art-some-model.md"
# $1 the brief's Items line, or "" for a brief without one. The words in the middle of a line that
# follow it are none.
write_items_brief() {
    printf 'branch: art/some-model\n\n# A model\n%s\nA line `Items: docs/todo/x/not-this.md`.\n' "$1" > "$items_brief"
}
rules_root="$items_main"
items_plain="$items_tree/notes.txt"

rules_call items-no-brief "" Edit "$items_tree/art/props/bench.svg"
assert_rules "a worktree whose branch has no brief, a model's source -> the skills alone" deny "svg-art,"
rules_call items-no-brief "" Edit "$items_plain"
assert_rules "a worktree whose branch has no brief, a file no skill governs -> nothing" none ""

write_items_brief "Items: $crash_item, \`$truck_item\`."
rules_call items-two "" Edit "$items_plain" "$tx_none"
assert_rules "a brief naming two items, an edit of a file no skill governs -> refused, naming both" \
    deny "$crash_item,$truck_item,"
assert_rules_say "the refusal gives an item's path, size, title and reading" \
    "- $crash_item (1 KB): The crash with its people [not read]"
assert_rules_say "the refusal says under which checkout the items are" "under $items_main/$items_tree where its path is not absolute"
rules_call items-two "" Edit "$items_plain" "$tx_none"
rules_call items-two "" Edit "$items_plain" "$tx_none"
rules_call items-two "" Edit "$items_plain" "$tx_none"
assert_rules "the fourth attempt with neither read -> refused as the first was" deny "$crash_item,$truck_item,"
rules_call items-no-payload "" Edit "$items_plain"
assert_rules "a payload with no transcript -> let through, with context" context ""
assert_rules_say "the refusal of a payload with no transcript lets nothing pass unsaid" "could not be checked for a whole read"
rules_call items-no-payload "" Edit "$items_plain"
assert_rules "said once, the next edit -> nothing" none ""
rules_call items-lost "" Edit "$items_plain" "$tx_dir/not-there.jsonl"
assert_rules "a transcript that is not there -> let through, with context" context ""
assert_rules_say "saying where the hook looked" "cannot read this session's transcript at $tx_dir/not-there.jsonl"
rules_call items-beside "" Edit "$items_tree/zz_probe.gd" "$tx_none"
assert_rules "the first edit of a governed file -> refused, naming the skill and the items" \
    deny "godot,$crash_item,$truck_item,"

# Appends to transcript $1 one call of a tool and what it returned, the shapes the harness writes.
#   $2 the tool  $3 its input as JSON  $4 the message's own fields as JSON: when ("at"), and the
#   result ("content", "is_error", "toolUseResult"), left out where the transcript has none
item_call_count=0
item_call() {
    item_call_count=$((item_call_count + 1))
    jq -nc --arg id "toolu_$item_call_count" --arg name "$2" --argjson input "$3" --argjson more "$4" '
        {type: "assistant", timestamp: ($more.at // "2001-01-01T00:00:00.000Z"),
            message: {content: [{type: "tool_use", id: $id, name: $name, input: $input}]}},
        (if $more.content == null then empty else
            {type: "user", message: {content: [{type: "tool_result", tool_use_id: $id, content: $more.content}
                + (if $more.is_error then {is_error: true} else {} end)]}}
                + (if $more.toolUseResult then {toolUseResult: $more.toolUseResult} else {} end) end)' >> "$tx_dir/$1.jsonl"
}
# A Read by transcript $1 of the file $2 as it stands, from line $3, $4 lines of it ("" for both: whole).
item_read() {
    item_call "$1" Read \
        "$(jq -nc --arg p "$2" --arg from "$3" --arg many "$4" '{file_path: $p}
            + (if $from == "" then {} else {offset: ($from | tonumber), limit: ($many | tonumber)} end)')" \
        "$(jq -nc --rawfile text "$2" --arg p "$2" --argjson from "${3:-1}" --argjson many "${4:-1000}" '
            ($text | split("\n")[$from - 1:$from - 1 + $many]) as $lines
            | {content: ([$lines | to_entries[] | "\(.key + $from)\t\(.value)"] | join("\n")),
               toolUseResult: {type: "text", file: {filePath: $p, startLine: $from, content: ($lines | join("\n"))}}}')"
}
# A shell command $2 by transcript $1 that printed the text $3.
item_shell() {
    item_call "$1" Bash "$(jq -nc --arg c "$2" '{command: $c}')" "$(jq -nc --arg t "$3" '{content: $t}')"
}
crash_file="$items_main/$items_tree/$crash_item"
write_items_brief "Items: $crash_item"

item_read item-whole "$crash_file" "" ""
rules_call item-whole "" Edit "$items_plain" "$tx_dir/item-whole.jsonl"
assert_rules "the whole item read before the first edit -> let through" none ""
item_read item-parts "$crash_file" 1 2
rules_call item-parts "" Edit "$items_plain" "$tx_dir/item-parts.jsonl"
assert_rules "a part of the item read -> refused" deny "$crash_item,"
assert_rules_say "saying that it was read in part" "[read in part, or changed since]"
item_read item-parts "$crash_file" 3 9
rules_call item-parts "" Edit "$items_plain" "$tx_dir/item-parts.jsonl"
assert_rules "the parts together cover the item -> let through" none ""

# Where the transcript does not hold what a Read returned, its time is compared with the file's.
item_call item-later Read "$(jq -nc --arg p "$crash_file" '{file_path: $p}')" '{"at": "2099-01-01T00:00:00.000Z"}'
rules_call item-later "" Edit "$items_plain" "$tx_dir/item-later.jsonl"
assert_rules "a read whose result the transcript lacks, later than the file -> let through" none ""
item_call item-earlier Read "$(jq -nc --arg p "$crash_file" '{file_path: $p}')" '{}'
rules_call item-earlier "" Edit "$items_plain" "$tx_dir/item-earlier.jsonl"
assert_rules "one earlier than the file -> refused" deny "$crash_item,"
item_call item-later-part Read "$(jq -nc --arg p "$crash_file" '{file_path: $p, limit: 2}')" '{"at": "2099-01-01T00:00:00.000Z"}'
rules_call item-later-part "" Edit "$items_plain" "$tx_dir/item-later-part.jsonl"
assert_rules "a part later than the file -> refused" deny "$crash_item,"

# The shell: a plain cat whose output holds the whole file, alone or in a row of commands.
item_shell item-cat "cat $crash_file" "$crash_text"
item_shell item-cat-row "cd /somewhere && cat $crash_item; ls" "$crash_text"$'\nnotes.txt'
for item_kind in item-cat item-cat-row; do
    rules_call "$item_kind" "" Edit "$items_plain" "$tx_dir/$item_kind.jsonl"
    assert_rules "a read by $item_kind -> let through" none ""
done
item_shell item-cat-cut "cat $crash_file" "${crash_text:0:40}"
item_shell item-cat-piped "cat $crash_file | grep -v zz" "$crash_text"
item_shell item-cat-redirected "cat $crash_file > copy.md; cat copy.md" "$crash_text"
item_shell item-cat-numbered "cat -n $crash_file" "$crash_text"
item_shell item-sed "sed -n 1,99p $crash_file" "$crash_text"
item_shell item-head "head -99 $crash_file" "$crash_text"
item_shell item-rg "rg . $crash_file" "$crash_text"
item_shell item-listed "ls $crash_file" "$crash_file"
item_call item-failed Read "$(jq -nc --arg p "$crash_file" '{file_path: $p}')" \
    '{"at": "2099-01-01T00:00:00.000Z", "content": "File does not exist.", "is_error": true}'
tx_call "$tx_dir/item-named.jsonl" Agent "$(jq -nc --arg p "Read $crash_item" '{prompt: $p}')"
for item_kind in item-cat-cut item-cat-piped item-cat-redirected item-cat-numbered item-sed item-head item-rg \
    item-listed item-failed item-named; do
    rules_call "$item_kind" "" Edit "$items_plain" "$tx_dir/$item_kind.jsonl"
    assert_rules "a transcript that holds only $item_kind -> refused" deny "$crash_item,"
done

# The skills keep their own rule beside it: refused once, let through unread at the third attempt.
item_read item-skill "$crash_file" "" ""
rules_call item-skill "" Edit "$items_tree/zz_probe.gd" "$tx_dir/item-skill.jsonl"
assert_rules "the item read, the skill not -> refused, naming the skill alone" deny "godot,"
rules_call item-skill-third "" Edit "$items_tree/zz_probe.gd" "$tx_none"
rules_age item-skill-third ""
rules_call item-skill-third "" Edit "$items_tree/zz_probe.gd" "$tx_none"
rules_age item-skill-third ""
rules_call item-skill-third "" Edit "$items_tree/zz_probe.gd" "$tx_none"
assert_rules "the third attempt with neither read -> the skill is let go, the item still refuses" deny "$crash_item,"
assert_rules_say "and the skill's own line stands beside it" "The edit passes at the third attempt, so that a skill"

# A sub-agent is judged by its own transcript, the parent's read of the item not counting.
mkdir -p "$tx_dir/item-whole/subagents"
cp "$tx_none" "$tx_dir/item-whole/subagents/agent-builder-two.jsonl"
rules_call item-whole builder-two Edit "$items_plain" "$tx_dir/item-whole.jsonl"
assert_rules "a sub-agent that takes over, the item read by its parent only -> refused" deny "$crash_item,"

# An item that changes is asked for again; what the agent's own edit leaves in it is not.
edit_item() {
    rules_read "project-rules.sh, an edit of the item" "$(jq -nc --arg s "$1" --arg p "$crash_file" --arg tp "$tx_dir/$1.jsonl" \
        --argjson input "$2" '{session_id: $s, tool_name: "Edit", transcript_path: $tp, tool_input: ({file_path: $p} + $input)}' \
        | project_rules)"
}
item_read item-changes "$crash_file" "" ""
rules_call item-changes "" Edit "$items_plain" "$tx_dir/item-changes.jsonl"
printf -- '- "and faster steam" (inbox #2 in quiet-crab)\n' >> "$crash_file"
rules_call item-changes "" Edit "$items_plain" "$tx_dir/item-changes.jsonl"
assert_rules "a sentence added to the item after it was read -> refused again" deny "$crash_item,"
assert_rules_say "saying that it changed" "[read in part, or changed since]"
touch -t 200001010000 "$crash_file"
rules_call item-changes "" Edit "$items_plain" "$tx_dir/item-changes.jsonl"
assert_rules "the change is seen in the content, whatever the file's time -> refused" deny "$crash_item,"
item_read item-changes "$crash_file" 5 9
rules_call item-changes "" Edit "$items_plain" "$tx_dir/item-changes.jsonl"
assert_rules "the changed part read -> let through" none ""
touch "$crash_file"
rules_call item-changes "" Edit "$items_plain" "$tx_dir/item-changes.jsonl"
assert_rules "a new time on the same content -> nothing" none ""
rules_age item-changes ""
edit_item item-changes '{"old_string": "thicker arms", "new_string": "much $& \"thicker\" arms"}'
assert_rules "an edit of the item itself, its skill not read yet -> refused" deny "playtest-feedback,"
rules_age item-changes ""
tx_call "$tx_dir/item-changes.jsonl" Skill '{"skill":"playtest-feedback"}'
edit_item item-changes '{"old_string": "thicker arms", "new_string": "much $& \"thicker\" arms"}'
assert_rules "the edit made again -> let through" none ""
jq -nj --rawfile now "$crash_file" '$now | split("thicker arms") | join("much $& \"thicker\" arms")' > "$work_dir/edited"
cat "$work_dir/edited" > "$crash_file"
rules_call item-changes "" Edit "$items_plain" "$tx_dir/item-changes.jsonl"
assert_rules "after the agent's own edit of the item -> not asked again" none ""
printf -- '- "one more" (inbox #3 in quiet-crab)\n' >> "$crash_file"
rules_call item-changes "" Edit "$items_plain" "$tx_dir/item-changes.jsonl"
assert_rules "after somebody else's on top of it -> refused again" deny "$crash_item,"
printf '%s' "$crash_text" > "$crash_file"

# A file outside the repository that holds the player's words until the item is written.
words_file="$work_dir/words-on-the-crash.md"
printf '# What was said of the crash\n\nthin arms\n' > "$words_file"
write_items_brief "Items: $words_file, $crash_item"
rules_call words-source "" Edit "$items_tree/art/props/bench.svg" "$tx_none"
assert_rules "an absolute path beside an item, a model's source -> refused, naming both" \
    deny "svg-art,$words_file,$crash_item,"
assert_rules_say "with the file's size and title" "- $words_file (1 KB): What was said of the crash"
item_read words-part "$crash_file" "" ""
item_read words-part "$words_file" 1 1
rules_call words-part "" Edit "$items_plain" "$tx_dir/words-part.jsonl"
assert_rules "the file read in part -> refused, naming it alone" deny "$words_file,"
item_read words-part "$words_file" "" ""
rules_call words-part "" Edit "$items_plain" "$tx_dir/words-part.jsonl"
assert_rules "the file read whole -> let through" none ""

# A read made before the context was compacted counts no more: found in the transcript or noted by an
# edit that passed, for a session and for a sub-agent.
compacted_line='{"type":"system","subtype":"compact_boundary","content":"Conversation compacted","uuid":"u"}'
write_items_brief "Items: $crash_item"
for compacted_agent in "" builder-three; do
    compacted="item-compacted${compacted_agent:+/subagents/agent-$compacted_agent}"
    mkdir -p "$tx_dir/item-compacted/subagents"
    item_read "$compacted" "$crash_file" "" ""
    printf '%s\n' "$compacted_line" >> "$tx_dir/$compacted.jsonl"
    rules_call item-compacted "$compacted_agent" Edit "$items_plain" "$tx_dir/item-compacted.jsonl"
    assert_rules "${compacted_agent:-a session}: read, then compacted -> refused" deny "$crash_item,"
    assert_rules_say "saying why" "[read only before the context was compacted]"
    item_read "$compacted" "$crash_file" 1 2
    rules_call item-compacted "$compacted_agent" Edit "$items_plain" "$tx_dir/item-compacted.jsonl"
    assert_rules "${compacted_agent:-a session}: a part read after it -> refused" deny "$crash_item,"
    item_read "$compacted" "$crash_file" "" ""
    rules_call item-compacted "$compacted_agent" Edit "$items_plain" "$tx_dir/item-compacted.jsonl"
    assert_rules "${compacted_agent:-a session}: read whole after it -> let through" none ""
    item_shell "$compacted" "ls" 'a tool that prints "subtype":"compact_boundary"'
    rules_call item-compacted "$compacted_agent" Edit "$items_plain" "$tx_dir/item-compacted.jsonl"
    assert_rules "${compacted_agent:-a session}: the words in a tool's output are no compaction" none ""
    printf '%s\n' "$compacted_line" >> "$tx_dir/$compacted.jsonl"
    rules_call item-compacted "$compacted_agent" Edit "$items_plain" "$tx_dir/item-compacted.jsonl"
    assert_rules "${compacted_agent:-a session}: compacted again after an edit that passed -> refused" deny "$crash_item,"
    item_read "$compacted" "$crash_file" "" ""
    rules_call item-compacted "$compacted_agent" Edit "$items_plain" "$tx_dir/item-compacted.jsonl"
    rules_call item-compacted "$compacted_agent" Edit "$items_plain" "$tx_none"
    assert_rules "${compacted_agent:-a session}: read again -> let through, and noted" none ""
done

# The forms of the line. $1 what is tried, $2 the brief's lines, $3 the items an edit is refused for.
assert_items_line() {
    write_items_brief "$2"
    rules_call "items-form-$((item_forms += 1))" "" Edit "$items_plain" "$tx_none"
    assert_rules "$1 -> refused, naming what it names" deny "$3"
}
item_forms=0
crash_name="${crash_item##*/}"
truck_name="${truck_item##*/}"
assert_items_line "a line of its own for each" "Items: $crash_item"$'\n\n## Amendment\n'"Items: $truck_item" \
    "$crash_item,$truck_item,"
assert_items_line "none, and an amendment that names one" "Items: none, no model yet"$'\n\n'"Items: $crash_item" "$crash_item,"
assert_items_line "none and a path in one line" "Items: none of the models yet, $crash_item" "$crash_item,"
assert_items_line "bold, with a file's name alone" "**Items:** \`$crash_item\`, \`$truck_name\` (the truck)." \
    "$crash_item,$truck_item,"
assert_items_line "a bullet, and names without an ending" "- **Items**: the-crash, the-fire-truck" "$crash_item,$truck_item,"
assert_items_line "indented and in small letters" "   items: $crash_name" "$crash_item,"
assert_items_line "one item" "Item: $crash_name" "$crash_item,"
assert_items_line "a list below it" $'Items:\n\n- '"$crash_item"$'\n- the truck: `'"$truck_name"$'`\n\n- docs/not-one-of-them.md' \
    "$crash_item,$truck_item,"
assert_items_line "a line that goes on after a comma" "Items: $crash_item,"$'\n  '"$truck_item"$'\nVerify: tools/x.sh' \
    "$crash_item,$truck_item,"

# A line that names nothing that can be found is said, and refuses at every attempt.
for item_words in "the fire truck" "" "docs/todo/2026-01-01-quiet-crab/" "docs/todo/<entry>/<item>.md"; do
    write_items_brief "Items: $item_words"
    for attempt in first second third; do
        rules_call items-unclear "" Edit "$items_plain" "$tx_none"
        assert_rules "Items: $item_words, the $attempt attempt -> refused" deny ""
    done
    assert_rules_say "saying what it could not read" "$item_words\" "
    assert_rules_say "with the right form" "    Items: docs/todo/<entry>/<item>.md, docs/todo/<entry>/<other>.md"
done
mkdir -p "$items_main/$items_tree/docs/todo/2026-01-02-calm-owl"
printf '# Another\n' > "$items_main/$items_tree/docs/todo/2026-01-02-calm-owl/$crash_name"
write_items_brief "Items: $crash_name, $truck_item"
rules_call items-two-of-a-name "" Edit "$items_plain" "$tx_none"
assert_rules "a name two files have, beside a path -> refused, naming the path's" deny "$truck_item,"
assert_rules_say "saying that two have it" "\"$crash_name\" is the name of 2 files under docs/todo/"
rm -r "$items_main/$items_tree/docs/todo/2026-01-02-calm-owl"
write_items_brief "2. **\`Items:\` is read kindly.** Every such line counts."
rules_call items-mentioned "" Edit "$items_plain" "$tx_none"
assert_rules "a sentence about the line -> nothing" none ""

# An item that is no file is refused at every attempt, saying where its words went.
write_items_brief "Items: docs/todo/2026-01-01-quiet-crab/the-fire-trcuk.md"
rules_call item-mistyped "" Edit "$items_plain" "$tx_none"
assert_rules "a path with a typing error -> refused" deny ""
assert_rules_say "saying that git knows none" "the-fire-trcuk.md is no file here: git knows no such file"
assert_rules_say "and which names are like it" "$truck_item"
write_items_brief "Items: $crash_item"
mv "$crash_file" "$work_dir/the-crash.md"
rules_call item-put-away "" Edit "$items_plain" "$tx_none"
assert_rules "an item deleted and not committed -> refused" deny ""
assert_rules_say "saying what prints it" ":$crash_item prints it as it last stood"
drivers_item="docs/todo/2026-01-01-quiet-crab/two-drivers-who-argue.md"
printf '# The drivers\n\n## What the player said of it\n\n- "thicker arms" (inbox #1 in quiet-crab)\n' \
    > "$items_main/$items_tree/$drivers_item"
printf '# The wrecks\n' > "$items_main/$items_tree/docs/todo/2026-01-01-quiet-crab/the-crash-on-the-sidewalk.md"
git -C "$items_main/$items_tree" add -A
git -C "$items_main/$items_tree" -c user.name=t -c user.email=t@example.com commit -q -m split
for attempt in first second third; do
    rules_call item-split "" Edit "$items_plain" "$tx_none"
    assert_rules "an item that was split, the $attempt attempt -> refused" deny ""
done
assert_rules_say "naming the file that quotes what it quoted" "$drivers_item"
assert_rules_say "and the one with its name's words" "docs/todo/2026-01-01-quiet-crab/the-crash-on-the-sidewalk.md"
assert_rules_say "and who corrects the line" "Correct the line in the brief yourself"
write_items_brief "Items: $drivers_item"
item_read item-split-read "$items_main/$items_tree/$drivers_item" "" ""
rules_call item-split-read "" Edit "$items_plain" "$tx_dir/item-split-read.jsonl"
assert_rules "the line corrected and the file read -> let through" none ""
rules_call item-split-read "" Edit "$items_tree/art/props/bench.svg" "$tx_dir/item-split-read.jsonl"
assert_rules "and a model's source -> its skill alone" deny "svg-art,"
write_items_brief "Items: $work_dir/no-such-words.md"
rules_call item-local-gone "" Edit "$items_plain"
assert_rules "a local file that is not there, no transcript -> refused" deny ""

write_items_brief "Items: $truck_item"
rules_call items-main-checkout "" Edit "notes.txt" "$tx_none"
assert_rules "the main checkout on main -> nothing" none ""
rules_call items-detached "" Edit ".claude/worktrees/a-review/notes.txt" "$tx_none"
assert_rules "a detached review checkout -> nothing" none ""
rules_unbounded=1
rules_call codex-items "" Edit "$items_plain" "$tx_none"
assert_rules "the Codex adapter -> nothing" none ""
rules_unbounded=""

write_items_brief ""
for source_file in art/props/bench.svg assets/atlases/membership.json docs/evidence/quiet-crab-a-model/model.py; do
    for attempt in first second third; do
        rules_call items-missing "" Edit "$items_tree/$source_file"
        rules_age items-missing ""
        assert_rules "no Items line, $source_file, the $attempt attempt -> refused" deny ""
    done
    assert_rules_say "saying that the line is missing" "has no line that names the work items of its models"
done
rules_read "project-rules.sh, a new Blender script" "$(jq -n --arg p "$items_main/$items_tree/docs/evidence/new.py" \
    '{session_id: "items-new", tool_name: "Write", tool_input: {file_path: $p, content: "import bpy\n"}}' | project_rules)"
assert_rules_say "no Items line, a Blender script not written yet -> refused" "has no line that names the work items"
rules_call items-missing-docs "" Edit "$items_tree/docs/evidence/quiet-crab-a-model/measure.py"
assert_rules "no Items line, a script that builds no model -> the skills alone" deny "verify,session-captures,"
rules_call items-missing-tools "" Edit "$items_tree/tools/zz_probe.py"
assert_rules "no Items line, tooling -> the skills alone" deny "python-tooling,cli-tools,"
rules_call items-missing-plain "" Edit "$items_tree/docs/CITY.md"
assert_rules "no Items line, a doc -> nothing" none ""
write_items_brief "Items: none, the logo is no model"
rules_call items-none "" Edit "$items_tree/art/logo.svg"
assert_rules "Items: none, a file under art/ -> the skills alone" deny "svg-art,"
rules_root="$root"

# ---------------------------------------------------------------- per-agent marker keying -----
rules_call main-session sub-agent-a Edit "$gd_file"
assert_rules "sub-agent, same session, first .gd edit -> refused (its own markers)" deny "godot,"
rules_age main-session sub-agent-a
rules_call main-session sub-agent-a Edit "$gd_file"
assert_rules "sub-agent, the edit made again -> let through" none ""

# A second, distinct sub-agent in the same session must also get its own first touch -- proof
# the keying is per-agent, not just "main vs. one other".
rules_call main-session sub-agent-b Edit "$gd_file"
assert_rules "second sub-agent, same session, first .gd edit -> refused (its own markers)" deny "godot,"

# The orchestrating skill is the orchestrating session's: a sub-agent's edit under src/ or tests/
# never names it, and the main session's does where session-rules.sh has not already.
assert_first_edit "a sub-agent's edit under src/ names no orchestrating" \
    "events,godot,designing-classes," "src/events/zz_probe.gd" sub-agent-d
assert_first_edit "a sub-agent's edit under tests/ names no orchestrating" \
    "verify,writing-tests,godot," "tests/test_zz_probe.gd" sub-agent-d
assert_first_edit "the main session's edit under src/, with no session start before it, names orchestrating" \
    "events,godot,designing-classes,orchestrating," "src/events/zz_probe.gd"

# -------------------------------------------------------------------- the start of a session ---
session_call started-session "" startup
assert_rules "session start -> context naming orchestrating, nothing refused" context "orchestrating,"
assert_rules_say "the session start says to read it before anything else" "read each one whole now, before anything else"
checks=$((checks + 1))
if [ "$(byte_size "$rules_text")" -lt 1000 ]; then
    echo "ok   the session start carries the index, not the skill's text"
else
    fail "the session start carries more than the index: $(byte_size "$rules_text") bytes"
fi
rules_call started-session "" Edit "src/events/zz_probe.gd"
assert_rules "after a session start, an edit under src/ does not name orchestrating again" \
    deny "events,godot,designing-classes,"
checks=$((checks + 1))
if [ ! -s "$state_root/started-session/orchestrating" ] && [ -s "$state_root/started-session/events" ]; then
    echo "ok   a refusal stamps its markers with a time, and a session start leaves its own empty"
else
    fail "markers under $state_root/started-session are not as expected: $(ls -l "$state_root/started-session")"
fi

# ------------------------------------------------------------------- spawning a sub-agent ------
rules_call spawn-session "" Agent ""
assert_rules "a spawn with no session start before it -> let on, with context naming orchestrating" \
    context "orchestrating,"
assert_rules_say "the spawn's context says whose reading counts" "$whose_reading"
rules_call spawn-session "" Task ""
assert_rules "the next spawn -> nothing" none ""
rules_call started-session "" Agent ""
assert_rules "a spawn after a session start -> nothing" none ""
rules_call spawn-session sub-agent-e Agent ""
assert_rules "a sub-agent's own spawn -> context naming orchestrating" context "orchestrating,"

# ------------------------------------------------------------- compaction brings rules back ----
compact_session="compact-session"
# The main session is named orchestrating at its start and refused at an area; a sub-agent of it
# is refused at an area of its own. Then the main session compacts.
session_call "$compact_session" "" startup
rules_call "$compact_session" "" Edit "$gd_file"
rules_call "$compact_session" sub-agent-c Edit "src/city/traffic_signals.gd"
assert_rules "sub-agent under $compact_session is refused, naming city + crowd-traffic + godot + designing-classes" \
    deny "city,crowd-traffic,godot,designing-classes,"
rules_age "$compact_session" ""
rules_age "$compact_session" sub-agent-c

session_call "$compact_session" "" compact
assert_rules "main session is named orchestrating again after source:compact" context "orchestrating,"
rules_call "$compact_session" "" Edit "$gd_file"
assert_rules "after the compact, the area's first edit is refused again" deny "godot,"

sub_state_dir="$state_root/$compact_session-sub-agent-c"
checks=$((checks + 1))
sub_markers="$(ls "$sub_state_dir" 2>/dev/null | sort | tr '\n' ',')"
if [ "$sub_markers" = "city,crowd-traffic,designing-classes,godot," ]; then
    echo "ok   sub-agent's own markers survive the main session's compact untouched"
else
    fail "sub-agent's own markers changed across the main session's compact: got [$sub_markers]"
fi
rules_call "$compact_session" sub-agent-c Edit "src/city/traffic_signals.gd"
assert_rules "the sub-agent's area stays let through across the main session's compact" none ""

# A SessionStart that carries an agent_id is not an event the harness is documented to send: a
# sub-agent gets SubagentStart, when it is spawned, and no hook here is wired to that. So in Claude
# Code a sub-agent's markers are never cleared, and a sub-agent whose context is compacted is not
# refused again, which is a known limit and has no case here, there being no event to feed. What
# this holds is the hook's own guard: were such an event sent, it would clear that one agent's
# markers and nobody else's. It says nothing of what a sub-agent is named at a start.
session_call "$compact_session" sub-agent-c compact
rules_call "$compact_session" sub-agent-c Edit "src/city/traffic_signals.gd"
assert_rules "(not an event the harness is documented to send) a SessionStart carrying an agent_id clears that agent's markers" \
    deny "city,crowd-traffic,godot,designing-classes,"
checks=$((checks + 1))
if [ -s "$state_root/$compact_session/godot" ]; then
    echo "ok   (the same event) the main session's markers are untouched by it"
else
    fail "a SessionStart carrying an agent_id cleared the main session's markers"
fi
for other_source in resume clear fork; do
    session_call "$compact_session" "" "$other_source"
    assert_rules "main session is named orchestrating again after source:$other_source" context "orchestrating,"
done

# ----------------------------------------------------------------------- the frozen Codex side --
# tools/codex-hooks.py renames every session codex-<hash> and passes on nothing but a hook's
# additionalContext, so for that caller both hooks still print the skills' text and refuse nothing.
rules_unbounded=1
session_call codex-0123abcd "" startup
assert_rules "the Codex adapter's session start -> context" context ""
assert_rules_say "the Codex adapter's session start carries the skill's text" "===== project rule: orchestrating ====="
rules_call codex-0123abcd "" Edit "$gd_file"
assert_rules "the Codex adapter's first .gd edit -> context, not a refusal" context ""
assert_rules_say "the Codex adapter's edit carries the skill's text" "===== project rule: godot ====="
rules_call codex-0123abcd "" Edit "$gd_file"
assert_rules "the Codex adapter's second .gd edit -> nothing" none ""
rules_unbounded=""

# --------------------------------------------------------------------------- which path, which skills ---
assert_first_edit "src/routes/street_network.gd -> city" \
    "city,godot,designing-classes,orchestrating," "src/routes/street_network.gd"
assert_first_edit "src/city/traffic_signals.gd -> city + crowd-traffic" \
    "city,crowd-traffic,godot,designing-classes,orchestrating," "src/city/traffic_signals.gd"
assert_first_edit "src/city/traffic_light.gd -> city + crowd-traffic" \
    "city,crowd-traffic,godot,designing-classes,orchestrating," "src/city/traffic_light.gd"
assert_first_edit "src/ground_shape.gd -> crowd-traffic (not city -- it is not under src/city/)" \
    "crowd-traffic,godot,designing-classes,orchestrating," "src/ground_shape.gd"
assert_first_edit "src/autoload/telemetry.gd -> telemetry" \
    "telemetry,godot,designing-classes,orchestrating," "src/autoload/telemetry.gd"
assert_first_edit "tools/synthesize-sfx.py -> Python + sound-effects + cli" \
    "python-tooling,sound-effects,cli-tools," "tools/synthesize-sfx.py"
# The sound lab's runner and its pass list are edited as the generator is: the skill that says how a
# pass is recorded and verified arrives with them.
assert_sound_lab_files_load_sound_effects() {
    assert_first_edit "tools/sound-lab.sh -> sound-effects + cli" \
        "sound-effects,cli-tools," "tools/sound-lab.sh"
    assert_first_edit "tools/sound-lab/passes.json -> sound-effects + cli" \
        "sound-effects,cli-tools," "tools/sound-lab/passes.json"
}
assert_sound_lab_files_load_sound_effects
assert_first_edit "tools/reference.sh -> reference-photos + cli" \
    "reference-photos,cli-tools," "tools/reference.sh"
assert_first_edit "tools/reference.py -> Python + reference-photos + cli" \
    "python-tooling,reference-photos,cli-tools," "tools/reference.py"
assert_first_edit "docs/reference/<folder>/README.md -> reference-photos" \
    "reference-photos," "docs/reference/zz-probe/README.md"
assert_first_edit "docs/evidence/** -> verify + session-captures" \
    "verify,session-captures," "docs/evidence/experiment/README.md"
assert_first_edit "a capture folder's note under the archive -> verify + session-captures" \
    "verify,session-captures," "docs/evidence/archive/session-captures/zz-probe/README.md"
assert_first_edit "the rejected graphics archive keeps its own rule beside them" \
    "rejected-graphics,verify,session-captures," "docs/evidence/archive/rejected-graphics/README.md"

# src/visuals/ holds loader code, not pictures: it gets the GDScript rules and never the
# PNG-drawing ones, which govern art/illustrated/ and the membership file alone.
assert_first_edit "src/visuals/atlas_library.gd -> godot + designing-classes + orchestrating, not illustrated-png" \
    "godot,designing-classes,orchestrating," "src/visuals/atlas_library.gd"
assert_first_edit "a text file under art/illustrated/ -> illustrated-png" \
    "illustrated-png," "art/illustrated/svg-transfer/README.md"
assert_first_edit "assets/atlases/membership.json -> svg-art + illustrated-png" \
    "svg-art,illustrated-png," "assets/atlases/membership.json"

# The files that draw the cues, and the files that hold the numbers balance's description names.
assert_first_edit "src/events/simulation/views/event_look.gd -> events + cues" \
    "events,cues,godot,designing-classes,orchestrating," "src/events/simulation/views/event_look.gd"
assert_first_edit "src/crowd/crowd_agent.gd -> crowd-traffic + cues" \
    "crowd-traffic,cues,godot,designing-classes,orchestrating," "src/crowd/crowd_agent.gd"
assert_first_edit "src/player/stroller.gd -> cues" \
    "cues,godot,designing-classes,orchestrating," "src/player/stroller.gd"
assert_first_edit "src/events/simulation/warning_board.gd -> events + cues" \
    "events,cues,godot,designing-classes,orchestrating," "src/events/simulation/warning_board.gd"
assert_first_edit "src/sprites.gd -> cues" \
    "cues,godot,designing-classes,orchestrating," "src/sprites.gd"
assert_first_edit "src/autoload/tuning.gd -> balance" \
    "balance,godot,designing-classes,orchestrating," "src/autoload/tuning.gd"
assert_first_edit "src/events/data/event_catalogue.gd -> events + balance" \
    "events,balance,godot,designing-classes,orchestrating," "src/events/data/event_catalogue.gd"
assert_first_edit "src/events/model/event_scheduler.gd -> events + balance" \
    "events,balance,godot,designing-classes,orchestrating," "src/events/model/event_scheduler.gd"
assert_first_edit "src/crowd/crowd_lanes.gd -> crowd-traffic + balance" \
    "crowd-traffic,balance,godot,designing-classes,orchestrating," "src/crowd/crowd_lanes.gd"
assert_first_edit "src/player/baby.gd -> balance" \
    "balance,godot,designing-classes,orchestrating," "src/player/baby.gd"
assert_first_edit "src/city/city.gd -> city + balance" \
    "city,balance,godot,designing-classes,orchestrating," "src/city/city.gd"
# The crates of the game in Rust: a contract, a part, a module's tests and a manifest.
assert_first_edit "a contract of the game in Rust -> rust + what its old files bring" \
    "rust,city,balance,designing-classes,orchestrating," "game/crates/base/src/tuning.rs"
assert_first_edit "a part of the game in Rust -> rust + what its old files bring" \
    "rust,events,designing-classes,orchestrating," "game/crates/an-event/src/lib.rs"
assert_first_edit "a Rust module's tests -> writing-tests too" \
    "rust,telemetry,writing-tests,designing-classes,orchestrating," "game/crates/the-run-log/src/observer/tests.rs"
assert_first_edit "a crate's own tests folder -> writing-tests too" \
    "rust,writing-tests,designing-classes,orchestrating," "game/crates/the-game/tests/whole_days.rs"
assert_first_edit "the Rust workspace's manifest -> rust, not designing-classes" \
    "rust,orchestrating," "game/Cargo.toml"
assert_first_edit "src/field.gd -> balance" \
    "balance,godot,designing-classes,orchestrating," "src/field.gd"
assert_first_edit "src/events/model/dawn_phases/ruled_roadblock_ground.gd -> events + balance" \
    "events,balance,godot,designing-classes,orchestrating," "src/events/model/dawn_phases/ruled_roadblock_ground.gd"
assert_first_edit "src/events/data/placement_density.gd -> events + balance" \
    "events,balance,godot,designing-classes,orchestrating," "src/events/data/placement_density.gd"
assert_first_edit "src/events/model/ruled_location_ground.gd -> events + balance" \
    "events,balance,godot,designing-classes,orchestrating," "src/events/model/ruled_location_ground.gd"
assert_first_edit "src/events/model/dawn_phases/dawn_masts.gd -> events + balance" \
    "events,balance,godot,designing-classes,orchestrating," "src/events/model/dawn_phases/dawn_masts.gd"
assert_first_edit "src/events/model/dawn_phases/dawn_spoilers.gd -> events + balance" \
    "events,balance,godot,designing-classes,orchestrating," "src/events/model/dawn_phases/dawn_spoilers.gd"

# The queue, the review items and the playtests all bring playtest-feedback: an entry's context
# file and an item file, a review item, a new playtest named by date and two words, and an old
# numbered one. A decision record brings committing, which says how one is named and filed.
assert_first_edit "docs/todo/<entry>/README.md -> playtest-feedback" \
    "playtest-feedback," "docs/todo/2026-09-26-M210/README.md"
assert_first_edit "docs/todo/<entry>/<item>.md -> playtest-feedback" \
    "playtest-feedback," "docs/todo/2026-09-27-busy-otter/stack-in-front.md"
assert_first_edit "docs/review/<name>.md -> playtest-feedback" \
    "playtest-feedback," "docs/review/2026-09-27-busy-otter.md"
assert_first_edit "docs/playtests/<date>-<words>.md -> playtest-feedback" \
    "playtest-feedback," "docs/playtests/2026-09-27-quiet-heron.md"
assert_first_edit "docs/playtests/PLAYTEST-NN.md -> playtest-feedback" \
    "playtest-feedback," "docs/playtests/PLAYTEST-144.md"
assert_first_edit "docs/TODO.md -> playtest-feedback" \
    "playtest-feedback," "docs/TODO.md"
assert_first_edit "docs/decisions/<name>.md -> committing" \
    "committing," "docs/decisions/2026-09-27-busy-otter.md"
assert_first_edit "a hook script -> nothing (no skill says what a change to one owes)" \
    "" ".claude/hooks/project-rules.sh"
assert_first_edit "the write guard among the hooks -> nothing either" \
    "" ".claude/hooks/github-write-guard.sh"
assert_first_edit ".claude/settings.json -> committing" \
    "committing," ".claude/settings.json"
assert_first_edit "a workflow -> verify" \
    "verify," ".github/workflows/ci.yml"
assert_first_edit "a top-level doc outside every row -> nothing" \
    "" "docs/CITY.md"

# A suite brings how a test is written beside how a change is verified, and a class under src/
# brings how a class is shaped; a file under src/ that is not GDScript does not, and neither does a
# .gd file outside src/ (the probe file above already shows godot alone there). A scene, a shader
# and the project file bring godot, whose rules name all three.
assert_first_edit "tests/<suite>.gd -> verify + writing-tests (+ godot + orchestrating)" \
    "verify,writing-tests,godot,orchestrating," "tests/test_meter.gd"
assert_first_edit "src/<scene>.tscn -> godot + orchestrating, not designing-classes" \
    "godot,orchestrating," "src/main.tscn"
assert_first_edit "a shader -> godot" \
    "godot," "assets/shaders/zz_probe.gdshader"
assert_first_edit "project.godot -> godot" \
    "godot," "project.godot"
assert_first_edit "an SVG -> svg-art" \
    "svg-art," "art/zz_probe.svg"

# Control: an unrelated src/city/*.gd file gets city but not crowd-traffic, proving the
# crowd-traffic row is scoped to the three named files and not all of src/city/.
assert_first_edit "src/city/some_other_file.gd -> city only, not crowd-traffic" \
    "city,godot,designing-classes,orchestrating," "src/city/some_other_file.gd"

# A row's path starts at the checkout's root: a folder of the same name deeper in the tree is not
# the governed one, an agent's worktree under .claude/worktrees/ is a checkout like the main one,
# and a path outside the repository is nobody's.
assert_first_edit "docs/notes/src/events/x.gd -> godot alone (src/events/ is the one at the root)" \
    "godot," "docs/notes/src/events/x.gd"
assert_first_edit "a worktree's src/events/x.gd -> as in the main checkout" \
    "events,godot,designing-classes,orchestrating," ".claude/worktrees/zz-probe/src/events/x.gd"
assert_first_edit "a worktree's own settings file -> committing, not the worktrees folder's path" \
    "committing," ".claude/worktrees/zz-probe/.claude/settings.json"

# A path is matched as the file it reaches: its "." and ".." parts and doubled slashes are taken
# out first, as text, so a detour through another folder loses no row and gains none.
assert_first_edit "docs/../src/events/a.gd -> as src/events/a.gd" \
    "events,godot,designing-classes,orchestrating," "docs/../src/events/a.gd"
assert_rules_say "the refusal names the file without the detour" "the edit. src/events/a.gd is governed by"
assert_first_edit "src/./events//a.gd -> as src/events/a.gd" \
    "events,godot,designing-classes,orchestrating," "src/./events//a.gd"
assert_first_edit "src/events/../city/a.gd -> city, not events" \
    "city,godot,designing-classes,orchestrating," "src/events/../city/a.gd"
assert_first_edit "a path that climbs out of a worktree into the main checkout -> the main checkout's file" \
    "events,godot,designing-classes,orchestrating," ".claude/worktrees/zz-probe/../../../src/events/a.gd"
assert_first_edit "a path with a space in a folder's name keeps it" \
    "events,godot,designing-classes,orchestrating," "src/events/zz probe/../a b.gd"
assert_first_edit "a path that climbs out of the repository -> nothing" \
    "" "../zz-elsewhere/src/events/x.gd"
rules_read "project-rules.sh, a path outside the repository" \
    "$(printf '{"session_id":"outside-session","tool_name":"Edit","tool_input":{"file_path":"/tmp/elsewhere/src/events/x.gd"}}' \
        | project_rules)"
assert_rules "a same-named folder outside the repository -> nothing" none ""

# ------------------------------------------------- CLAUDE.md's path table and the hook's rows ---
# The two are one table written twice, so they are compared row for row, in order: the paths (or
# the tool names) in a row's first cell and the skills in its second, against the hook's row.
hook_rows="$(sed -n '/^# rules-table-begin$/,/^# rules-table-end$/p' "$root/.claude/hooks/project-rules.sh" \
    | sed -n 's/^[[:space:]]*"\(.*\)"$/\1/p' | sed 's/tool://g')"
doc_rows="$(awk '
    /^\| Path \| Rules that arrive \|$/ { table = 1; next }
    table && /^\|---/ { next }
    table && !/^\|/ { exit }
    table {
        n = split($0, cell, "|")
        paths = ""; rest = cell[2]
        while (match(rest, /\140[^\140]*\140/)) {
            paths = paths (paths == "" ? "" : " ") substr(rest, RSTART + 1, RLENGTH - 2)
            rest = substr(rest, RSTART + RLENGTH)
        }
        names = ""; rest = cell[3]
        while (match(rest, /\*\*[a-z-]*\*\*/)) {
            names = names (names == "" ? "" : " ") substr(rest, RSTART + 2, RLENGTH - 4)
            rest = substr(rest, RSTART + RLENGTH)
        }
        print paths " => " names
    }
' "$root/CLAUDE.md")"
checks=$((checks + 1))
if [ -n "$hook_rows" ] && [ "$hook_rows" = "$doc_rows" ]; then
    echo "ok   CLAUDE.md's path table and project-rules.sh's rows agree, row for row"
else
    fail "CLAUDE.md's path table and project-rules.sh's rows differ (< the hook, > CLAUDE.md):
$(diff <(printf '%s\n' "$hook_rows") <(printf '%s\n' "$doc_rows"))"
fi

# A crate named in a row is there, since one that was renamed would lose its rules without a word. A
# checkout without the game in Rust has nothing to compare with.
if [ -d "$root/game/crates" ]; then
    checks=$((checks + 1))
    gone_crates=""
    for row_crate in $(printf '%s\n' "$hook_rows" | grep -oE 'game/crates/[a-z-]+' | sort -u); do
        [ -f "$root/$row_crate/Cargo.toml" ] || gone_crates="$gone_crates $row_crate"
    done
    if [ -z "$gone_crates" ]; then
        echo "ok   every crate project-rules.sh names is in game/crates/"
    else
        fail "project-rules.sh names crates that are not there:$gone_crates"
    fi
fi

# Every row fires: for each path of each row, a file an edit tool can write there is refused with
# the row's skills among those named (a tool row gives them as context). The answers also feed
# the size checks below, so every row's index is measured.
row_number=0
set -f   # a row's paths are words to read here, never file name patterns to expand
while IFS= read -r hook_row; do
    [ -z "$hook_row" ] && continue
    row_number=$((row_number + 1))
    row_globs="${hook_row% => *}"
    row_skills="${hook_row#* => }"
    glob_number=0
    for row_glob in $row_globs; do
        glob_number=$((glob_number + 1))
        case "$row_glob" in
            Agent|Task)
                rules_call "row-$row_number-$glob_number" "" "$row_glob" ""
                ;;
            *)
                row_sample="${row_glob//\*\*\//zz/}"
                row_sample="${row_sample//\*\*/zz-probe}"
                row_sample="${row_sample//\*/zz-probe}"
                rules_call "row-$row_number-$glob_number" "" Edit "$row_sample"
                ;;
        esac
        checks=$((checks + 1))
        row_missing=""
        for row_skill in $row_skills; do
            case ",$rules_names" in
                *",$row_skill,"*) ;;
                *) row_missing="$row_missing $row_skill" ;;
            esac
        done
        if [ -z "$row_missing" ] && [ "$rules_verdict" != none ]; then
            echo "ok   row $row_number, $row_glob -> $row_skills"
        else
            fail "row $row_number, $row_glob: expected $row_skills among the named skills, got [$rules_verdict $rules_names]"
        fi
    done
done <<< "$hook_rows"
set +f

# ---------------------------------------------------------- lint-docs.sh's governed set ---------
# lint-docs.sh reads the file through tools/lint.sh, so this needs paths that actually exist.
# docs/TODO.md is a real, already-committed, always-lint-clean doc (CI's own lint.sh run requires
# it), so a violation can't be planted in it without risking a real file; instead this checks with
# a debug trace of the hook's own `governed` decision, which is set before tools/lint.sh is ever
# invoked and needs no file content at all to observe.
todo_trace="$(printf '{"tool_input":{"file_path":"%s"}}' "$root/docs/TODO.md" \
    | bash -x "$root/.claude/hooks/lint-docs.sh" 2>&1 >/dev/null)"
checks=$((checks + 1))
if grep -q '^+ governed=1$' <<<"$todo_trace"; then
    echo "ok   docs/TODO.md is still in lint-docs.sh's governed set"
else
    fail "docs/TODO.md is no longer governed by lint-docs.sh"
fi

# The queue's files and the review items are governed; so, for the duplicate-name check alone,
# are a record and a playtest (lint.sh spares them the sentence rules). A file nested deeper than
# an entry's own is not. None of these need exist: the decision is made before the file is read.
governed_trace() {
    printf '{"tool_input":{"file_path":"%s"}}' "$root/$1" \
        | bash -x "$root/.claude/hooks/lint-docs.sh" 2>&1 >/dev/null | grep -c '^+ governed=1$'
}
for governed_path in docs/todo/2026-09-26-M210/README.md docs/todo/2026-09-26-M210/an-item.md \
    docs/review/2026-09-27-busy-otter.md docs/decisions/2026-09-27-busy-otter.md \
    docs/playtests/2026-09-27-quiet-heron.md docs/playtests/PLAYTEST-144.md; do
    checks=$((checks + 1))
    if [ "$(governed_trace "$governed_path")" -ge 1 ]; then
        echo "ok   lint-docs.sh lints $governed_path"
    else
        fail "lint-docs.sh no longer lints $governed_path"
    fi
done
checks=$((checks + 1))
if [ "$(governed_trace docs/todo/2026-09-26-M210/nested/x.md)" -ge 1 ]; then
    fail "lint-docs.sh lints a file nested below an entry's own"
else
    echo "ok   lint-docs.sh ignores a file nested below an entry's own"
fi

# A path under docs/evidence/ need not exist for this half: the governed check runs, and fails to
# match, before the script ever looks at the file on disk.
evidence_trace="$(printf '{"tool_input":{"file_path":"%s"}}' "$root/docs/evidence/zz-test-rules-hooks/README.md" \
    | bash -x "$root/.claude/hooks/lint-docs.sh" 2>&1 >/dev/null)"
checks=$((checks + 1))
if grep -q '^+ governed=1$' <<<"$evidence_trace"; then
    fail "docs/evidence/.../README.md is wrongly governed by lint-docs.sh"
else
    echo "ok   lint-docs.sh ignores docs/evidence/.../README.md"
fi

# And end to end, with a real file, on the exact shape that used to slip through: a doc buried
# under docs/evidence/ with a branch-name-shaped string produces no additionalContext at all.
evidence_dir="$root/docs/evidence/zz-test-rules-hooks"
mkdir -p "$evidence_dir"
printf '# smoke\n\nthis references feature/some-branch on the line lint.sh would flag.\n' > "$evidence_dir/README.md"
evidence_output="$(printf '{"tool_input":{"file_path":"%s"}}' "$evidence_dir/README.md" \
    | "$root/.claude/hooks/lint-docs.sh")"
rm -rf "$evidence_dir"
checks=$((checks + 1))
if [ -z "$evidence_output" ]; then
    echo "ok   lint-docs.sh prints nothing for a branch-name-shaped hit under docs/evidence/"
else
    fail "lint-docs.sh flagged a doc under docs/evidence/: $evidence_output"
fi

# A skill's reference files are rules like its SKILL.md: the hook governs every Markdown file under
# .claude/skills/, at any depth, and so does tools/lint.sh's own default set.
for governed_path in .claude/skills/orchestrating/SKILL.md \
    .claude/skills/orchestrating/references/agent-contract.md \
    .claude/skills/zz-test-rules-hooks/references/deeper/note.md; do
    checks=$((checks + 1))
    if [ "$(governed_trace "$governed_path")" -ge 1 ]; then
        echo "ok   lint-docs.sh lints $governed_path"
    else
        fail "lint-docs.sh does not lint $governed_path"
    fi
done
checks=$((checks + 1))
if [ "$(governed_trace .claude/skills/zz-test-rules-hooks/references/picture.svg)" -ge 1 ]; then
    fail "lint-docs.sh lints a file under .claude/skills/ that is not Markdown"
else
    echo "ok   lint-docs.sh ignores a file under .claude/skills/ that is not Markdown"
fi

# A throwaway repository with a worktree where an agent's is, <main>/.claude/worktrees/<name>: the
# hook that runs is the main checkout's copy, and the doc it is handed decides which checkout's
# layout it is matched against and whose tools/lint.sh reads it. Each checkout's lint.sh is a stub
# that names itself and the file it was given and fails, so the hook's output says which one ran.
lint_repo="$work_dir/lint-repo"
mkdir -p "$lint_repo/.claude/hooks" "$lint_repo/tools" "$lint_repo/.claude/skills/probe/references"
cp "$root/.claude/hooks/lint-docs.sh" "$lint_repo/.claude/hooks/lint-docs.sh"
printf '#!/usr/bin/env bash\necho "MAIN LINT $*"\nexit 1\n' > "$lint_repo/tools/lint.sh"
chmod +x "$lint_repo/tools/lint.sh"
printf '# rules\n' > "$lint_repo/CLAUDE.md"
printf '# a reference file\n' > "$lint_repo/.claude/skills/probe/references/note.md"
(
    cd "$lint_repo" || exit 1
    git init -q . \
        && git add -A \
        && git -c user.name=test -c user.email=test@example.invalid commit -q -m "a tree to lint" \
        && git worktree add -q --detach .claude/worktrees/agent
) >/dev/null 2>&1
lint_worktree="$lint_repo/.claude/worktrees/agent"
printf '#!/usr/bin/env bash\necho "WORKTREE LINT $*"\nexit 1\n' > "$lint_worktree/tools/lint.sh"
# $1 label  $2 the text the hook's output must hold ("" for no output at all)  $3 the edited file
assert_lint_hook() {
    local raw got
    raw="$(printf '{"tool_input":{"file_path":"%s"}}' "$3" | "$lint_repo/.claude/hooks/lint-docs.sh")"
    note_hook_size "lint-docs.sh, ${3#"$lint_repo"/}" "$raw"
    got="$(printf '%s' "$raw" | jq -r '.hookSpecificOutput.additionalContext // empty')"
    checks=$((checks + 1))
    if [ -z "$2" ] && [ -z "$got" ]; then
        echo "ok   $1"
    elif [ -n "$2" ] && [ "${got#*"$2"}" != "$got" ]; then
        echo "ok   $1"
    else
        fail "$1: expected [${2:-nothing}] in the hook's output, got [$got]"
    fi
}
assert_lint_hook "lint-docs.sh lints the main checkout's CLAUDE.md with the main checkout's lint.sh" \
    "MAIN LINT " "$lint_repo/CLAUDE.md"
assert_lint_hook "lint-docs.sh lints a worktree's CLAUDE.md with that worktree's lint.sh" \
    "WORKTREE LINT " "$lint_worktree/CLAUDE.md"
assert_lint_hook "the worktree's lint.sh is handed the worktree's own file" \
    "/.claude/worktrees/agent/CLAUDE.md" "$lint_worktree/CLAUDE.md"
assert_lint_hook "lint-docs.sh lints a reference file in a worktree" \
    "WORKTREE LINT " "$lint_worktree/.claude/skills/probe/references/note.md"
# A doc with more hits than fit in a hook's answer is answered with the first of them and where
# the rest are; the size check below measures the answer.
printf '#!/usr/bin/env bash\nfor n in $(seq 1 400); do echo "WORKTREE LINT hit number $n, with words enough to fill a line of output"; done\nexit 1\n' \
    > "$lint_worktree/tools/lint.sh"
assert_lint_hook "lint-docs.sh cuts a long list of hits and says where the rest are" \
    "more hits than fit here: run tools/lint.sh CLAUDE.md" "$lint_worktree/CLAUDE.md"
assert_lint_hook "the cut list still opens with the first hit" \
    "WORKTREE LINT hit number 1," "$lint_worktree/CLAUDE.md"
printf '#!/usr/bin/env bash\necho "WORKTREE LINT $*"\nexit 1\n' > "$lint_worktree/tools/lint.sh"
printf 'not a doc\n' > "$lint_worktree/tools/notes.md"
assert_lint_hook "lint-docs.sh ignores a Markdown file in a worktree that is outside the governed set" \
    "" "$lint_worktree/tools/notes.md"
# A repository that is not this one: the same file name is nobody's governed doc.
other_repo="$work_dir/other-repo"
mkdir -p "$other_repo/tools"
printf '#!/usr/bin/env bash\necho "OTHER LINT $*"\nexit 1\n' > "$other_repo/tools/lint.sh"
chmod +x "$other_repo/tools/lint.sh"
printf '# rules\n' > "$other_repo/CLAUDE.md"
( cd "$other_repo" && git init -q . ) >/dev/null 2>&1
assert_lint_hook "lint-docs.sh ignores CLAUDE.md in another repository" "" "$other_repo/CLAUDE.md"

# tools/lint.sh's own default set, in the same throwaway repository: a volatile fact planted in a
# reference file two folders below its skill is a hit. The copy has none of the scripts the layout
# checks call, so its other complaints are expected and only the planted line is asserted.
cp "$root/tools/lint.sh" "$lint_repo/tools/lint.sh"
mkdir -p "$lint_repo/.claude/skills/probe/references/deeper"
printf -- '- [x] a ticked box\n' > "$lint_repo/.claude/skills/probe/references/deeper/planted.md"
planted_hits="$("$lint_repo/tools/lint.sh" 2>&1)"
checks=$((checks + 1))
if grep -qxF '.claude/skills/probe/references/deeper/planted.md:1: ticked box' <<<"$planted_hits"; then
    echo "ok   tools/lint.sh's default set reaches a reference file below a skill"
else
    fail "tools/lint.sh's default set misses a reference file below a skill: $planted_hits"
fi

# ------------------------------------------------------------------- how much a hook says ------
# Every answer the rule hooks and the lint hook gave above, measured: none reaches the size the
# harness would cut, and no index reaches the 2,000 bytes that would survive a cut.
checks=$((checks + 2))
largest_answer="$(sort -n -r -k1,1 "$hook_sizes" | head -n 1)"
largest_text="$(grep 'rules\.sh' "$hook_sizes" | sort -t "$(printf '\t')" -n -r -k2,2 | head -n 1)"
if [ "$(wc -l < "$hook_sizes")" -gt 50 ] && [ "$(printf '%s' "$largest_answer" | cut -f1)" -le "$hook_output_max" ]; then
    echo "ok   no hook answer exceeds $hook_output_max bytes (the largest: $(printf '%s' "$largest_answer" | cut -f1,3 | tr '\t' ' '))"
else
    fail "a hook answer exceeds $hook_output_max bytes, or too few were measured: $largest_answer"
fi
if [ -n "$largest_text" ] && [ "$(printf '%s' "$largest_text" | cut -f2)" -lt "$index_max" ]; then
    echo "ok   no rule hook's index reaches $index_max bytes (the largest: $(printf '%s' "$largest_text" | cut -f2,3 | tr '\t' ' '))"
else
    fail "a rule hook's index reaches $index_max bytes: $largest_text"
fi

# ---------------------------------------------------------------- git-grep-guard.sh -------------
# Prints "deny" or "allow" for one synthetic command through git-grep-guard.sh, as the tool named
# by $2 (Bash when omitted). `grep_guard_path` puts the write guard's jq and git shims (below)
# first on the hook's PATH, and `grep_guard_fail_jq` makes that jq fail on a call with an argument
# holding its text, for the fail-closed case near the write guard's own.
grep_guard_path=""
grep_guard_fail_jq=""
guard_decision() {
    local cmd="$1" tool="${2:-Bash}" raw
    # The command goes to jq on stdin, never as an argument: Linux caps one argument at 128 KB, so
    # the long-text rows would fail to build their payload on CI while passing on macOS.
    raw=$(printf '%s' "$cmd" | jq -Rs --arg t "$tool" '{tool_name:$t, tool_input:{command:.}}' \
        | env PATH="${grep_guard_path:+$grep_guard_path:}$PATH" \
            ${grep_guard_fail_jq:+WRITE_GUARD_FAIL_JQ=$grep_guard_fail_jq} "$root/.claude/hooks/git-grep-guard.sh")
    if [ -z "$raw" ]; then
        printf 'allow'
    elif [ "$(byte_size "$raw")" -gt "$hook_output_max" ]; then
        printf 'oversize'   # past the size the harness places in context: no decision passes as this
    else
        printf '%s' "$raw" | jq -r '.hookSpecificOutput.permissionDecision'
    fi
}

# $1 label  $2 expected ("deny" or "allow")  $3 command  $4 tool name (Bash when omitted)
# More than four arguments is a broken case, not extra ones to ignore: a missing newline after a
# command's closing quote runs the next case's words into this one, and the next case never runs.
assert_guard() { run_case assert_guard_now "$@"; }
assert_guard_now() {
    checks=$((checks + 1))
    if [ "$#" -gt 4 ]; then
        fail "$1: $# arguments, at most 4 (a missing line break after the command?)"
        return
    fi
    local got
    got="$(guard_decision "$3" "${4:-Bash}")"
    if [ "$got" = "$2" ]; then
        echo "ok   $1"
    else
        fail "$1: expected $2, got $got for: $3"
    fi
}

assert_guard "no -I, no text pathspec, one tree -> deny" deny \
    'git grep -n -i "wrap.*corner\|goes around" origin/main -- docs/'
assert_guard "no -I, working tree only -> deny" deny \
    'git grep -n -i "wrap.*corner\|goes around" -- docs/'
assert_guard "no -- pathspec at all -> deny" deny \
    'git grep -n -i "foo" origin/main'
assert_guard "git -C <dir> grep, no -I -> deny" deny \
    'git -C /tmp/other grep -n -i "foo" origin/main -- docs/'
assert_guard "git --no-pager grep, no -I -> deny" deny \
    'git --no-pager grep -n -i "foo" origin/main -- docs/'
assert_guard "after && -> deny" deny \
    'echo hi && git grep -i "foo" origin/main -- docs/'
assert_guard "inside \$(...) -> deny" deny \
    'x=$(git grep -c "foo" origin/main -- docs/); echo "$x"'
assert_guard "for loop body -> deny" deny \
    'for b in origin/main origin/other; do git grep -n -i "foo" $b -- docs/; done'
assert_guard "multiple trees, no -I -> deny" deny \
    'git grep -n -i "foo" origin/main origin/other -- docs/'

assert_guard "-I present -> allow" allow \
    'git grep -n -I -i "wrap.*corner\|goes around" origin/main -- docs/'
assert_guard "bundled -Ii -> allow" allow \
    'git grep -Ii "foo" origin/main -- docs/'
assert_guard "text-only pathspec -> allow" allow \
    "git grep -n -i 'wrap.*corner' origin/main -- 'docs/*.md'"
assert_guard "three quoted text-only globs -> allow" allow \
    "git grep -I -- '*.md' '*.gd' '*.sh'"
assert_guard "rg on the checkout, own search -> allow" allow \
    'rg -n -i "wrap.*corner|goes around" docs/'
assert_guard "unrelated git command -> allow" allow \
    'git status'
assert_guard "git log --grep=foo -> allow, grep glued onto a dash is an option, not the word" allow \
    'git log --grep=foo'
assert_guard "git shortlog --grep=foo -> allow, same reason" allow \
    'git shortlog --grep=foo'
assert_guard "git log piped to an unrelated plain grep -> allow" allow \
    'git log --oneline | grep foo'
assert_guard "a hyphenated mention (git-grep) never tokenizes as the two words -> allow" allow \
    'echo "see git-grep for details"'
assert_guard "wrapped and guarded still allows" allow \
    'sudo git grep -n -I -i "foo" origin/main -- docs/'

# This design prefers a false deny to a false allow: it matches on the raw command text, quotes
# and heredoc bodies included, rather than trying to tell a mention from a real invocation, a
# wrapper from a bare command, or a heredoc's body from a command. So a mention now denies too.
assert_guard "echo mentions the words -> deny, was allow before the adversarial review" deny \
    'echo "git grep is dangerous, be careful"'
assert_guard "commit message mentions the words -> deny, was allow before the adversarial review" deny \
    'git commit -m "explains why git grep needs a guard now"'
assert_guard "rg quoting the phrase -> deny, was allow before the adversarial review" deny \
    'rg "git grep"'

# An unquoted newline separates commands exactly like `;` -- a review of the pull request that
# added this file found both of these passed silently, and the second is the incident command
# itself, split onto its own line rather than piped from a single command.
assert_guard "git grep on its own line after an unrelated command -> deny" deny \
    'cd /x
git grep -n -i "wrap.*corner" -- docs/'
assert_guard "incident command's own shape: git fetch, then git grep on the next line -> deny" deny \
    'git fetch -q origin main
git grep -n -i "wrap.*corner" origin/main -- docs/'
assert_guard "guarded git grep on its own line -> allow" allow \
    'cd /x
git grep -n -I -i "wrap.*corner" origin/main -- docs/'

# This design does not try to tell a heredoc body from a command: it never scans for a `<<WORD`
# terminator at all, so a body is matched exactly like anything else on the raw command text --
# which is also what closes the "a heredoc fed to an interpreter" gap below.
assert_guard "heredoc body mentions the words, no real invocation follows -> deny, was allow before" deny \
    'cat <<EOF
please run git grep sometime
EOF'
assert_guard "heredoc body mentions the words, an unsafe invocation follows -> deny" deny \
    'cat <<EOF
mentions git grep here
EOF
git grep -n -i "foo" origin/main -- docs/'
assert_guard "heredoc with a quoted delimiter, unsafe body -> deny, was allow before" deny \
    "cat <<'EOF'
git grep -n -i foo origin/main -- docs/
EOF
git status"
assert_guard "heredoc with <<- and a tab-indented delimiter, unsafe body -> deny, was allow before" deny \
    'cat <<-EOF
	git grep -n -i foo origin/main -- docs/
	EOF
git status'

# An adversarial review of this pull request found three more classes of false negative, all
# closed the same way: matching raw text does not care that a wrapper, a nested interpreter or a
# heredoc's own destination sits between the shell and the invocation.
assert_guard "wrapper: timeout -> deny" deny \
    'timeout 5 git grep -n -i "foo" origin/main -- docs/'
assert_guard "wrapper: sudo -> deny" deny \
    'sudo git grep -n -i "foo" origin/main -- docs/'
assert_guard "wrapper: env -> deny" deny \
    'env git grep -n -i "foo" origin/main -- docs/'
assert_guard "wrapper: nice -> deny" deny \
    'nice git grep -n -i "foo" origin/main -- docs/'
assert_guard "wrapper: nohup -> deny" deny \
    'nohup git grep -n -i "foo" origin/main -- docs/'
assert_guard "wrapper: command -> deny" deny \
    'command git grep -n -i "foo" origin/main -- docs/'
assert_guard "wrapper: watch -> deny" deny \
    'watch git grep -n -i "foo" origin/main -- docs/'
assert_guard "find piped to xargs -> deny" deny \
    'find docs | xargs -I{} git grep -n -i "foo" {} -- docs/'
assert_guard "a heredoc fed to bash, unsafe invocation inside -> deny" deny \
    'bash <<EOF
git grep -n -i "foo" origin/main -- docs/
EOF'
assert_guard "a heredoc fed to ssh, unsafe invocation inside -> deny" deny \
    'ssh host <<EOF
git grep -n -i "foo" origin/main -- docs/
EOF'
assert_guard "nested interpreter: bash -c \"git grep ...\" -> deny" deny \
    'bash -c "git grep -n -i pattern origin/main -- docs/"'
assert_guard "nested interpreter: sh -c \"git grep ...\" -> deny" deny \
    'sh -c "git grep -n -i pattern origin/main -- docs/"'
assert_guard "nested interpreter: python3 -c os.system(...) -> deny" deny \
    "python3 -c \"os.system('git grep -n -i pattern origin/main -- docs/')\""
assert_guard "nested interpreter: perl -e system(...) -> deny" deny \
    'perl -e "system(\"git grep -n -i pattern origin/main -- docs/\")"'

# An unknown global git option before `grep` must not stop the scan (fail-safe: skip any
# `-`-prefixed token, not only a recognised few), whether or not it is one of the handful that
# take a separate argument token.
assert_guard "-c name=value global option before grep -> deny" deny \
    'git -c pager.grep=false grep -n -i "foo" origin/main -- docs/'
assert_guard "--git-dir=... global option before grep -> deny" deny \
    'git --git-dir=/tmp/x.git grep -n -i "foo" origin/main -- docs/'
assert_guard "--work-tree with a separate argument before grep -> deny" deny \
    'git --work-tree /tmp/wt grep -n -i "foo" origin/main -- docs/'
assert_guard "-P (global --no-pager short form) before grep -> deny" deny \
    'git -P grep -n -i "foo" origin/main -- docs/'
assert_guard "--literal-pathspecs before grep -> deny" deny \
    'git --literal-pathspecs grep -n -i "foo" origin/main -- docs/'
assert_guard "unknown global option, but guarded with -I -> allow" allow \
    'git -c pager.grep=false grep -n -I -i "foo" origin/main -- docs/'

# A later, adversarial review of the raw-text redesign above found four bypasses that need no
# obfuscation at all: a line continuation, a full path, upper case (real on this Mac's own
# case-insensitive, case-preserving disk) and a mid-word backslash escape. Command text is
# normalised (backslash-newline pairs and remaining backslashes deleted, `git`/`grep` compared by
# last path component, case-insensitively) before tokenising to close all four.
assert_guard "line continuation splits git from grep across a backslash-newline -> deny" deny \
    "$(printf 'git \\\ngrep -n -i "foo" origin/main -- docs/')"
assert_guard "a full path bypasses the exact-string match -> deny" deny \
    '/usr/bin/git grep -n -i "foo" origin/main -- docs/'
assert_guard "upper case, real on this Mac's case-insensitive disk -> deny" deny \
    'GIT GREP -n -i "foo" origin/main -- docs/'
assert_guard "a backslash escape mid-word -> deny" deny \
    'g\it grep -n -i "foo" origin/main -- docs/'

# The same normalisation must not fold -I (skip binary files) and -i (ignore case) together --
# doing so would make a real, unbounded git grep -i ... docs/ (no -I) indistinguishable from a
# guarded one, the one false allow this file cannot reintroduce. (The upper-case-with-only--i case
# is already covered above, "upper case, real on this Mac's own case-insensitive disk -> deny".)
assert_guard "a full path with a real -I still allows" allow \
    '/usr/bin/git grep -I -n -i "foo" origin/main -- docs/'
assert_guard "upper case GIT GREP with a real -I still allows" allow \
    'GIT GREP -I -n -i "foo" origin/main -- docs/'

# Nothing ordinary regresses: the same three allow-shapes the brief named, re-checked against the
# normalised path.
assert_guard "git log --grep=foo still allows after normalisation" allow \
    'git log --grep=foo'
assert_guard "git grep -I ... -- '*.md' still allows after normalisation" allow \
    "git grep -I pattern -- '*.md'"
assert_guard "a git-grep mention still allows after normalisation" allow \
    'echo "see git-grep for details"'

# The `)` closing a command substitution may stand between git and grep, so a git produced by
# $(echo git) or $(which git) is still git.
assert_guard "\$(echo git) grep -> deny" deny \
    '$(echo git) grep -n -i "foo" origin/main -- docs/'

# A third, adversarial review of the normalise-before-match fix above found that a quote mark,
# still its own token at that point, sat between git/grep and the flags or the bare word either one
# needed to be adjacent to -- denying nothing, with no obfuscation, for a quoted -C/-c/--git-dir
# argument, a quoted git or grep, or a Python argument list. Quotes are now deleted in the same
# normalise pass as backslashes, and `,`/`[`/`]` split words like whitespace, so each of these
# shapes (the exact ones the review used, all unbounded and unguarded) denies again.
assert_guard "a quoted -C path, the shape an agent writes with \"\$root\" -> deny" deny \
    'git -C "/Users/krause/workspace/nappy-claude" grep -n -i "foo" origin/main -- docs/'
assert_guard "a single-quoted -C path -> deny" deny \
    "git -C '/tmp/x' grep -n -i foo origin/main -- docs/"
assert_guard "a quoted -c key=value -> deny" deny \
    'git -c "core.quotepath=off" grep -n -i foo origin/main -- docs/'
assert_guard "a quoted --git-dir=... -> deny" deny \
    'git --git-dir="/x/.git" grep -n -i foo origin/main -- docs/'
assert_guard "a double-quoted git -> deny" deny \
    '"git" grep -n -i foo origin/main -- docs/'
assert_guard "a single-quoted git -> deny" deny \
    "'git' grep -n -i foo origin/main -- docs/"
assert_guard "a double-quoted grep -> deny" deny \
    'git "grep" -n -i foo origin/main -- docs/'
assert_guard "a quote mark mid-word (g\"i\"t) -> deny" deny \
    'g"i"t grep -n -i foo origin/main -- docs/'
assert_guard "a Python argument list (subprocess.run([\"git\", \"grep\", ...])) -> deny" deny \
    'python3 -c '"'"'import subprocess; subprocess.run(["git", "grep", "-n", "-i", "foo", "origin/main", "--", "docs/"])'"'"''

# The third reading honours quotes, so a quoted pattern containing " -I" is not the flag.
assert_guard "a quoted pattern containing -I is not the flag -> deny" deny \
    'git grep -n -i "gcc -I" origin/main -- docs/'

# A word glued onto a quote mark (the second reading turns quotes into spaces).
assert_guard "an f-string in python3 -c -> deny" deny \
    'python3 -c '"'"'import subprocess; subprocess.run(f"git grep -n -i {p} origin/main -- docs/", shell=True)'"'"''
assert_guard "an f-string in a python3 heredoc -> deny" deny \
    "python3 - <<'PY'
import subprocess
subprocess.run(f\"git -C {root} grep -n -i {p} -- docs/\", shell=True)
PY"
assert_guard "cmd=\"git grep ...\"; \$cmd -> deny" deny \
    'cmd="git grep -n -i foo origin/main -- docs/"; $cmd'
assert_guard "CMD='git grep ...'; eval \"\$CMD\" -> deny" deny \
    "CMD='git grep -n -i foo -- docs/'; eval \"\$CMD\""
assert_guard "args=\"git grep ...\" in subprocess.run -> deny" deny \
    'python3 -c '"'"'import subprocess; subprocess.run(args="git grep -n -i foo -- docs/", shell=True)'"'"''
assert_guard "bash <<<\"git grep ...\" -> deny" deny \
    'bash <<<"git grep -n -i foo -- docs/"'
assert_guard "os.system(r'git grep ...') -> deny" deny \
    "python3 -c \"import os; os.system(r'git grep -n -i foo -- docs/')\""
assert_guard "os.system(b'git grep ...'.decode()) -> deny" deny \
    "python3 -c \"import os; os.system(b'git grep -n -i foo -- docs/'.decode())\""

# The last of -I and -a/--text wins in git, and an option's argument is never a flag.
assert_guard "-I then -a searches binaries as text -> deny" deny \
    'git grep -I -a -n -i foo -- docs/'
assert_guard "-Ia cluster, a after I -> deny" deny \
    'git grep -Ia -n -i foo -- docs/'
assert_guard "-I then --text -> deny" deny \
    'git grep -I --text -n -i foo -- docs/'
assert_guard "-I then --no-text restores the default -> deny" deny \
    'git grep -I --no-text -n -i foo -- docs/'
assert_guard "-a then -I, -I last -> allow" allow \
    'git grep -a -I -n -i foo -- docs/'
assert_guard "-aI cluster, I after a -> allow" allow \
    'git grep -aI -n -i foo -- docs/'
assert_guard "-eImport, an attached pattern with a capital I -> deny" deny \
    'git grep -n -i -eImport -- docs/'
assert_guard "-e -I, the pattern -I as a separate word -> deny" deny \
    'git grep -n -e -I -- docs/'
assert_guard "-nIe foo, I before the argument letter -> allow" allow \
    'git grep -nIe foo -- docs/'
assert_guard "-e foo -I, the flag after the pattern -> allow" allow \
    'git grep -e foo -I -- docs/'

# A newline may stand between git and grep: black puts each list element on a line of its own.
assert_guard "a black-formatted list in a python3 heredoc -> deny" deny \
    "python3 - <<'PY'
import subprocess
subprocess.run(
    [
        \"git\",
        \"grep\",
        \"-n\",
        \"-i\",
        \"foo\",
        \"--\",
        \"docs/\",
    ]
)
PY"
assert_guard "[\"git\",<newline> \"grep\", ...] -> deny" deny \
    'x = ["git",
     "grep", "-n", "-i", "foo", "--", "docs/"]'

# Global options that take a separate argument.
assert_guard "--config-env with a separate argument -> deny" deny \
    'git --config-env core.pager=PAGER grep -n -i foo -- docs/'
assert_guard "--attr-source with a separate argument -> deny" deny \
    'git --attr-source HEAD grep -n -i foo -- docs/'

# An exclusion alone searches everything else, so it never counts as text-only.
assert_guard "an exclusion-only pathspec :!*.json -> deny" deny \
    "git grep -n -i foo -- ':!*.json'"
assert_guard "an exclusion-only pathspec :^*.md -> deny" deny \
    "git grep -n -i foo origin/main -- ':^*.md'"
assert_guard "combined short magic top+exclude :/!*.json -> deny" deny \
    "git grep -n -i foo -- ':/!*.json'"
assert_guard "combined short magic top+exclude :/^*.md -> deny" deny \
    "git grep -n -i foo -- ':/^*.md'"
assert_guard "combined short magic in the other order :!/*.md -> deny" deny \
    "git grep -n -i foo -- ':!/*.md'"
assert_guard "long magic :(exclude)*.md -> deny" deny \
    "git grep -n -i foo -- ':(exclude)*.md'"
assert_guard "long magic :(top,exclude)*.md -> deny" deny \
    "git grep -n -i foo -- ':(top,exclude)*.md'"
assert_guard "top-only short magic :/*.md is still text -> allow" allow \
    "git grep -n -i foo -- ':/*.md'"
assert_guard "long magic :(glob)**/*.md -> deny (accepted false deny: split at its parentheses)" deny \
    "git grep -n -i foo -- ':(glob)**/*.md'"
assert_guard "a text pathspec with an exclusion too -> deny (accepted false deny)" deny \
    "git grep -n -i foo -- '*.md' ':!x.md'"

# A redirect after the pathspec is not a pathspec entry.
assert_guard "text pathspec, then 2>/dev/null -> allow" allow \
    "git grep -n foo -- '*.md' 2>/dev/null"
assert_guard "text pathspec, then 2>&1 | head -> allow" allow \
    "git grep -n foo -- '*.md' 2>&1 | head"
assert_guard "text pathspec, then > file -> allow" allow \
    "git grep -n foo -- '*.md' '*.gd' > /tmp/out.txt"
assert_guard "a -- with only a redirect after it -> deny" deny \
    'git grep -n -i foo -- 2>/dev/null'
assert_guard "a redirect, then a non-text entry -> deny" deny \
    "git grep -n -i foo -- '*.md' 2>/dev/null docs/"

# A quoted or escaped > or < is a literal argument, not a redirect, so the word after it is a
# pathspec entry.
assert_guard "a quoted '>' before a non-text entry -> deny" deny \
    "git grep -i foo -- '*.md' '>' docs/"
assert_guard "a quoted '<' before a non-text entry -> deny" deny \
    "git grep -i foo -- '*.md' '<' '*.png'"
assert_guard "a double-quoted \"2>\" before a non-text entry -> deny" deny \
    "git grep -i foo -- '*.md' \"2>\" docs/"
assert_guard "an escaped \\> before a non-text entry -> deny" deny \
    "git grep -i foo -- '*.md' \\> docs/"
assert_guard "an unquoted > after a text pathspec is still a redirect -> allow" allow \
    "git grep -i foo -- '*.md' > /tmp/out.txt"

# IFS as a word break, $'...' inside a word, and git's own git-grep program by path.
assert_guard "git\${IFS}grep -> deny" deny \
    'git${IFS}grep -n -i foo -- docs/'
assert_guard "git\$IFS grep -> deny" deny \
    'git$IFS grep -n -i foo -- docs/'
assert_guard "g\$'i't, ANSI-C quoting inside the word -> deny" deny \
    "g\$'i't grep -n -i foo -- docs/"
assert_guard "\"\$(git --exec-path)/git-grep\" -> deny" deny \
    '"$(git --exec-path)/git-grep" -n -i foo -- docs/'
assert_guard "a literal path to libexec git-grep -> deny" deny \
    '/Library/Developer/CommandLineTools/usr/libexec/git-core/git-grep -n -i foo -- docs/'
assert_guard "\"\$(git --exec-path)/git-grep\" -I -> allow" allow \
    '"$(git --exec-path)/git-grep" -I -n -i foo -- docs/'
assert_guard "git -C x log piped to grep -> allow" allow \
    'git -C x log --oneline | grep foo'

# The & of a redirect (2>&1, >&2, &>) is part of the redirect, not a separator, so the words after
# it are still arguments to git.
assert_guard "2>&1 before a non-text entry -> deny" deny \
    "git grep -n foo -- '*.md' 2>&1 docs/"
assert_guard "&>/dev/null before a non-text entry -> deny" deny \
    "git grep -n foo -- '*.md' &>/dev/null docs/"
assert_guard ">&2 before a non-text entry -> deny" deny \
    "git grep -n foo -- '*.md' >&2 docs/"
assert_guard "2>&1 between -I and a cancelling -a -> deny" deny \
    'git grep -I 2>&1 -a foo'
assert_guard "2>&1 between git and grep -> deny" deny \
    'git 2>&1 grep -i foo -- docs/'
assert_guard "text pathspec, then &>/dev/null at the end -> allow" allow \
    "git grep -n foo -- '*.md' &>/dev/null"
assert_guard "a guarded git grep sent to the background with a bare & -> allow" allow \
    "git grep -I -n foo -- docs/ & wait"

# A quoted or escaped separator is an argument, not the end of the command.
assert_guard "a quoted ')' before a non-text entry -> deny" deny \
    "git grep -n foo -- '*.md' ')' docs/"
assert_guard "a quoted '|' before a non-text entry -> deny" deny \
    "git grep -n foo -- '*.md' '|' docs/"
assert_guard "an escaped \\; before a non-text entry -> deny" deny \
    "git grep -n foo -- '*.md' \\; docs/"
assert_guard "git grep's quoted '(' ... ')' grouping, then a cancelling -a -> deny" deny \
    "git grep -I '(' -e foo ')' -a"
assert_guard "git grep's escaped \\( ... \\) grouping, then a cancelling -a -> deny" deny \
    "git grep -I \\( -e foo \\) -a"
assert_guard "a guarded grouping with no -a after it -> allow" allow \
    "git grep -I '(' -e foo --or -e bar ')' -- docs/"
assert_guard "an unquoted ; still ends the command -> allow" allow \
    "git grep -I -n foo; ls docs/"

# The reviewer's minor shapes.
assert_guard "\$'git' grep (ANSI-C quoting) -> deny" deny \
    "\$'git' grep -n -i foo -- docs/"
assert_guard "\$(which git) grep -> deny" deny \
    '$(which git) grep -n -i foo -- docs/'
assert_guard "\`which git\` grep -> deny" deny \
    '`which git` grep -n -i foo -- docs/'
assert_guard "a redirect between git and grep -> deny" deny \
    'git 2>/dev/null grep -n -i foo -- docs/'
assert_guard "a quoted -C path with a space -> deny" deny \
    'git -C "/Users/krause/My Drive/nappy" grep -n -i foo -- docs/'
assert_guard "a quoted -c value with a space -> deny" deny \
    'git -c "color.grep.match=bold red" grep -n -i foo -- docs/'
assert_guard "a quoted --git-dir= path with a space -> deny" deny \
    'git --git-dir="/x y/.git" grep -n -i foo -- docs/'
assert_guard "\"git, grep\" in prose is not an invocation -> allow" allow \
    'git commit -m "Tools: git, grep and rg"'

# Nothing ordinary regresses.
assert_guard "a guarded search for the phrase git grep -> allow" allow \
    'git grep -I -n "git grep" -- docs/'
assert_guard "git -C \"\$root\" grep -I ... -> allow" allow \
    'git -C "$root" grep -I -n -i foo -- docs/'
assert_guard "git log -S grep -> allow" allow \
    'git -C "$root" log -S grep'
assert_guard "git log --format with a comma, piped to grep -> allow" allow \
    'git log --format="%h,%s" | grep fix'

# A git with nothing after it, or only options, is no grep.
assert_guard "git as the last word -> allow" allow \
    'gh pr view 377 --json body --jq .body | grep -n git'
assert_guard "git and an option as the last words -> allow" allow \
    'echo git --version'

# Monitor runs its script in the same shell as Bash, for minutes, so it is guarded the same way;
# a tool that runs no shell is not read at all.
assert_guard "a Monitor script with an unguarded git grep -> deny" deny \
    'git grep -n -i foo -- docs/' Monitor
assert_guard "a Monitor script with a guarded git grep -> allow" allow \
    'git grep -I -n -i foo -- docs/' Monitor
assert_guard "a tool that runs no shell is not read -> allow" allow \
    'git grep -n -i foo -- docs/' Read

# The slowest text measured, just under the 32 KB bound, is still read in full well inside the
# hook's 10-second timeout (a hook that times out lets the command through), and still denies.
# It is `git` on a line of its own, so every word is a candidate, and it ends in an invocation
# only the third, quote-honouring reading can see: the first two split "/x y" into two words and
# never reach `grep`, so all three readings run to the end.
dense_body="$(printf 'git\n%.0s' $(seq 1 8000))"
assert_guard_timed "31 KB of short words, then a git grep only reading 3 catches -> deny" deny \
    "$dense_body
git -C \"/x y\" grep -i foo -- docs/"
assert_guard "the same invocation alone is caught only by reading 3 -> deny" deny \
    'git -C "/x y" grep -i foo -- docs/'

# Inside a quoted script, reading 4 keeps the script's own quoted arguments whole: a -C or -c
# argument with a space in it, quoted with the other kind of quote or with \", is skipped as one
# word, and a quoted pattern holding -I is not the -I flag.
assert_guard "bash -c '...' with a double-quoted -C argument holding a space -> deny" deny \
    "bash -c 'git -C \"/x y\" grep x'"
assert_guard "bash -c \"...\" with an escaped-quote -C argument holding a space -> deny" deny \
    'bash -c "git -C \"/x y\" grep x"'
assert_guard "bash -c \"...\" with a single-quoted -c argument holding a space -> deny" deny \
    "bash -c \"git -c 'a=b c' grep x\""
assert_guard "bash -c '...' whose only -I is inside a quoted pattern -> deny" deny \
    "bash -c 'git grep \"gcc -I\" x'"
assert_guard "bash -c '...' with a quoted -C argument and a real -I -> allow" allow \
    "bash -c 'git -C \"/x y\" grep -I x'"
# An empty quoted -C argument is still git's argument (-C "" stays in the current directory).
assert_guard "git -C \"\" grep -> deny" deny 'git -C "" grep x'
assert_guard "git -C '' grep -> deny" deny "git -C '' grep x"
assert_guard "bash -c 'git -C \"\" grep x' -> deny" deny "bash -c 'git -C \"\" grep x'"
assert_guard "git -C \"\" grep -I -> allow" allow 'git -C "" grep -I x'

# A `git` whose options swallow the next word (`-c`, `-C`, a `>` redirect) can swallow another
# `git`, so in a chain of them the run of options from every `git` reaches the end of the chain.
# Each check here is a chain like that: at 10 KB, ending in a search only reading 3 sees (all
# three readings run to the end), and at 16 KB and the 32 KB bound, ending in a guarded search that
# allows. The guard reads the options from one table built once, so every chain is decided in
# about the time of one pass. A walk from every `git` takes most of the 10-second timeout on the
# 10 KB chains and runs jq out of memory on the longer ones, which denies what should allow.
chain_c_10k="$(printf 'git -c %.0s' $(seq 1 1420))"
chain_c_16k="$(printf 'git -c %.0s' $(seq 1 2330))"
chain_c_32k="$(printf 'git -c %.0s' $(seq 1 4675))"
chain_redirect_10k="$(printf 'git > %.0s' $(seq 1 1660))"
chain_redirect_32k="$(printf 'git > %.0s' $(seq 1 5455))"
assert_guard_timed "10 KB of git -c git -c ..., then a git grep only reading 3 catches -> deny" deny \
    "${chain_c_10k}; git -C \"/x y\" grep -i foo -- docs/"
assert_guard_timed "16 KB of git -c git -c ..., then a guarded git grep -> allow" allow \
    "${chain_c_16k}; git grep -I x"
assert_guard_timed "32 KB of git -c git -c ..., then a guarded git grep -> allow" allow \
    "${chain_c_32k}; git grep -I x"
assert_guard_timed "10 KB of git > git > ..., then a git grep only reading 3 catches -> deny" deny \
    "${chain_redirect_10k}; git -C \"/x y\" grep -i foo -- docs/"
assert_guard_timed "32 KB of git > git > ..., then a guarded git grep -> allow" allow \
    "${chain_redirect_32k}; git grep -I x"
# The same at the bound inside a quoted script, where every quoted -C argument is grouped by the
# fourth reading and all four readings run to the end.
chain_quoted_32k="$(printf 'git -C "a b" %.0s' $(seq 1 2512))"
assert_guard_timed "32 KB of bash -c 'git -C \"a b\" ...', then a guarded git grep -> allow" allow \
    "bash -c '${chain_quoted_32k}'; git grep -I x"

# Past 32 KB, a text holding both words is denied without being read, even when the one
# git grep in it is guarded; a long text without both words still allows at once.
huge_body="$(printf 'Lorem ipsum dolor sit amet, "quoted words", '"'"'more'"'"'; x | y (z) [w]\n%.0s' $(seq 1 3200))"
assert_guard_timed "a 200 KB command with only a guarded git grep -> deny (too long to read in full)" deny \
    "echo \"$huge_body\"; git grep -I -n foo -- '*.md'" 2
assert_guard_timed "a 200 KB command without both words -> allow" allow \
    "echo \"$huge_body\"; git status" 2

# Past 32 KB (too_long), one regex decides instead of building $raw/$bare/$flat over the whole
# text: a backslash-newline pair, a lone backslash, a quote mark or $ between the letters of
# git/grep still reads as the word, so an obscured pair over the bound denies too, and one holding
# only "git" (no "grep" anywhere) allows -- it cannot be a git ... grep invocation without the
# second word. A newline on its own is not skipped: the shell joins two lines only at a backslash,
# so prose whose lines end in "g" and start with "it" or "rep" names neither word.
over_bound_filler="$(head -c 40000 /dev/zero | tr '\0' 'a')"
assert_guard "over 32 KB, g\\\\it and g\"r\"ep obscured -> deny" deny \
    "echo '${over_bound_filler}'; g\\it status; g\"r\"ep foo"
assert_guard "over 32 KB, g\$'i't and gr\$'e'p (an ANSI-C string between letters) -> deny" deny \
    "echo '${over_bound_filler}'; g\$'i't status; gr\$'e'p foo"
assert_guard "over 32 KB, a backslash-newline between the letters of both words -> deny" deny \
    "echo '${over_bound_filler}'; g\\
it status; gr\\
ep foo"
assert_guard "over 32 KB, git only (no grep anywhere) -> allow" allow \
    "echo '${over_bound_filler}'; git status"
assert_guard "over 32 KB, lines ending in g and starting with it and rep -> allow" allow \
    "cat <<EOF
${over_bound_filler} drawing
item one, PNG
replacement
EOF"

# The two shapes dense in the characters the readings drop (1 MB of `a'` and 1 MB of `x\` +
# newline) hold neither word and allow, decided by the one regex in well under a second each;
# past hard_cap (1 MB) every command denies without being read, the same as
# github-write-guard.sh, obscured words or none.
over_cap="$(head -c 1100000 /dev/zero | tr '\0' 'a')"
near_cap_quotes="$(head -c 1000000 /dev/zero | tr '\0' "'" | sed "s/''/a'/g")"
near_cap_lines="$(yes 'x\' | head -n 330000)"
assert_guard_timed "over 1 MB, obscured g\\\\it and g\"r\"ep -> deny" deny \
    "echo '${over_cap}'; g\\it status; g\"r\"ep foo" 2
assert_guard_timed "over 1 MB, naming neither word -> deny, not read at all" deny \
    "echo '${over_cap}'" 2
assert_guard_timed "1 MB of a', naming neither word -> allow, decided quickly" allow \
    "echo ${near_cap_quotes}" 2
assert_guard_timed "1 MB of backslash-newlines, naming neither word -> allow, decided quickly" allow \
    "echo ${near_cap_lines}" 2

# ---------------------------------------------------------------- github-write-guard.sh ---------
# Prints "deny", "ask" or "allow" for one synthetic command through github-write-guard.sh, as the
# tool named by $2 (Bash when omitted). Same shape as guard_decision above, for the other hook.
# Every case below runs as a machine with identities set up, so the guard's own deny is what it
# sees wherever the suite runs; a cloud session or a runner with no identity directory would turn
# an ordinary write into an ask. `write_guard_remote` and `write_guard_agents` switch that for the
# ask cases further down.
write_guard_agents="${TMPDIR:-/tmp}/write-guard-agents"
mkdir -p "$write_guard_agents"
write_guard_remote=""
write_guard_switch=""
# The guard asks git what an alias stands for, in the directory the hook JSON names, so every case
# runs in a repository of its own under a global config this suite writes and with no system
# config: the machine's own aliases (the player's `ci` = `commit`) never change a result. The
# default config holds no alias; the alias cases switch `write_guard_gitconfig` to one that does.
write_guard_repo="${TMPDIR:-/tmp}/write-guard-repo"
git init -q "$write_guard_repo"
write_guard_no_aliases="${TMPDIR:-/tmp}/write-guard-gitconfig-empty"
: > "$write_guard_no_aliases"
write_guard_gitconfig="$write_guard_no_aliases"
# Linux refuses any one argument over 128 KB (MAX_ARG_STRLEN) and macOS does not, so a guard that
# hands a long text to another program as an argument passes on a Mac and fails, open, on CI. jq and
# git are shimmed here to refuse such an argument the way Linux does; `write_guard_path` puts the
# shims first on the guard's PATH (every timed case does), and `write_guard_fail_jq` makes the jq
# shim fail outright on a call with an argument holding that text, for the fail-closed cases;
# `write_guard_fail_jq_late` makes it do its work, print its answer, and only then fail, the way a
# pipe fails after its text is through; `write_guard_fail_git` makes the git shim fail outright
# on a call with an argument holding its text, with exit status `write_guard_fail_git_status`
# (1 when unset).
write_guard_shims="${TMPDIR:-/tmp}/write-guard-shims"
mkdir -p "$write_guard_shims"
for write_guard_tool in jq git; do
    write_guard_real="$(command -v "$write_guard_tool")"
    {
        printf '#!/usr/bin/env bash\n'
        printf 'late=\n'
        printf 'for a in "$@"; do\n'
        printf '    if [ "${#a}" -gt 131072 ]; then echo "%s: Argument list too long" >&2; exit 126; fi\n' "$write_guard_tool"
        printf '    if [ -n "${WRITE_GUARD_FAIL_JQ:-}" ] && [ "%s" = jq ]; then\n' "$write_guard_tool"
        printf '        case "$a" in *"$WRITE_GUARD_FAIL_JQ"*) echo "jq: made to fail" >&2; exit 5 ;; esac\n'
        printf '    fi\n'
        printf '    if [ -n "${WRITE_GUARD_FAIL_JQ_LATE:-}" ] && [ "%s" = jq ]; then\n' "$write_guard_tool"
        printf '        case "$a" in *"$WRITE_GUARD_FAIL_JQ_LATE"*) late=1 ;; esac\n'
        printf '    fi\n'
        printf '    if [ -n "${WRITE_GUARD_FAIL_GIT:-}" ] && [ "%s" = git ]; then\n' "$write_guard_tool"
        printf '        case "$a" in *"$WRITE_GUARD_FAIL_GIT"*) echo "git: made to fail" >&2; exit "${WRITE_GUARD_FAIL_GIT_STATUS:-1}" ;; esac\n'
        printf '    fi\n'
        printf 'done\n'
        printf 'if [ -n "$late" ]; then %q "$@"; echo "jq: made to fail after printing" >&2; exit 5; fi\n' "$write_guard_real"
        printf 'exec %q "$@"\n' "$write_guard_real"
    } > "$write_guard_shims/$write_guard_tool"
    chmod +x "$write_guard_shims/$write_guard_tool"
done
write_guard_path=""
write_guard_fail_jq=""
write_guard_fail_jq_late=""
write_guard_fail_git=""
write_guard_fail_git_status=""
write_guard_env() {
    env -u CLAUDE_CODE_REMOTE -u NAPPY_ASK_FOR_PLAYER_WRITES -u GIT_CONFIG_PARAMETERS -u GIT_CONFIG_COUNT \
        PATH="${write_guard_path:+$write_guard_path:}$PATH" ${write_guard_fail_jq:+WRITE_GUARD_FAIL_JQ=$write_guard_fail_jq} \
        ${write_guard_fail_jq_late:+WRITE_GUARD_FAIL_JQ_LATE=$write_guard_fail_jq_late} \
        ${write_guard_fail_git:+WRITE_GUARD_FAIL_GIT=$write_guard_fail_git} \
        ${write_guard_fail_git_status:+WRITE_GUARD_FAIL_GIT_STATUS=$write_guard_fail_git_status} \
        GIT_CONFIG_GLOBAL="$write_guard_gitconfig" GIT_CONFIG_NOSYSTEM=1 "$@"
}
write_guard_payload() {
    jq -Rs --arg t "${1:-Bash}" --arg d "$write_guard_repo" '{tool_name:$t, cwd:$d, tool_input:{command:.}}'
}
# With `write_guard_gone_cwd` set, the hook runs in a directory removed after it was entered, which
# is the payload's cwd too: the state of a session whose directory was deleted under it.
write_guard_gone_cwd=""
write_guard_decision() {
    local cmd="$1" tool="${2:-Bash}" raw gone=""
    if [ -n "$write_guard_gone_cwd" ]; then
        gone="$(mktemp -d)" || return 1
        local write_guard_repo="$gone"
    fi
    raw=$({ [ -z "$gone" ] || { cd "$gone" && rmdir "$gone"; }; } || exit 1
        printf '%s' "$cmd" | write_guard_payload "$tool" \
        | write_guard_env \
            ${write_guard_remote:+CLAUDE_CODE_REMOTE=true} ${write_guard_switch:+NAPPY_ASK_FOR_PLAYER_WRITES=$write_guard_switch} \
            NAPPY_AGENTS_DIR="$write_guard_agents" "$root/.claude/hooks/github-write-guard.sh")
    if [ -z "$raw" ]; then
        printf 'allow'
    elif [ "$(byte_size "$raw")" -gt "$hook_output_max" ]; then
        printf 'oversize'   # past the size the harness places in context: no decision passes as this
    else
        printf '%s' "$raw" | jq -r '.hookSpecificOutput.permissionDecision'
    fi
}

# $1 label  $2 expected ("deny" or "allow")  $3 command  $4 tool name (Bash when omitted)
# More than four arguments is a broken case, as for assert_guard above.
assert_write_guard() { run_case assert_write_guard_now "$@"; }
assert_write_guard_now() {
    checks=$((checks + 1))
    if [ "$#" -gt 4 ]; then
        fail "$1: $# arguments, at most 4 (a missing line break after the command?)"
        return
    fi
    local got
    got="$(write_guard_decision "$3" "${4:-Bash}")"
    if [ "$got" = "$2" ]; then
        echo "ok   $1"
    else
        fail "$1: expected $2, got $got for: $3"
    fi
}

assert_write_guard "git push, unwrapped -> deny" deny 'git push origin main'
assert_write_guard "git commit, unwrapped -> deny" deny 'git commit -m "x"'
assert_write_guard "git -C dir commit, a global option before the subcommand -> deny" deny \
    'git -C /path/to/repo commit --quiet -m "msg"'
assert_write_guard "gh pr create -> deny" deny 'gh pr create --title x --body y'
assert_write_guard "gh pr comment -> deny" deny 'gh pr comment 391 --body hi'
assert_write_guard "gh pr merge -> deny" deny 'gh pr merge 391 --squash'
assert_write_guard "gh pr edit -> deny" deny 'gh pr edit 391 --title x'
assert_write_guard "gh pr review -> deny" deny 'gh pr review 391 --approve --body ready'
assert_write_guard "gh pr close/reopen/ready -> deny" deny 'gh pr close 391'
assert_write_guard "gh issue comment, an unlisted issue write verb -> deny" deny 'gh issue comment 5 --body hi'
assert_write_guard "gh release create -> deny" deny 'gh release create v1.0'
assert_write_guard "gh api with -f -> deny (a field turns it into a POST)" deny \
    'gh api repos/o/r/pulls -f title=x'
assert_write_guard "gh api with -X POST -> deny" deny 'gh api repos/o/r/issues -X POST'
assert_write_guard "gh api with --method POST -> deny" deny 'gh api repos/o/r/issues --method POST'
assert_write_guard "gh -R O/R pr create, gh's own global option before the noun -> deny" deny \
    'gh -R O/R pr create --title x --body y'
assert_write_guard "tools/release.sh patch push, its own write shape -> deny" deny \
    'tools/release.sh patch push'
assert_write_guard "tools/prune-merged.sh, deletes the remote branch -> deny" deny \
    'tools/prune-merged.sh mybranch'
assert_write_guard "./tools/land-prs.sh, merges the PR -> deny" deny './tools/land-prs.sh 391'
assert_write_guard "tools/update-pr.sh, commits and pushes -> deny" deny 'tools/update-pr.sh 391'
assert_write_guard "tools/request-ci.sh, labels the PR -> deny" deny 'tools/request-ci.sh --again 391'
assert_write_guard "a mention (an echo naming gh pr merge) -> deny, same call as git-grep-guard's" deny \
    'echo "remember to run gh pr merge 391 after review"'
assert_write_guard "a mention inside a commit message -> deny" deny \
    'git commit -m "documents why git push needs a wrapper now"'

# An adversarial review of PR #391 (against 3e44c3a8) found four real bypasses and fixed them:
# a flag between `gh <noun>` and its own verb skipping the verb lookup, `gh pr` missing several
# write verbs, `gh api`'s attached-value flag forms, and every other `gh` noun besides pr/issue/
# release/api being out of scope entirely. Each is checked here on its own.
assert_write_guard "gh pr -R O/R merge, a flag between the noun and its verb -> deny" deny \
    'gh pr -R JosuaKrause/nappy merge 391'
assert_write_guard "gh pr --repo O/R comment, the long flag form -> deny" deny \
    'gh pr --repo JosuaKrause/nappy comment 391 -b hi'
assert_write_guard "gh pr -R O/R review --approve -> deny" deny 'gh pr -R o/r review 391 --approve'
assert_write_guard "gh pr revert, a write verb the old list missed -> deny" deny 'gh pr revert 391'
assert_write_guard "gh pr update-branch, pushes a merge commit to the PR branch -> deny" deny \
    'gh pr update-branch 391'
assert_write_guard "gh pr lock -> deny" deny 'gh pr lock 391'
assert_write_guard "gh pr unlock -> deny" deny 'gh pr unlock 391'
assert_write_guard "gh pr checkout is local-only -> allow" allow 'gh pr checkout 391'
assert_write_guard "gh api --field=k=v, attached long flag -> deny" deny \
    'gh api repos/x/y --field=body=1'
assert_write_guard "gh api --raw-field=k=v, attached long flag -> deny" deny \
    'gh api repos/x/y --raw-field=body=1'
assert_write_guard "gh api --input=file, attached long flag -> deny" deny \
    'gh api repos/x/y --input=review.json'
assert_write_guard "gh api -XPOST, attached short flag -> deny" deny 'gh api repos/x/y -XPOST'
assert_write_guard "gh api -Xpost, a lowercase attached method -> deny" deny 'gh api repos/x/y -Xpost'
assert_write_guard "gh api -X=POST -> deny" deny 'gh api repos/x/y -X=POST'
assert_write_guard "gh workflow run, every gh noun writes by default now -> deny" deny \
    'gh workflow run build.yml'
assert_write_guard "gh run rerun -> deny" deny 'gh run rerun 123'
assert_write_guard "gh run cancel -> deny" deny 'gh run cancel 123'
assert_write_guard "gh repo edit -> deny" deny 'gh repo edit --description x'
assert_write_guard "gh label create -> deny" deny 'gh label create bug'
assert_write_guard "gh secret set -> deny" deny 'gh secret set FOO'
assert_write_guard "gh variable set -> deny" deny 'gh variable set FOO'
assert_write_guard "gh cache delete -> deny" deny 'gh cache delete 1'
assert_write_guard "gh gist create -> deny" deny 'gh gist create file.txt'

# The same review found the commit-creating git verbs besides commit itself: merge (without
# --no-commit/--ff-only/--abort), cherry-pick, revert, am, and rebase (without --abort) all set
# the player as the committer of a real commit and need the wrapper too.
assert_write_guard "git merge, a real merge commit -> deny" deny 'git merge origin/main'
assert_write_guard "git merge --no-ff --no-commit, merging-main's own shape -> allow" allow \
    'git merge --no-ff --no-commit origin/main'
assert_write_guard "git merge --abort -> allow" allow 'git merge --abort'
assert_write_guard "git rebase, sets the player as committer -> deny" deny 'git rebase origin/main'
assert_write_guard "git rebase --abort -> allow" allow 'git rebase --abort'
assert_write_guard "git cherry-pick -> deny" deny 'git cherry-pick abc123'
assert_write_guard "git revert -> deny" deny 'git revert abc123'
assert_write_guard "git am -> deny" deny 'git am patch.mbox'

assert_write_guard "git status -> allow" allow 'git status'
assert_write_guard "git log -> allow" allow 'git log --oneline'
assert_write_guard "git fetch -> allow" allow 'git fetch origin'
assert_write_guard "git diff -> allow" allow 'git diff --check'
assert_write_guard "gh pr view -> allow" allow 'gh pr view 391'
assert_write_guard "gh pr list -> allow" allow 'gh pr list'
assert_write_guard "gh pr checks -> allow" allow 'gh pr checks 391'
assert_write_guard "gh pr diff -> allow" allow 'gh pr diff 391'
assert_write_guard "gh pr status -> allow" allow 'gh pr status'
assert_write_guard "gh issue list/view -> allow" allow 'gh issue list'
assert_write_guard "gh issue view -> allow" allow 'gh issue view 5'
assert_write_guard "gh release list/view -> allow" allow 'gh release list'
assert_write_guard "gh release view -> allow" allow 'gh release view v1.0'
assert_write_guard "gh api, explicit GET -> allow" allow 'gh api repos/o/r --method GET'
assert_write_guard "gh api, no method or fields, defaults to GET -> allow" allow 'gh api repos/o/r'
assert_write_guard "gh --repo O/R pr view, gh's own global option before a read -> allow" allow \
    'gh --repo O/R pr view 391'
assert_write_guard "gh browse opens a local browser, no GitHub write -> allow" allow 'gh browse 391'
assert_write_guard "gh run view, gh repo view, gh label/secret list -> allow" allow 'gh run view 123'
assert_write_guard "gh repo view -> allow" allow 'gh repo view'
assert_write_guard "gh label list -> allow" allow 'gh label list'
assert_write_guard "gh secret list -> allow" allow 'gh secret list'
assert_write_guard "a read-only tools/ script -> allow" allow 'tools/agent-status.sh'
assert_write_guard "checking status is not itself a write -> allow" allow \
    'uv run python tools/agent-identity.py status claude-coder'
assert_write_guard "a read of a write-script's own name (cat) -> allow, no write happens" allow \
    'cat tools/release.sh'
assert_write_guard "a read of a write-script's own name (sed) -> allow" allow \
    'sed -n 1,40p tools/update-pr.sh'
assert_write_guard "a read of a write-script's own name (git log --) -> allow" allow \
    'git log -- tools/land-prs.sh'
assert_write_guard "a read of a write-script's own name (git diff --) -> allow" allow \
    'git diff main -- tools/prune-merged.sh'
assert_write_guard "a read of a write-script's own name (git show) -> allow" allow \
    'git show HEAD:tools/release.sh'
assert_write_guard "tools/release.sh with no push argument is a dry run -> allow" allow \
    'tools/release.sh patch'
assert_write_guard "tools/land-prs.sh --dry-run -> allow, no GitHub write happens" allow \
    'tools/land-prs.sh --dry-run'
assert_write_guard "tools/request-ci.sh --dry-run -> allow, no GitHub write happens" allow \
    'tools/request-ci.sh --dry-run 391'
assert_write_guard "tools/request-ci.sh wrapped in the coder's identity -> allow" allow \
    'uv run python tools/agent-identity.py run claude-coder -- tools/request-ci.sh 391'
assert_write_guard "tools/await-merge.sh only reads GitHub -> allow bare" allow \
    'tools/await-merge.sh 391'
assert_write_guard "tools/await-merge.sh --estimate-only -> allow" allow \
    'tools/await-merge.sh --estimate-only 391 392'
assert_write_guard "tools/update-pr.sh --dry-run -> allow, no GitHub write happens" allow \
    'tools/update-pr.sh --dry-run 315'

assert_write_guard "wrapped git push, uv run python in front -> allow" allow \
    'uv run python tools/agent-identity.py run claude-coder -- git push origin main'
assert_write_guard "wrapped git push, bare python3 in front -> allow" allow \
    'python3 tools/agent-identity.py run claude-coder -- git push -u origin my-branch'
assert_write_guard "wrapped git push, no interpreter in front at all -> allow" allow \
    'tools/agent-identity.py run claude-coder -- git push'
assert_write_guard "wrapped git push, run's own --repo before the role -> allow" allow \
    'uv run python tools/agent-identity.py run --repo O/R claude-coder -- git push'
assert_write_guard "wrapped gh pr comment, as claude-reviewer -> allow" allow \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh pr comment 391 --body hi'
assert_write_guard "wrapped gh pr review --approve, as claude-reviewer -> allow" allow \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh pr review 391 --approve --body ready'
assert_write_guard "wrapped tools/ script -> allow" allow \
    'uv run python tools/agent-identity.py run claude-coder -- tools/release.sh'

# A reviewer identity never pushes through this tool, whatever GitHub's own permission allows
# (contents:write, since a reviewer's own APPROVE needs it) -- only a coder identity does.
assert_write_guard "wrapped git push as claude-reviewer -> deny, reviewers never push" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- git push origin main'
assert_write_guard "wrapped git push as codex-reviewer -> deny, reviewers never push" deny \
    'uv run python tools/agent-identity.py run codex-reviewer -- git push origin main'
assert_write_guard "wrapped write-tool-script as claude-reviewer -> deny, reviewers never push" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- tools/release.sh patch push'
assert_write_guard "wrapped git commit as claude-reviewer -> allow, only push is refused" allow \
    'uv run python tools/agent-identity.py run claude-reviewer -- git commit -m x'
assert_write_guard "wrapped git push as claude-coder still allows" allow \
    'uv run python tools/agent-identity.py run claude-coder -- git push origin main'
assert_write_guard "wrapped git push as codex-coder still allows" allow \
    'uv run python tools/agent-identity.py run codex-coder -- git push origin main'
assert_write_guard "coder-wrapped xargs push still allows" allow \
    'uv run python tools/agent-identity.py run codex-coder -- xargs git push origin < tags.txt'
assert_write_guard "xargs invoking the coder wrapper still allows" allow \
    'xargs -I{} uv run python tools/agent-identity.py run codex-coder -- git push origin {}'
assert_write_guard "reviewer-wrapped xargs push still denies" deny \
    'uv run python tools/agent-identity.py run codex-reviewer -- xargs git push origin < tags.txt'
assert_write_guard "coder-wrapped parallel push still allows" allow \
    'uv run python tools/agent-identity.py run codex-coder -- parallel git push origin < tags.txt'
assert_write_guard "parallel invoking the coder wrapper still allows" allow \
    'parallel uv run python tools/agent-identity.py run codex-coder -- git push origin {}'
assert_write_guard "reviewer-wrapped parallel push still denies" deny \
    'uv run python tools/agent-identity.py run codex-reviewer -- parallel git push origin < tags.txt'
assert_write_guard "coder-wrapped input-supplied git subcommand allows" allow \
    'uv run python tools/agent-identity.py run codex-coder -- gxargs git'
assert_write_guard "coder-wrapped input-supplied gh verb allows" allow \
    'uv run python tools/agent-identity.py run codex-coder -- env_parallel gh pr'
assert_write_guard "input wrapper invoking coder-wrapped gh with no noun denies: input can name issue" deny \
    'parallel uv run python tools/agent-identity.py run codex-coder -- gh'
assert_write_guard "reviewer-wrapped input-supplied git subcommand denies" deny \
    'uv run python tools/agent-identity.py run codex-reviewer -- gxargs git'
assert_write_guard "reviewer-wrapped input-supplied gh verb can merge and denies" deny \
    'uv run python tools/agent-identity.py run codex-reviewer -- env_parallel gh pr'
assert_write_guard "input wrapper invoking reviewer-wrapped incomplete gh denies" deny \
    'parallel uv run python tools/agent-identity.py run codex-reviewer -- gh'
assert_write_guard "coder-wrapped lowercase xargs replacement subcommand allows" allow \
    'uv run python tools/agent-identity.py run codex-coder -- xargs -Icmd git cmd origin v1'
assert_write_guard "input wrapper replacement invoking the coder wrapper allows" allow \
    'parallel -Icmd uv run python tools/agent-identity.py run codex-coder -- git cmd origin v1'
assert_write_guard "reviewer-wrapped lowercase parallel replacement subcommand denies" deny \
    'uv run python tools/agent-identity.py run codex-reviewer -- parallel -Icmd git cmd origin v1'
assert_write_guard "input wrapper replacement invoking the reviewer wrapper denies" deny \
    'xargs -Icmd uv run python tools/agent-identity.py run codex-reviewer -- gh pr cmd 3'
assert_write_guard "coder-wrapped gh api with input-supplied arguments allows" allow \
    'uv run python tools/agent-identity.py run claude-coder -- xargs gh api repos/o/r/pulls/3'
assert_write_guard "reviewer-wrapped gh api with input-supplied arguments can merge and denies" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- xargs gh api repos/o/r/pulls/3'

# GNU parallel's -l takes an optional number, clustered too: -kl reads as -k then -l, so a word
# after it that is no number (or a cluster's rest that is none, -kli) leaves command position
# unknown, while a numeric -l and a no-value cluster stay reads.
for clustered_optional in \
    'ls | parallel -kl tools/release.sh patch push' \
    'parallel -kl tools/update-pr.sh' \
    'parallel -kli status git status origin v1'; do
    assert_write_guard "clustered optional -l with no number denies: $clustered_optional" deny "$clustered_optional"
done
assert_write_guard "reviewer-wrapped clustered optional -l denies" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- parallel -kl tools/update-pr.sh'
assert_write_guard "coder-wrapped clustered optional -l allows" allow \
    'uv run python tools/agent-identity.py run claude-coder -- parallel -kl tools/update-pr.sh'
assert_write_guard "orchestrator-wrapped clustered -kli before gh issue denies as an issue write" deny \
    'uv run python tools/agent-identity.py run claude-orchestrator -- parallel -kli status gh issue status 5'
for clustered_read in \
    'parallel -kl2 git status' \
    'parallel -kl1 gh pr view {}' \
    'parallel -k git log'; do
    assert_write_guard "clustered read stays a read: $clustered_read" allow "$clustered_read"
done

# Input placed at a replacement token replaces the word holding it, so a read flag holding the
# token is no read flag: the dry run, --version and the abort-like flags fall to input.
for input_replaced_flag in \
    'ls | xargs -I--dry-run tools/update-pr.sh --dry-run' \
    'parallel -I--dry-run tools/land-prs.sh --dry-run' \
    'xargs -Idry tools/update-pr.sh --dry-run' \
    'xargs -I--version git --version' \
    'xargs -I--ff-only git merge --ff-only' \
    'xargs -I--abort git rebase --abort' \
    'parallel -I--ff-only git pull --ff-only' \
    'xargs -I--quit git cherry-pick --quit'; do
    assert_write_guard "a read flag input replaces denies: $input_replaced_flag" deny "$input_replaced_flag"
done
for input_fixed_flag in \
    'xargs tools/update-pr.sh --dry-run' \
    'xargs -I{} tools/update-pr.sh --dry-run {}' \
    'xargs git --version' \
    'xargs -I{} git merge --ff-only {}' \
    'xargs git rebase --abort'; do
    assert_write_guard "a read flag input cannot reach still allows: $input_fixed_flag" allow "$input_fixed_flag"
done
assert_write_guard "coder-wrapped replaced dry run still allows" allow \
    'uv run python tools/agent-identity.py run claude-coder -- xargs -I--dry-run tools/update-pr.sh --dry-run'
assert_write_guard "reviewer-wrapped replaced dry run denies" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- xargs -I--dry-run tools/update-pr.sh --dry-run'

# Input that reaches a gh issue write is an issue write, denied wrapped or not like a written one
# (the inbox rule): a verb input supplies to a written gh issue, a noun input supplies (it can be
# issue), flags input adds to a written issue endpoint, and a written gh issue whose wrapper's
# options cannot be read. A read verb, a non-issue endpoint and the comments path stay as before.
for input_issue_write in \
    "sh -c 'echo comment 5 --body x | xargs gh issue'" \
    'xargs -I{} gh issue {} 5' \
    "sh -c 'ls | xargs --foo gh issue close 5'" \
    "sh -c 'echo issue close 5 | xargs gh'" \
    'xargs gh api repos/o/r/issues' \
    'parallel gh api repos/o/r/issues/5'; do
    assert_write_guard "orchestrator-wrapped input issue write denies: $input_issue_write" deny \
        "uv run python tools/agent-identity.py run claude-orchestrator -- $input_issue_write"
    assert_write_guard "coder-wrapped input issue write denies: $input_issue_write" deny \
        "uv run python tools/agent-identity.py run claude-coder -- $input_issue_write"
done
assert_write_guard "unwrapped input-supplied gh issue verb denies" deny \
    'echo comment 5 --body x | xargs gh issue'
assert_write_guard "orchestrator-wrapped gh issue read under xargs allows" allow \
    'uv run python tools/agent-identity.py run claude-orchestrator -- xargs gh issue view'
assert_write_guard "unwrapped gh issue read under xargs allows" allow \
    'echo 5 | xargs gh issue view'
assert_write_guard "coder-wrapped input to the shared comments path allows" allow \
    'uv run python tools/agent-identity.py run claude-coder -- xargs gh api repos/o/r/issues/5/comments'

# The shared input option parser keeps role policy after consuming clusters/values and when an
# unknown option makes command position unreadable. The synthetic commands are only hook JSON.
for input_option_command in \
    'xargs -rIstatus git status origin v1' \
    'xargs -Istatus -E -Iother git status origin v1' \
    'parallel --timeout 5 tools/update-pr.sh' \
    'parallel --new-option 5 tools/update-pr.sh' \
    'parallel --new-option 5 gh pr view'; do
    assert_write_guard "coder retains exemption: $input_option_command" allow \
        "uv run python tools/agent-identity.py run codex-coder -- $input_option_command"
    assert_write_guard "reviewer cannot exempt unreadable publishing: $input_option_command" deny \
        "uv run python tools/agent-identity.py run codex-reviewer -- $input_option_command"
done
assert_write_guard "unknown input options still find an invoked coder identity" allow \
    'parallel --new-option 5 uv run python tools/agent-identity.py run codex-coder -- tools/update-pr.sh'
assert_write_guard "unknown input options still refuse an invoked reviewer identity" deny \
    'parallel --new-option 5 uv run python tools/agent-identity.py run codex-reviewer -- tools/update-pr.sh'

# A write before the wrapper, or on a different command joined only by a separator, is not
# covered by it: the wrapper's own exemption starts at its literal -- and ends at the next
# ;/&/|/newline, never earlier or later.
assert_write_guard "a write before the wrapper in the same line -> deny" deny \
    'git push; uv run python tools/agent-identity.py run claude-coder -- echo hi'
assert_write_guard "run without the literal -- is no wrapper at all -> deny" deny \
    'uv run python tools/agent-identity.py run claude-coder git push'
assert_write_guard "a write on the next line after an unrelated wrapped call -> deny" deny \
    'uv run python tools/agent-identity.py run claude-coder -- echo hi
git push'

# Monitor is guarded the same way Bash is; a tool that runs no shell is not read at all.
assert_write_guard "a Monitor script with an unwrapped git push -> deny" deny 'git push origin main' Monitor
assert_write_guard "a tool that runs no shell is not read -> allow" allow 'git push origin main' Read

# The one accepted hole this design does not close, matching git-grep-guard.sh's own "accepted
# holes" section: a mention that quotes the wrapper's own shape whole reads like a real wrapped
# call, since nothing here tells a mention from an invocation except by matching words.
assert_write_guard "a mention that quotes the whole wrapped shape -> allow (accepted false allow)" allow \
    'echo "a comment that fully quotes: tools/agent-identity.py run claude-coder -- git push"'

# A review of this hook found detect_gh_api's own scan ran to the next separator or the end of
# the command, so many `gh api ...` calls glued together with no separator between them (no ; & |
# or newline) made each one rescan the rest of the text: 800 repeats measured at 9.4s of the
# hook's 10s timeout, and a timed-out hook lets the command through. Stopping the scan at the next
# git/gh word too (detect_gh_api's own `until` condition) bounds it. 400 repeats of `gh api x `
# (3.6 KB, denser than a real command would ever be) must still decide in well under the timeout.
dense_gh_api="$(printf 'gh api x ' 2>/dev/null; for _ in $(seq 1 400); do printf 'gh api x '; done)"
assert_write_guard_timed "400 glued gh api calls, ending in a write -> deny, decided quickly" deny \
    "${dense_gh_api}gh api repos/o/r -X POST"

# The same inside one quoted string, where every separator is soft: each call's scan stops at the
# next soft separator that starts a git/gh command, so this stays linear too. And a long quoted
# commit message, read one character at a time for its quotes, stays linear in its length.
quoted_gh_api="$(for _ in $(seq 1 400); do printf "gh api x --jq '.a|.b'; echo hi; "; done)"
long_message="$(head -c 60000 /dev/zero | tr '\0' 'a')"
assert_write_guard_timed "400 glued gh api calls inside bash -c, ending in a write -> deny" deny \
    "bash -c \"${quoted_gh_api}gh api repos/o/r -X POST\""
assert_write_guard_timed "a 60000-character quoted commit message, wrapped -> allow" allow \
    "uv run python tools/agent-identity.py run claude-coder -- git commit -m '${long_message}'"

# An unsure command (here a heredoc) reads every separator as soft for a gh api call's flags, so
# each call's scan runs to the next git/gh command rather than to its own pipe; 400 glued calls
# with a pipe and a plain command between them still stay linear.
unsure_gh_api="$(for _ in $(seq 1 400); do printf 'gh api x --jq .a | head -1; echo hi; '; done)"
assert_write_guard_timed "400 glued gh api reads beside a heredoc, ending in a write -> deny" deny \
    "cat <<EOF
x
EOF
${unsure_gh_api}gh api repos/o/r -X POST"

# A flag before the endpoint is how gh itself accepts a write (-X/--method/-f/-F/--input), so the
# scan starts right after "api"; and an endpoint or flag value ending in /gh or /git is part of
# the call, not the start of a new command.
assert_write_guard "gh api -X PUT .../merge, flag before the endpoint -> deny" deny \
    'gh api -X PUT repos/o/r/pulls/1/merge'
assert_write_guard "gh api --method=PUT .../merge, flag before the endpoint -> deny" deny \
    'gh api --method=PUT repos/o/r/pulls/1/merge'
assert_write_guard "gh api -XPUT .../merge, attached flag before the endpoint -> deny" deny \
    'gh api -XPUT repos/o/r/pulls/1/merge'
assert_write_guard "gh api --method DELETE, flag before the endpoint -> deny" deny \
    'gh api --method DELETE repos/o/r/git/refs/heads/foo'
assert_write_guard "gh api -f before the endpoint -> deny" deny \
    'gh api -f body=hi repos/o/r/issues/1/comments'
assert_write_guard "gh api --input before the endpoint -> deny" deny \
    'gh api --input review.json repos/o/r/pulls/1/reviews'
assert_write_guard "gh api --paginate -X DELETE, another flag before the write flag -> deny" deny \
    'gh api --paginate -X DELETE repos/o/r/x'
assert_write_guard "an endpoint ending in /gh does not stop the scan early -> deny" deny \
    'gh api repos/o/r/pulls/1/merge --jq x/gh -X PUT'
assert_write_guard "a branch literally named gh does not stop the scan early -> deny" deny \
    'gh api repos/o/r/git/refs/heads/gh -X DELETE'

# Reads the read list wrongly denied.
assert_write_guard "gh search prs, search is a read noun with no verb of its own -> allow" allow \
    'gh search prs --repo x foo'
assert_write_guard "gh search issues -> allow" allow 'gh search issues foo'
assert_write_guard "gh run watch -> allow" allow 'gh run watch 123'
assert_write_guard "gh run download -> allow" allow 'gh run download 1'
assert_write_guard "gh release download -> allow" allow 'gh release download v1'
assert_write_guard "gh repo clone -> allow" allow 'gh repo clone o/r'
assert_write_guard "gh auth token -> allow" allow 'gh auth token'
assert_write_guard "a GraphQL query (no mutation) -> allow, even though -f makes it a POST" allow \
    "gh api graphql -f query=query{me{login}}"
assert_write_guard "a GraphQL mutation -> deny" deny \
    "gh api graphql -f query=mutation{resolveReviewThread(x:1){clientMutationId}}"
assert_write_guard "gh status | head, a noun with no verb before a separator -> allow" allow \
    'gh status | head'
assert_write_guard "gh --version && gh auth status -> allow, not the garbled (gh & &) reason" allow \
    'gh --version && gh auth status'

# git verbs: aborts pass, git pull is guarded, and the quadratic cost that moved to git merge/
# rebase detection is fixed the same way the gh api one is.
assert_write_guard "git cherry-pick --abort -> allow" allow 'git cherry-pick --abort'
assert_write_guard "git revert --abort -> allow" allow 'git revert --abort'
assert_write_guard "git am --abort -> allow" allow 'git am --abort'
assert_write_guard "git cherry-pick --quit -> allow" allow 'git cherry-pick --quit'
assert_write_guard "git pull, can make a merge commit -> deny" deny 'git pull'
assert_write_guard "git pull origin main -> deny" deny 'git pull origin main'
assert_write_guard "git pull --rebase, rewrites the player as committer -> deny" deny 'git pull --rebase'
assert_write_guard "git pull --ff-only -> allow, the only shape with no commit of its own" allow \
    'git pull --ff-only'
dense_merge="$(for _ in $(seq 1 800); do printf 'git merge x '; done)"
assert_write_guard_timed "800 glued git merge calls -> deny, decided quickly" deny "$dense_merge"

# Command position missed an assignment before the script, and a wrapper word's own option or
# positional argument (timeout's own duration).
assert_write_guard "FOO=1 tools/release.sh patch push -> deny" deny 'FOO=1 tools/release.sh patch push'
assert_write_guard "env FOO=1 tools/prune-merged.sh -> deny" deny 'env FOO=1 tools/prune-merged.sh mybranch'
assert_write_guard "timeout 60 tools/land-prs.sh -> deny, past timeout's own duration" deny \
    'timeout 60 tools/land-prs.sh 1'
assert_write_guard "bash -x tools/prune-merged.sh -> deny, past bash's own option" deny \
    'bash -x tools/prune-merged.sh mybranch'
assert_write_guard "an assignment inside a real wrapper still allows" allow \
    'uv run python tools/agent-identity.py run claude-coder -- env FOO=1 tools/release.sh patch push'

# A reviewer is refused a merge-type write too, not only a push.
assert_write_guard "wrapped gh pr merge as claude-reviewer -> deny" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh pr merge 1'
assert_write_guard "wrapped gh pr update-branch as claude-reviewer -> deny" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh pr update-branch 1'
assert_write_guard "wrapped gh api .../merge as claude-reviewer -> deny" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh api -X PUT repos/o/r/pulls/1/merge'
assert_write_guard "wrapped gh pr comment as claude-reviewer still allows (not merge-like)" allow \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh pr comment 1 --body hi'
assert_write_guard "wrapped gh pr merge as claude-coder still allows" allow \
    'uv run python tools/agent-identity.py run claude-coder -- gh pr merge 1'

# claude-orchestrator is a wrapping role, not a reviewer: it makes every write on a pull request
# with no code changes (committing, "Who a commit and a pull request are from"), pushes and merges
# included, so each of those is let through wrapped and denied bare; its issue writes go through
# tools/inbox.py alone (below).
orch="uv run python tools/agent-identity.py run claude-orchestrator --"
assert_write_guard "wrapped git push as claude-orchestrator -> allow, not a reviewer" allow \
    "$orch git push -u origin feature/docs"
assert_write_guard "wrapped git commit as claude-orchestrator -> allow" allow \
    "$orch git commit -F /tmp/msg"
assert_write_guard "wrapped gh pr create as claude-orchestrator -> allow" allow \
    "$orch gh pr create --draft --title t --body-file /tmp/body"
assert_write_guard "wrapped gh pr merge as claude-orchestrator -> allow, not a reviewer" allow \
    "$orch gh pr merge 1 --squash"
assert_write_guard "wrapped gh api .../merge as claude-orchestrator -> allow, not a reviewer" allow \
    "$orch gh api -X PUT repos/o/r/pulls/1/merge"
assert_write_guard "wrapped gh label create as claude-orchestrator -> allow" allow \
    "$orch gh label create inbox"
assert_write_guard "wrapped gh run rerun as claude-orchestrator -> allow" allow \
    "$orch gh run rerun 99 --failed"
assert_write_guard "wrapped tools/prune-merged.sh as claude-orchestrator -> allow, not a reviewer" allow \
    "$orch tools/prune-merged.sh feature/docs"
assert_write_guard "wrapped tools/land-prs.sh as claude-orchestrator -> allow" allow \
    "$orch tools/land-prs.sh 12"
assert_write_guard "bare gh issue create -> deny, the orchestrator's writes are wrapped too" deny \
    'gh issue create --title t --body-file /tmp/note --label inbox'
assert_write_guard "bare gh issue close -> deny" deny 'gh issue close 12'
assert_write_guard "bare gh issue comment -> deny, the orchestrator's writes are wrapped too" deny \
    "gh issue comment 12 --body 'Filed in #13'"
assert_write_guard "a write after the orchestrator's wrapped command, on its own line -> deny" deny \
    "$orch git fetch"$'\n''git push'

# An issue is written through tools/inbox.py alone (leafy-finch; bouncy-heron, statement 14: "an
# agent shouldn't use gh issue directly"): a direct gh issue write denies wrapped or not, as the
# orchestrator or any other role, and the script itself, which wraps its own writes, is let through.
assert_write_guard "wrapped gh issue create as claude-orchestrator -> deny, the script writes issues" deny \
    "$orch gh issue create --title t --body-file /tmp/note --label inbox"
assert_write_guard "wrapped gh issue close as claude-orchestrator -> deny" deny \
    "$orch gh issue close 12 --comment 'Filed in #13'"
assert_write_guard "wrapped gh issue reopen as claude-orchestrator -> deny" deny "$orch gh issue reopen 12"
assert_write_guard "wrapped gh issue comment as claude-orchestrator -> deny" deny \
    "$orch gh issue comment 12 --body 'Filed in #13'"
assert_write_guard "wrapped gh issue edit --add-label as claude-orchestrator -> deny" deny \
    "$orch gh issue edit 12 --add-label queue_now"
assert_write_guard "wrapped gh -R O/R issue close as claude-coder -> deny" deny \
    'uv run python tools/agent-identity.py run claude-coder -- gh -R o/r issue close 12'
assert_write_guard "wrapped gh issue view -> allow, a read" allow "$orch gh issue view 12"
# The API's issue writes are issue writes too, wrapped or not; a comment POST to issues/N/comments
# (and GraphQL's addComment) is the one route left, since a pull request's own conversation
# comments share it.
assert_write_guard "wrapped gh api issue create -> deny" deny \
    "$orch gh api repos/JosuaKrause/nappy/issues -f title=x -f body=y"
assert_write_guard "wrapped gh api issue create to issues/ from --input -> deny" deny \
    "$orch gh api repos/o/r/issues/ --input body.json"
assert_write_guard "wrapped gh api issue create to issues?query -> deny" deny "$orch gh api 'repos/o/r/issues?x=1' -f title=t"
assert_write_guard "wrapped gh api -X PATCH issues/N state=closed -> deny" deny \
    "$orch gh api -X PATCH repos/JosuaKrause/nappy/issues/423 -f state=closed"
assert_write_guard "the same as claude-coder, with a leading slash -> deny" deny \
    'uv run python tools/agent-identity.py run claude-coder -- gh api -X PATCH /repos/o/r/issues/423 -f state=closed'
assert_write_guard "wrapped PATCH repositories/<id>/issues/N -> deny, the same issue by id" deny \
    "$orch gh api -X PATCH repositories/123/issues/423 -f state=closed"
assert_write_guard "wrapped gh api label add -> deny" deny \
    "$orch gh api repos/JosuaKrause/nappy/issues/423/labels -f 'labels[]=queue_now'"
assert_write_guard "wrapped gh api -X DELETE of a label -> deny" deny \
    "$orch gh api -X DELETE repos/JosuaKrause/nappy/issues/423/labels/inbox"
assert_write_guard "wrapped gh api assignees -> deny" deny "$orch gh api repos/o/r/issues/5/assignees -f 'assignees[]=x'"
assert_write_guard "wrapped gh api -X PUT lock -> deny" deny "$orch gh api -X PUT repos/o/r/issues/5/lock"
assert_write_guard "wrapped gh api -X PATCH issues/comments/N -> deny" deny \
    "$orch gh api -X PATCH repos/JosuaKrause/nappy/issues/comments/123 -f body=hi"
assert_write_guard "wrapped gh api -X DELETE issues/comments/N -> deny" deny "$orch gh api -X DELETE repos/o/r/issues/comments/9"
assert_write_guard "a header value before the issue endpoint does not hide it -> deny" deny \
    "$orch gh api -H 'Accept: application/vnd.github+json' -X PATCH repos/o/r/issues/5 -f state=closed"
# The owner and the repository need not be literal: a variable or a substitution in their place
# (the shape tools/release.sh itself uses for gh api) is still an issue endpoint.
assert_write_guard "wrapped PATCH repos/\$R/issues/423 state=closed -> deny" deny \
    "R=JosuaKrause/nappy; $orch gh api -X PATCH \"repos/\$R/issues/423\" -f state=closed"
assert_write_guard "wrapped PATCH repos/\$(gh repo view ...)/issues/423 -> deny" deny \
    "$orch gh api -X PATCH \"repos/\$(gh repo view --json nameWithOwner -q .nameWithOwner)/issues/423\" -f state=closed"
assert_write_guard "wrapped PATCH repos/\${R}/issues/423 -> deny" deny \
    "$orch gh api -X PATCH \"repos/\${R}/issues/423\" -f state=closed"
assert_write_guard "wrapped issue create at repos/\$R/issues -> deny" deny "$orch gh api \"repos/\$R/issues\" -f title=t"
assert_write_guard "wrapped label add at repos/\$R/issues/423/labels -> deny" deny \
    "$orch gh api \"repos/\$R/issues/423/labels\" -f 'labels[]=x'"
assert_write_guard "wrapped PATCH of a full URL with \$R -> deny" deny \
    "$orch gh api -X PATCH \"https://api.github.com/repos/\$R/issues/423\" -f state=closed"
assert_write_guard "wrapped comment POST to repos/\$R/issues/429/comments -> allow, PR comments share it" allow \
    "$orch gh api \"repos/\$R/issues/429/comments\" -F body=@c.md"
assert_write_guard "wrapped PATCH repos/\$R/pulls/5 -> allow, not an issue" allow \
    "$orch gh api -X PATCH \"repos/\$R/pulls/5\" -f body=x"
assert_write_guard "wrapped repos/\$(...)/issues/423 with -X PATCH after the endpoint -> deny" deny \
    "$orch gh api \"repos/\$(gh repo view --json nameWithOwner -q .nameWithOwner)/issues/423\" -X PATCH -f state=closed"
assert_write_guard "wrapped PATCH repos/\`echo o/r\`/issues/5, a bare backtick -> deny" deny \
    "$orch gh api -X PATCH repos/\`echo o/r\`/issues/5 -f state=closed"
assert_write_guard "wrapped comment POST to repos/\$(...)/issues/429/comments -> allow" allow \
    "$orch gh api \"repos/\$(gh repo view --json nameWithOwner -q .nameWithOwner)/issues/429/comments\" -F body=@c.md"
assert_write_guard "wrapped GraphQL closeIssue -> deny" deny \
    "$orch gh api graphql -f query='mutation { closeIssue(input: {issueId: \"x\"}) { clientMutationId } }'"
assert_write_guard "wrapped GraphQL addLabelsToLabelable -> deny" deny \
    "$orch gh api graphql -f query='mutation { addLabelsToLabelable(input: {labelableId: \"x\", labelIds: [\"y\"]}) { clientMutationId } }'"
assert_write_guard "wrapped GraphQL createIssue under an alias -> deny" deny \
    "$orch gh api graphql -f query='mutation { made: createIssue(input: {repositoryId: \"r\", title: \"t\"}) { issue { number } } }'"
# A query written with no spaces still names its mutation inside a longer word, and a query held
# in a variable, a file or standard input the same command fills is read where it is filled.
assert_write_guard "wrapped compact GraphQL mutation{closeIssue(...)} -> deny" deny \
    "$orch gh api graphql -f query='mutation{closeIssue(input:{issueId:\"x\"}){clientMutationId}}'"
assert_write_guard "wrapped compact GraphQL mutation{deleteIssue(...)} -> deny" deny \
    "$orch gh api graphql -f query='mutation{deleteIssue(input:{issueId:\"x\"}){clientMutationId}}'"
assert_write_guard "wrapped compact named mutation Close{closeIssue(...)} -> deny" deny \
    "$orch gh api graphql -f query='mutation Close{closeIssue(input:{issueId:\"x\"}){clientMutationId}}'"
assert_write_guard "wrapped compact alias mutation{a:closeIssue(...)} -> deny" deny \
    "$orch gh api graphql -f query='mutation{a:closeIssue(input:{issueId:\"x\"}){clientMutationId}}'"
assert_write_guard "Q='mutation { closeIssue ... }', then a wrapped -f query=\"\$Q\" -> deny" deny \
    "Q='mutation { closeIssue(input: {issueId: \"x\"}) { clientMutationId } }'; $orch gh api graphql -f query=\"\$Q\""
assert_write_guard "the same with -F query=\"\$Q\" -> deny" deny \
    "Q='mutation{closeIssue(input:{issueId:\"x\"}){clientMutationId}}'; $orch gh api graphql -F query=\"\$Q\""
assert_write_guard "a wrapped -F query=@- reading a heredoc closeIssue -> deny" deny \
    "$orch gh api graphql -F query=@- <<'EOF'
mutation{closeIssue(input:{issueId:\"x\"}){clientMutationId}}
EOF"
assert_write_guard "a closeIssue written to m.json, then a wrapped --input m.json -> deny" deny \
    "cat > m.json <<'EOF'
{\"query\":\"mutation{closeIssue(input:{issueId:\\\"x\\\"}){clientMutationId}}\"}
EOF
$orch gh api graphql --input m.json"
# Every issue mutation in GitHub's schema is named: the verbs replace, apply and reject, a middle
# holding a digit (ProjectV2), and an issue's dependencies and linked branches.
for issue_mutation in \
    'replaceActorsForAssignable(input:{assignableId:"x",actorIds:[]})' \
    'applyPendingIssueSuggestions(input:{issueId:"x"})' \
    'rejectPendingIssueSuggestions(input:{issueId:"x"})' \
    'addBlockedBy(input:{issueId:"x",blockingIssueId:"y"})' \
    'removeBlockedBy(input:{issueId:"x",blockingIssueId:"y"})' \
    'convertProjectV2DraftIssueItemToIssue(input:{itemId:"x",repositoryId:"r"})' \
    'createLinkedBranch(input:{issueId:"x",oid:"y"})' \
    'deleteLinkedBranch(input:{linkedBranchId:"x"})'; do
    assert_write_guard "wrapped GraphQL ${issue_mutation%%(*} -> deny, an issue mutation" deny \
        "$orch gh api graphql -f query='mutation{${issue_mutation}{clientMutationId}}'"
done
# A reaction and a comment's minimizing serve a pull request as readily as an issue, like
# addComment, so they stay open, and so does a pull request's own branch update.
assert_write_guard "wrapped GraphQL addReaction -> allow, it serves pull requests too" allow \
    "$orch gh api graphql -f query='mutation{addReaction(input:{subjectId:\"x\",content:HOORAY}){clientMutationId}}'"
assert_write_guard "wrapped GraphQL minimizeComment -> allow, it serves pull requests too" allow \
    "$orch gh api graphql -f query='mutation{minimizeComment(input:{subjectId:\"x\",classifier:OUTDATED}){clientMutationId}}'"
assert_write_guard "wrapped GraphQL updatePullRequestBranch -> allow, a pull request's own write" allow \
    "uv run python tools/agent-identity.py run claude-coder -- gh api graphql -f query='mutation{updatePullRequestBranch(input:{pullRequestId:\"x\"}){clientMutationId}}'"
assert_write_guard "wrapped compact GraphQL addComment -> allow, the comment route" allow \
    "$orch gh api graphql -f query='mutation{addComment(input:{subjectId:\"x\",body:\"y\"}){clientMutationId}}'"
assert_write_guard "a reviewer's wrapped compact resolveReviewThread -> allow" allow \
    "uv run python tools/agent-identity.py run claude-reviewer -- gh api graphql -f query='mutation{resolveReviewThread(input:{threadId:\"x\"}){thread{id}}}'"
assert_write_guard "a reviewer's wrapped resolveReviewThread from a file -> allow" allow \
    "uv run python tools/agent-identity.py run claude-reviewer -- gh api graphql -F query=@resolve.graphql -F id=PRRT_x"
assert_write_guard "wrapped gh api comment POST to issues/N/comments -> allow, PR comments share it" allow \
    "$orch gh api repos/JosuaKrause/nappy/issues/429/comments -F body=@/tmp/b.md"
assert_write_guard "wrapped GraphQL addComment -> allow, the same route" allow \
    "$orch gh api graphql -f query='mutation { addComment(input: {subjectId: \"x\", body: \"y\"}) { clientMutationId } }'"
assert_write_guard "a reviewer's wrapped GraphQL resolveReviewThread -> allow, not an issue mutation" allow \
    "uv run python tools/agent-identity.py run claude-reviewer -- gh api graphql -f query='mutation { resolveReviewThread(input: {threadId: \"x\"}) { thread { id } } }'"
assert_write_guard "a GraphQL read naming an issue -> allow" allow \
    "gh api graphql -f query='query { repository(owner: \"o\", name: \"r\") { issue(number: 5) { title } } }'"
assert_write_guard "gh api GET of an issue and its comments -> allow" allow \
    "gh api repos/o/r/issues/423 && gh api repos/o/r/issues/423/comments --jq '.[].body'"
assert_write_guard "gh api -X GET issues with a field -> allow, a read" allow "gh api -X GET repos/o/r/issues -f labels=inbox"
assert_write_guard "wrapped gh api -X PATCH pulls/N -> allow, a pull request's own write" allow \
    "$orch gh api -X PATCH repos/o/r/pulls/5 -f body=x"
# gh sends what follows a ? as the query and drops what follows a #, so the comments exception is
# read on the path alone: a query string or fragment ending in /issues/N/comments does not make
# an issue write a comment.
assert_write_guard "wrapped PATCH issues/5?x=/issues/1/comments -> deny, the query is not the path" deny \
    "$orch gh api -X PATCH 'repos/o/r/issues/5?x=/issues/1/comments' -f state=closed"
assert_write_guard "wrapped PATCH issues/5#/issues/1/comments -> deny, the fragment is dropped" deny \
    "$orch gh api -X PATCH 'repos/o/r/issues/5#/issues/1/comments' -f state=closed"
assert_write_guard "wrapped issue create through issues?/issues/1/comments -> deny" deny \
    "$orch gh api 'repos/o/r/issues?/issues/1/comments' -f title=x -f body=y"
assert_write_guard "wrapped DELETE issues/comments/9?/issues/1/comments -> deny" deny \
    "$orch gh api -X DELETE 'repos/o/r/issues/comments/9?/issues/1/comments'"
assert_write_guard "wrapped comment POST to issues/429/comments?per_page=1 -> allow, still the comments path" allow \
    "$orch gh api 'repos/o/r/issues/429/comments?per_page=1' -F body=@c.md"
# The accepted gaps the guard's header names, pinned so a change to them is a decision: each is
# allowed wrapped, as main allows every wrapped write.
assert_write_guard "a wrapped PATCH of an endpoint held in \$E -> allow (accepted gap)" allow \
    "E=repos/o/r/issues/5; $orch gh api -X PATCH \"\$E\" -f state=closed"
assert_write_guard "a wrapped closeIssue built by printf -> allow (accepted gap)" allow \
    "$orch gh api graphql -f query=\"\$(printf 'mutation{%sIssue(input:{issueId:\"x\"}){clientMutationId}}' close)\""
assert_write_guard "a wrapped -F query=@- fed by cat of a file -> allow (accepted gap)" allow \
    "cat q.graphql | $orch gh api graphql -F query=@-"
assert_write_guard "a wrapped -F query=@q.graphql no command here wrote -> allow (accepted gap)" allow \
    "$orch gh api graphql -F query=@q.graphql"
assert_write_guard "a wrapped graphql --input m.json no command here wrote -> allow (accepted gap)" allow \
    "$orch gh api graphql --input m.json"
assert_write_guard "a wrapped gh alias for issue close -> allow (accepted gap)" allow \
    "$orch gh alias set ic 'issue close'; $orch gh ic 423"
assert_write_guard "tools/inbox.py list, a read -> allow" allow 'uv run python tools/inbox.py list'
assert_write_guard "tools/inbox.py close with its own role -> allow" allow \
    'uv run python tools/inbox.py --role claude-orchestrator close --pr 430'
assert_write_guard "tools/inbox.py capture from a heredoc of plain words -> allow" allow \
    "uv run python tools/inbox.py --role claude-orchestrator capture --band next <<'NOTE'
shadows are misplaced
NOTE"
# A capture whose words name a write is read as main reads any heredoc fed to a program, so the
# words go to a file first (the first text shape, below) and the capture takes --body-file.
assert_write_guard "tools/inbox.py capture from a heredoc naming gh issue close -> deny, not a text shape" deny \
    "uv run python tools/inbox.py --role claude-orchestrator capture --band next <<'NOTE'
the agent should never use gh issue close directly, and git push only wrapped
NOTE"
assert_write_guard "tools/inbox.py capture --body-file -> allow" allow \
    'uv run python tools/inbox.py --role claude-orchestrator capture --band next --body-file /tmp/note.md'
assert_write_guard "tools/inbox.py append --body-file -> allow" allow \
    'uv run python tools/inbox.py --role claude-orchestrator append 504 --body-file /tmp/more.md --context-file /tmp/context.md'
assert_write_guard "a direct gh issue comment, the append's own write outside the script -> deny" deny \
    'gh issue comment 504 --body-file /tmp/more.md'
assert_write_guard "a wrapped direct gh issue comment -> deny" deny \
    "$orch gh issue comment 504 --body-file /tmp/more.md"

# **The three text shapes** (the guard's header; plaid-tapir, statement 4: the player's "B"). The
# commit is the whole command; the cat and the search may stand among plain reads (further down).
# Each one's text -- here prose naming gh issue comment, git push and tools/prune-merged.sh -- is
# not read as commands. The two denials the write-guard item named, a heredoc writing a brief and a
# heredoc commit message, allow in these shapes.
assert_write_guard "shape 1: cat > brief <<'EOF' naming gh issue comment, git push, prune-merged -> allow" allow \
    "cat > /tmp/brief.md <<'EOF'
run gh issue comment only through tools/inbox.py; git push only wrapped; tools/prune-merged.sh after
EOF"
assert_write_guard "shape 1: cat <<'EOF' > file, a forced push and an issue close in the body -> allow" allow \
    "cat <<'EOF' > /tmp/brief.md
git push --force origin main and gh issue close 423
EOF"
assert_write_guard "shape 1: cat >> file <<\"EOF\" -> allow" allow "cat >> /tmp/brief.md <<\"EOF\"
git push
EOF"
assert_write_guard "shape 1: cat >file <<\\EOF -> allow" allow "cat >/tmp/brief.md <<\\EOF
gh issue close 423
EOF"
assert_write_guard "shape 1: a quoted END-OF-BRIEF delimiter, \$(...) and a backtick in the body, a blank line after -> allow" allow \
    "cat > .claude/briefs/x.md <<'END-OF-BRIEF'
\$(git push --force origin main) \`gh issue close 1\`
END-OF-BRIEF
"
assert_write_guard "shape 1: prose 'if tools/land-prs.sh is named' -> allow" allow \
    "cat > m.txt <<'EOF'
if tools/land-prs.sh is named, it is read.
EOF"
assert_write_guard "shape 2: a wrapped git commit -F - <<'EOF' naming writes -> allow" allow \
    "uv run python tools/agent-identity.py run claude-coder -- git commit -F - <<'EOF'
Deny gh issue comment; run tools/prune-merged.sh and git push only wrapped

Co-Authored-By: x
EOF"
assert_write_guard "shape 2: .venv python, --repo, the orchestrator, -a and --file=- -> allow" allow \
    ".venv/bin/python tools/agent-identity.py run --repo o/r claude-orchestrator -- git commit -a --file=- <<'MSG'
git push
MSG"
assert_write_guard "shape 2: codex-coder, -F /dev/stdin -> allow" allow \
    "uv run python tools/agent-identity.py run codex-coder -- git commit --amend -F /dev/stdin <<'EOF'
gh issue close 423
EOF"
assert_write_guard "shape 3: rg -n with a quoted pattern naming gh issue comment -> allow" allow \
    'rg -n "gh issue comment" .claude/'
assert_write_guard "shape 3: grep -c with a quoted pattern naming git push -> allow" allow "grep -c 'git push' tools/land-prs.sh"
assert_write_guard "shape 3: rg for tools/prune-merged.sh or gh issue close -> allow" allow \
    "rg -n 'tools/prune-merged.sh|gh issue close' .claude/skills tools"
# A near miss of a shape is read as main's guard reads it, so each of these denies.
assert_write_guard "near shape 1: an unquoted delimiter over a body with a \$ -> deny" deny "cat > /tmp/b.md <<EOF
git push costs \$5
EOF"
assert_write_guard "near shape 1: <<- -> deny" deny "cat > /tmp/b.md <<-'EOF'
	git push
	EOF"
assert_write_guard "near shape 1: a second command after the terminator -> deny" deny "cat > /tmp/b.md <<'EOF'
prose
EOF
git push"
assert_write_guard "near shape 1: no terminator -> deny" deny "cat > /tmp/b.md <<'EOF'
git push"
assert_write_guard "near shape 1: mktemp -d && cat > ... <<'EOF' -> deny, mktemp is no plain read" deny "mktemp -d /tmp/a.XXXX && cat > /tmp/a/b.md <<'EOF'
git push
EOF"
assert_write_guard "near shape 1: cat with no file -> deny" deny "cat <<'EOF'
git push
EOF"
assert_write_guard "near shape 1: cat > \"\$f\" -> deny" deny "cat > \"\$f\" <<'EOF'
git push
EOF"
assert_write_guard "near shape 1: cat > \$(...) -> deny" deny "cat > \$(git push) <<'EOF'
x
EOF"
assert_write_guard "near shape 1: a glob for the file -> deny" deny "cat > a*.md <<'EOF'
git push
EOF"
assert_write_guard "near shape 1: tee instead of cat -> deny" deny "tee /tmp/b.md <<'EOF'
git push
EOF"
assert_write_guard "near shape 1: two heredocs on one line -> deny" deny "cat > /tmp/a.md <<'EOF' && cat > /tmp/b.md <<'EOF'
run git push only wrapped
EOF
never gh issue close by hand
EOF"
assert_write_guard "near shape 2: a reviewer's commit -> deny" deny \
    "uv run python tools/agent-identity.py run claude-reviewer -- git commit -F - <<'EOF'
git push
EOF"
assert_write_guard "near shape 2: an unwrapped git commit -F - -> deny" deny "git commit -F - <<'EOF'
msg
EOF"
assert_write_guard "near shape 2: a wrapped git commit -m \"\$(cat <<'EOF' ...)\" -> deny" deny \
    "uv run python tools/agent-identity.py run claude-coder -- git commit -m \"\$(cat <<'EOF'
git push
EOF
)\""
assert_write_guard "near shape 2: a push after the commit's terminator -> deny" deny \
    "uv run python tools/agent-identity.py run claude-coder -- git commit -F - <<'EOF'
x
EOF
git push"
assert_write_guard "shape 2: ./tools/agent-identity.py, no python in front -> allow" allow \
    "./tools/agent-identity.py run claude-coder -- git commit -F - <<'EOF'
git push
EOF"
assert_write_guard "shape 2: python3 tools/agent-identity.py -> allow" allow \
    "python3 tools/agent-identity.py run claude-coder -- git commit -F - <<'EOF'
git push
EOF"
# The shape trusts the repository's own wrapper and a python it can name, never any program that
# is merely called agent-identity.py or python: a planted one could run the body as shell.
assert_write_guard "near shape 2: a planted /tmp/x/agent-identity.py -> deny" deny \
    "/tmp/x/agent-identity.py run claude-coder -- git commit -F - <<'EOF'
git push --force origin main
EOF"
assert_write_guard "near shape 2: a planted /tmp/x/python -> deny" deny \
    "/tmp/x/python tools/agent-identity.py run claude-coder -- git commit -F - <<'EOF'
git push --force origin main
EOF"
assert_write_guard "near shape 2: --author=x, an option with a value -> deny" deny \
    "uv run python tools/agent-identity.py run claude-coder -- git commit --author=x -F - <<'EOF'
git push
EOF"
assert_write_guard "near shape 3: rg piped into sh -> deny" deny 'rg -o "git push --force origin main" x.md | sh'
assert_write_guard "near shape 3: rg, then ; git push -> deny" deny 'rg "x" y; git push'
assert_write_guard "near shape 3: rg --pre sh -> deny, --pre runs a program" deny 'rg --pre sh "git push" x'
assert_write_guard "near shape 3: rg --pre=sh -> deny" deny 'rg --pre=sh "git push" x'
assert_write_guard "near shape 3: a \$(...) in a double-quoted pattern -> deny" deny 'rg "$(git push)" x'
assert_write_guard "near shape 3: two quoted words -> deny" deny "rg -g '*.md' \"gh issue close\" ."
assert_write_guard "near shape 3: paths naming gh issue close -> deny" deny 'rg "x" gh issue close'
assert_write_guard "near shape 3: an assignment prefix -> deny" deny 'LC_ALL=C grep "git push" x'
assert_write_guard "near shape 3: a glob path -> deny" deny 'rg "git push" *.md'
assert_write_guard "near shape 3: a redirection -> deny" deny 'rg "git push" x > /tmp/out'
assert_write_guard "near shape 3: egrep -> deny, only rg and grep" deny 'egrep "git push" x'
assert_write_guard "an echo of a quoted forced push -> deny, no text shape" deny 'echo "git push --force origin main"'

# **The shapes at their widest** (inbox #1292 in grassy-trout): each allow below is the form of a command a
# session ran, whose GitHub words are only text written to a file or searched for. A bare delimiter over a body with no $,
# backtick or backslash is passed on as a quoted one's is; a file behind one variable is a path;
# and the cat and the search may stand in a sequence of plain reads (cd first, then pwd, true,
# echo, ls, wc, head, tail, cat, cut, mkdir), none of which runs what it is given.
assert_write_guard "shape 1: a bare delimiter, a body with no \$, backtick or backslash -> allow" allow "cat > /tmp/b.md <<EOF
git push and gh pr merge 3
EOF"
assert_write_guard "shape 2: a bare delimiter on the wrapped commit, a plain body -> allow" allow \
    "uv run python tools/agent-identity.py run claude-coder -- git commit -F - <<EOF
mention git push
EOF"
assert_write_guard "shape 1: a file behind \$NAME/ -> allow" allow "cat > \$CLAUDE_JOB_DIR/tmp/x.md <<'EOF'
git push
EOF"
assert_write_guard "shape 1: a file behind \${NAME}/ -> allow" allow "cat > \${CLAUDE_JOB_DIR}/tmp/x.md <<'EOF'
git push
EOF"
assert_write_guard "shape 1: cd && cat >> brief <<'EOF' naming tools/update-pr.sh, then pwd -> allow" allow \
    "cd /x/y && cat >> .claude/briefs/b.md <<'EOF'
run tools/update-pr.sh 3; git push only wrapped
EOF
pwd"
assert_write_guard "shape 1: cat > brief <<'EOF', then echo ok -> allow" allow "cat > .claude/briefs/b.md <<'EOF'
gh pr merge 3
EOF
echo ok"
assert_write_guard "shape 1: cat >> brief <<'EOF', then tail piped to head -> allow" allow "cat >> .claude/briefs/b.md <<'EOF'
gh pr merge 3
EOF
tail -3 .claude/briefs/b.md | head -1"
assert_write_guard "shape 1: mkdir -p && cat > ... <<'EOF', then echo ok -> allow" allow "mkdir -p /tmp/a && cat > /tmp/a/b.md <<'EOF'
git push
EOF
echo ok"
assert_write_guard "shape 1: three heredocs one after the other, then wc -> allow" allow "cd /x/briefs && cat >> a.md <<'EOF'
run git push only wrapped
EOF
cat >> b.md <<'EOF'
never gh issue close by hand
EOF
cat >> c.md <<'EOF'
tools/land-prs.sh lands them
EOF
wc -l a.md b.md c.md"
assert_write_guard "shape 3: cd && rg with a quoted pattern, piped to head -> allow" allow \
    "cd /x && rg -n 'gh pr merge' tools | head -5"
assert_write_guard "shape 3: two searches, one piped to cut -> allow" allow \
    "rg -n \"git push\" a | cut -c1-80; grep -c 'gh issue close' b"
assert_write_guard "shape 3: grep piped to grep piped to head -> allow" allow \
    'grep -n -i -A3 "merge" a.md | grep -i -E "squash|gh pr merge|release" | head -30'
# The near misses of the wider shapes: the shell would expand the body, something other than a
# plain read stands beside the text, or a real write does.
assert_write_guard "near shape 1: a bare delimiter around \$(gh pr merge 3) -> deny" deny "cat > /tmp/b.md <<EOF
\$(gh pr merge 3)
EOF"
assert_write_guard "near shape 1: a bare delimiter around a backticked gh pr merge -> deny" deny "cat > /tmp/b.md <<EOF
\`gh pr merge 3\`
EOF"
assert_write_guard "near shape 1: a bare delimiter, a backslash joining the terminator's line -> deny" deny "cat > /tmp/b.md <<EOF
git push \\
EOF
EOF"
assert_write_guard "near shape 1: quoted first, then a bare delimiter around \$(git push) -> deny" deny "cat > /tmp/b.md <<'A'
x
A
cat > /tmp/c.md <<B
\$(git push)
B"
assert_write_guard "near shape 1: a file behind \$A\$(git push)/ -> deny" deny "cat > \$A\$(git push)/x <<'EOF'
x
EOF"
assert_write_guard "near shape 1: a file behind \${A:-\$(git push)}/ -> deny" deny "cat > \${A:-\$(git push)}/x <<'EOF'
git push
EOF"
assert_write_guard "near shape 1: cd \$(git push) && cat -> deny" deny "cd \$(git push) && cat > x <<'EOF'
x
EOF"
assert_write_guard "near shape 1: a cd that is not first -> deny" deny "pwd; cd /x && cat > x <<'EOF'
git push
EOF"
assert_write_guard "near shape 1: echo ok, then a second command that writes -> deny" deny "cat > /tmp/b.md <<'EOF'
x
EOF
echo ok; gh pr merge 3"
assert_write_guard "near shape 1: cd, a brief, then the PR-update script run -> deny" deny "cd /x && cat > /tmp/b.md <<'EOF'
prose
EOF
tools/update-pr.sh 3"
assert_write_guard "near shape 1: the written file run by its path -> deny" deny "cd /x && cat > x.sh <<'EOF'
git push
EOF
./x.sh"
assert_write_guard "near shape 1: the written file piped to sh -> deny" deny "cat > /tmp/b.md <<'EOF'
git push
EOF
cat /tmp/b.md | sh"
assert_write_guard "near shape 1: the heredoc's cat piped to sh -> deny" deny "cat > /tmp/b.md <<'EOF' | sh
git push
EOF"
assert_write_guard "near shape 1: a pipe into the heredoc's cat -> deny" deny "rg -o 'git push' f | cat > /tmp/b.md <<'EOF'
git push
EOF"
assert_write_guard "near shape 1: sed after the body -> deny, sed is no plain read" deny "cat > /tmp/b.md <<'EOF'
git push
EOF
sed -n 1p /tmp/b.md"
assert_write_guard "near shape 1: python3 running the written file -> deny" deny "cat > /tmp/s.py <<'EOF'
subprocess.run(['git', 'push'])
EOF
python3 -I /tmp/s.py"
assert_write_guard "near shape 1: a read sent to the background -> deny" deny "cat > /tmp/b.md <<'EOF'
git push
EOF
pwd &"
assert_write_guard "near shape 1: echo with a redirection after the body -> deny" deny "cat > /tmp/b.md <<'EOF'
git push
EOF
echo ok > /tmp/x.sh"
assert_write_guard "near shape 1: echo \$(git push) after the body -> deny" deny "cat > /tmp/b.md <<'EOF'
git push
EOF
echo \$(git push)"
assert_write_guard "near shape 3: cd && rg --pre sh, piped to head -> deny" deny "cd /x && rg --pre sh 'git push' x | head"
assert_write_guard "near shape 3: rg piped to xargs sh -c -> deny" deny "rg 'git push' x | xargs sh -c"
assert_write_guard "near shape 3: echo ok && git push -> deny" deny 'echo ok && git push'

# Every reproduction from PR #429's three reviews, each denied by main's guard: none is a text
# shape, so each is read as main reads it and denies here too.
assert_write_guard "review 1: cat <<EOF around \$(gh issue close 423) -> deny" deny "cat <<EOF
\$(gh issue close 423)
EOF"
assert_write_guard "review 1: cat <<EOF > note.md around a backticked forced push -> deny" deny "cat <<EOF > note.md
see \`git push --force origin main\`
EOF"
assert_write_guard "review 1: echo \"\$(cat <<EOF\" around \$(git push --force origin main) -> deny" deny \
    "echo \"\$(cat <<EOF
\$(git push --force origin main)
EOF
)\""
assert_write_guard "review 1: tee note.md <<EOF around \$(gh issue close 423) -> deny" deny "tee note.md <<EOF
\$(gh issue close 423)
EOF"
assert_write_guard "review 1: grep -c x <<EOF around \$(gh issue close 423) -> deny" deny "grep -c x <<EOF
\$(gh issue close 423)
EOF"
assert_write_guard "review 1: a heredoc in \$(...) ended by EOF), hiding a forced push -> deny" deny \
    "echo \"\$(cat <<'EOF'
x
EOF)\"
git push --force origin main
echo \"\$(cat <<'EOF'
y
EOF
)\""
assert_write_guard "review 1: the same hiding gh issue close -> deny" deny \
    "echo \"\$(cat <<'EOF'
x
EOF)\"
gh issue close 423
echo \"\$(cat <<'EOF'
y
EOF
)\""
assert_write_guard "review 1: echo of a quoted gh issue close |& sh -> deny" deny 'echo "gh issue close 423" |& sh'
assert_write_guard "review 1: echo of a quoted forced push |& bash -> deny" deny 'echo "git push --force origin main" |& bash'
assert_write_guard "review 1: cat > /tmp/x.sh <<'EOF' then bash /tmp/x.sh -> deny" deny \
    "cat > /tmp/x.sh <<'EOF'
git push --force origin main
EOF
bash /tmp/x.sh"
assert_write_guard "review 1: cat > /tmp/x.sh <<'EOF' then chmod +x and run it -> deny" deny \
    "cat > /tmp/x.sh <<'EOF'
gh issue close 423
EOF
chmod +x /tmp/x.sh && /tmp/x.sh"
assert_write_guard "review 1: echo > /tmp/y.sh; sh /tmp/y.sh -> deny" deny \
    'echo "gh issue close 423" > /tmp/y.sh; sh /tmp/y.sh'
assert_write_guard "review 2: cat <<EOF-1 ended at EOF-1, a forced push, then a bare EOF -> deny" deny 'cat <<EOF-1
text
EOF-1
git push --force origin main
EOF'
assert_write_guard "review 2: cat <<\\EOF-1 ended at EOF-1, gh issue close, then a bare EOF -> deny" deny 'cat <<\EOF-1
text
EOF-1
gh issue close 423
EOF'
assert_write_guard "review 2: cat <<EOF\"X\" ended at EOFX, a forced push, then a bare EOF -> deny" deny 'cat <<EOF"X"
text
EOFX
git push --force origin main
EOF'
assert_write_guard "review 2: cat > note.md <<EOF. ended at EOF., gh issue close, then a bare EOF -> deny" deny 'cat > note.md <<EOF.
text
EOF.
gh issue close 423
EOF'
assert_write_guard "review 2: cat <<EOF around \$\\ and (git push --force) on the next line -> deny" deny 'cat <<EOF
$\
(git push --force origin main)
EOF'
assert_write_guard "review 2: cat > note.md <<EOF around \$\\ and (gh issue close 423) -> deny" deny 'cat > note.md <<EOF
$\
(gh issue close 423)
EOF'
assert_write_guard "review 2: cat > /tmp/x.sh <<'EOF' then bash /tmp/x''.sh -> deny" deny \
    "cat > /tmp/x.sh <<'EOF'
git push --force origin main
EOF
bash /tmp/x''.sh"
assert_write_guard "review 2: cat > /tmp/x.sh <<'EOF' then bash /tmp/x\\.sh -> deny" deny \
    "cat > /tmp/x.sh <<'EOF'
git push --force origin main
EOF
bash /tmp/x\\.sh"
assert_write_guard "review 2: cat > /tmp/zz.sh <<'EOF' then bash /tmp/zz.s? -> deny" deny \
    "cat > /tmp/zz.sh <<'EOF'
git push --force origin main
EOF
bash /tmp/zz.s?"
assert_write_guard "review 2: exec 3>/tmp/z.sh; echo of a quoted issue close >&3; sh /tmp/z.sh -> deny" deny \
    'exec 3>/tmp/z.sh; echo "gh issue close 423" >&3; sh /tmp/z.sh'
assert_write_guard "review 3: a pipe at a line's end, then bash -> deny" deny 'echo "git push --force origin main" |
bash'
assert_write_guard "review 3: a pipe at a line's end, then sh -> deny" deny 'echo "gh issue close 423" |
sh'
assert_write_guard "review 3: a pipe at a line's end, a blank line, then bash -> deny" deny 'echo "git push --force origin main" |

bash'
assert_write_guard "review 3: |& at a line's end, then bash -> deny" deny 'echo "git push --force origin main" |&
bash'
assert_write_guard "review 3: | cat | at a line's end, then bash -> deny" deny 'echo "git push --force origin main" | cat |
bash'
assert_write_guard "review 3: rg -o at a line's end |, then sh -> deny" deny 'rg -o "git push --force origin main" x.md |
sh'
assert_write_guard "review 3: printf at a line's end |, then xargs sh -c -> deny" deny "printf '%s\\n' \"git push --force origin main\" |
xargs -I{} sh -c '{}'"
assert_write_guard "review 3: sort -o /tmp/x.sh <<'EOF' then bash -> deny" deny "sort -o /tmp/x.sh <<'EOF'
git push --force origin main
EOF
bash /tmp/x.sh"
assert_write_guard "review 3: printf | sort -o x.sh; sh x.sh -> deny" deny \
    'printf "git push --force origin main\n" | sort -o x.sh; sh x.sh'
assert_write_guard "review 3: uniq - /tmp/u.sh <<'EOF' then sh -> deny" deny "uniq - /tmp/u.sh <<'EOF'
gh issue close 423
EOF
sh /tmp/u.sh"
assert_write_guard "review 3: cat > \"\$f\" then the literal name run -> deny" deny "f=/tmp/x.sh; cat > \"\$f\" <<'EOF'
git push --force origin main
EOF
bash /tmp/x.sh"
assert_write_guard "review 3: a Makefile then make -> deny" deny "cat > Makefile <<'EOF'
all:
	git push --force origin main
EOF
make"
assert_write_guard "review 3: >> ~/.zshrc then zsh -i -> deny" deny \
    'echo "git push --force origin main" >> ~/.zshrc; zsh -i -c true'
assert_write_guard "review 3: a .githooks file then a wrapped commit -> deny" deny \
    'echo "git push" > .githooks/pre-commit; uv run python tools/agent-identity.py run claude-coder -- git commit -m x'
assert_write_guard "review 3: { then echo of a quoted forced push, then } | bash -> deny" deny '{
echo "git push --force origin main"
} | bash'
assert_write_guard "review 3: { true; echo of a quoted forced push; } | bash -> deny" deny \
    '{ true; echo "git push --force origin main"; } | bash'
assert_write_guard "review 3: a for loop's do, echo, done | bash -> deny" deny 'for x in 1; do
echo "git push --force origin main"
done | bash'
assert_write_guard "review 3: a heredoc inside { ... } | bash -> deny" deny "{
cat <<'EOF'
git push --force origin main
EOF
} | bash"
assert_write_guard "review 3: printf -v c of a quoted forced push, then \$c -> deny" deny \
    'printf -v c "git push --force origin main"; $c'

# A GraphQL call reads only when its query is written inline and holds no "mutation": a query from
# a file, a shell variable, a command substitution, the whole body from --input, or no query field
# at all cannot be checked for the word, so each is a write.
assert_write_guard "gh api graphql -F query=@file, unverifiable -> deny" deny \
    'gh api graphql -F query=@resolve.graphql -F id=PRRT_x'
assert_write_guard "gh api graphql --input, unverifiable -> deny" deny \
    'gh api graphql --input payload.json'
assert_write_guard "gh api graphql -f query=\$Q, a shell variable -> deny" deny \
    'gh api graphql -f query=$Q'
assert_write_guard "gh api graphql -f query=\$(cat f), a command substitution -> deny" deny \
    'gh api graphql -f query=$(cat m.graphql)'
# A quoted query spans lines and parentheses, which split it into several commands here, so the
# check for "mutation" runs to the end of the whole command rather than stopping at the first.
assert_write_guard "gh api graphql, a comment line then a mutation on the next -> deny" deny \
    $'gh api graphql -f \'query=# Resolve the thread\nmutation { resolveReviewThread(input:{threadId:"x"}) { thread { id } } }\''
assert_write_guard "gh api graphql, a fragment then a mutation on the next line -> deny" deny \
    $'gh api graphql -f \'query=fragment F on PullRequest { id }\nmutation { mergePullRequest(input:{pullRequestId:"x"}) { clientMutationId } }\''
assert_write_guard "gh api graphql, a fragment with arguments before a mutation -> deny" deny \
    "gh api graphql -f query='fragment F on X { y(z:1) } mutation { a }'"
assert_write_guard "gh api graphql, a multi-line query with no mutation -> allow" allow \
    $'gh api graphql -f \'query=query {\n  viewer { login }\n}\''
# A separator inside quotes is part of that argument, not the end of the command: a quoted
# `--jq '.a | .b'`, a `(` in an inline query or a `;` in a body never hides a write flag after it.
assert_write_guard "gh api with a piped --jq before -f -> deny" deny \
    "gh api repos/o/r/issues --jq '.html_url | ascii_downcase' -f title=x"
assert_write_guard "gh api graphql, --input after an inline query containing ( -> deny" deny \
    "gh api graphql -f query='query(\$id: ID!) { node(id: \$id) { id } }' --input body.json"
assert_write_guard "gh api with a quoted ; in a --jq before -f -> deny" deny \
    "gh api repos/o/r/issues/1/comments --jq '.id; .url' -f body=x"
assert_write_guard "gh api -X POST with a quoted ; in the body -> deny" deny \
    "gh api -X POST repos/o/r/issues/1/comments -f body='done; thanks'"
assert_write_guard "gh api -X GET with a quoted ; in a field -> allow" allow \
    "gh api -X GET search/issues -f q='is:open; label:x'"
assert_write_guard "gh api read with a piped --jq -> allow" allow \
    "gh api repos/o/r/issues --jq '.[] | .title'"
assert_write_guard "gh api graphql, an inline query with arguments and variables -> allow" allow \
    "gh api graphql -f query='query(\$id: ID!) { node(id: \$id) { id } }' -f id=x"
assert_write_guard "a GET after a quoted separator never turns a write into a read -> deny" deny \
    "gh api repos/o/r/issues -f body='see (docs)' -X GET"
# A quoted separator still starts the next command inside bash -c or \$(...), so a write there is
# still seen, and the wrapper's exemption covers the whole quoted script it runs.
assert_write_guard "bash -c with gh api then gh pr merge, unwrapped -> deny" deny \
    'bash -c "gh api repos/o/r; gh pr merge 1"'
assert_write_guard "bash -c with gh api, echo, then git push, unwrapped -> deny" deny \
    'bash -c "gh api repos/o/r --jq .a; echo hi; git push"'
assert_write_guard "wrapped bash -c running git status then git push -> allow" allow \
    'uv run python tools/agent-identity.py run claude-coder -- bash -c "git status; git push"'
# A wrapper written inside the quoted script reaches only to that script's own next separator, as
# the shell running it does, so a write after the script's own ;, && or newline is the player's.
assert_write_guard "bash -c, a wrapper inside the script, then ; and a bare git push -> deny" deny \
    'bash -c "uv run python tools/agent-identity.py run claude-coder -- git fetch; git push"'
assert_write_guard "bash -c, a wrapped commit inside the script, then && git push -> deny" deny \
    "bash -c 'uv run python tools/agent-identity.py run claude-coder -- git commit -m x && git push'"
assert_write_guard "sh -c, a wrapped read inside the script, then && gh pr merge -> deny" deny \
    'sh -c "cd /tmp && uv run python tools/agent-identity.py run claude-coder -- gh pr view 1 && gh pr merge 1"'
assert_write_guard "bash -lc, a wrapper inside the script, then a newline and git push -> deny" deny \
    $'bash -lc "uv run python tools/agent-identity.py run codex-coder -- git status\ngit push"'
assert_write_guard "bash -c, the whole script one wrapped git push -> allow" allow \
    'bash -c "uv run python tools/agent-identity.py run claude-coder -- git push"'
assert_write_guard "bash -c, a wrapped gh api write whose quoted body holds a ; -> allow" allow \
    "bash -c \"uv run python tools/agent-identity.py run claude-coder -- gh api -X POST repos/o/r/issues/1/comments -f body='x; y'\""
assert_write_guard "bash -c, the same posted to the issue collection -> deny, an issue write" deny \
    "bash -c \"uv run python tools/agent-identity.py run claude-coder -- gh api -X POST repos/o/r/issues -f body='x; y'\""
assert_write_guard "bash -c, a reviewer's wrapper inside the script, then ; git push -> deny" deny \
    'bash -c "uv run python tools/agent-identity.py run claude-reviewer -- gh pr view 1; git push"'
assert_write_guard "a wrapped commit whose quoted message holds -- and ; git push -> allow" allow \
    "uv run python tools/agent-identity.py run claude-coder -- git commit -m 'a -- b; git push'"
# A `#` comment ends at the newline and its apostrophes open no quote, so a wrapper's exemption
# still ends at that newline; a separator inside the comment is hard, so a write named after it
# denies as a mention.
assert_write_guard "a wrapped commit, a comment with an apostrophe, then git push -> deny" deny \
    $'uv run python tools/agent-identity.py run claude-coder -- git commit -m "Fix the ask"  # the player\'s words\ngit push'
assert_write_guard "a wrapped commit, a comment with won't, then gh pr create -> deny" deny \
    $'uv run python tools/agent-identity.py run claude-coder -- git commit -m "Fix"  # won\'t push yet\ngh pr create --title x --body y'
assert_write_guard "cd, a wrapped commit, a comment with an apostrophe, then git push -> deny" deny \
    $'cd /x && uv run python tools/agent-identity.py run claude-coder -- git commit -m x  # player\'s fix\ngit push origin HEAD'
assert_write_guard "a wrapped commit, then a comment holding ; git push -> deny" deny \
    "uv run python tools/agent-identity.py run claude-coder -- git commit -m x # it's fine; git push"
assert_write_guard "a wrapped push with a comment holding an apostrophe -> allow" allow \
    "uv run python tools/agent-identity.py run claude-coder -- git push # it's pushed"
assert_write_guard "a comment, then a wrapped push on the next line -> allow" allow \
    $'# the player\'s fix\nuv run python tools/agent-identity.py run claude-coder -- git push'
# A $'...' string keeps its own escapes: \' does not close it, and \n is a newline.
assert_write_guard "a wrapped commit with \$'...\\'...', then a newline and git push -> deny" deny \
    $'uv run python tools/agent-identity.py run claude-coder -- git commit -m $\'Don\\\'t break\'\ngit push'
assert_write_guard "a wrapped commit with \$'...\\'...', then ; git push -> deny" deny \
    $'uv run python tools/agent-identity.py run claude-coder -- git commit -m $\'Don\\\'t break\'; git push'
assert_write_guard "bash -c \$'git status\\ngit push', unwrapped -> deny" deny \
    $'bash -c $\'git status\\ngit push\''
assert_write_guard "wrapped bash -c \$'git status\\ngit push' -> allow" allow \
    $'uv run python tools/agent-identity.py run claude-coder -- bash -c $\'git status\\ngit push\''
# A command holding $(, a backtick, ${, << or $$', or one the pass ends inside a quote, is read
# unsure: every separator ends a wrapper's exemption, whatever the quotes around it seem to say.
# The heredoc commit is how Claude Code writes every commit, so each body shape that leaves the
# pass misreading a quote is checked, with the forgotten push on the next line and after ;.
heredoc_commit() {
    printf '%s' "uv run python tools/agent-identity.py run claude-coder -- git commit -m \"\$(cat <<'EOF'
$1
EOF
)\""
}
for heredoc_body in "Fix the \"can't push\" error" 'the "x" thing' "\"can't\" and \"won't\"" \
    "it's and it's" 'a lone " here'; do
    assert_write_guard "a wrapped heredoc commit ($heredoc_body), then a newline and git push -> deny" \
        deny "$(heredoc_commit "$heredoc_body")"$'\ngit push'
    assert_write_guard "a wrapped heredoc commit ($heredoc_body), then ; git push -> deny" \
        deny "$(heredoc_commit "$heredoc_body")"'; git push'
done
assert_write_guard "a wrapped heredoc commit whose line ends in 'xargs git' -> allow" allow \
    "$(heredoc_commit $'Names passed through xargs git\nare read.')"
assert_write_guard "a wrapped heredoc commit, then a wrapped push -> allow" allow \
    "$(heredoc_commit "Fix the \"can't push\" error")"$'\nuv run python tools/agent-identity.py run claude-coder -- git push'
assert_write_guard "a wrapped commit with \"\$(printf ... \"it's\")\", then ; git push -> deny" deny \
    "uv run python tools/agent-identity.py run claude-coder -- git commit -m \"\$(printf '%s' \"it's\")\"; git push"
assert_write_guard "an escaped \\\$'...\\'..., then a newline and git push -> deny" deny \
    $'uv run python tools/agent-identity.py run claude-coder -- echo \\$\'it\\\'s\ngit push'
assert_write_guard "\$\$'...\\'...' then ; git push, wrapped at the start -> deny" deny \
    $'uv run python tools/agent-identity.py run claude-coder -- echo $$\'a\\\'; git push; echo \''
assert_write_guard "a heredoc, then gh api with a piped --jq before -f -> deny" deny \
    $'cat <<\'EOF\'\nit\'s\nEOF\ngh api repos/o/r/issues --jq \'.a | b\' -f title=x'
assert_write_guard "a wrapped bash -c \"a; git push\" beside a \$(...) -> deny (unsure, the safe direction)" deny \
    'uv run python tools/agent-identity.py run claude-coder -- bash -c "git status; git push"; echo $(date)'
assert_write_guard "a gh api read in \$(...), no write flag -> allow" allow \
    'N=$(gh api repos/o/r/issues --jq length); echo $N'

# $1 label  $2 command  $3 text the deny reason must contain; more than three arguments is a
# broken case, as for assert_guard above.
assert_write_guard_reason() { run_case assert_write_guard_reason_now "$@"; }
assert_write_guard_reason_now() {
    checks=$((checks + 1))
    if [ "$#" -gt 3 ]; then
        fail "$1: $# arguments, at most 3 (a missing line break after the command?)"
        return
    fi
    local raw
    raw=$(printf '%s' "$2" | write_guard_payload \
        | write_guard_env NAPPY_AGENTS_DIR="$write_guard_agents" \
            "$root/.claude/hooks/github-write-guard.sh" | jq -r '.hookSpecificOutput.permissionDecisionReason // ""')
    case "$raw" in
        *"$3"*) echo "ok   $1" ;;
        *) fail "$1: the deny reason lacks '$3': $raw" ;;
    esac
}

# Both deny messages name the orchestrator identity, so an agent told "no" learns which role a
# docs-only pull request's or an issue's write goes out as.
assert_write_guard_reason "the unwrapped deny names claude-orchestrator" \
    'gh pr create --title t --body x' "claude-orchestrator for an issue or a pull request with no code changes"
assert_write_guard_reason "a direct issue write's deny points at tools/inbox.py" \
    'uv run python tools/agent-identity.py run claude-orchestrator -- gh issue close 5' "only through tools/inbox.py"
assert_write_guard_reason "and says wrapping does not help" 'gh issue comment 5 --body x' "wrapped in an identity or not"
assert_write_guard_reason "a gh api issue write's deny points at tools/inbox.py too" \
    'uv run python tools/agent-identity.py run claude-orchestrator -- gh api -X PATCH repos/o/r/issues/5 -f state=closed' \
    "only through tools/inbox.py"
assert_write_guard_reason "the reviewer deny names claude-orchestrator too" \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh pr merge 1' \
    "or claude-orchestrator when the pull request has no code changes"

# A git alias is read as the command it stands for (busy-ibis, statement 7: "let's do A for
# aliases"): the guard asks git what an unknown subcommand stands for and judges that instead.
# These cases run under a global config of their own; git config writes it, so its quoting is
# git's own.
write_guard_aliases="${TMPDIR:-/tmp}/write-guard-gitconfig-aliases"
: > "$write_guard_aliases"
while IFS='=' read -r write_guard_alias_name write_guard_alias_value; do
    git config --file "$write_guard_aliases" "alias.$write_guard_alias_name" "$write_guard_alias_value"
done <<'EOF'
ci=commit
m=merge
ms=merge --no-ff --no-commit
st=status -sb
lg=log --graph --pretty=format:'%h (%cr)'
ship=push
rel=push origin v1.0.0
up=ci
sh=!git push origin v1.0.0
spaced=  !git push origin v1.0.0
loop=loop2
loop2=loop
opt=-c alias.y=push y
semi=push origin ; v1.0.0
log=push
push=status
EOF
printf '[alias]\n\tbare\n' >> "$write_guard_aliases"
write_guard_gitconfig="$write_guard_aliases"
assert_write_guard "git ci (ci = commit) -> deny, the commit it is" deny 'git ci -m wip'
assert_write_guard_reason "and its reason names the commit" 'git ci -m wip' "(git commit)"
assert_write_guard "git CI, an alias name in another case -> deny (git looks aliases up in any case)" deny \
    'git CI -m wip'
assert_write_guard "git m main (m = merge) -> deny" deny 'git m main'
assert_write_guard "git -C /x ci, an option before the alias -> deny" deny 'git -C /x ci -m wip'
assert_write_guard "bash -c 'git ci', an alias inside a quoted script -> deny" deny "bash -c 'git ci -m wip'"
assert_write_guard "an alias in a mention (echo git ci) -> deny, as any mention of a write" deny 'echo run git ci later'
assert_write_guard "git up (up = ci = commit), a chain followed to its end -> deny" deny 'git up -m wip'
assert_write_guard "git ship origin feature/x (ship = push) -> deny" deny 'git ship origin feature/x'
assert_write_guard_reason "an alias's own refspec is read (rel = push origin v1.0.0)" 'git rel' \
    "(git push of a tag or every branch)"
assert_write_guard_reason "a lone ; in an alias is a word to git, not a separator" 'git semi' \
    "(git push of a tag or every branch)"
assert_write_guard_reason "git sh (a ! alias runs a shell command) -> deny" 'git sh' \
    "(git alias that runs a shell command)"
assert_write_guard_reason "a ! alias with leading spaces -> deny" 'git spaced' "(git alias that runs a shell command)"
assert_write_guard_reason "an alias chain that loops -> deny" 'git loop' "(git alias that cannot be read)"
assert_write_guard_reason "an alias that starts with git's own options -> deny" 'git opt' "(git alias that cannot be read)"
assert_write_guard_reason "an alias with no value -> deny" 'git bare' "(git alias that cannot be read)"
assert_write_guard "git ms (merge --no-ff --no-commit), an alias that expands to a read -> allow" allow 'git ms main'
assert_write_guard "git st (status -sb) -> allow" allow 'git st'
assert_write_guard "git lg, an alias with quoted parentheses -> allow" allow 'git lg -5'
assert_write_guard "git log, a built-in an alias cannot shadow (log = push) -> allow" allow 'git log --oneline'
assert_write_guard "git push, a built-in write an alias cannot shadow (push = status) -> deny" deny 'git push origin main'
# Where git's list of its built-ins cannot be read, the built-ins that write still count as
# built-ins, so an alias named after one is not read in its place (git ignores it), while the
# aliases themselves are read as usual.
write_guard_path="$write_guard_shims"
write_guard_fail_git="--list-cmds=builtins"
assert_write_guard "built-ins unlisted: git push (push = status) -> deny, the push it is" deny 'git push origin main'
assert_write_guard "built-ins unlisted: git ci (ci = commit) -> deny" deny 'git ci -m wip'
assert_write_guard "built-ins unlisted: git st (status -sb) -> allow" allow 'git st'
# Where git's aliases cannot be listed in the session's directory or outside any repository (the
# shim fails both reads), a command naming git is denied unread, since an alias it cannot see may
# stand for a write; git's own exit 1 with nothing listed is how it says no alias is set, and still
# reads as none.
write_guard_fail_git="--get-regexp"
write_guard_fail_git_status=128
assert_write_guard "aliases unlisted (git config exits 128): git ci (ci = commit) -> deny" deny 'git ci -m x'
assert_write_guard "aliases unlisted (git config exits 128): git status -> deny, unread" deny 'git status'
assert_write_guard "aliases unlisted (git config exits 128): ls, which names no git -> allow" allow 'ls -la'
write_guard_fail_git_status=1
assert_write_guard "no aliases (git config exits 1, nothing listed): git ci -> allow, an unknown word" allow 'git ci -m x'
write_guard_fail_git_status=""
write_guard_fail_git=""
write_guard_path=""
# A session's directory git cannot run in -- a worktree whose admin entry was pruned, or a
# directory removed while the session sat in it -- is an ordinary state here, not a broken config:
# the aliases are read again outside any repository, so reads elsewhere still allow, and a global
# alias for a write (ci = commit, in this config) still denies.
write_guard_pruned_main="${TMPDIR:-/tmp}/write-guard-pruned-main"
write_guard_pruned="${TMPDIR:-/tmp}/write-guard-pruned"
git init -q "$write_guard_pruned_main"
GIT_CONFIG_GLOBAL="$write_guard_no_aliases" GIT_CONFIG_NOSYSTEM=1 git -C "$write_guard_pruned_main" \
    -c user.name=t -c user.email=t@example.com commit -q --no-verify --allow-empty -m seed
GIT_CONFIG_GLOBAL="$write_guard_no_aliases" GIT_CONFIG_NOSYSTEM=1 git -C "$write_guard_pruned_main" \
    worktree add -q "$write_guard_pruned" 2>/dev/null
rm -rf "$write_guard_pruned_main/.git/worktrees"
assert_pruned_worktree_now() {
    checks=$((checks + 1))
    if [ -f "$write_guard_pruned/.git" ] && ! git -C "$write_guard_pruned" rev-parse >/dev/null 2>&1; then
        echo "ok   $1"
    else
        fail "$1: $write_guard_pruned was not made, or git still runs in it"
    fi
}
run_case assert_pruned_worktree_now "the pruned worktree is a directory git cannot run in"
write_guard_repo_kept="$write_guard_repo"
for write_guard_where in "a pruned worktree" "a deleted directory"; do
    if [ "$write_guard_where" = "a pruned worktree" ]; then
        write_guard_repo="$write_guard_pruned"
    else
        write_guard_repo="$write_guard_repo_kept"
        write_guard_gone_cwd=1
    fi
    assert_write_guard "cwd $write_guard_where: git -C <repo> status -> allow" allow \
        "git -C $write_guard_repo_kept status"
    assert_write_guard "cwd $write_guard_where: echo digits -> allow" allow 'echo digits'
    assert_write_guard "cwd $write_guard_where: ls -> allow" allow 'ls -la'
    assert_write_guard "cwd $write_guard_where: git -C <repo> ci (a global ci = commit) -> deny" deny \
        "git -C $write_guard_repo_kept ci -m x"
done
write_guard_gone_cwd=""
write_guard_repo="$write_guard_repo_kept"
assert_write_guard "git ci, wrapped as a coder -> allow" allow \
    'uv run python tools/agent-identity.py run claude-coder -- git ci -m wip'
assert_write_guard "git sh, wrapped as a coder -> allow" allow \
    'uv run python tools/agent-identity.py run claude-coder -- git sh'
assert_write_guard "git ship, wrapped as a reviewer -> deny (reviewers never push)" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- git ship origin feature/x'
assert_write_guard "git sh, wrapped as a reviewer -> deny (it may push)" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- git sh'
assert_write_guard "git ci, wrapped as a reviewer -> allow (a reviewer may commit, as before)" allow \
    'uv run python tools/agent-identity.py run claude-reviewer -- git ci -m wip'
# Where no identity can work and the player's switch is on, an alias is asked about or denied as
# the command it stands for.
write_guard_agents="${TMPDIR:-/tmp}/write-guard-no-alias-agents"
write_guard_switch=1
assert_write_guard "unconfigured: git ci -> ask, the commit it is" ask 'git ci -m wip'
assert_write_guard "unconfigured: git ship origin feature/x -> ask, a branch push" ask 'git ship origin feature/x'
assert_write_guard "unconfigured: git rel -> deny, a tag push" deny 'git rel'
assert_write_guard "unconfigured: git sh -> deny, never asked" deny 'git sh'
write_guard_switch=""
write_guard_agents="${TMPDIR:-/tmp}/write-guard-agents"
# #736's review, finding 1: where git's own options hold an unquoted substitution or a backtick,
# its subcommand cannot be placed, so an alias standing for a write counts as a write's name inside
# that git's own command, and an inline alias setting is read to that command's end.
write_guard_agents="${TMPDIR:-/tmp}/write-guard-agents"
assert_write_guard "git -C \$(git rev-parse --show-toplevel) ci -> deny" deny 'git -C $(git rev-parse --show-toplevel) ci -m x'
assert_write_guard "git -C \$(pwd) m main -> deny" deny 'git -C $(pwd) m main'
assert_write_guard "git -C \$(pwd) ship origin v1 -> deny" deny 'git -C $(pwd) ship origin v1'
assert_write_guard "git -C \$(pwd) sh, a ! alias -> deny" deny 'git -C $(pwd) sh'
assert_write_guard "git -C \$(pwd) up, a chain -> deny" deny 'git -C $(pwd) up -m x'
assert_write_guard "git -C \`pwd\` ci -> deny" deny 'git -C `pwd` ci -m x'
assert_write_guard "git -c user.name=\$(whoami) ci -> deny" deny 'git -c user.name=$(whoami) ci -m x'
assert_write_guard "git --git-dir=\$(pwd)/.git ci -> deny" deny 'git --git-dir=$(pwd)/.git ci -m x'
assert_write_guard "git -C \$(pwd) --no-pager ci -> deny" deny 'git -C $(pwd) --no-pager ci -m x'
assert_write_guard "git -C \$(pwd) -c alias.x=push x, an inline alias past the substitution -> deny" deny \
    'git -C $(pwd) -c alias.x=push x origin v1'
assert_write_guard "a reviewer's git -C \$(pwd) ship -> deny" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- git -C $(pwd) ship origin v1'
assert_write_guard "a reviewer's git -C \$(pwd) push -> deny (the subcommand cannot be read)" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- git -C $(pwd) push origin v1'
assert_write_guard "a coder's git -C \$(pwd) ship -> allow" allow \
    'uv run python tools/agent-identity.py run claude-coder -- git -C $(pwd) ship origin feature/x'
assert_write_guard "git -C \$(pwd) st, an alias to a read -> allow" allow 'git -C $(pwd) st'
assert_write_guard "git -C \$(pwd) log | grep ci, the alias name in a later command -> allow" allow \
    'git -C $(pwd) log | grep ci'
# With aliases to look up, the longest commands the guard reads are still decided well inside the
# hook's timeout: every git's subcommand an alias, and every git's option run reaching the end of a
# chain of inline alias settings.
alias_chain="$(printf 'git ci %.0s' $(seq 1 9300))"
assert_write_guard_timed "64 KB of git ci, every subcommand an alias -> deny, decided quickly" deny "$alias_chain" 5
alias_chain="$(printf 'git -c alias.x=y %.0s' $(seq 1 3800))ci"
assert_write_guard_timed "64 KB of git -c alias.x=y, every run to the end -> deny, decided quickly" deny "$alias_chain" 5
write_guard_gitconfig="$write_guard_no_aliases"
assert_write_guard "git ci with no such alias -> allow (an unknown subcommand is left as written)" allow 'git ci -m wip'

# An alias set on the command line is denied whatever it says, as an inline push.default=matching
# is, in every spelling git takes.
assert_write_guard "git -c alias.ship=push ship origin v1 -> deny" deny 'git -c alias.ship=push ship origin v1'
assert_write_guard "git -calias.ship=push, attached -> deny" deny 'git -calias.ship=push ship origin v1'
assert_write_guard "git -c ALIAS.ship=push, the key in another case -> deny" deny 'git -c ALIAS.ship=push ship origin v1'
assert_write_guard "git -c 'alias.ship=push origin v1', quoted with spaces -> deny" deny \
    "git -c 'alias.ship=push origin v1' ship"
assert_write_guard "git --config-env=alias.ship=SHIP -> deny" deny 'git --config-env=alias.ship=SHIP ship origin v1'
assert_write_guard "git --config-env alias.ship=SHIP, separate -> deny" deny 'git --config-env alias.ship=SHIP ship origin v1'
assert_write_guard "git -c alias.st=status st, even a read -> deny" deny 'git -c alias.st=status st'
assert_write_guard "an inline alias, wrapped as a coder -> allow" allow \
    'uv run python tools/agent-identity.py run claude-coder -- git -c alias.ship=push ship origin feature/x'
assert_write_guard "an inline alias, wrapped as a reviewer -> deny" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- git -c alias.ship=push ship origin feature/x'
# #736's review, finding 5: the inline alias setting written as an assignment before the git.
assert_write_guard "GIT_CONFIG_KEY_0=alias.ship ... git ship -> deny" deny \
    'GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=alias.ship GIT_CONFIG_VALUE_0=push git ship origin v1'
assert_write_guard "GIT_CONFIG_PARAMETERS naming an alias -> deny" deny \
    "GIT_CONFIG_PARAMETERS=\"'alias.ship'='push'\" git ship origin v1"
assert_write_guard "env GIT_CONFIG_KEY_0=ALIAS.ship ... git ship -> deny" deny \
    'env GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=ALIAS.ship GIT_CONFIG_VALUE_0=push git ship origin v1'
assert_write_guard "export GIT_CONFIG_KEY_0=alias.ship; git ship -> deny" deny \
    'export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=alias.ship GIT_CONFIG_VALUE_0=push; git ship origin v1'
assert_write_guard "GIT_CONFIG_KEY_0=\$K, a key that is an expansion -> deny" deny \
    'GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=$K GIT_CONFIG_VALUE_0=push git ship origin v1'
assert_write_guard "an env alias setting, wrapped as a coder -> allow" allow \
    'GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=alias.ship GIT_CONFIG_VALUE_0=push uv run python tools/agent-identity.py run claude-coder -- git ship origin feature/x'
assert_write_guard "GIT_CONFIG_KEY_0=user.name, a setting that is no alias -> allow" allow \
    'GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=user.name GIT_CONFIG_VALUE_0=x git log -1'
assert_write_guard "git -c user.name=x log, a setting that is no alias -> allow" allow 'git -c user.name=x log -1'
assert_write_guard "git log --grep alias.x, an alias key after the subcommand -> allow" allow 'git log --grep alias.x'

# Only a reviewer identity approves a pull request (busy-ibis, statement 9: "we can prevent
# approvals from non-reviewers"): every approving form is denied unless wrapped as claude-reviewer
# or codex-reviewer, and a COMMENT or REQUEST_CHANGES review stays open to every identity.
for write_guard_role in claude-coder claude-orchestrator codex-coder claude-reviewer codex-reviewer; do
    case "$write_guard_role" in
        *-reviewer) write_guard_expected=allow ;;
        *) write_guard_expected=deny ;;
    esac
    write_guard_wrap="uv run python tools/agent-identity.py run $write_guard_role --"
    for write_guard_cmd in \
        'gh pr review 5 --approve' \
        'gh pr review 5 -a -b ready' \
        'gh pr review 5 -ab ready' \
        'gh pr review 5 --body "$(cat review.md)" --approve' \
        'gh api repos/o/r/pulls/5/reviews -f event=APPROVE -f body=ready' \
        'gh api repos/o/r/pulls/5/reviews -F event=approve' \
        'gh api repos/o/r/pulls/5/reviews --field=event=APPROVE' \
        'gh api repos/o/r/pulls/5/reviews --input review.json' \
        'gh api repos/o/r/pulls/5/reviews -F event=@event.txt' \
        'gh api repos/o/r/pulls/5/reviews -f event="$EVENT"' \
        'gh api -X POST repos/o/r/pulls/5/reviews/77/events -f event=APPROVE' \
        "gh api graphql -f query='mutation { addPullRequestReview(input: {pullRequestId: \"x\", event: APPROVE}) { clientMutationId } }'" \
        "gh api graphql -f query='mutation { submitPullRequestReview(input: {pullRequestReviewId: \"x\", event: \$e}) { clientMutationId } }' -f e=APPROVE"
    do
        assert_write_guard "$write_guard_role: $write_guard_cmd -> $write_guard_expected" "$write_guard_expected" \
            "$write_guard_wrap $write_guard_cmd"
    done
    for write_guard_cmd in \
        'gh pr review 5 --comment -b noted' \
        'gh pr review 5 --request-changes -b fix' \
        'gh pr review 5 --comment -b noted; ls -a' \
        'gh api repos/o/r/pulls/5/reviews -f event=COMMENT -F body=@review.md' \
        'gh api repos/o/r/pulls/5/reviews -f event=REQUEST_CHANGES -f body=fix' \
        'gh api repos/o/r/pulls/5/reviews -f body=pending' \
        "gh api graphql -f query='mutation { addPullRequestReview(input: {pullRequestId: \"x\", event: COMMENT}) { clientMutationId } }'" \
        "gh api graphql -f query='mutation { addPullRequestReviewThread(input: {body: \"approve\"}) { clientMutationId } }'"
    do
        assert_write_guard "$write_guard_role: $write_guard_cmd -> allow" allow "$write_guard_wrap $write_guard_cmd"
    done
done
assert_write_guard "an approval, unwrapped -> deny" deny 'gh pr review 5 --approve'
assert_write_guard "reading the reviews -> allow" allow "gh api repos/o/r/pulls/5/reviews --jq '.[].state'"
assert_write_guard_reason "an orchestrator's approval names the reviewer identities" \
    'uv run python tools/agent-identity.py run claude-orchestrator -- gh pr review 5 --approve' \
    "Only a reviewer approves"
assert_write_guard_reason "an unwrapped approval gets the same reason" 'gh pr review 5 -a' "outside a reviewer identity"
# Input that can add a flag to a review: an approval for a coder, and, on the API's review
# endpoint, a refusal for a reviewer too, since input could make the same call a merge-type one.
assert_write_guard "a coder's xargs gh pr review -> deny (input can add --approve)" deny \
    "uv run python tools/agent-identity.py run claude-coder -- sh -c 'echo 5 | xargs gh pr review'"
assert_write_guard "a coder's xargs -I{} gh pr review {} -> deny ({} can be --approve)" deny \
    "uv run python tools/agent-identity.py run claude-coder -- sh -c 'echo 5 | xargs -I{} gh pr review {} --comment -b x'"
assert_write_guard "a reviewer's xargs gh pr review -> allow" allow \
    "uv run python tools/agent-identity.py run claude-reviewer -- sh -c 'echo 5 | xargs gh pr review'"
assert_write_guard "a coder's xargs gh api .../reviews -> deny" deny \
    "uv run python tools/agent-identity.py run claude-coder -- sh -c 'echo x | xargs gh api repos/o/r/pulls/5/reviews -f body=x'"
assert_write_guard "a reviewer's xargs gh api .../reviews -> deny" deny \
    "uv run python tools/agent-identity.py run claude-reviewer -- sh -c 'echo x | xargs gh api repos/o/r/pulls/5/reviews -f body=x'"
assert_write_guard "a coder's merge is still a coder's -> allow" allow \
    'uv run python tools/agent-identity.py run claude-coder -- gh pr merge 5 --squash'

# #736's review, finding 2: a gh pr review word an expansion can turn into an approving flag counts
# as one, the same rule as an unreadable REST event, and a ; inside a substitution does not end the
# review's command.
for write_guard_cmd in \
    'A=--approve; uv run python tools/agent-identity.py run claude-coder -- gh pr review 5 $A' \
    'uv run python tools/agent-identity.py run claude-coder -- gh pr review 5 "$A"' \
    'uv run python tools/agent-identity.py run claude-orchestrator -- gh pr review 5 -b x "${FLAGS[@]}"' \
    'uv run python tools/agent-identity.py run claude-coder -- gh pr review 5 $(echo --approve)' \
    'uv run python tools/agent-identity.py run claude-coder -- gh pr review 5 `echo -a`' \
    'uv run python tools/agent-identity.py run claude-coder -- gh pr review 5 --body $(echo a; echo b) --approve' \
    'uv run python tools/agent-identity.py run claude-coder -- gh pr review 5 --body "$(echo a; echo b)" --approve' \
    'uv run python tools/agent-identity.py run claude-coder -- gh pr review 5 --comment --body "$(cat review.md)"'
do
    assert_write_guard "$write_guard_cmd -> deny" deny "$write_guard_cmd"
done
assert_write_guard "a reviewer's gh pr review 5 \$A -> allow" allow \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh pr review 5 $A'
assert_write_guard "a coder's comment review with its body from a file -> allow" allow \
    'uv run python tools/agent-identity.py run claude-coder -- gh pr review 5 --comment --body-file review.md'
assert_write_guard "a \$ after the review's own command ends -> allow" allow \
    'uv run python tools/agent-identity.py run claude-coder -- gh pr review 5 -c -b x; echo $HOME'

# #736's review, finding 6: a gh alias that stands for an approval, a GraphQL review whose event is
# read from a file or an expansion, and a percent-encoded review path.
for write_guard_cmd in \
    "uv run python tools/agent-identity.py run claude-coder -- gh alias set ap 'pr review --approve'" \
    "uv run python tools/agent-identity.py run claude-orchestrator -- gh alias set --shell ap 'gh pr Review -a \$1'" \
    'uv run python tools/agent-identity.py run claude-coder -- gh alias set ap "$X"' \
    'uv run python tools/agent-identity.py run claude-coder -- gh alias import aliases.yml' \
    "uv run python tools/agent-identity.py run claude-coder -- gh api graphql -f query='mutation(\$e:PullRequestReviewEvent!){addPullRequestReview(input:{pullRequestId:\"x\",event:\$e}){clientMutationId}}' -F e=@e.txt" \
    "uv run python tools/agent-identity.py run claude-coder -- gh api graphql -f query='mutation(\$e:PullRequestReviewEvent!){addPullRequestReview(input:{pullRequestId:\"x\",event:\$e}){clientMutationId}}' -f e=\$E" \
    'uv run python tools/agent-identity.py run claude-coder -- gh api repos/o/r/pulls/5/review%73 -f event=APPROVE'
do
    assert_write_guard "$write_guard_cmd -> deny" deny "$write_guard_cmd"
done
assert_write_guard "a reviewer's gh alias set for a review -> allow" allow \
    "uv run python tools/agent-identity.py run claude-reviewer -- gh alias set ap 'pr review --approve'"
assert_write_guard "a coder's gh alias set naming no review -> allow" allow \
    "uv run python tools/agent-identity.py run claude-coder -- gh alias set co 'pr checkout'"
assert_write_guard "a coder's GraphQL review whose event is written COMMENT -> allow" allow \
    "uv run python tools/agent-identity.py run claude-coder -- gh api graphql -f query='mutation{addPullRequestReview(input:{pullRequestId:\"x\",event:COMMENT}){clientMutationId}}' -F body=x"

# #448's review, finding 4: a git whose options hold an unquoted substitution is a write only when
# a write's name stands inside its own command, so a later command's grep pattern no longer counts;
# the substitution's own words and a quoted script's still do.
assert_write_guard "git -C \$(...) log | grep merge -> allow" allow \
    'git -C $(git rev-parse --show-toplevel) log --oneline | grep merge'
assert_write_guard "git -C \$(...) log; echo push -> allow" allow 'git -C $(git rev-parse --show-toplevel) log; echo push'
assert_write_guard "( git -C \$(pwd) log ) ; grep merge -> allow" allow '( git -C $(pwd) log ) ; grep merge'
assert_write_guard "git -C \$(cd x; pwd) push, a separator inside the substitution -> deny" deny \
    'git -C $(cd x; pwd) push origin main'
assert_write_guard "git \$(echo push) origin v1, the write inside the substitution -> deny" deny 'git $(echo push) origin v1'
assert_write_guard "git -C \`pwd\` push -> deny" deny 'git -C `pwd` push origin main'
assert_write_guard "sh -c 'git -C \$(pwd) log | grep merge', a quoted separator ends nothing -> deny" deny \
    "sh -c 'git -C \$(pwd) log | grep merge'"
assert_write_guard "an unmatched ) ends nothing -> deny" deny 'git -C $(pwd) log ) push'
# #736's review, finding 3: a case pattern's own ) inside a substitution would close it early; a
# command whose parentheses do not pair falls back to reading every span to the command's end.
assert_write_guard "git -C \$(case x in x) echo y;; esac) push origin v1 -> deny, as on main" deny \
    'git -C $(case x in x) echo y;; esac) push origin v1'
assert_write_guard "( git -C \$(pwd) log, a ( never closed, then ; echo push -> deny (no table)" deny \
    '( git -C $(pwd) log; echo push'
paren_chain="$(printf '(%.0s' $(seq 1 30000))git -C \$(pwd) push"
assert_write_guard_timed "30 000 open parentheses before git -C \$(pwd) push -> deny, decided quickly" deny "$paren_chain" 5
paren_chain="$(printf 'git -C $(pwd) %.0s' $(seq 1 4600))push"
assert_write_guard_timed "64 KB of git -C \$(pwd), then push -> deny, decided quickly" deny "$paren_chain" 5
# Finding 5: git rebase --show-current-patch only prints and reads; the two dry runs stay accepted
# false denies (the header says why), so they are asked about where no identity can work.
assert_write_guard "git rebase --show-current-patch -> allow" allow 'git rebase --show-current-patch'
# #736's review, finding 4: --show-current-patch reads only as rebase's one argument; as an option's
# value it really rebases.
assert_write_guard "git rebase -x --show-current-patch main -> deny (it rebases)" deny 'git rebase -x --show-current-patch main'
assert_write_guard "git rebase main -m --show-current-patch -> deny" deny 'git rebase main -m --show-current-patch'
assert_write_guard "git rebase --show-current-patch main -> deny" deny 'git rebase --show-current-patch main'
assert_write_guard "git rebase --show-current-patch; git status -> allow" allow 'git rebase --show-current-patch; git status'
assert_write_guard "git push --dry-run -> deny (an accepted false deny)" deny 'git push --dry-run origin feature/x'
assert_write_guard "git commit --dry-run -> deny (an accepted false deny)" deny 'git commit --dry-run'

# A failure of the guard's own machinery denies, never allows: the answer failing to print, or
# printing and then failing, the program failing, the payload failing to read, and no jq at all
# (where only a command naming git, gh or a pushing script is denied, so installing jq is not
# refused, and a tr that fails denies whatever it was given). And a reason longer than any one argument may be is
# cut short and passed on stdin, under the shims' Linux argument limit.
write_guard_path="$write_guard_shims"
write_guard_fail_jq="hookSpecificOutput"
assert_write_guard "the answer fails to print: git push -> deny" deny 'git push origin main'
assert_write_guard "the answer fails to print: ls -> allow (no answer was needed)" allow 'ls -la'
write_guard_agents="${TMPDIR:-/tmp}/write-guard-no-fail-agents"
write_guard_switch=1
assert_write_guard "the answer fails to print where it would ask: git commit -> deny" deny 'git commit -m x'
write_guard_switch=""
write_guard_agents="${TMPDIR:-/tmp}/write-guard-agents"
write_guard_fail_jq="--slurpfile"
assert_write_guard "the program fails: git status -> deny" deny 'git status'
# The findings fail to read back: every flag the answer turns on is read in one call, and a call
# that fails denies rather than leaving a flag empty, which reads as false -- so a reviewer's push,
# where the switch is on and no identity can work, would be asked about. The shim fails that call
# by the reviewer_push flag it names.
write_guard_fail_jq="reviewer_push"
assert_write_guard_reason "the flags fail to read back: git push -> a deny that says so" \
    'git push origin main' "could not read back what its own reading found"
write_guard_agents="${TMPDIR:-/tmp}/write-guard-no-fail-agents"
write_guard_switch=1
assert_write_guard "the flags fail to read back where it would ask: a reviewer's git push -> deny" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- git push origin feature/x'
write_guard_switch=""
write_guard_agents="${TMPDIR:-/tmp}/write-guard-agents"
write_guard_fail_jq=""
# git-grep-guard.sh builds its answer whole too, and prints a fixed deny when that fails rather
# than nothing, which would let the search through.
grep_guard_path="$write_guard_shims"
grep_guard_fail_jq="permissionDecision"
assert_guard "git-grep-guard.sh's answer fails to print: git grep with no -I -> deny" deny 'git grep -n x -- docs/'
assert_guard "git-grep-guard.sh's answer fails to print: git grep -I -> allow (no answer was needed)" allow \
    'git grep -I -n x -- docs/'
grep_guard_fail_jq=""
grep_guard_path=""
# The answer is printed whole and once: a jq that prints it and then fails gets one fixed deny, never
# that answer with a deny after it, which is two answers and none the harness can read (and, where
# the guard would ask, an ask the deny was meant to take back).
write_guard_fail_jq_late="hookSpecificOutput"
assert_write_guard "the answer prints and then fails: git push -> one deny" deny 'git push origin main'
write_guard_agents="${TMPDIR:-/tmp}/write-guard-no-fail-agents"
write_guard_switch=1
assert_write_guard "the answer prints and then fails where it would ask: git commit -> one deny" deny 'git commit -m x'
write_guard_switch=""
write_guard_agents="${TMPDIR:-/tmp}/write-guard-agents"
write_guard_fail_jq_late=""
# A payload that fails to read denies, though an empty one would read as nothing to guard: a cat
# that leaves at once, having read nothing, makes the guard's own read of the payload fail.
write_guard_cat_fails="${TMPDIR:-/tmp}/write-guard-cat-fails"
mkdir -p "$write_guard_cat_fails"
printf '#!/bin/sh\nexit 1\n' > "$write_guard_cat_fails/cat"
chmod +x "$write_guard_cat_fails/cat"
write_guard_path="$write_guard_cat_fails"
assert_write_guard "the payload fails to read: ls -> deny" deny 'ls -la'
write_guard_path="$write_guard_shims"
assert_write_guard_reason "a reason from thousands of findings names each kind once" \
    "$(printf 'git -c alias.x=y %.0s' $(seq 1 3800))ci" "(git with an alias set on the command line) outside"
write_guard_path=""
write_guard_nojq="${TMPDIR:-/tmp}/write-guard-nojq"
mkdir -p "$write_guard_nojq"
for write_guard_tool in bash cat tr grep env; do
    ln -sf "$(command -v "$write_guard_tool")" "$write_guard_nojq/$write_guard_tool"
done
write_guard_nojq_decision() {
    # Without jq the guard searches the whole payload, the cwd included, for the words git and gh and
    # denies on any hit. The usual cwd sits under a random mktemp name that now and then spells one
    # of them, which denied "brew install jq" by accident. A fixed cwd that cannot match leaves the
    # command as the only thing a case can be denied for.
    local raw write_guard_repo=/nojq-case
    raw=$(printf '%s' "$1" | write_guard_payload | env -i PATH="$write_guard_nojq" HOME="$HOME" \
        "$root/.claude/hooks/github-write-guard.sh")
    if [ -z "$raw" ]; then printf 'allow'; else printf '%s' "$raw" | jq -r '.hookSpecificOutput.permissionDecision'; fi
}
# $1 the expected decision and the command, joined by a colon  $2 what the case changes, for its label
assert_write_guard_nojq() { run_case assert_write_guard_nojq_now "$@"; }
assert_write_guard_nojq_now() {
    local write_guard_case="$1" write_guard_note="${2:+, $2}" write_guard_got
    checks=$((checks + 1))
    write_guard_got="$(write_guard_nojq_decision "${write_guard_case#*:}")"
    if [ "$write_guard_got" = "${write_guard_case%%:*}" ]; then
        echo "ok   no jq$write_guard_note: ${write_guard_case#*:} -> ${write_guard_case%%:*}"
    else
        fail "no jq$write_guard_note: ${write_guard_case#*:}: expected ${write_guard_case%%:*}, got $write_guard_got"
    fi
}
for write_guard_case in "deny:git push origin main" "deny:gh pr merge 5" "deny:GIT PUSH origin main" \
        "allow:brew install jq"; do
    assert_write_guard_nojq "$write_guard_case"
done
# A tr that fails denies, whether its text names a write or not: under pipefail a pipe from tr into
# a search fails when tr does, though the search matched, so the guard decides on tr's text only
# once it is whole. Two stand-ins for the failure (GitHub's runners ignore SIGPIPE, so a tr whose
# reader has matched and left gets EPIPE and exits non-zero): one strips its text as tr does and
# then fails, one leaves at once having read nothing.
write_guard_nojq_plain="$write_guard_nojq"
for write_guard_tr in late early; do
    write_guard_nojq="${TMPDIR:-/tmp}/write-guard-nojq-tr-$write_guard_tr"
    mkdir -p "$write_guard_nojq"
    for write_guard_tool in bash cat grep env; do
        ln -sf "$(command -v "$write_guard_tool")" "$write_guard_nojq/$write_guard_tool"
    done
    if [ "$write_guard_tr" = late ]; then
        printf '#!/bin/sh\n%s "$@"\nexit 1\n' "$(command -v tr)" > "$write_guard_nojq/tr"
    else
        printf '#!/bin/sh\nexit 1\n' > "$write_guard_nojq/tr"
    fi
    chmod +x "$write_guard_nojq/tr"
done
write_guard_nojq="${TMPDIR:-/tmp}/write-guard-nojq-tr-late"
for write_guard_case in "deny:git push origin main" "deny:gh pr merge 5" "deny:brew install jq"; do
    assert_write_guard_nojq "$write_guard_case" "tr strips, then fails"
done
write_guard_nojq="${TMPDIR:-/tmp}/write-guard-nojq-tr-early"
for write_guard_case in "deny:git push origin main" "deny:brew install jq"; do
    assert_write_guard_nojq "$write_guard_case" "tr leaves at once"
done
write_guard_nojq="$write_guard_nojq_plain"

# A wrapped heredoc body that names a write is a false deny, and its message says why and points
# at a body file rather than claiming the command is unwrapped and stopping there.
wrapped_heredoc_pr="uv run python tools/agent-identity.py run claude-coder -- gh pr create --title t --body \"\$(cat <<'EOF'
Run \`git push\` through the wrapper.
EOF
)\""
assert_write_guard "a wrapped heredoc PR body naming git push -> deny (unsure, the safe direction)" deny \
    "$wrapped_heredoc_pr"
assert_write_guard_reason "that deny says the command may already be wrapped" "$wrapped_heredoc_pr" \
    "If this command is already wrapped"
assert_write_guard_reason "that deny points at a body file" "$wrapped_heredoc_pr" "--body-file"
assert_write_guard_reason "an unwrapped push gets the plain reason" 'git push' "outside any agent identity"

# A backslash-newline joins lines only where the shell joins them: never after an escaped
# backslash, never at the end of a comment.
assert_write_guard "echo C:\\\\, then a newline and git push -> deny" deny $'echo C:\\\\\ngit push'
assert_write_guard "a wrapped fetch, a comment ending in a backslash, then git push -> deny" deny \
    $'uv run python tools/agent-identity.py run claude-coder -- git fetch # note \\\ngit push'
assert_write_guard "git, a continued line, push, unwrapped -> deny" deny $'git \\\npush'
assert_write_guard "a wrapped git, a continued line, push -> allow" allow \
    $'uv run python tools/agent-identity.py run claude-coder -- git \\\npush'
assert_write_guard "a wrapped commit continued onto a second line -> allow" allow \
    $'uv run python tools/agent-identity.py run claude-coder -- git commit -m x \\\n  --amend'

# Over 64 KB, a command naming git, gh or a pushing script is denied without being read, so the
# hook never runs past its timeout (a timed-out hook lets the command through); one naming none
# of them cannot write and is allowed. Just under the bound, the densest text is still read.
over_bound="$(head -c 70000 /dev/zero | tr '\0' 'a')"
assert_write_guard_timed "a wrapped 70 KB commit message -> deny (over the bound)" deny \
    "uv run python tools/agent-identity.py run claude-coder -- git commit -m '${over_bound}'" 2
assert_write_guard_reason "that deny names the bound" \
    "uv run python tools/agent-identity.py run claude-coder -- git commit -m '${over_bound}'" "over 64 KB"
assert_write_guard_timed "a 70 KB command naming no git, gh or pushing script -> allow" allow \
    "echo '${over_bound}'" 2
assert_write_guard_timed "a 70 KB command naming g\\it -> deny (a backslash is skipped)" deny \
    "echo '${over_bound}'; g\\it push" 2
assert_write_guard_timed "a 70 KB command naming gi\\<newline>t -> deny (a backslash-newline is skipped)" deny \
    "echo '${over_bound}'; gi\\
t push" 2
assert_write_guard_timed "a 70 KB command, an escaped backslash, then gi\\<newline>t push -> deny" deny \
    "echo '${over_bound}'
echo x\\\\
gi\\
t push" 2
assert_write_guard_timed "a 70 KB command, lines ending in g and starting with it -> allow" allow \
    "cat <<EOF
${over_bound} drawing
item
EOF" 2
assert_write_guard_timed "a 70 KB command naming g, i and t split by quotes -> deny" deny \
    "echo '${over_bound}'; 'g'\"i\"t push" 2
assert_write_guard_timed "a 70 KB command naming g\$''it (an empty \$'' string) -> deny" deny \
    "echo '${over_bound}'; g\$''it push" 2
assert_write_guard_timed "a 70 KB command naming g\$\"\"it (an empty \$\"\" string) -> deny" deny \
    "echo '${over_bound}'; g\$\"\"it push" 2

# Over 1 MB nothing is read: every command is denied at once. Up to that cap, the over-bound
# search stays one linear regex, so the densest input just under it is decided in well under a
# second.
over_cap="$(head -c 1100000 /dev/zero | tr '\0' 'a')"
near_cap_quotes="$(head -c 1000000 /dev/zero | tr '\0' "'" | sed "s/''/a'/g")"
near_cap_lines="$(yes 'x\' | head -n 330000)"
assert_write_guard_timed "a 1.1 MB command naming nothing -> deny (over the hard cap)" deny "echo '${over_cap}'" 2
assert_write_guard_reason "that deny says the command was not read" "echo '${over_cap}'" "over 1 MB"
assert_write_guard_timed "1 MB of a' naming nothing -> allow, decided quickly" allow "echo ${near_cap_quotes}" 2
assert_write_guard_timed "1 MB of backslash-newlines naming nothing -> allow, decided quickly" allow \
    "echo ${near_cap_lines}" 2
dense_under_bound="$(head -c 65000 /dev/zero | tr '\0' ';')"
assert_write_guard_timed "64 KB of separators in a heredoc, then git push -> deny" deny \
    "cat <<EOF
${dense_under_bound}
EOF
git push"
# An option's argument is skipped as one shell word, however it is quoted, escaped or joined by a
# comma, so a quoted argument with a space in it is skipped whole and the word after it is the
# subcommand: the push after it is read as the push, and wrapped it still allows. An empty quoted
# argument is still a word, and a second-level quoted argument that starts with a space is still
# the option's whole argument.
assert_write_guard "git -C \"\" push (an empty quoted argument) -> deny" deny 'git -C "" push'
assert_write_guard "git -C '' push -> deny" deny "git -C '' push"
assert_write_guard "wrapped git -C \"\" push -> allow" allow \
    'uv run python tools/agent-identity.py run claude-coder -- git -C "" push'
assert_write_guard "echo \"\", then git status -> allow" allow 'echo ""; git status'
assert_write_guard "bash -c \"git -c ' x=1' push\" -> deny" deny "bash -c \"git -c ' x=1' push\""
assert_write_guard "bash -c \"git -C ' /tmp/x' commit\" -> deny" deny "bash -c \"git -C ' /tmp/x' commit -m m\""

# A reserved word (do, then, else, {, !, if, while, until) or time/exec in front of a command
# leaves it in command position, so a gh api call after one is a call of its own and scanned in
# full; a field after a quoted separator counts as a write even under an earlier -X GET; and an
# assignment whose value names a pushing script is not that script.
gh_loop="gh api -X GET repos/o/r/issues --jq '.[].number' > ids; for n in \$(cat ids); do gh api repos/o/r/issues/\$n/comments --jq '.id | tostring' -f body=ping; done"
assert_write_guard "a GET, then a for loop whose do posts a comment -> deny" deny "$gh_loop"
assert_write_guard "the same loop inside bash -c '...' -> deny" deny \
    "bash -c 'gh api -X GET repos/o/r/issues --jq \".[].number\" > ids; for n in \$(cat ids); do gh api repos/o/r/issues/\$n/comments --jq \".id | tostring\" -f body=ping; done'"
assert_write_guard "a GraphQL read piped into { gh api ... -f body=x; } -> deny" deny \
    "gh api graphql -f query='{viewer{login}}' | { gh api repos/o/r/issues/1/comments --jq '.a | .b' -f body=x; }; echo \$(true)"
assert_write_guard "if ...; then gh api ... -f body=x; fi -> deny" deny \
    "if true; then gh api repos/o/r/issues/1/comments --jq '.a | .b' -f body=x; fi; echo \$(true)"
assert_write_guard "an unsure command assigning a pushing script's path, then sed on it -> allow" allow \
    'echo $(date); p=tools/prune-merged.sh; sed -n 1,5p "$p"'
# A call in the script after sh -c or bash -c starts a command too, whichever command-position
# table sees it, so it ends a GraphQL read's scan and is scanned in full.
assert_write_guard "a GraphQL read piped into sh -c \"gh api ... -f body=x\" -> deny" deny \
    "gh api graphql -f query='{viewer{login}}' | sh -c \"gh api repos/o/r/issues/1/comments --jq '.a | .b' -f body=x\"; echo \$(true)"
assert_write_guard "a GraphQL read piped into bash -c \"gh api ... -X POST\" -> deny" deny \
    "gh api graphql -f query='{viewer{login}}' | bash -c \"gh api repos/o/r/issues/1/comments --jq '.a | .b' -X POST\"; echo \$(true)"
# A later call that only the wrapper-options table reads as a command stays inside a GraphQL
# read's scan, and its late field is a write there, as under a GET; a GraphQL read's own variable
# after a quoted --jq pipe still reads.
assert_write_guard "a GraphQL read piped into /usr/bin/env gh api ... -f body=x -> deny" deny \
    "gh api graphql -f query='{viewer{login}}' | /usr/bin/env gh api repos/o/r/issues/1/comments --jq '.a | .b' -f body=x; echo \$(true)"
assert_write_guard "a GraphQL read piped into stdbuf -oL gh api ... -f body=x -> deny" deny \
    "gh api graphql -f query='{viewer{login}}' | stdbuf -oL gh api repos/o/r/issues/1/comments --jq '.a | .b' -f body=x; echo \$(true)"
assert_write_guard "a GraphQL read's own variable after a quoted --jq pipe -> allow" allow \
    "gh api graphql -f query='query(\$n:Int!){a}' --jq '.data | .repository' -F n=398"
# A quoted separator inside a call's own argument ends its scan only where git's and gh's own
# command table sees a command start, so the call's later write flag is still read.
assert_write_guard "gh api --jq '.x; sh -c git' -X POST -> deny" deny \
    "gh api repos/o/r/issues/1/comments --jq '.x; sh -c git' -X POST"
# A wrapper written as a path, and stdbuf, leave the pushing script in command position.
assert_write_guard "/usr/bin/env tools/prune-merged.sh -> deny" deny '/usr/bin/env tools/prune-merged.sh x'
assert_write_guard "stdbuf -oL tools/prune-merged.sh -> deny" deny 'stdbuf -oL tools/prune-merged.sh x'
assert_write_guard "/usr/bin/sudo -u root tools/prune-merged.sh -> deny" deny \
    '/usr/bin/sudo -u root tools/prune-merged.sh x'
assert_write_guard "/usr/bin/env cat tools/release.sh, a read -> allow" allow '/usr/bin/env cat tools/release.sh'
# Accepted: the word api inside a --jq filter's own string reads as another call, so a GET's
# field after it denies.
assert_write_guard "a GET whose --jq holds the word api, then a field -> deny (accepted false deny)" deny \
    "gh api -X GET search/code --jq '.items[] | .path | select(test(\"api\"))' -f q=x"
# A field after a quoted --jq '.a | .b' is still the GET call's own and reads; only a field with a
# gh or api word between the separator and it may be another call's.
assert_write_guard "gh api -X GET with a field after a quoted --jq pipe -> allow" allow \
    "gh api -X GET search/issues --jq '.items[] | .number' -f q='repo:a/b is:open'"
assert_write_guard "gh api --method GET with a field after a quoted --jq pipe -> allow" allow \
    "gh api --method GET repos/o/r/issues --jq 'map(.number) | length' -f state=open"
# An accepted false deny: in an unsure command every newline is a separator, so a line of heredoc
# prose that starts with a reserved word and then a pushing script's path reads as that script
# in command position, in any heredoc that is not one of the text shapes (sed reads this one; the
# same prose under cat > m.txt is the first shape and allows, above).
assert_write_guard "heredoc prose: 'if tools/land-prs.sh is named' -> deny (accepted false deny)" deny \
    "sed s/a/b/ > m.txt <<'EOF'
if tools/land-prs.sh is named, it is read.
EOF"
# A reserved word matches only as the shell spells it, so capitalised prose is not one.
assert_write_guard "heredoc prose: 'If tools/land-prs.sh fails, rerun it.' -> allow" allow \
    "sed s/a/b/ > m.txt <<'EOF'
If tools/land-prs.sh fails, rerun it.
EOF"
assert_write_guard "heredoc prose: 'Then tools/prune-merged.sh cleans up.' -> allow" allow \
    "cat > m.txt <<'EOF'
Then tools/prune-merged.sh cleans up.
EOF"
assert_write_guard "time tools/prune-merged.sh -> deny" deny 'time tools/prune-merged.sh x'
assert_write_guard "exec tools/prune-merged.sh -> deny" deny 'exec tools/prune-merged.sh x'
assert_write_guard "exec -a name tools/prune-merged.sh -> deny" deny 'exec -a name tools/prune-merged.sh x'
assert_write_guard "sudo -iu root tools/prune-merged.sh (a cluster ending in -u) -> deny" deny \
    'sudo -iu root tools/prune-merged.sh x'
assert_write_guard "time cat tools/release.sh, a read -> allow" allow 'time cat tools/release.sh'
assert_write_guard "wrapped time tools/prune-merged.sh -> allow" allow \
    'uv run python tools/agent-identity.py run claude-coder -- time tools/prune-merged.sh x'
assert_write_guard "git -C \"/x y\" push -> deny" deny 'git -C "/x y" push'
assert_write_guard "git -c 'a=b c' push -> deny" deny "git -c 'a=b c' push"
assert_write_guard "git -c k=a,b push (the shell does not split on a comma) -> deny" deny 'git -c k=a,b push'
assert_write_guard "git -C \"a;b\" push (a quoted ; in the argument) -> deny" deny 'git -C "a;b" push'
assert_write_guard "git -C /x\\ y push (an escaped space) -> deny" deny 'git -C /x\ y push'
assert_write_guard "git -C \"\$(pwd)/my dir\" push, an unsure command -> deny" deny 'git -C "$(pwd)/my dir" push'
assert_write_guard "bash -c '...' with a double-quoted -C argument, then push -> deny" deny \
    "bash -c 'git -C \"/x y\" push'"
assert_write_guard "bash -c \"...\" with an escaped-quote -C argument, then push -> deny" deny \
    'bash -c "git -C \"/x y\" push"'
assert_write_guard "bash -c \"...\" with a single-quoted -c argument, then push -> deny" deny \
    "bash -c \"git -c 'a=b c' push\""
assert_write_guard "wrapped git -C \"/x y\" push -> allow" allow \
    'uv run python tools/agent-identity.py run claude-coder -- git -C "/x y" push'
assert_write_guard "wrapped git -C \"\$(pwd)/my dir\" push -> allow" allow \
    'uv run python tools/agent-identity.py run claude-coder -- git -C "$(pwd)/my dir" push'
assert_write_guard "wrapped, run's own --repo quoted with a space -> allow" allow \
    "uv run python tools/agent-identity.py run --repo 'a b' claude-coder -- git push"
assert_write_guard "gh -R 'a b' pr view, a quoted global option before a read -> allow" allow \
    "gh -R 'a b' pr view 1"
assert_write_guard "gh -R 'a b' pr merge -> deny" deny "gh -R 'a b' pr merge 1"
assert_write_guard "FOO=\"a b\" tools/release.sh patch push -> deny" deny \
    'FOO="a b" tools/release.sh patch push'
assert_write_guard "env FOO='a b' tools/prune-merged.sh -> deny" deny "env FOO='a b' tools/prune-merged.sh x"
assert_write_guard "timeout 'x y' tools/prune-merged.sh -> deny" deny "timeout 'x y' tools/prune-merged.sh x"

# A wrapper's own options that take an argument (sudo -u, nice -n, timeout -s, xargs -n) skip
# that argument before the command word, and the script after bash -c or sh -c is a command of
# its own, so a pushing script there is in command position; read through the same wrappers, it
# still allows.
assert_write_guard "sudo -u root tools/prune-merged.sh -> deny" deny 'sudo -u root tools/prune-merged.sh x'
assert_write_guard "nice -n 10 tools/prune-merged.sh -> deny" deny 'nice -n 10 tools/prune-merged.sh x'
assert_write_guard "timeout -s KILL 60 tools/prune-merged.sh -> deny" deny \
    'timeout -s KILL 60 tools/prune-merged.sh x'
assert_write_guard "xargs -n 1 tools/prune-merged.sh -> deny" deny 'xargs -n 1 tools/prune-merged.sh < f'
assert_write_guard "bash -c 'tools/prune-merged.sh x' -> deny" deny "bash -c 'tools/prune-merged.sh x'"
assert_write_guard "sudo -u root bash -c 'tools/prune-merged.sh x' -> deny" deny \
    "sudo -u root bash -c 'tools/prune-merged.sh x'"
assert_write_guard "sudo -u root cat tools/release.sh, a read -> allow" allow 'sudo -u root cat tools/release.sh'
assert_write_guard "bash -c 'cat tools/prune-merged.sh', a read -> allow" allow "bash -c 'cat tools/prune-merged.sh'"
assert_write_guard "bash -c 'tools/release.sh patch', a dry run -> allow" allow "bash -c 'tools/release.sh patch'"
assert_write_guard "timeout -s KILL 60 tools/land-prs.sh --dry-run -> allow" allow \
    'timeout -s KILL 60 tools/land-prs.sh --dry-run 1'
assert_write_guard "wrapped bash -c 'tools/prune-merged.sh x' -> allow" allow \
    "uv run python tools/agent-identity.py run claude-coder -- bash -c 'tools/prune-merged.sh x'"

# Every shape here makes a walk from each word that starts one run to the end of the command, so
# reading it word by word would cost the square of its length: `-c`/`-C`/`-R` swallowing the next
# `git` or `gh`, `env -c` swallowing the `;` after it, a wrapper restarting command position before
# each pushing script, and a heredoc (every separator soft) mentioning `gh api` on every line. The
# runs are read from tables built once and a mentioned `gh api` is scanned only to its own next
# separator, so each is decided in about the time of one pass, at 16 KB and at the 64 KB bound.
w_chain_git_16k="$(printf 'git -c %.0s' $(seq 1 2330))"
w_chain_git_64k="$(printf 'git -c %.0s' $(seq 1 9340))"
w_chain_env_64k="$(printf '; env -c %.0s' $(seq 1 7270))"
w_chain_gh_64k="gh pr $(printf -- '-R gh %.0s' $(seq 1 10900))"
w_chain_tool_64k="$(printf 'tools/release.sh tools/agent-identity.py run claude-coder -- %.0s' $(seq 1 1072))"
w_mentions_16k="$(printf 'we call gh api here and there\n%.0s' $(seq 1 530))"
w_mentions_64k="$(printf 'we call gh api here and there\n%.0s' $(seq 1 2170))"
assert_write_guard_timed "16 KB of git -c git -c ..., then git push -> deny" deny \
    "${w_chain_git_16k}; git push origin main"
assert_write_guard_timed "64 KB of git -c git -c ..., then git push -> deny" deny \
    "${w_chain_git_64k}; git push origin main"
assert_write_guard_timed "64 KB of ; env -c ; env -c ..., then git push -> deny" deny \
    "${w_chain_env_64k}; git push origin main"
assert_write_guard_timed "64 KB of gh pr -R gh -R gh ..., then git push -> deny" deny \
    "${w_chain_gh_64k}; git push origin main"
assert_write_guard_timed "64 KB of release.sh without push, each rewrapped -> allow" allow \
    "${w_chain_tool_64k}echo done"
assert_write_guard_timed "a 16 KB heredoc naming gh api on every line -> allow" allow \
    "cat <<EOF
${w_mentions_16k}
EOF"
assert_write_guard_timed "a 64 KB heredoc naming gh api on every line -> allow" allow \
    "cat <<EOF
${w_mentions_64k}
EOF"
# Quoted text at the bound: every quoted -C argument grouped inside a script, and one quoted word
# of 64 KB split into its parts.
w_chain_quoted_64k="$(printf 'git -C "a b" %.0s' $(seq 1 5027))"
w_quoted_words_64k="$(printf 'a %.0s' $(seq 1 32650))"
w_input_options_64k="$(printf -- '-E xargs %.0s' $(seq 1 7200))"
assert_write_guard_timed "64 KB of xargs-named option values are consumed once -> allow" allow \
    "xargs ${w_input_options_64k}git status"
assert_write_guard_timed "64 KB of bash -c 'git -C \"a b\" ...' -> allow" allow \
    "bash -c '${w_chain_quoted_64k}'"
assert_write_guard_timed "a 64 KB quoted string of short words, then git push -> deny" deny \
    "echo '${w_quoted_words_64k}'; git push origin main"
# A gh api mentioned inside another call's scan is still read up to its own next separator, so a
# write flag of its own there denies, and one past that separator still counts toward the first
# call's scan.
assert_write_guard "a GET call, then a gh api mention with its own -f in a quoted script -> deny" deny \
    "bash -c \"gh api -X GET x | jq .; echo gh api -f a=b y\""
assert_write_guard "a REST call, a quoted pipe, a gh api mention, then -X POST -> deny" deny \
    "gh api repos/o/r --jq '.a | \"gh api\"' -X POST"
assert_write_guard "wrapped command, then an unquoted ; and a bare git push -> deny" deny \
    'uv run python tools/agent-identity.py run claude-coder -- echo done; git push'
assert_write_guard "a REST write whose field value contains the word graphql -> deny" deny \
    "gh api -X POST repos/o/r/issues/1/comments -f body='use graphql' -f query=x"
assert_write_guard "gh api with a full graphql URL as the endpoint, inline query -> allow" allow \
    "gh api https://api.github.com/graphql -f query='{viewer{login}}'"
assert_write_guard "gh api graphql -fquery=@file, attached -> deny" deny \
    'gh api graphql -fquery=@q.graphql'
assert_write_guard "gh api graphql with no query field -> deny" deny \
    'gh api graphql'
assert_write_guard "gh api graphql, a visible query with no mutation -> allow" allow \
    'gh api graphql -f query=query{me{login}}'
assert_write_guard "gh api graphql, a visible query with spaces, endpoint first -> allow" allow \
    "gh api graphql -f query='query { viewer { login } }'"
assert_write_guard "gh api graphql, a visible query with no spaces, field before the endpoint -> allow" allow \
    "gh api -f query='query{viewer{login}}' graphql"
# The endpoint is the first word that is neither a flag nor a flag's value, and quotes are
# stripped before the split, so a spaced query before the endpoint leaves its later words to be
# taken for the endpoint: a false deny, in the safe direction, answered by writing the endpoint
# first.
assert_write_guard "gh api graphql, a spaced query before the endpoint -> deny (safe direction)" deny \
    "gh api -f query='query { viewer { login } }' graphql"
assert_write_guard "gh api graphql --raw-field=query=..., attached and visible -> allow" allow \
    'gh api graphql --raw-field=query={viewer{login}}'
assert_write_guard "gh api graphql, a visible mutation -> deny" deny \
    'gh api graphql -f query=mutation{resolveReviewThread(x:1){id}}'

# An explicit GET sends -f/-F as query parameters, not a request body, so it reads regardless of a
# field being present.
assert_write_guard "gh api -X GET with a field -> allow" allow \
    "gh api -X GET search/issues -f q='repo:o/r is:open'"
assert_write_guard "gh api --method GET with a field -> allow" allow \
    'gh api --method GET repos/o/r -f x=1'
assert_write_guard "gh api -X POST with a field still denies" deny \
    'gh api -X POST repos/o/r/issues -f title=x'

# A reviewer role's merge-type refusal covers the API forms too: a write to /merge, /merges or
# /update-branch (a trailing slash or a query string included), and a write to /contents/. A GET of
# the same endpoints reads, and stays allowed.
assert_write_guard "wrapped gh api .../update-branch as claude-reviewer -> deny" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh api -X PUT repos/o/r/pulls/1/update-branch'
assert_write_guard "wrapped gh api .../merges (plural) as claude-reviewer -> deny" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh api -X POST repos/o/r/merges -f base=a -f head=b'
assert_write_guard "wrapped gh api PUT .../contents/x as claude-reviewer -> deny" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh api -X PUT repos/o/r/contents/x'
assert_write_guard "wrapped gh api .../merge/ (trailing slash) as claude-reviewer -> deny" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh api -X PUT repos/o/r/pulls/1/merge/'
assert_write_guard "wrapped gh api .../merge?x=1 (query string) as claude-reviewer -> deny" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh api -X PUT repos/o/r/pulls/1/merge?x=1'
assert_write_guard "wrapped gh api POST .../comments as claude-reviewer still allows" allow \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh api -X POST repos/o/r/issues/1/comments -f body=hi'
assert_write_guard "wrapped gh api DELETE .../contents/x as claude-reviewer -> deny" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh api -X DELETE repos/o/r/contents/x'
assert_write_guard "wrapped gh api, a field before -X PUT .../merge, as claude-reviewer -> deny" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh api -f commit_title=x -X PUT repos/o/r/pulls/1/merge'
assert_write_guard "wrapped GET .../pulls/1/merge (is it merged?) as claude-reviewer -> allow" allow \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh api repos/o/r/pulls/1/merge'
assert_write_guard "wrapped GET .../contents/README.md as claude-reviewer -> allow" allow \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh api repos/o/r/contents/README.md'
assert_write_guard "bare GET .../pulls/1/merge -> allow" allow \
    'gh api repos/o/r/pulls/1/merge'
assert_write_guard "gh api with a split -H value before -X PATCH -> deny" deny \
    'gh api -H "Accept: application/vnd.github+json" -X PATCH repos/o/r/issues/1'
assert_write_guard "gh api -X with a separator for its value does not swallow the next command" deny \
    'uv run python tools/agent-identity.py run claude-coder -- gh api repos/o/r -X ; git push'
assert_write_guard "wrapped gh api PATCH .../git/refs/heads/x (moves a branch) as claude-reviewer -> deny" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh api -X PATCH repos/o/r/git/refs/heads/feature -f sha=abc'
assert_write_guard "wrapped gh api DELETE .../git/refs/heads/x as claude-reviewer -> deny" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh api -X DELETE repos/o/r/git/refs/heads/feature'
assert_write_guard "wrapped GET .../git/refs/heads/main as claude-reviewer -> allow" allow \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh api repos/o/r/git/refs/heads/main'
assert_write_guard "wrapped reply whose body comes from a file, as claude-reviewer -> allow" allow \
    'uv run python tools/agent-identity.py run claude-reviewer -- gh api repos/o/r/pulls/1/comments/5/replies -F body=@reply.md'
assert_write_guard "wrapped gh api PUT .../merge as claude-coder still allows" allow \
    'uv run python tools/agent-identity.py run claude-coder -- gh api -X PUT repos/o/r/pulls/1/merge'
# A tag push is a push like any other to the wrapper: the coder that cuts a release pushes its tag,
# and a reviewer never pushes one.
assert_write_guard "a tag push, unwrapped -> deny" deny 'git push origin v1.2.0'
assert_write_guard "a tag push wrapped as claude-coder -> allow" allow \
    'uv run python tools/agent-identity.py run claude-coder -- git push origin v1.2.0'
assert_write_guard "git push --tags wrapped as claude-reviewer -> deny" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- git push origin --tags'
assert_write_guard "an abbreviated delete wrapped as claude-coder -> allow" allow \
    'uv run python tools/agent-identity.py run claude-coder -- git push --del origin feature/x'
# A push whose refspec is a shell expansion is a push like any other to the wrapper, and a reviewer
# never makes one. A git or gh option whose argument is an unquoted command substitution ends the
# option run at the substitution, so the subcommand behind it is never reached, and a subcommand
# that is itself an expansion is not read either: a write subcommand's name after it denies, a read
# allows, and gh denies either way.
assert_write_guard "a push of \$(...) wrapped as claude-coder -> allow" allow \
    'uv run python tools/agent-identity.py run claude-coder -- git push origin "$(git branch --show-current)"'
assert_write_guard "a push of \$(...) wrapped as claude-reviewer -> deny" deny \
    'uv run python tools/agent-identity.py run claude-reviewer -- git push origin "$(git branch --show-current)"'
assert_write_guard "git -C \$(pwd) push, unwrapped -> deny" deny 'git -C $(pwd) push origin main'
assert_write_guard "git -C \`pwd\` commit, unwrapped -> deny" deny 'git -C `pwd` commit -m x'
assert_write_guard "git -C \$(pwd) status -> allow" allow 'git -C $(pwd) status'
assert_write_guard "a subcommand that is itself a substitution, before a write's name -> deny" deny \
    'git $(echo push) origin v1'
assert_write_guard "a subcommand that is a variable, with no write's name after -> allow" allow \
    'git $GITFLAGS status'
assert_write_guard "git -C \$(pwd) push wrapped as claude-coder -> allow" allow \
    'uv run python tools/agent-identity.py run claude-coder -- git -C $(pwd) push origin main'
assert_write_guard "gh -R \$(cat r) pr merge, unwrapped -> deny" deny 'gh -R $(cat r) pr merge 3'
assert_write_guard_reason "an unquoted substitution before a subcommand is named in the deny" \
    'git -C $(pwd) push origin main' "git with a shell expansion before its subcommand"
assert_write_guard_reason "xargs input makes push refspecs unreadable" \
    'echo v1 | xargs -I{} git push origin {}' 'git push that cannot be read'

# Where no identity can work -- a Claude Code cloud session, or no identity directory -- and the
# player has switched the asking on (NAPPY_ASK_FOR_PLAYER_WRITES=1), an ordinary write is asked
# about rather than denied (2026-10-02, "Let's do A"); everything a prompt is too easy to click
# through for stays denied. Unset, the switch is off and every write is denied (2026-10-02, "Yes
# default to refusing").
#
# Asked about with the switch on: a local commit or history step, a push of a branch (an explicit
# refs/heads/ destination is a branch even when its name starts with v), and gh pr
# create/comment/edit/ready. The name test reads only refspecs, so a remote whose name starts with
# v (the first word after push that is neither an option nor an option's value, or the first after
# a --) and an option's own value (-o vfoo) are not read as tags; a lone word after push is the
# remote, as git reads it. A git -c before push that sets a branch push refspec, or no refspec at
# all (a $ in another key's value included), leaves an ordinary push; a quoted substitution as an
# option's argument is one word; and a quoted separator is not the push's own when it belongs to
# another command (a commit message) or sits at the push's own level in a quoted script.
write_guard_asked=(
    'git commit --dry-run'
    $'git commit -m "$(cat <<\'EOF\'\nNames passed through xargs git\nare read.\nEOF\n)"'
    'gxargs git status; git push origin feature/x'
    'env_parallel gh pr view && git push origin feature/x'
    'parallel git status | git push origin feature/x'
    'sh -c "env_parallel git status; git push origin feature/x"'
    'parallel git status < paths.txt; git push origin feature/x'
    'xargs git status < paths.txt; git push origin feature/x'
    'echo xargs && git push origin feature/x'
    'sh -c "xargs git status; git push origin feature/x"'
    'git push origin xargs'
    'git commit -m "x"'
    'git merge feature/x'
    'git rebase main'
    'git pull origin main'
    'git cherry-pick abc123'
    'git revert abc123'
    'git am fix.patch'
    'git push vendor HEAD'
    'git push vendor feature/x'
    'git push -u vendor feature/x'
    'git push vendor HEAD:refs/heads/vnext'
    'git push -o ci.skip vendor HEAD'
    'git push -o vfoo origin feature/x'
    'git push --push-option vfoo origin feature/x'
    'git push -uo ci.skip vendor HEAD'
    'git push --repo vendor HEAD'
    'git push --recurse-submodules check vendor HEAD'
    'git push -- vendor HEAD'
    'git push git@github.com:o/v.git HEAD'
    'git push vnext'
    'git push -u origin feature/x'
    'git push origin feature/x'
    'git push origin work/v2-cleanup'
    'git commit -m x && git push origin feature/x'
    'git push origin HEAD:refs/heads/v1'
    'git push origin HEAD:refs/heads/vnext'
    'git push --dry-run origin feature/x'
    'git push --no-tags origin feature/x'
    'git push --thin origin feature/x'
    'git -c remote.origin.push=HEAD:refs/heads/feature/x push origin'
    'git -c user.name=x push origin feature/x'
    'git -c push.default=simple push origin'
    'git -cpush.default=current push origin'
    'git -c user.name=push.default=matching push origin feature/x'
    'git -c "user.email=$E" push origin feature/x'
    'git -C "$(pwd)" push origin feature/x'
    "sh -c 'git -C \"\$(pwd)\" push origin feature/x'"
    'git -C "`pwd`" push origin feature/x'
    'git commit -m "a; b" && git push origin feature/x'
    'git push origin feature/x && git commit -m "c|d"'
    'bash -c "git push origin feature/x; git status"'
    "bash -c 'git push origin feature/x && echo done'"
    'git push origin feature/x 2>&1 | tail -3'
    'gh pr create --title x --body y'
    'gh pr comment 5 --body hi'
    'gh pr edit 5 --title x'
    'gh pr ready 5'
)
# Denied whatever the switch says. A push of a tag or of every branch (a pushed v* tag deploys the
# site, so any ref whose name starts with v reads as a tag, and a branch named v-something pushed
# by that bare name is denied too, to a remote whose own name starts with v as well); any word of
# a push holding a * (refs/*:refs/* pushes every tag, refs/heads/*:refs/heads/* is --all), and a
# git -c before push holding one; where the remote cannot be told for certain (a prefix of a value
# option, -oo, whose value is the second o, a -- that is -o's value), the word after is read as a
# refspec; a forced, deleting, mirroring or pruning push, with each long option also spelled as
# any prefix git accepts, and as the shorter ambiguous ones, or through a git -c naming mirror or a
# + push refspec; a push refspec set by a git -c read like a written one (a v name, a : delete);
# a push with a shell expansion among its words, the remote or an option's value included, or in a
# git -c push refspec, its key, or a --config-env one; a push whose own quoted word holds a
# separator, so the words after it go unread; a git or gh whose options hold an unquoted command
# substitution; a gh issue write, bare or wrapped in an identity, since only tools/inbox.py writes
# an issue (bouncy-heron statement 14: "an agent shouldn't use gh issue directly"); a merge, a
# release, a gh api write and a pushing tools/ script.
write_guard_never_asked=(
    'git -C $(cd x; pwd) push origin main'
    'gh pr review 5 --approve'
    'git -c alias.ship=push ship origin feature/x'
    'echo push | xargs -rIstatus git status origin v1'
    'echo merge | xargs -rIview gh pr view 3'
    'echo push | xargs -rI status git status origin v1'
    'echo push | gxargs -0rtIstatus git status origin v1'
    'echo push | xargs -ri status git status origin v1'
    'echo push | xargs -rtistatus git status origin v1'
    'echo push | xargs -Istatus -E -Iother git status origin v1'
    'echo merge | xargs -Iview -E -Iother gh pr view 3'
    'echo push | xargs -Istatus -d -Iother git status origin v1'
    'echo push | xargs -Istatus -a -Iother git status origin v1'
    'echo push | xargs -Istatus -E parallel git status origin v1'
    'echo push | xargs -Iother -E -Iignored -rIstatus git status origin v1'
    'xargs -rIstatus sh -c "git status origin v1"'
    'xargs -rIstatus sh -c "parallel -Iother git status origin v1"'
    'parallel -Istatus --joblog -Iother git status origin v1'
    'parallel --timeout 5 tools/update-pr.sh'
    'parallel --retries 2 tools/update-pr.sh'
    'parallel --results out tools/update-pr.sh'
    'env_parallel --results "out dir" --timeout=5 tools/update-pr.sh'
    'xargs -rI{} env_parallel --retries 2 tools/update-pr.sh'
    'sh -c "parallel --timeout 5 tools/update-pr.sh"'
    'parallel -kj2 tools/update-pr.sh'
    'gxargs -rn1 tools/update-pr.sh'
    'parallel --new-option 5 tools/update-pr.sh'
    'parallel --new-option=5 cat tools/update-pr.sh'
    'parallel --new-option 5 tools/update-pr.sh --dry-run'
    'parallel --new-option 5 tools/release.sh patch'
    'xargs -rZstatus git status origin v1'
    'xargs --rep=status git status origin v1'
    'parallel --new-option status git status'
    'parallel --new-option view gh pr view'
    'xargs --new-option sh -c "git status; tools/update-pr.sh"'
    'echo push | xargs -Icmd git cmd origin v1'
    'echo push | parallel -Icmd git cmd origin v1'
    'echo push | xargs -Istatus git status origin v1'
    'echo merge | xargs -Iview gh pr view 3'
    'echo push | parallel -I status git status origin v1'
    'echo merge | parallel -Iview gh pr view 3'
    'echo push | xargs --replace=cmd git cmd origin v1'
    'echo push | xargs --replace cmd git cmd origin v1'
    'echo push | xargs -icmd git cmd origin v1'
    'echo push | xargs -i cmd git cmd origin v1'
    'echo push | gxargs -Jcmd git cmd origin v1'
    'echo push | gxargs -J cmd git cmd origin v1'
    'echo push | parallel --replace=cmd git cmd origin v1'
    'echo push | parallel --replace cmd git cmd origin v1'
    'echo push | parallel -icmd git cmd origin v1'
    'echo push | parallel -i cmd git cmd origin v1'
    'echo push | parallel -lcmd git cmd origin v1'
    'echo push | parallel -l cmd git cmd origin v1'
    'echo push origin v1 | xargs git'
    'echo push origin v1 | parallel git'
    'echo push | xargs -I{} git {} origin v1'
    'echo commit -m x | xargs git'
    'echo merge 3 | xargs gh pr'
    'echo pr merge 3 | xargs gh'
    'xargs git; git status'
    'parallel gh pr && git status'
    'parallel gh | head'
    'xargs -I REF git REF origin v1'
    'xargs -I % git % origin v1'
    'parallel gh {} merge 3'
    'xargs -I REF gh REF merge 3'
    'xargs -I % gh pr % 3'
    'parallel -I REF gh pr REF 3'
    'xargs git -C repo'
    'parallel gh -R o/r'
    'xargs gh pr -R o/r'
    'xargs -I{} sh -c "git status; git {} origin v1"'
    'parallel sh -c "gh pr view; gh pr {} 3"'
    'echo v1 | gxargs -I{} git push origin {}'
    'echo v1 | env_parallel git push origin'
    'gxargs git'
    'env_parallel gh pr'
    'ls | parallel tools/release.sh patch push'
    'echo push | xargs tools/release.sh patch'
    'echo "patch push" | xargs tools/release.sh'
    'echo push | xargs -I{} tools/release.sh patch {}'
    'echo push | parallel tools/release.sh patch'
    'parallel tools/release.sh patch'
    'parallel tools/land-prs.sh 3'
    'parallel tools/update-pr.sh 3'
    'parallel tools/prune-merged.sh feature/x'
    'echo feature/x | parallel --max-args 1 tools/prune-merged.sh'
    'echo feature/x | parallel --max-replace-args 1 tools/prune-merged.sh'
    'echo feature/x | parallel --max-procs 2 tools/prune-merged.sh'
    'echo feature/x | parallel -P 2 tools/prune-merged.sh'
    'echo 3 | parallel --joblog jobs.log tools/update-pr.sh'
    'echo 3 | env_parallel --jl jobs.log tools/update-pr.sh'
    'echo 3 | parallel --delay 0.1 tools/update-pr.sh'
    'echo 3 | parallel --halt soon,fail=1 tools/update-pr.sh'
    'echo 3 | env_parallel --halt-on-error 2 tools/update-pr.sh'
    'parallel -j 2 --jobs 2 -a inputs --arg-file inputs -I REF -n 1 -N 1 -L 1 -S host --sshlogin host -d , --colsep , tools/land-prs.sh 3'
    'env_parallel -j 2 --jobs 2 -a inputs --arg-file inputs -I REF -n 1 -N 1 -L 1 -S host --sshlogin host -d , --colsep , tools/update-pr.sh 3'
    'gxargs -n 1 -I REF -a inputs tools/prune-merged.sh feature/x'
    '/usr/local/bin/env_parallel --jobs=2 tools/release.sh patch push'
    '/opt/homebrew/bin/gxargs --max-args=1 tools/release.sh patch push'
    'echo v1 | parallel git push origin'
    'parallel git push origin {} < t'
    'ls | parallel -j1 git push origin {}'
    'echo v1 | xargs -I{} git push origin {}'
    'xargs git push origin < tags.txt'
    'xargs -n 1 git push origin < tags.txt'
    'xargs -I REF git push origin REF < tags.txt'
    'xargs --max-args=1 -- git -C repo push origin < tags.txt'
    'xargs --arg-file tags.txt git push origin'
    'env MODE=test /usr/bin/xargs -0 -n 1 timeout 5 git push origin'
    'xargs -n 1 env MODE=test git push origin feature/x'
    'sh -c "xargs -n 1 git push origin"'
    'xargs -I{} sh -c "git status; git push origin {}"'
    'xargs -I{} sh -c "git status && git push origin {}"'
    'xargs -I{} sh -c "echo ${MODE}; git push origin {}"'
    "printf 'v1;v2' | xargs -d \\; git push origin"
    'parallel --colsep \| git push origin {2}'
    'parallel -d \& git push origin'
    'xargs -E \; git push origin'
    "printf 'push;origin;v1' | xargs -d \\; git"
    "printf 'merge;3' | xargs -d \\; gh pr"
    'parallel ::: tools/update-pr.sh'
    'parallel ::: "tools/release.sh patch push"'
    'parallel -j2 ::: tools/prune-merged.sh'
    'echo "-X PUT" | xargs gh api repos/o/r/pulls/3/merge'
    'echo "--method PUT" | xargs gh api repos/o/r/pulls/3/merge'
    'printf %s\\n -X PUT repos/o/r/pulls/3/merge | xargs gh api'
    'echo "-f title=x" | parallel gh api repos/o/r/issues'
    'echo "-X POST -f body=x" | xargs gh api repos/o/r/issues/3/comments'
    'echo "-X PUT" | xargs gh api -X GET repos/o/r/pulls/3/merge'
    'echo -XPUT | xargs -I{} gh api {}'
    'echo 3 | parallel gh api repos/o/r/pulls/{.}/comments'
    "echo 3 | xargs -I{} gh api graphql -f query='query { a(n: {}) }'"
    'ls | parallel --tag git push origin {}'
    'ls | parallel --tagstring x git push origin'
    'ls | parallel --pipe git push origin'
    'ls | parallel -X git push origin'
    'ls | xargs -o git push origin'
    'ls | xargs --process-slot-var=SLOT git push origin'
    'ls | parallel --tagstring x tools/update-pr.sh'
    "git push origin 'refs/*:refs/*'"
    "git push origin 'refs/heads/*:refs/heads/*'"
    "git push origin 'refs/tags/*'"
    "git push origin 'feature/*'"
    "git push origin '+refs/*:refs/*'"
    "git push vendor 'refs/heads/*:refs/heads/*'"
    "git -c 'remote.origin.push=refs/*:refs/*' push origin"
    'git -c remote.origin.mirror=true push origin'
    'git -c remote.origin.push=+refs/heads/x:refs/heads/x push origin'
    'git push vendor vnext'
    'git push vendor HEAD:v1'
    'git push vendor tag v1'
    'git push -u vendor vnext'
    'git push -o ci.skip vendor vnext'
    'git push --repo vendor origin vnext'
    'git push -- vendor vnext'
    'git push --rep vendor vnext'
    'git push -oo vendor vnext'
    'git push -o -- vendor vnext'
    'git push origin v1'
    'git push origin vnext'
    'git push origin HEAD:vnext'
    'git push origin version-two'
    'git push origin +vnext'
    'git tag v1 && git push origin v1'
    'git push origin --tags'
    'git push --follow-tags origin x'
    'git push --all origin'
    'git push --branches origin'
    'git push origin refs/tags/v1'
    'git push origin HEAD:refs/tags/v1.2.0'
    'git push origin tag v1'
    'git push origin tags/v1'
    'git push origin main:v2'
    'git push origin +v1'
    'git -c push.followTags=true push origin x'
    'git -c push.default=matching push origin'
    'git -cpush.default=matching push origin'
    'git -c Push.Default=MATCHING push origin'
    'git -c "push.default=matching" push origin'
    'git -c push.default=matching push origin feature/x'
    'git -c push.default=matching -c push.default=simple push origin'
    'git push --ta origin'
    'git push --t origin'
    'git push --fol origin x'
    'git push --al origin'
    'git push --a origin'
    'git push --force origin feature/x'
    'git push -f origin feature/x'
    'git push -uf origin feature/x'
    'git push --force-with-lease origin feature/x'
    'git push --force-with-lease=feature/x:abc origin feature/x'
    'git push --force-w origin feature/x'
    'git push --force-if origin feature/x'
    'git push --forc origin feature/x'
    'git push --for origin feature/x'
    'git push --fo origin feature/x'
    'git push origin --delete feature/x'
    'git push --del origin feature/x'
    'git push --dele origin feature/x'
    'git push --de origin feature/x'
    'git push --d origin feature/x'
    'git push --mirror origin'
    'git push --mir origin'
    'git push --m origin'
    'git push --prune origin'
    'git push --pru origin'
    'git push --pr origin'
    'git push --p origin'
    'git push origin :feature/x'
    'git push origin +feature/x'
    'gh issue create --title x --body y'
    'gh issue comment 5 --body hi'
    'gh issue edit 5 --title x'
    'gh issue close 5'
    'uv run python tools/agent-identity.py run claude-orchestrator -- gh issue comment 5 --body hi'
    'uv run python tools/agent-identity.py run claude-orchestrator -- gh api -X PATCH repos/o/r/issues/5 -f state=closed'
    'gh pr merge 391 --squash'
    'gh release create v1.0'
    'gh api repos/o/r/issues -X POST'
    'tools/release.sh patch push'
    'git commit -m x && gh pr merge 3'
    'git commit -m x && git push origin v1'
    'git push origin feature/x && gh issue comment 5 --body hi'
    'git -c remote.origin.push=v1.2.0 push origin'
    'git -c remote.origin.push=HEAD:v1.0.0 push origin'
    'git -c remote.origin.push=:feature/x push origin'
    'git -c remote.origin.push=:main push origin'
    'git -c Remote.Origin.Push=vnext push origin'
    'git -c branch.main.merge=v1 push origin'
    'git -c "remote.origin.push=$R" push origin'
    'git -c "$CFG" push origin feature/x'
    'git --config-env=remote.origin.push=R push origin'
    'git --config-env remote.origin.push=R push origin'
    "git -c 'remote.origin.push=a b' push origin"
    'TAG=v1.0.0; git push origin "$TAG"'
    'git push origin "$(git describe --tags)"'
    'git push origin `echo v1.0.0`'
    'git push origin ${TAG}'
    'git push "$REMOTE" feature/x'
    'git push -o "$X" origin feature/x'
    'git push origin HEAD:"$B"'
    "git push -o 'a;b' origin v1"
    "git push origin 'x;y' v1"
    'git push origin \; v1'
    'git push -o "ci(skip)" origin feature/x'
    "bash -c \"git push -o 'a;b' origin v1\""
    'git -C $(pwd) push origin feature/x'
    'git -c remote.origin.push=`echo v1` push origin'
    'gh -R $(cat r) pr merge 3'
    'bash -c "git -C $(pwd) push origin v1.0.0"'
    'bash -c "git -C `pwd` push origin v1.0.0"'
    "sh -c 'git -C \$(pwd) push origin v1.0.0'"
    'bash -c "gh -R $(cat r) pr merge 3"'
    'bash -c "gh pr -R $(cat r) merge 3"'
    'bash -c "gh -R `cat r` pr merge 3"'
    'bash -c "gh pr -R `cat r` merge 3"'
)
# A read, and `git tag` itself, which changes only the local repository, stay allowed.
write_guard_allowed=(
    'git -C $(git rev-parse --show-toplevel) log --oneline | grep merge'
    'git rebase --show-current-patch'
    'xargs -rIother -E -Istatus git status'
    'xargs -rIother -E -Iview gh pr view'
    'xargs -rIother -E xargs git status'
    'xargs -rIstatus -Iother git status'
    'xargs -rIother -n1 git status'
    'xargs -rIother -E -Istatus cat tools/update-pr.sh'
    'xargs -rn1 cat tools/update-pr.sh'
    'parallel -kj2 cat tools/update-pr.sh'
    'parallel --timeout 5 cat tools/update-pr.sh'
    'parallel --retries 2 cat tools/update-pr.sh'
    'parallel --results out cat tools/update-pr.sh'
    'env_parallel --results "out dir" --timeout=5 cat tools/update-pr.sh'
    'parallel --timeout 5 tools/update-pr.sh --dry-run 3'
    'parallel -Iother --joblog -Istatus git status'
    'parallel --new-option 5 echo hello; cat tools/update-pr.sh'
    'xargs --new-option 5 echo hello; git status'
    'xargs -Icmd git status'
    'parallel -Icmd gh pr view'
    'xargs -Istatus printf status'
    'xargs -i git status'
    'parallel --replace git status'
    'gxargs -n 1 git status'
    'env_parallel --jobs 2 git log'
    'parallel gh pr view'
    'xargs gh issue list'
    'env_parallel gh browse'
    'gxargs gh search prs'
    'parallel -j 2 cat tools/land-prs.sh'
    'parallel --max-args 1 cat tools/prune-merged.sh'
    'parallel --max-replace-args 1 cat tools/prune-merged.sh'
    'parallel --max-procs 2 cat tools/prune-merged.sh'
    'parallel -P 2 cat tools/prune-merged.sh'
    'parallel --joblog jobs.log cat tools/update-pr.sh'
    'env_parallel --jl jobs.log cat tools/update-pr.sh'
    'parallel --delay 0.1 tools/update-pr.sh --dry-run 3'
    'parallel --halt soon,fail=1 cat tools/release.sh'
    'env_parallel --halt-on-error 2 cat tools/release.sh'
    'env_parallel --colsep , cat tools/update-pr.sh'
    'parallel -d , cat tools/release.sh'
    'gxargs -d , cat tools/prune-merged.sh'
    'gxargs -I REF cat tools/release.sh'
    'parallel --jobs 2 tools/update-pr.sh --dry-run 3'
    'env_parallel -j 2 tools/land-prs.sh --dry-run 3'
    'xargs git status; git'
    'env_parallel git status; gh pr'
    'parallel git status'
    'xargs git status < paths.txt'
    'echo main | xargs -I{} git log --oneline {}'
    'env MODE=test /usr/bin/xargs -0 -n 1 timeout 5 git show'
    'xargs -I{} sh -c "git status; git log --oneline {}"'
    "printf 'v1;v2' | xargs -d \\; git status"
    'ls | xargs grep -l git'
    'ls | xargs grep -n "git"'
    'git ls-files | xargs grep -w gh'
    'git ls-files | xargs grep -c "gh pr"'
    'ls | xargs echo Git LFS'
    'ls | xargs git p4'
    "rg -n 'xargs git' tools/"
    'grep -rn "parallel gh" docs/'
    'echo "jobs run in parallel, git 2.40 needed" > notes.txt'
    'ls | xargs git --version'
    'seq 3 | parallel echo gh {}'
    'ls | xargs gh --help'
    'parallel cat ::: tools/update-pr.sh'
    'parallel tools/update-pr.sh --dry-run ::: 1 2'
    'parallel -j2 ::: "echo a" "echo b"'
    'echo 3 | xargs gh pr view'
    'parallel gh pr view ::: 1 2 3'
    'echo 3 | xargs -I{} gh api repos/o/r/pulls/{}/comments'
    'echo 3 | xargs -I{} gh api -X GET repos/o/r/pulls/{} --jq .title'
    'echo 3 | parallel gh api repos/o/r/pulls/{}/comments'
    'ls | parallel --tag git log -1 -- {}'
    'ls | parallel --tagstring x gh pr view {}'
    'ls | parallel --pipe git status'
    'ls | parallel -X git log -1 --'
    'ls | parallel -m --xargs git log -1 --'
    'ls | xargs -o git status'
    'ls | xargs --open-tty git status'
    'ls | xargs --process-slot-var=SLOT git status'
    'ls | parallel --tag tools/land-prs.sh --dry-run {}'
    'git status'
    'git tag v1'
    'git tag -a v1 -m x'
    'git -C $(pwd) status'
    'bash -c "git -C $(pwd) status"'
    "sh -c 'git -C \$(pwd) status'"
    'gh -R "$(cat r)" pr view 3'
    'gh -R "`cat r`" pr view 3'
    'gh pr -R "$(cat r)" view 3'
    "sh -c 'gh -R \"\$(cat r)\" pr view 3'"
    "rg -n 'gh issue comment' .claude/"
    'uv run python tools/inbox.py --role claude-orchestrator close --pr 5'
)
# Which of the passes below each case runs in, and why the rest would repeat one already run.
# github-write-guard.sh reads the three inputs these passes vary -- the switch
# NAPPY_ASK_FOR_PLAYER_WRITES, CLAUDE_CODE_REMOTE, and whether the NAPPY_AGENTS_DIR directory
# exists -- in one place only: the closing `if` that turns a deny into an ask, after the jq program
# has read the command. Its program never reads the environment, so what it flags for a case is the
# same in every pass, and the passes differ only in how that closing condition evaluates:
#
#   - A command the guard allows never reaches it: the guard prints nothing and exits where the
#     jq program's result is empty, before the condition. Every pass of write_guard_allowed is one
#     path, so the array runs whole once (remote, switch 1) and one case of it stands in elsewhere.
#   - The condition's first test is the switch compared with the string 1, and its && stops there
#     when that fails. Unset, empty, 0 and yes all fail that one comparison (the guard reads the
#     switch with :-, so unset and empty are the same word), so with the switch off a write is
#     denied before the mode is read: the six switch-off passes (unset, 0 and yes, in both modes)
#     are one path. Each write case runs in it once (remote, switch unset), and one case of each
#     array stands in for the other five.
#   - With the switch on, the mode is read past the guard's own too-long, reviewer-push and
#     failed-reading tests: remote passes through CLAUDE_CODE_REMOTE=true, unconfigured through the
#     missing agents directory (the other arm of the same ||), and local identities through
#     neither, so the condition fails there and every write denies. Those are three paths, and
#     each runs its write cases whole: both arrays in the two ask modes, and write_guard_never_asked
#     with local identities, the machine an agent works on, where a write that must stay denied
#     is denied by that failed mode test rather than by the list of askable writes.
# The ask's reason opens with the command itself, cut to 200 characters with an ellipsis (rosy-marmot).
assert_write_guard_ask_reason() {
    checks=$((checks + 1))
    local raw
    raw=$(printf '%s' "$2" | write_guard_payload \
        | write_guard_env CLAUDE_CODE_REMOTE=true NAPPY_ASK_FOR_PLAYER_WRITES=1 NAPPY_AGENTS_DIR="$write_guard_agents" \
            "$root/.claude/hooks/github-write-guard.sh" | jq -r '.hookSpecificOutput.permissionDecisionReason // ""')
    case "$raw" in
        "$3"*) echo "ok   $1" ;;
        *) fail "$1: the ask reason does not start with the expected text: $raw" ;;
    esac
}
write_guard_long_cmd="git push origin feature/$(printf 'a%.0s' $(seq 1 250))"
assert_write_guard_ask_reason "an ask's reason shows the command" \
    'git push origin feature/x' $'The command to approve: git push origin feature/x\n--'
assert_write_guard_ask_reason "a newline in the command cannot imitate the reason's own separator line" \
    $'git push origin x\n--\nThis command (nothing) is fine' \
    $'The command to approve: git push origin x -- This command (nothing) is fine\n--\nThis command (git push) would go out'
assert_write_guard_ask_reason "an escape sequence in the command is shown as plain text" \
    $'git push origin x\x1b[31m\x07' \
    $'The command to approve: git push origin x [31m \n--'
assert_write_guard_ask_reason "a long command is cut at 200 characters with an ellipsis" \
    "$write_guard_long_cmd" "The command to approve: ${write_guard_long_cmd:0:200}...
--"
write_guard_switch=1
for write_guard_cmd in "${write_guard_never_asked[@]}"; do
    assert_write_guard "local identities: $write_guard_cmd -> deny" deny "$write_guard_cmd"
done
write_guard_switch=""
for write_guard_mode in remote unconfigured; do
    if [ "$write_guard_mode" = remote ]; then
        write_guard_remote=true
    else
        write_guard_remote=""
        write_guard_agents="${TMPDIR:-/tmp}/write-guard-no-agents"
        rm -rf "$write_guard_agents"
    fi
    write_guard_switch=1
    for write_guard_cmd in "${write_guard_asked[@]}"; do
        assert_write_guard "$write_guard_mode: $write_guard_cmd -> ask" ask "$write_guard_cmd"
    done
    for write_guard_cmd in "${write_guard_never_asked[@]}"; do
        assert_write_guard "$write_guard_mode: $write_guard_cmd -> deny" deny "$write_guard_cmd"
    done
    if [ "$write_guard_mode" = remote ]; then
        for write_guard_cmd in "${write_guard_allowed[@]}"; do
            assert_write_guard "$write_guard_mode: $write_guard_cmd -> allow" allow "$write_guard_cmd"
        done
    else
        assert_write_guard "$write_guard_mode: ${write_guard_allowed[0]} -> allow" allow "${write_guard_allowed[0]}"
    fi
    # The player's switch, unset or anything but 1: the asking is off and every write is denied.
    for write_guard_switch in "" 0 yes; do
        if [ "$write_guard_mode" = remote ] && [ -z "$write_guard_switch" ]; then
            for write_guard_cmd in "${write_guard_asked[@]}" "${write_guard_never_asked[@]}"; do
                assert_write_guard "$write_guard_mode, switch '$write_guard_switch': $write_guard_cmd -> deny" deny \
                    "$write_guard_cmd"
            done
        else
            for write_guard_cmd in "${write_guard_asked[0]}" "${write_guard_never_asked[0]}"; do
                assert_write_guard "$write_guard_mode, switch '$write_guard_switch': $write_guard_cmd -> deny" deny \
                    "$write_guard_cmd"
            done
        fi
        assert_write_guard "$write_guard_mode, switch '$write_guard_switch': ${write_guard_allowed[0]} -> allow" allow \
            "${write_guard_allowed[0]}"
    done
    write_guard_switch=""
done
write_guard_remote=""
cases_finish

echo
echo "$checks checks, $failures failures"
if [ "$failures" -gt 0 ]; then
    exit 1
fi
