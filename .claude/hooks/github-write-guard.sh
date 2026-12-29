#!/usr/bin/env bash
# Denies a command that writes to GitHub unless it runs through an agent's own identity.
#
# CLAUDE.md's committing/pr-review skills make this mandatory: a write on a pull request that
# changes code goes out as a coder identity (`claude-coder`/`codex-coder`), Claude Code's issue
# writes and writes on a pull request with no code changes as `claude-orchestrator` (Codex's stay
# `codex-coder`'s), a review as a reviewer identity (`claude-reviewer`/`codex-reviewer`), and
# when `tools/agent-identity.py status <role>` says a role is not usable, the session never falls
# back to a direct call under the player's own account on its own say-so. A rule that is only ever
# obeyed by remembering it is not a rule -- this is the mechanical half, denying the direct call so
# the wrapped one is the only one that works. Where no identity can work at all and the player has
# switched it on, an ordinary write is asked about instead of denied, so the player approves that
# one command (see the end of this script).
#
# **The bar this holds itself to: a guardrail, not a security boundary.** It stops an agent's
# ordinary GitHub writes from going out as the player by mistake -- every shape an agent would
# plausibly type is fixed. It does not chase a deliberately adversarial shape meant to evade it:
# the wrapper's shape inside a mention (below), a write through a client other than git, gh or the
# pushing scripts (`curl` with `gh auth token`, an MCP tool), a command naming a role that is not
# the running agent's own, a GraphQL merge mutation under a reviewer role, and a wrapper inside a
# quoted script whose `--` is spelled with escapes (`\"--\"`, `\-\-`) are accepted gaps, each with
# an example in
# `docs/decisions/2026-09-27-tall-egret.md`'s "Accepted gaps" paragraph. So is an option argument
# with a space in it under a third level of quoting (an escaped quote inside a quoted string
# inside a quoted script, `python3 -c 'os.system("git -C \"/x y\" push")'`), which is not grouped.
# So is a `gh api` call's own quoted argument holding a separator and then a git or gh command
# word (`--jq '.x; git' -X POST`): the separator reads as the end of the call's flags, so a write
# flag after that argument is not seen.
#
# A "write" is `git push`; a commit-making git verb (`commit` always; `cherry-pick`/`revert`/`am`
# unless they carry `--abort`/`--quit`; `merge` unless `--abort`/`--no-commit`/`--ff-only`; `rebase`
# unless `--abort`, or `--show-current-patch` as its one argument, which only prints; `pull` unless `--ff-only`, the
# only shape that cannot make a commit of its own);
# any `gh` noun's verb that is not on one short, shared read list (`view`, `list`, `status`,
# `diff`, `checks`, `checkout`, `watch`, `download`, `clone`, `token`) -- every noun, not only
# `pr`/`issue`/`release`, so `gh workflow run`, `gh run rerun`, `gh repo edit`, `gh label create`,
# `gh secret set`, `gh variable set`, `gh cache delete` and `gh gist create` all write and are
# caught the same fail-safe way an unknown verb is (`gh browse` and `gh search` are read nouns
# whole, with no verb of their own to check); `gh api` with a non-GET method or
# `-f`/`-F`/`--input`/`--raw-field`/`--field`, attached or not, wherever the flag falls relative to
# the endpoint, unless the method is an explicit GET (gh then sends the fields as query
# parameters) -- a GraphQL call (`gh api graphql`) reads only when its query is written inline on
# the command line and contains no `mutation`, and writes when it does or when its query comes from
# a file, a shell expansion or `--input`, where the word cannot be checked; or one of the `tools/*.sh`
# scripts whose own body pushes or posts (`tools/release.sh`, `tools/prune-merged.sh`,
# `tools/land-prs.sh`, `tools/update-pr.sh`, `tools/request-ci.sh` -- found with `rg` for `git push|git commit|gh pr |gh
# issue |gh release|gh api` over `tools/*.sh`; a script that only reads, such as
# `tools/agent-status.sh`'s `gh pr view`, is not on this list), and only when its name is in
# command position (the first word of a command, past any `NAME=value` assignment or a wrapper
# word's own options -- `bash`/`sh`/`env`/`timeout`/`xargs`/`gxargs`/`parallel`/`env_parallel`/
# `nice`/`nohup`/`sudo`/`command`/`watch`/
# `stdbuf`/`caffeinate`/`time`/`exec`/`eval`, as a bare word or a path (`/usr/bin/env`), and the
# shell's reserved words `do`/`then`/`else`/`elif`/`if`/`while`/`until`/
# `{`/`!`, `timeout` alone also taking one bare duration, and the argument of a wrapper option
# that takes one (`sudo -u root`, `sudo -iu root`, `nice -n 10`, `timeout -s KILL`, `xargs -n 1`,
# `parallel --jobs 2`, `parallel --joblog log`, `exec -a name`) skipped with it; the script after `bash -c`/`sh -c` is a command of its own, so
# its first word is in command position too --
# never where its name is merely a read's argument
# (`cat`, `sed`, `git log --`/`diff --`/`show`, `rg`)), and, for `release.sh`, only with its own
# `push` argument, for `land-prs.sh`/`update-pr.sh`/`request-ci.sh`, only without their own `--dry-run`.
# A `git` or `gh` whose own options hold a command substitution written outside quotes (`git -C
# $(pwd) push`, `gh -R $(cat r) pr merge 3`) cannot be read past it, since the substitution's words
# end the option run or are taken for the subcommand, and so can a subcommand that is itself an
# expansion (`git $(echo push) origin v1`): that `git` is a write when a commit-making or
# pushing subcommand's name (`push`, `commit`, `merge`, `rebase`, `pull`, `cherry-pick`, `revert`,
# `am`) appears after it within its own command -- up to the first `;`, `&`, `|` or newline
# outside quotes at that git's own depth of parentheses (`write_tables`), so the substitution's
# own words count and a later command's do not: `git -C $(git rev-parse --show-toplevel) log |
# grep merge` reads -- and that `gh` always is. A separator where the
# subcommand belongs inside a quoted script is unreadable too (`bash -c 'git -C $(pwd) push'`):
# quoting the script hides the substitution's opener, not the write that follows it. When the
# option's own argument is quoted (`git -C "$(pwd)" push`), the substitution is one argument and
# the subcommand is read as usual.
# A git alias is read as the command it stands for (busy-ibis, statement 7: "let's do A for
# aliases"): before the command is read, this script asks git for every `alias.*` it knows in the
# session's directory, and a subcommand that is an alias and not one of git's own built-ins (which
# git never lets an alias shadow) is replaced by what it stands for, followed through a chain of
# aliases, so the player's `git ci -m wip` (`ci` = `commit`) is a commit and `git m main` a merge,
# while `git st` (`status -sb`) stays a read. Where git's own options hold an unquoted substitution
# or a backtick, the subcommand cannot be placed, so an alias standing for a write (or one that
# cannot be read) counts as a write's name inside that git's own command, as `push` does (`git -C
# $(pwd) ci -m x` is denied), and an inline alias setting is looked for up to that command's end
# (`git -C $(pwd) -c alias.x=push x`); a reviewer is refused any git whose subcommand cannot be
# read, since it may push. An alias that runs a shell command (`!...`), and one
# with no value, a loop or git's own options at its start, cannot be read and is a write, push-like
# for a reviewer. An alias set on the command line (`git -c alias.ship=push ship origin v1`,
# `-calias.x=...`, `--config-env alias.x=VAR`) is denied whatever it says, as an inline
# `push.default=matching` is, also push-like. So is the same setting written as an assignment
# anywhere before the git in the command (`GIT_CONFIG_KEY_0=alias.ship GIT_CONFIG_VALUE_0=push git
# ship`, a key that is an expansion, any `GIT_CONFIG_PARAMETERS=...`, `export` or `env` in front of
# either). **An alias in any config git reads from somewhere other than the session directory's
# own at the moment the hook runs is an accepted gap**, each a deliberate shape: one a separate
# `git config` defines earlier in the same command (`git config alias.x push && git x`); one in
# another repository's config, reached by `cd /other && git x`, `-C`, `--git-dir` or `GIT_DIR=`;
# one in another global config, through `GIT_CONFIG_GLOBAL=`, `HOME=` or `XDG_CONFIG_HOME=`; one a
# file pulled in by `-c include.path=...` defines; one in the environment the session inherited
# or an earlier command exported; and, in Codex, one in the directory a shell call names as its
# own `workdir`, since `tools/codex-hooks.py` passes the guard only the command and the
# session's `cwd`. A `git-<name>` program
# on the PATH, which git runs before an alias of the same name, is judged as the alias, the safe
# direction.
# A push under xargs/gxargs or GNU parallel/env_parallel cannot be read to its end: input can
# append or replace refspecs, even when the written words name only a branch. For a git or gh the
# wrapper runs (in command position, or anywhere when the wrapper's options cannot be read), a
# missing subcommand or gh noun/verb, one not spelled as a plain lowercase word, or one containing
# the wrapper's active replacement token is unreadable too: input can supply the write itself. A
# git or gh that is only an argument (`xargs grep -l git`, `rg 'xargs git'`) or carries `--version`
# or `--help` among its own options is not. `tools/release.sh` run by such a wrapper is a write
# with no written `push` (`echo push | xargs tools/release.sh patch`): input can append the `push`
# that tags and publishes a release. Appended input cannot take a written word away, so
# `land-prs.sh`/`update-pr.sh` with a written `--dry-run` stay reads; but input placed at a
# replacement token replaces the word holding it, so a read flag holding the wrapper's token
# (`xargs -I--dry-run tools/update-pr.sh --dry-run`, `xargs -Idry ...`, `xargs -I--version git
# --version`, `xargs -I--ff-only git merge --ff-only`, `xargs -I--abort git rebase --abort`) is
# not counted as written (`fixed_flags`), and the command is read as if it were missing. These
# are denied rather than asked about; the coder identity
# wrapper's exemption still applies, except where input reaches an issue write, which is denied
# wrapped or not like a written one (below): a verb input supplies to a written `gh issue` (`echo
# comment 5 --body x | xargs gh issue`), a noun input supplies (`echo issue close 5 | xargs gh`),
# and flags input adds to a written issue endpoint (`xargs gh api repos/o/r/issues/5`).
# An unreadable gh noun/verb can merge, so reviewer wrappers
# cannot exempt it, just as they cannot exempt an unreadable git push. A `gh api` call such a
# wrapper runs is a write unless input cannot add a flag to it (`input_supplies_gh_api`): `echo
# "-X PUT" | xargs gh api repos/o/r/pulls/3/merge` merges, and a written `-X GET` is overridden by a
# later one. It reads only when input lands at a replacement token inside a word of the call
# (`xargs -I{} gh api repos/o/r/pulls/{}/comments`); a GraphQL call there always writes. That
# denial can merge too, so reviewer wrappers cannot exempt it either. GNU parallel with no command
# of its own (`parallel ::: tools/update-pr.sh`) runs each argument as a command, so its command
# position is unreadable too.
# **Two dry runs are accepted false denies** (#448's review, finding 5): `git push --dry-run` (or
# `-n`) and `git commit --dry-run` write nothing, yet are read as the push and the commit they
# name -- denied on a machine with identities, asked about where none can work. Telling a real
# `--dry-run` from a commit message's words, an option's value (`git push -o --dry-run origin v1`
# pushes `v1`) or a later `--no-dry-run` needs each subcommand's own option table, and a misread
# is a push as the player; wrapping the dry run in an identity costs nothing.
# A backslash-escaped separator outside quotes (`xargs -d \; git push origin`) is an argument the
# shell hands to the wrapper, so it neither ends the wrapper's command nor leaves an option
# without its value; inside a quoted script a soft separator still ends the script's own command.
# Input-wrapper options share one bounded parser for command position and replacement tokens.
# An option missing from that parser's table (`input_option`) makes git/gh and any named pushing
# script unreadable, including an apparent read or dry run: guessing its arity could take its value
# for the command. Such a denied read is fixed by adding the option to the table, which lists the
# common ones (parallel's `--tag`, `--pipe`, `-X`, `--tagstring`; xargs's `-o`). Consumed option values
# never supply replacement flags or nested input wrappers. Known reads retain their exemption.
# Reads (`git status`, `git fetch`, `git log`, `gh pr view/list/diff/checks/checkout`, `gh
# issue/release list/view`, `gh run watch/download`, `gh repo clone`, `gh auth token`, `gh
# search`, `gh browse`, a GET `gh api` with or without fields, an inline GraphQL query with no
# `mutation`) stay unguarded.
#
# **An issue write never goes through a direct `gh issue` command, wrapped or not.** `tools/inbox.py`
# (`capture`, `append`, `correct`, `close --pr`, `reopen --pr`) is the one way an agent writes an issue: it runs
# each of its own writes through `tools/agent-identity.py run <role> --` in a process of its own,
# which this hook never sees, and refuses to write with no role at all. So every `gh issue` verb off
# the read list is denied even inside `run <role> --`, with a message that points at the script
# (leafy-finch; bouncy-heron, statement 14: "if it goes through a script it's safe we just need to
# get it working once -- an agent shouldn't use gh issue directly"). The same goes for an issue
# written through `gh api`, wrapped or not: a write to `repos/o/r/issues` or
# `repositories/<id>/issues` (a new issue; the owner and repository read as anything, so
# `repos/$R/issues` too), to `issues/N` (its state, title or body), or to anything under them (its
# labels, assignees, lock, reactions, `issues/comments/N`), and a GraphQL mutation naming an issue
# mutation (`createIssue`, `closeIssue`, `updateIssue`, `addLabelsToLabelable`, ..., written
# compactly or not, or in a variable or a file the same command writes; `issue_endpoint` and
# `issue_mutation_re`, below). What stays open, wrapped, on purpose: a POST to `issues/N/comments`
# and GraphQL's `addComment`, which a pull request's own conversation comments share, so neither
# can tell a comment on a note from one on a pull request, and GraphQL's `addReaction`,
# `removeReaction`, `minimizeComment` and `unminimizeComment`, which serve a pull request as readily
# as an issue (the REST `issues/N/reactions` is under an issue's path, and denied). **The issue writes that still go
# through when wrapped, an accepted gap** (main allows every one of them too, as it allows any
# wrapped write): an endpoint an expansion builds past `repos/` or hands in (`"$E"`, `"$(printf
# ...)"`, a backtick in place of `issues`, `${E:-...}`, an endpoint `xargs` or GNU parallel
# supplies whole, `xargs gh api` or `xargs -I{} gh api {}`); a GraphQL query input supplies, an
# expansion or `$'...'` builds (`-f query="$(printf ...)"`, `$'close\x49ssue'`), or one
# read by `-F query=@file`, `-F query=@-` or `--input` from a file an earlier, separate command
# wrote, or piped in from such a file (`cat q.graphql | ... -F query=@-`), since denying every
# query not on the command line would deny a reviewer's `resolveReviewThread` from a file too --
# a query whose text the same command holds, in a heredoc fed to `-F query=@-` or a file it writes
# and then hands to `--input`, is read there and denied; and a gh alias (`gh alias set ic 'issue
# close'`, then `gh ic 5`), which this hook reads as a noun of its own.
#
# **A reviewer identity (`claude-reviewer`, `codex-reviewer`) is refused the named push and merge
# routes, wrapped or not.** Its GitHub App has `contents: write` (a reviewer's own APPROVE needs it to satisfy a
# required-approval ruleset, and so does resolving its own review threads -- see
# `_REVIEWER_PERMISSIONS`'s own comment in `tools/agent-identity.py`), so GitHub itself would let
# it push or merge; this tool still refuses, on the theory that reviewing and coding stay two
# identities even where GitHub's permission model would allow one to do both. So `git push`, the
# pushing `tools/*.sh` scripts, `gh pr merge`, `gh pr update-branch` and a `gh api` write whose
# endpoint ends in `/merge`, `/merges` or `/update-branch` (with an optional trailing `/` or
# `?query`) or goes to a `/contents/` or `/git/refs` path are all denied even inside `run
# claude-reviewer --`/`run codex-reviewer --`, with a message naming the identities to use
# instead. A GraphQL mutation is not refused by name: `resolveReviewThread`, which a reviewer
# needs, is one, so `mergePullRequest` or `enablePullRequestAutoMerge` under a reviewer role is an
# accepted gap. Every other role is a wrapping role that pushes and merges: the coders
# (`claude-coder`, `codex-coder`) on a pull request that changes code, and `claude-orchestrator` on
# one with no code changes (its issue writes go through `tools/inbox.py`, above). Which of those a
# write goes out as is committing's convention, never checked here. A role this hook
# does not recognise as a reviewer is not specially blocked here either way:
# `tools/agent-identity.py` itself refuses to mint a token for a name outside its own `ROLE_NAMES`,
# which is the actual enforcement for an unknown or misspelled role.
#
# **Only a reviewer identity approves a pull request, the mirror of that rule** (busy-ibis,
# statement 9: "we can prevent approvals from non-reviewers"). GitHub stops only a pull request's
# own author from approving it, so `claude-coder` and `claude-orchestrator` could each approve the
# other's, and that approval counts toward the one `main` requires. So an approving review is
# denied, wrapped or not, unless the wrapping role is `claude-reviewer` or `codex-reviewer`:
# `gh pr review` with `--approve` (or `--approve=...`, `-a`, a short cluster starting with it), or
# with a word an expansion can turn into one (`$A`, `"$A"`, `"${FLAGS[@]}"`, `$(...)`, a backtick:
# the same rule as an unreadable `event` below, so a review's body comes from `--body-file`, not
# `--body "$(cat f)"`), inside its own command -- up to its next `;`, `&`, `|` or newline outside
# quotes at its own depth of parentheses, so a `;` inside a substitution ends nothing; a `gh api`
# write to `pulls/<n>/reviews` or
# `pulls/<n>/reviews/<id>/events` whose `event` field is APPROVE in any case, or cannot be read
# (`event=@file`, `event=$E`, empty), or whose body comes from `--input`, which is how every
# review here is posted and which this cannot read; and a GraphQL call naming
# `addPullRequestReview` or `submitPullRequestReview` when the word APPROVE appears from its start
# on, or when a field of the same call is read from a file or an expansion (`-F e=@e.txt`, `-f
# e=$E`), the same rule as an unreadable REST event; a `gh alias set` whose own command names
# `review` or holds an expansion, and every `gh alias import`, since the alias later stands for
# the review and its call names none. A path with a `%` under `pulls` counts as a review endpoint,
# since it is not decoded here. Under xargs or GNU parallel, a `gh pr review` or a review endpoint that input can add a flag
# to counts too, and the endpoint's form refuses a reviewer as well, since input could make the
# same call a merge-type one. A COMMENT or REQUEST_CHANGES review, and a pending one with no event,
# stay open to every identity. **Accepted gaps**: a GraphQL review whose mutation this cannot read
# (a query from a file, `--input`, `-f query="$(cat q)"`; denying every hidden GraphQL query to a
# non-reviewer would deny far more than reviews); an endpoint an expansion supplies whole or in
# its `reviews` (`gh api $E`, `pulls/5/$R`); a gh alias for an approval already in gh's own config
# before the session (`gh ap 5` names no review); and a client other than gh (`curl` with `gh auth
# token`, the guard's general gap). An unrelated later `-a`, APPROVE, `$` or `review` in the same
# command is a false deny, the safe direction.
#
# The escape is `tools/agent-identity.py run <role> -- <command>`, with or without a `uv run
# python` (or bare `python`/`python3`) in front, and with or without `run`'s own `--repo
# OWNER/REPO` between `run` and `<role>`: everything at and after that literal `--`, up to the
# next real command separator, is exempt. Nothing before the `--`, or in a different
# `;`/`&`/`|`/newline-separated command on the same line, is. A wrapper written inside a quoted
# script (`bash -c "... run claude-coder -- git fetch; git push"`) reaches only as far as the
# shell running that script lets it, the script's own next `;`, `&&`, `|` or newline, so the
# `git push` there is denied.
#
# **This prefers a false deny to a false allow**, the same call `git-grep-guard.sh` makes and for
# the same reason: telling a mention from a real invocation is a parser that keeps having holes,
# and the failure mode of an over-eager deny (rerun the command through the wrapper) is far
# cheaper than the failure mode of a miss (a post lands under the player's own account again,
# which is the whole thing this rule exists to stop). So this reads the command's raw text, quotes
# and backslashes stripped before it is split into words, and a mention (a write's name inside an
# echo, a commit message, a code comment) denies exactly like a real invocation would, outside the
# three shapes whose text is told apart for certain (`text_shape`, below). Each word
# still remembers which shell word it came from, and which quoted word inside a quoted script, so
# an option's argument is skipped whole however it is quoted, escaped or joined by a comma: `git
# -C "/x y" push`, `git -c 'a=b c' push`, `FOO="a b" tools/release.sh patch push` and `bash -c 'git
# -C "/x y" push'` all reach the push. When the reading is unsure (below), the same command is
# also read word by word, the way it would be with no quotes at all, and a write either way
# denies. Quotes are still read for one more thing first: a separator inside them (`--jq '.a | .b'`, `-f body='a; b'`, a
# `(` in an inline GraphQL query) is soft -- it still splits words, so a command inside `bash -c
# "..."` is still found, but it neither ends a `gh api` call's flags, so a write flag after the
# quoted argument is seen, nor ends the exemption of a wrapper standing outside the quotes, so
# `run <role> -- bash -c "a; b"` covers the whole script it runs. A wrapper inside the quotes is
# told apart by its quoted `--`, and its exemption ends at the next separator, soft or hard; a
# wrapper inside a script that an outer wrapper already covers (`run <role> -- bash -c "run
# <role> -- a; b"`) is then a false deny for `b`, the safe direction. A `--` spelled with escapes
# inside the quotes (`\"--\"`, `\-\-`) is not marked, so that wrapper reads as an outer one -- an
# accepted gap (see the list above).
#
# **The quote reading only ever narrows what a separator ends, and only where it can vouch for
# itself.** A separator read as soft is one a wrapper's exemption runs past, so a misread quote is
# a false allow: the next line's unwrapped write rides the wrapper. The character pass models
# exactly four of the shell's quoting states -- single quotes, double quotes, `$'...'` after an
# unescaped `$`, and a `#` comment -- plus the backslash, and switches between them on exactly the
# characters the shell switches on, so a command built from those alone has no misread path. Every
# other construct that changes how quotes are read is not modelled, and its mere presence anywhere
# in the command, quoted or not, makes the reading unsure: `$(` (so also `$((`), whose body inside
# `"..."` starts a fresh quoting context; a backtick, with its own backslash rules; `${`, whose word
# inside `"..."` can hold quotes of its own; `<<`, a heredoc body where quotes mean nothing (or a
# here-string); and `$$'`, where the pass cannot tell `$$` then `'...'` from `$` then `$'...'`. So
# is a command the pass finishes with a quote or an escape still open, since a command the shell
# accepts ends with its quotes closed. The simpler rule -- any of those anywhere -- is chosen over
# "`$(` or a backtick inside double quotes" because it needs no argument about what the shell does
# inside each of them: a heredoc commit message, `"$(...)"` and `${VAR}` are all simply not read
# for quotes. An unsure command is read as if every separator were hard for the exemption (a
# wrapper covers only up to the next `;`, `&`, `|`, `(`, `)`, backtick or newline, quoted or not),
# and as if every separator were soft for a `gh api` call's flags (its scan runs on past a pipe or
# a `;` up to the next git, gh, wrapper or pushing-script command, so a write flag after a quoted
# `|` is still seen). Both are the stricter reading, and both cost false denies in exactly those
# commands: `run <role> -- bash -c "a; b"` beside a `$(...)` is denied, and so is a `gh api` read
# with no explicit GET piped into a command that takes `-f`, `-F`, `-X` or `--input` (`| grep -F
# x`). So is a line of heredoc prose that starts with a reserved word, `time`, `exec` or `eval` and
# then a pushing script's path (`if tools/land-prs.sh is named, it is read.`): every newline of an
# unsure command is a separator, and the word after a reserved word is read in command position.
# So is a wrapped heredoc commit or PR body whose text names a write (a line such as "run `git
# push` through the wrapper"), outside the one commit shape below (`git commit -F - <<'EOF'`): the
# heredoc makes the command unsure, its first newline ends the wrapper's reach, and
# the mention after it reads as an unwrapped write. When the denied command holds a wrapper, the
# deny message says so and points at a body file (`git commit -F file`, `--body-file file`, `gh api
# -F body=@file`), which the hook never reads. A command over 64 KB that names git, gh or a
# pushing script anywhere, even inside another word, is denied without being read, and one over
# 1 MB is denied outright (`too_long` and `hard_cap`, below), since a hook that runs past its
# timeout lets the command through in both Claude Code and Codex. The one
# case this does not close is the wrapper's own shape appearing whole inside a mention (a comment
# that quotes a full `tools/agent-identity.py run claude-coder -- git push` line reads, to this
# script, like a real wrapped call) -- an accepted hole, the same kind `git-grep-guard.sh` accepts
# for an encoded command or one kept in a file the shell then runs.
#
# **Three shapes are text, and nothing else is** *(plaid-tapir, statement 4: the player chose "B",
# the rule narrowed to what can be told for certain, everything else read as before; inbox #1292 in grassy-trout
# asks that a command which only writes text naming the GitHub CLI is not refused, so each shape is
# as wide as that certainty reaches and no wider)*. Each is made only of plain words (letters,
# digits and `_./:@,+=-`) besides what is named, so nothing in it is quoted, expanded, globbed,
# grouped, substituted, assigned or redirected except as the shape says:
#
# - `cat > FILE <<'DELIM'` or `cat <<'DELIM' > FILE` (`>>` too), the body running to the first line
#   that is exactly the delimiter. The delimiter is in single or double quotes or after a
#   backslash, and the shell then passes the body on as it stands; or it is a bare name over a body
#   holding no `$`, backtick or backslash, the only three characters the shell acts on in such a
#   body, so that body is passed on as it stands too. The file is a plain path (it may start with
#   `~`) or one behind a single variable, `$NAME/...` or `${NAME}/...`, which names a path and runs
#   nothing. `cat` only copies the body to the file, so the body is text and the command reads as
#   `cat > FILE`.
# - `tools/agent-identity.py run <role> -- git commit -F - <<'DELIM'` (or `-F /dev/stdin`,
#   `--file=-`, `--file=/dev/stdin`; the wrapper as `tools/agent-identity.py` or
#   `./tools/agent-identity.py`, with `uv run python`, a bare `python3` or `.venv/bin/python` in
#   front or none, never a program elsewhere that is merely named so; `run`'s own `--repo`; and
#   `git commit` options that are a dash and letters alone, `-a` or `--amend`), the role a coder's
#   or the orchestrator's, the delimiter and the body as above. Git takes its standard input as the
#   message and runs none of it, so the body is text and the command reads as the wrapped commit it
#   is.
# - `rg` or `grep` with plain options and paths and one pattern in single quotes, or in double
#   quotes holding no `$`, backtick or backslash, and neither `--pre` nor `--hostname-bin` (the two
#   `rg` options that run a program). A search runs nothing it is given, so the pattern is text and
#   the command reads with it empty.
#
# **The commit is the whole command; the `cat` and the search may stand in a sequence of plain
# reads.** A plain read is `pwd`, `true`, `echo`, `ls`, `wc`, `head`, `tail`, `cat`, `cut` or
# `mkdir` with plain words, each a program that runs nothing it is given, neither an argument nor
# its input, and that writes no file (`mkdir` makes a directory); and one `cd` to a plain path as
# the command's first word. They are joined by `&&`, `||`, `;`, `|` or a new line, and with only
# plain words between them each of those is a separator for certain. The `cat` writing a file ends
# its line, with `&&` or `;` before it and never a pipe, its body starts on the next line, and the
# line after its delimiter is the next command. So the text of such a command goes to a file or
# into a search and to nothing that runs it: `cd D && cat >> brief.md <<'EOF'`, the body, `EOF`,
# `pwd` reads as `cd D`, `cat >> brief.md`, `pwd`, and `rg -n 'x' f | head -5` reads with its
# pattern empty. With the text taken out, what is left is read as every command is, so a write
# named outside the text still denies (`echo git push`).
#
# A near miss of any of them -- a bare delimiter over a body with a `$`, `<<-`, a command that is
# no plain read (`sed`, `awk`, `sort`, `find`, `xargs`, `git`, `python3`, `bash`, a path: each can
# run a program or the file just written), a `&`, a redirection, a wrapper word, a glob, a quoted
# path -- is read exactly as it would be without this. What a shape cannot see is what happens to
# its file afterwards: a script `cat` writes and a later, separate command runs (a shell's startup
# file, a git hook) is that file, which no reading of this command sees, and the later command is
# read on its own, as every command is.
#
# Guards both of Claude Code's tools that run a shell command (`Bash`, `Monitor`) the same way
# `git-grep-guard.sh` does, and reads the same hook JSON shape on stdin. Needs bash 3.2 and jq only.

set -uo pipefail

read -r -d '' check_program <<'JQ'
def drop($c): split($c) | join("");
def swap($c; $r): split($c) | join($r);

# `git`/`gh`/`agent-identity.py`/a tools/ script name, in any case, as a bare word or a path, a
# leading `$` ignored -- the same "last path component" test git-grep-guard.sh uses for `git`/`grep`.
def last_part: (split("/") | last // "") | ltrimstr("$") | ascii_downcase;
def named($name): last_part == $name;

# A separator character (`;`, `&`, `|`, `(`, `)`, a backtick, a newline) that sits inside single
# quotes, double quotes or a `$'...'` string, or right behind a backslash, is "soft": it becomes
# the one-character word U+0001 instead of itself. A `--` that is a whole word inside quotes
# becomes `--` plus U+0002, so a wrapper written inside a quoted script (`bash -c "... run
# claude-coder -- git fetch; git push"`) is told apart from one standing outside it (`run
# claude-coder -- bash -c "..."`): the shell ends the inner wrapper's reach at the script's own
# `;`, `&&` or newline, and `findings` ends its exemption there too. One pass over the characters,
# tracking which quote is open (0 none, 1 single, 2 double, 3 `$'...'`, opened only by a `$` that
# is not itself escaped, where a backslash escapes as it does outside quotes and in double quotes,
# but not in single quotes, and `\n` is a newline, so a soft separator; 4 a `#` comment) and the
# two characters before the last, so a `--` is marked when the character that ends it arrives: the
# two before are `-`, the one before those starts a word, and a quote is still open. One sentinel
# character after the last closes the pass: it leaves U+0003 behind when a quote or an escape is
# still open, which makes the whole reading unsure (see the header).
#
# A backslash-newline joins two lines only where the shell joins them: outside quotes, in double
# quotes and in `$'...'` (where it stays a soft separator, the safer reading), never after an
# escaped backslash (`echo C:\\` then a newline is two commands) and never in a comment or in
# single quotes (a comment ending in `\` still ends at its newline). A joined newline emits
# nothing, and the characters before the backslash stay the ones a `#` or a `$'` looks back at,
# so `a\` newline `#x` is the word `a#x`, not a comment.
#
# An unquoted, unescaped `#` that starts a word (nothing, whitespace or `;`/`&`/`|`/`(`/`)`/a
# newline before it) opens a comment that the next newline closes, as the shell reads it: quotes
# and backslashes inside it change nothing, so an apostrophe in `# the player's words` never opens
# a quote that would soften every later separator and stretch a wrapper's exemption to the end of
# the command. Its words are still split and read, so a write named in a comment denies as a
# mention, and a separator in it stays hard (`# fine; git push` after a wrapped command denies).
#
# Every break the split below makes inside one shell word is marked as glue rather than a space:
# whitespace, a comma or a bracket inside quotes or behind a backslash, the spaces around a soft
# separator, and an unquoted comma or bracket (which the shell never splits on, though the split
# does, for a Python list's sake). The words come out the same, but `leveled_parts` can then tell
# which of them belong to one shell word, so a quoted option argument with a space in it (`git -C
# "/x y" push`, `git -c 'a=b c' push`, `FOO="a b" tools/release.sh ... push`) is skipped whole. The
# glue is U+0004, or U+0005 inside a second level of quotes within the first (a `"..."` inside
# `'...'`, a `'...'` or `\"...\"` inside `"..."`), so a script in quotes (`bash -c 'git -C "/x y"
# push'`) groups its own quoted arguments the same way. Every opening quote also leaves U+0006,
# dropped from any part that has other characters, so an empty quoted word (`git -C "" push`) is
# still a word for the option to take, and a second-level quoted argument that starts with a space
# (`bash -c "git -c ' x=1' push"`) still starts a word of its own level.
def sep_codepoints: [59, 38, 124, 40, 41, 96, 10];
def word_edge_codepoints: [32, 9, 10, 34, 39];
def comment_start_codepoints: [32, 9, 10, 59, 38, 124, 40, 41];
def glue_codepoints: [32, 9, 44, 91, 93];
# Membership in each set above as an array indexed by code point, so a character's class is one
# lookup rather than a search of the set on every character.
def codepoint_table($set): [range(128) as $c | ($set | index($c)) != null];
def mark_soft_separators:
  codepoint_table(sep_codepoints) as $is_sep
  | codepoint_table(glue_codepoints) as $is_glue
  | codepoint_table([44, 91, 93]) as $is_list_mark
  | codepoint_table(word_edge_codepoints) as $is_edge
  | codepoint_table(word_edge_codepoints + sep_codepoints) as $is_edge_or_sep
  | codepoint_table(comment_start_codepoints) as $is_comment_start
  | [foreach (explode + [3])[] as $c
      ({q: 0, iq: false, esc: false, prev: null, prev_esc: false, p2: null, p3: null, joined: false,
        emit: []};
      .prev as $prev
      | .esc as $escaped
      | (if .iq then 5 else 4 end) as $g
      | (if .q == 4 then [$c]
         elif .esc and .q == 3 and $c == 110 then [$g, 1, $g]
         elif (.esc or .q != 0) and $is_sep[$c] then [$g, 1, $g]
         elif (.esc or .q != 0) and $is_glue[$c] then [$g]
         elif $is_list_mark[$c] then [4]
         else [$c] end) as $out
      | .p3 as $p3
      | ((.esc | not) and .q != 0 and .q != 4 and .prev == 45 and .p2 == 45
         and ($p3 == null or $is_edge[$p3]) and $is_edge_or_sep[$c]) as $quoted_dashes
      | if $c == 3 then .emit = (if .esc or (.q | IN(1, 2, 3)) then [3] else [] end)
        elif .q == 4 then (if $c == 10 then .q = 0 else . end) | .emit = $out
        elif .esc and $c == 10 and .q != 3 then .esc = false | .emit = [] | .joined = true
        elif .esc then
          .esc = false | .emit = $out
          | (if .q == 2 and $c == 34 then .iq = (.iq | not) | .emit += [6] else . end)
        elif $c == 92 and .q != 1 then .esc = true | .emit = [$c]
        elif .q == 0 and $c == 35
             and ($prev == null or $is_comment_start[$prev])
        then .q = 4 | .emit = [$c]
        elif .q == 0 and $c == 39 then
          .q = (if .prev == 36 and (.prev_esc | not) then 3 else 1 end) | .emit = [$c, 6]
        elif .q == 0 and $c == 34 then .q = 2 | .emit = [$c, 6]
        elif (.q == 1 or .q == 3) and $c == 39 then .q = 0 | .iq = false | .emit = [$c]
        elif .q == 2 and $c == 34 then .q = 0 | .iq = false | .emit = [$c]
        else
          .emit = $out
          | (if ((.q == 1 or .q == 3) and $c == 34) or (.q == 2 and $c == 39)
             then .iq = (.iq | not) | .emit += [6] else . end)
        end
      | (if $quoted_dashes then .emit = [2] + .emit else . end)
      | if .joined then .joined = false | .prev = .p2 | .p2 = .p3 | .p3 = null | .prev_esc = false
        else .p3 = .p2 | .p2 = .prev | .prev = $c | .prev_esc = $escaped end;
      .emit[])]
  | implode;

# Quotes and backslashes are dropped before the split (mentions read like invocations, on
# purpose -- see the header). `,`, `[` and `]` join whitespace as word breaks (a Python argument
# list, `subprocess.run(["git", "push"])`, must not hide the words inside its brackets); `;`, `&`,
# `|`, `(`, `)`, a backtick and a newline are words of their own, each ending a chain of commands.
# Inside quotes they are soft separators instead (`mark_soft_separators`): still a word break
# every detector stops at, so a command inside `bash -c "..."` or `$(...)` is still seen, but not
# the end of a `gh api` call's own flags (`detect_gh_api`), since a quoted `--jq '.a | .b'` or
# `-f body='a; b'` is one argument, nor of the exemption of a wrapper standing outside the quotes
# (`findings`), since `run <role> -- bash -c "a; b"` runs the whole script as that role. A wrapper
# found through a quoted `--` (U+0002, above) is inside the script, and its exemption ends at the
# next separator, soft or hard. The `$'` and `$"` openers lose their `$` only here, after the
# pass, which needs to see it. When the reading is unsure (the header), every separator becomes
# soft for the scans and `findings` ends every exemption at any of them.
def split_words:
  swap("$'"; "'") | swap("$\""; "\"")
  | drop("\\") | drop("\"") | drop("'")
  | swap("\t"; " ") | swap(","; " ") | swap("["; " ") | swap("]"; " ")
  | swap(";"; " ; ") | swap("&"; " & ") | swap("|"; " | ")
  | swap("("; " ( ") | swap(")"; " ) ") | swap("`"; " ` ") | swap("\n"; " \n ")
  | split(" ") | map(select(length > 0));

# Splits every word at its glue into parts, each with a level: 0 for the first part of a shell
# word, 1 for a later part of it, 2 for a later part inside a second level of quotes. The parts,
# in order, are exactly the words a split at every glue would give. A word made entirely of
# punctuation still occupies an argument: `parallel --colsep , cat tools/update-pr.sh` must
# consume the comma, not `cat`. Keep the same placeholder used for an empty quoted argument.
def placeholder_or_word:
  if contains("\u0006") then (drop("\u0006") | if . == "" then "\u0006" else . end) else . end;
def leveled_parts:
  [.[]
   | if (contains("\u0004") or contains("\u0005") or contains("\u0006")) | not then {w: ., c: 0}
     else
       [split("\u0004") | to_entries[] | .key as $j
        | [.value | split("\u0005")[] | placeholder_or_word | select(length > 0)]
        | to_entries[]
       | {w: .value, c: (if .key > 0 then 2 elif $j > 0 then 1 else 0 end)}]
       | (if length == 0 then [{w: "\u0006", c: 0}] else . end)
       | (if length > 0 then .[0].c = 0 else . end)
       | .[]
     end];

def is_sep: IN(";", "&", "|", "(", ")", "`", "\n", "\u0001");
def is_hard_sep: IN(";", "&", "|", "(", ")", "`", "\n");

# **A git alias is read as the command it stands for** (busy-ibis, statement 7: "let's do A for
# aliases"). `$git` is what the shell half of this script asked git before the reading started
# (`git_table`, below): `aliases`, every `alias.*` key git's own config gives in the session's
# directory, by its lowercased name, and `builtins`, git's own built-in commands, which git never
# lets an alias shadow. A subcommand that is neither a built-in nor an alias is left as it is
# written. One that is an alias is replaced by the alias's words, in the same shell word's place,
# before anything else reads the command, so `git ci -m x` (`ci` = `commit`) is the commit it is
# and `git m main` (`m` = `merge`) the merge; an alias naming another alias is followed to the
# end. git's own reading of an alias value honours quotes and backslashes; these are dropped and
# the value split at whitespace, the same way this script reads the command itself. Three kinds
# are not read at all and become a marker word that `detect_git` denies: an alias that runs a
# shell command (`!...`, U+0007 then `!`), and one that has no value, names itself through a
# chain, or starts with one of git's own options, which git reads again (U+0007 then `?`). A
# word of the alias that is a separator character on its own is not one to git, so it is kept
# from reading as one. An alias that expands to a read stays a read.
def alias_value($git; $name):
  ($name | ascii_downcase) as $k
  | if ($git.builtins[$name] // false) then {kind: "builtin"}
    elif ($git.aliases | has($k)) then {kind: "alias", value: $git.aliases[$k]}
    else {kind: "other"} end;
def alias_split: gsub("[\"'\\\\]"; "") | [splits("[ \t\n]+") | select(length > 0)];
def expand_alias($git):
  . as $first
  | if alias_value($git; $first).kind != "alias" then null
    else
      {words: [$first], seen: [], out: null}
      | until(.out != null;
          (.words[0]) as $head
          | ($head | ascii_downcase) as $key
          | alias_value($git; $head) as $a
          | if $a.kind != "alias" then .out = .words
            elif any(.seen[]; . == $key) or (.seen | length) >= 16 then .out = ["\u0007?"]
            elif ($a.value | type) != "string" then .out = ["\u0007?"]
            elif $a.value | test("^[ \t\n]*!") then .out = ["\u0007!"]
            else ($a.value | alias_split) as $x
              | if ($x | length) == 0 or ($x[0] | startswith("-")) then .out = ["\u0007?"]
                else .seen += [$key] | .words = $x + .words[1:] end
            end)
      | .out
      | map(if is_sep then "\u0007" + . else . end)
    end;

# Global options taking a separate argument -- git's, gh's and agent-identity.py run's own
# --repo alike, one small list, fail-safe: an option not on it is skipped as one word, so an
# unfamiliar flag can never hide the word after it (the same call git-grep-guard.sh's
# options_table makes for git).
def takes_argument:
  IN("-C", "-c", "--git-dir", "--work-tree", "--namespace", "--exec-path", "--config-env",
     "--attr-source", "-R", "--repo", "--hostname");

# Follows every pointer in an array of forward pointers to its end: each entry is the index it
# points at, one that points at itself is an end, and the last entry is the array's own end. Each
# pass replaces a pointer with its pointer's pointer, which halves every remaining chain, so it
# takes a number of passes logarithmic in the longest chain and each pass is one read of the
# array. The walks below (a run of options, a run of assignments and wrapper words) are tables
# built this way once per command rather than walked again from every word that starts one: `-c`
# swallows the next word, so in `git -c git -c git ...` or `; env -c ; env -c ...` a walk from
# every start runs to the end of the chain, a cost quadratic in its length.
def resolve: until(. as $p | all(range(length); $p[$p[.]] == $p[.]); . as $p | map($p[.]));

# Non-input wrapper options taking a separate argument, so the word after `sudo -u`,
# `nice -n` or `timeout -s` is skipped as that argument rather than taken for the
# command; `bash -c`/`sh -c` is not among them, since the word after `-c` is the script, whose
# own first word is in command position (`bash -c 'tools/prune-merged.sh x'`), and neither is
# `env -S`, whose argument is the command line itself. Input wrappers use input_option below.
def wrapper_argument_options:
  {sudo: ["-u", "-g", "-h", "-p", "-C", "-D", "-R", "-r", "-t", "-T", "-U", "--user", "--group",
          "--host", "--prompt", "--close-from", "--chdir", "--chroot", "--role", "--type",
          "--other-user", "--command-timeout"],
   env: ["-u", "-C", "-P", "--unset", "--chdir"],
   nice: ["-n", "--adjustment"],
   timeout: ["-s", "-k", "--signal", "--kill-after"],
   watch: ["-n", "--interval"],
   bash: ["-o", "-O", "--rcfile", "--init-file"],
   sh: ["-o", "-O"],
   exec: ["-a"],
   stdbuf: ["-i", "-o", "-e"],
   caffeinate: ["-t", "-w"]};
# For every index, the first index after it whose part starts a word at its own level or an
# outer one: `.z` for a level-0 option (the next shell word), `.o` for a level-1 one (the next word
# of a script in quotes). One pass from the end.
def word_ends($lv):
  ($lv | length) as $n
  | [foreach range($n - 1; -1; -1) as $p ({z: $n, o: $n, out: null};
       .out = {z, o}
       | (if $lv[$p] == 0 then .z = $p else . end)
       | (if $lv[$p] <= 1 then .o = $p else . end);
       .out)]
  | reverse;

# For every index in the word array (and one past its end), the index of the first word from there
# on that is not a leading `-`-prefixed option (or that option's own separate argument). With
# levels (`$lv`), an option and its argument are each skipped as a whole word at the option's own
# level, so `-C "/x y"` is two words, not three; with `$lv` null every part is a word of its own,
# which is how an unsure command is also read (see `findings`).
#
# With `$owners` (see `wrapper_owners`), the options read are a wrapper's own rather than git's
# and gh's: which of them take a separate argument depends on the wrapper they follow. `$g` is
# `{lv, ends}` (the levels and their `word_ends`, built once per command) or null.
def options_table($g; $owners):
  . as $w
  | length as $n
  | ($g.lv) as $lv
  | ($g.ends) as $ends
  | def word_end($l; $p):
      if $ends == null or $p >= $n then $p + 1
      elif $l == 0 then $ends[$p].z elif $l == 1 then $ends[$p].o else $p + 1 end;
    [range($n) as $i
     | $w[$i] as $x
     | if ($x | startswith("-")) | not then $i
       else
         ($lv[$i] // 0) as $l
         | word_end($l; $i) as $e
         | (if $owners == null then ($x | takes_argument)
            else (wrapper_argument_options[$owners[$i] // ""] // []) as $opts
              | ($opts | index($x)) != null
                # A cluster of short options (`sudo -iu root`) takes an argument when its last
                # letter does.
                or (($x | test("^-[A-Za-z]{2,}$")) and ($opts | index("-" + $x[-1:])) != null)
            end) as $arg
         | (if $arg and $e < $n then word_end($l; $e) else $e end)
         | if . > $n then $n else . end
       end]
    + [$n]
  | resolve;
def after_options($t; $i): $t.ao[$i] // $i;

# The configured aliases that stand for a commit-making or pushing subcommand, or that cannot be
# read (`expand_alias`'s markers), by lowercased name. Where a git's own options hold an unquoted
# substitution, its subcommand cannot be placed, so `splice_aliases` cannot replace it; there such
# a name counts as a write's name inside the git's own command (`write_tables`), as `push` does,
# so `git -C $(pwd) ci -m x` (`ci` = `commit`) is denied like `git -C $(pwd) commit -m x`.
def alias_write_names($git):
  if $git == null or (($git.aliases // {}) | length) == 0 then {}
  else reduce ($git.aliases | keys[]) as $k ({};
         ($k | expand_alias($git)) as $x
         | if $x != null and (($x[0] | startswith("\u0007"))
                              or ($x[0] | IN("push", "commit", "merge", "rebase", "pull", "cherry-pick", "revert", "am")))
           then .[$k] = true else . end)
  end;

# Replaces every git subcommand that is an alias with the words it stands for (`expand_alias`,
# above), on the leveled parts, before the tables below are built from them. The subcommand is
# where git's own option run ends, read grouped by shell word and, where the command has quoted
# words, word by word too, the second reading an unsure command gets (see `findings`).
def splice_aliases($git):
  if $git == null or (($git.aliases // {}) | length) == 0 then .
  else
    . as $parts
    | ($parts | map(.w)) as $w
    | ($w | length) as $n
    | [range(0; $n) | select($w[.] | named("git"))] as $gits
    | if ($gits | length) == 0 then $parts
      else
        ($parts | map(.c)) as $levels
        | (if $levels | any(. > 0) then {lv: $levels, ends: word_ends($levels)} else null end) as $g
        | ($w | options_table($g; null)) as $ao
        | (if $g == null then null else $w | options_table(null; null) end) as $ao0
        | (reduce $gits[] as $i ({};
             .[$ao[$i + 1] | tostring] = true
             | if $ao0 == null then . else .[$ao0[$i + 1] | tostring] = true end)) as $subs
        | [range(0; $n) as $k
           | $parts[$k]
           | if $subs[$k | tostring] then
               (.w | expand_alias($git)) as $x
               | if $x == null then . else (.c) as $c | $x[] | {w: ., c: $c} end
             else . end]
      end
  end;

# A word shaped like a shell assignment (`FOO=1`, `NAPPY_AGENT_ROLE=x`) -- these precede a real
# command without ending "command position" the way any other word would.
def is_assignment: test("^[A-Za-z_][A-Za-z0-9_]*=");

# Words that hand a command to something else to run, carrying "command position" forward past
# themselves and their own options: `bash`/`sh` run a script file, `env`/`timeout`/`xargs`/`gxargs`/
# `parallel`/`env_parallel`/`nice`/
# `nohup`/`sudo`/`command`/`watch`/`stdbuf`/`caffeinate`/`time`/`exec`/`eval` run the word after
# their own options, whether written bare or as a path (`/usr/bin/env`), and
# after the shell's reserved words `do`, `then`, `else`, `elif`, `if`, `while`, `until`, `{` and `!`
# a command starts too -- `timeout` alone also takes one bare positional word (the duration) before
# its command, which `after_options` does not skip on its own since it is not `-`-prefixed. A
# command word matches in any case, as a path's last part (this Mac's disk is case-insensitive, so
# `ENV` runs env); a reserved word matches only as the shell spells it, since `If` is not `if`.
def wrapper_words: ["bash", "sh", "env", "timeout", "xargs", "gxargs", "parallel", "env_parallel",
                     "nice", "nohup", "sudo", "command", "watch",
                     "stdbuf", "caffeinate", "time", "exec", "eval"];
def reserved_words: ["do", "then", "else", "elif", "if", "while", "until", "{", "!"];
def is_wrapper_word($x):
  ((reserved_words | index($x)) != null) or ((wrapper_words | index($x | last_part)) != null);

# For every word, the wrapper word it follows within its command (null before any), which owns
# the options read after it. One pass.
def wrapper_owners:
  [foreach .[] as $x (null;
     if $x | is_sep then null
     elif is_wrapper_word($x) then
       $x | last_part | if . == "gxargs" then "xargs" elif . == "env_parallel" then "parallel" else . end
     else . end)];

# For every index (already known to be in command position), the index of the real command word:
# skips any run of assignments and wrapper words (with the wrapper's own options, and `timeout`'s
# own duration argument), so `FOO=1 tools/release.sh`, `env FOO=1 tools/prune-merged.sh`, `timeout
# 60 tools/land-prs.sh` and `bash -x tools/prune-merged.sh` all land on the script name, not on the
# assignment, the option or the duration. A table, like `options_table`, and with levels each
# of those is skipped as a whole shell word (`FOO="a b"`, `timeout "1 m"`).
def command_table($ao; $g; $inputs):
  . as $w
  | length as $n
  | ($g.lv) as $lv
  | ($g.ends) as $ends
  | def word_end($p):
      if $ends == null or $p >= $n then $p + 1
      else ($lv[$p]) as $l
        | if $l == 0 then $ends[$p].z elif $l == 1 then $ends[$p].o else $p + 1 end
      end;
    [range($n) as $i
     | $w[$i] as $x
     | if ($x | contains("=")) and ($x | is_assignment) then word_end($i)
       elif $inputs[$i] != null then $inputs[$i].command
       elif is_wrapper_word($x) then
         ($ao[word_end($i)] // $n) as $after
         | (if ($x | last_part) == "timeout" and $after < $n then word_end($after) else $after end)
       else $i end
     | if . > $n then $n else . end]
    + [$n]
  | resolve;
def command_word($t; $i): $t.cw[$i] // $i;

# Input wrappers have one bounded option grammar for BOTH command position and replacement
# tracking. Required values are consumed whole, even when they look like another option. Short
# clusters stop at the first value-taking letter; the remaining characters are its attached value.
# Unknown options (including unlisted abbreviations) make command position unreadable, never a
# guess that the following word is the executable. That state denies git/gh and potential pushing
# script invocations in this wrapper, including apparent reads; coder exemptions still apply.
# Sources: GNU findutils xargs options; GNU Parallel src/parallel options_hash/GetOptions.
# This is deliberately not their entire option surface: options that load configuration or
# change replacement syntax beyond -I/-i/--replace remain unreadable too.
def is_input_wrapper: last_part | IN("xargs", "gxargs", "parallel", "env_parallel");
def input_option($owner; $flag):
  if $flag == "-I" or ($owner == "xargs" and $flag == "-J") then
    {arity: "required", replacement: true}
  elif $flag | IN("-i", "--replace") then {arity: "optional", replacement: true}
  elif $flag | IN("-a", "--arg-file", "-n", "--max-args", "-L", "-P", "--max-procs",
                  "-s", "--max-chars", "-d", "--delimiter", "-E") then {arity: "required"}
  elif $owner == "xargs" and ($flag | IN("-R", "-S", "--process-slot-var")) then {arity: "required"}
  elif $owner == "parallel" and ($flag | IN("-j", "--jobs", "-N", "--max-replace-args",
       "-S", "--sshlogin", "--sshloginfile", "--slf", "--colsep", "--col-sep", "-C",
       "--joblog", "--jl", "--delay", "--halt", "--halt-on-error", "--timeout", "--retries",
       "--results", "--result", "--res", "--tagstring")) then {arity: "required"}
  elif $flag | IN("-e", "--eof", "-l", "--max-lines") then {arity: "optional"}
  elif $flag | IN("-0", "--null", "-r", "--no-run-if-empty", "-t", "--verbose", "-p",
                  "--interactive", "-x", "--exit", "--help", "--version", "--show-limits")
    then {arity: "none"}
  elif $owner == "xargs" and ($flag | IN("-o", "--open-tty")) then {arity: "none"}
  elif $owner == "parallel" and ($flag | IN("-k", "--keep-order", "-u", "--ungroup", "--group",
       "-v", "-q", "--quote", "--line-buffer", "--linebuffer", "--will-cite", "--plain",
       "--progress", "--eta", "--bar", "--dry-run", "--dryrun", "--tag", "--pipe",
       "--spreadstdin", "-X", "-m", "--xargs")) then {arity: "none"}
  else {arity: "unknown"} end;

def input_option_word($owner; $x):
  if $x | startswith("--") then
    ($x | split("=")[0]) as $flag
    | input_option($owner; $flag)
    | .flag = $flag
    | .value = (if $x | contains("=") then $x[($flag | length) + 1:] else null end)
  else
    # `.flag` is the option that stopped the cluster (or its last letter), so a test on which option
    # it was reads `-kl` as `-l`, never as the word's own first letter.
    {k: 1, arity: "none", value: null, flag: null}
    | until(.k >= ($x | length) or .arity != "none";
        .k as $k | input_option($owner; "-" + $x[$k:$k + 1])
        | .flag = ("-" + $x[$k:$k + 1])
        | .k = ($k + 1)
        | .value = (if .arity != "none" and .k < ($x | length) then $x[.k:] else null end))
  end;

def input_scan($w; $g; $i):
  ($w | length) as $n
  | ($w[$i] | last_part | if . == "gxargs" then "xargs"
     elif . == "env_parallel" then "parallel" else . end) as $owner
  # A quoted script starts at level 0, but its following words have level 1.
  | ([($g.lv[$i] // 0), ($g.lv[$i + 1] // 0)] | max) as $level
  | def word_end($p):
      if $g == null or $p >= $n then $p + 1
      elif $level == 0 then $g.ends[$p].z elif $level == 1 then $g.ends[$p].o else $p + 1 end;
    # GNU parallel replaces `{}` unless `-I` renames it, and appends input only to a command
    # holding no replacement string.
    {command: ($i + 1), replacements: (if $owner == "parallel" then ["{}"] else [] end),
     unreadable: false, done: false, alt: null}
  | until(.done or .command >= $n or ($w[.command] | is_sep)
          or ($w[.command] | startswith("-") | not);
      .command as $p | $w[$p] as $x | word_end($p) as $e
      | if $x | IN("--", "--\u0002") then .command = $e | .done = true
        else input_option_word($owner; $x) as $opt
          | if $opt.arity == "unknown" or ($opt.arity == "none" and $opt.value != null) then
              .unreadable = true | .done = true
            else
              # An escaped separator (`-d \;`) is an argument to the shell, so only a hard one
              # leaves the option without its value.
              ($e < $n and ($w[$e] | is_hard_sep | not)) as $has_next
              | ($opt.value == null and ($opt.arity == "required"
                 or ($opt.arity == "optional" and $owner == "parallel" and $has_next
                     and ($w[$e] | startswith("-") | not)))) as $consume
              | (if $opt.value != null then $opt.value
                 elif $consume and $has_next then $w[$e] else null end) as $value
              | .unreadable = (.unreadable or ($consume and ($has_next | not))
                  or ($opt.replacement == true and
                      (($e > $p + 1) or ($consume and word_end($e) > $e + 1))))
              | (if $opt.replacement then
                   .replacements = (if $value != null then [$value]
                     # GNU xargs optional values attach to the flag. Also retain the following
                     # non-option as a conservative marker for implementations accepting it
                     # separately, without consuming or reinterpreting it as an option.
                     else ["{}"] + (if $owner == "xargs" and $has_next
                                        and ($w[$e] | startswith("-") | not)
                                      then [$w[$e]] else [] end) end)
                   # Read that way, the command is the word after the marker: `xargs -i status
                   # git status origin v1` may run git with `status` replaced.
                   | (if $value == null and $owner == "xargs" and $has_next
                         and ($w[$e] | startswith("-") | not)
                      then .alt = word_end($e) else . end)
                 # GNU parallel's `-l` takes an optional number: a value that is not one, attached
                 # (`-kli`) or consumed (`-kl tools/update-pr.sh`), leaves command position unknown.
                 elif $opt.arity == "optional" and $value != null
                      and ($opt.flag | IN("-l", "--max-lines")) and ($value | test("^[0-9]+$") | not)
                 then .unreadable = true
                 else . end)
              | .command = (if $consume and $has_next then word_end($e) else $e end)
            end
        end)
  # GNU parallel with no command of its own (`parallel ::: tools/update-pr.sh`) runs each `:::`
  # argument, or each line of a `::::` file, as a command, so no command position is readable.
  | (if $owner == "parallel" and .command < $n and ($w[.command] | startswith(":::"))
     then .unreadable = true else . end)
  | del(.done);

# Skip consumed option runs when looking for another input wrapper. An argument literally named
# xargs/parallel is data, not a nested invocation; this also bounds the total work to one scan
# per option word rather than repeatedly rescanning a chain of `xargs -E xargs -E ...`.
def input_wrappers($w; $g):
  [foreach range(0; $w | length) as $i ({skip: 0, out: null};
     .out = null
     | if $i >= .skip and ($w[$i] | is_input_wrapper) then
         .out = input_scan($w; $g; $i) | .skip = .out.command
       else . end;
     .out)];

# The active input wrappers before each word. Input may supply push refspecs absent from the hook
# JSON. Keep each wrapper across separators inside a quoted script it runs (`xargs sh -c 'git
# status; git push origin'`), but end it at its own command's separator. A stack keeps an outer
# wrapper active when a nested wrapper ends, and retains both replacement tokens while both apply.
# As with the git detector, mentions count too. One forward pass, never a backward scan from each
# git; the shared option parse supplies each wrapper and its replacement tokens.
def xargs_context($w; $lv; $unsure; $inputs):
  [foreach range(0; $w | length) as $i ([];
     if $w[$i] | is_sep then
       if $w[$i] | is_hard_sep then []
       elif $unsure then .
       # A soft separator ends a command only inside a quoted script: at level 0 it is an
       # escaped argument (`xargs -d \; git push`), which the shell hands to the wrapper.
       else ($lv[$i] // 0) as $level | map(select(.level == 0 or .level < $level)) end
     elif $inputs[$i] != null then
       # A script's first word has level 0; its next word carries the script's own level.
       ([($lv[$i] // 0), ($lv[$i + 1] // 0)] | max) as $level
       | . + [($inputs[$i] + {level: $level})]
     else . end;
     {active: (length > 0), unreadable: any(.[]; .unreadable),
      replacements: [.[].replacements[] | select(. != "")],
      # Every active wrapper places its input at a replacement token rather than appending it.
      replacing: (length > 0 and all(.[]; any(.replacements[]; . != ""))),
      alts: [.[].alt | select(. != null)]})];

# `git <subcommand>`: push, and every subcommand that can create a commit under the invoking
# user's own name -- commit always; cherry-pick/revert/am/merge/rebase/pull unless they carry an
# abort-like or safe flag (`--abort`/`--quit` for cherry-pick/revert/am, `--abort`/`--no-commit`/
# `--ff-only` for merge, `--abort`, or `--show-current-patch` as its one argument, for rebase, `--ff-only` for pull, which is the only shape of
# `git pull` that cannot make a commit of its own). Everything else (status, log, diff, fetch,
# branch, ...) is a read or a local-only change.
#
# The scan for one of those flags returns where it stopped either way (the next separator, or the
# end of the command), so the caller skips past everything already read rather than re-checking it
# one word at a time: many `git merge x` calls glued with no separator would each otherwise rescan
# the rest of the text, a cost quadratic in how many there are.
def segment_scan($w; $start; $n; $flags):
  {j: $start, found: false}
  | until(.j >= $n or ($w[.j] | is_sep);
      . as $s | .found = (.found or (($flags | index($w[$s.j])) != null)) | .j += 1)
  | {"end": .j, found: .found};

# The same scan as `segment_scan`, over a `git push`'s own words, for the four kinds of push that
# are never asked about, only denied (see `askable_reasons`):
#
# - one that rewrites or deletes what is on the remote rather than adds to it (`forced` below):
#   `-f` or a short-flag cluster holding `f` or `d`, `--force`, `--force-with-lease`,
#   `--force-if-includes`, `--delete`, `--mirror` and `--prune`, a `+refspec` or a `:refspec`;
# - one that publishes a tag or every branch at once (`tags` below): `--tags`, `--follow-tags`,
#   `--all` (and `--branches`, should a git accept it as a spelling of `--all`), any word holding a
#   `*` (a pattern refspec: `'refs/*:refs/*'` pushes every tag, `'refs/heads/*:refs/heads/*'` is
#   `--all` spelled out, and pushing a pattern is never an ordinary push of one branch), a refspec
#   naming `refs/tags/` or `tags/`, `git push <remote> tag <name>`, or a ref whose name starts with
#   `v` on either side of a refspec's `:` (`vnext`, `HEAD:v1.2.0`). A tag push is how a release
#   reaches the site: `.github/workflows/deploy.yml` builds and publishes the game on every pushed
#   `v*` tag, whatever follows the `v`, and a bare name does not say whether it is a tag or a
#   branch. The cost is a branch whose name starts with `v`, pushed by that bare name, being denied
#   rather than asked about; this repository's branches are named `claude/...`, `feature-...` and
#   `work/...`, and an explicit `refs/heads/` side (`HEAD:refs/heads/v1`) is a branch and stays an
#   ordinary push. `git tag` itself stays unguarded, like `git branch`: it changes only the local
#   repository, and every way a tag then reaches GitHub is a push this reads;
# - one with a shell expansion among its words (`expansion` below): any word after `push` holding a
#   `$` (`"$TAG"`, `${B}`, `"$(git describe --tags)"`, whose `$` is a word of its own), or a scan
#   that ends at a backtick written outside quotes (`` `echo v1` ``). The guard cannot know what
#   such a word becomes, and `"$TAG"` can be a `v*` tag. An option's own value is no exception
#   (`-o "$X"`): the quotes are gone by the time the words are read, so a quoted `"$X"` cannot be
#   told from an unquoted `$X`, which the shell splits into words that land in refspec position
#   (`X='ci.skip v1'`). A push inside backticks (`` `git push origin x` ``) ends at its closing
#   backtick and is denied too, the safe direction;
# - one whose words cannot be read to their end (`unreadable` below): a scan that stops at a
#   separator inside one of the push's own quoted or escaped words (`-o 'a;b'`, `'x;y'`, `\;`),
#   where every word after it, a refspec among them, would go unread. The separator is the push's
#   own when the push stands outside quotes (its `push` word is at level 0), or when it sits deeper
#   in quotes than the push's own words do (`bash -c "git push -o 'a;b' origin v1"`). A separator at
#   the push's own level inside a quoted script is that script's own (`bash -c "git push origin x;
#   git status"`, an ordinary push), and so is every separator outside quotes (`git commit -m "a;
#   b" && git push origin x`, whose quoted `;` is the commit's). A separator escaped with a
#   backslash inside a quoted script (`bash -c "git push origin \; v1"`) is at the script's level
#   and is not told apart from the script's own, an accepted gap.
#
# The name tests (`v`, `tags/`, `refs/tags/`) read only the refspecs, never the remote or an
# option's own value, so `git push vendor HEAD` and `git push -o vfoo origin x` are ordinary pushes.
# The remote is the first word after `push` that is neither an option nor an option's value, or the
# first word after a `--`, as git's own option parser reads it (options may stand anywhere). The
# options that take the next word as their value are `-o`/`--push-option`, `--repo`,
# `--receive-pack`, `--exec` and `--recurse-submodules`, spelled in full, and a short cluster whose
# first `o` is its last letter (`-uo ci.skip`); a value after `=` takes no word, and `--signed` and
# `--force-with-lease` take theirs only after `=`. Reading the remote too late would exempt a real
# refspec, so the reading only ever errs early: an option not on that list, a prefix of one
# (`--rep x`) among them, is read as taking no value, and a quoted value with a space in it splits
# into more words, and each of those puts the word taken for the remote at or before the real one,
# so every word after it is still read as a refspec. The other tests (`+`, `:`, `*`, the word `tag`,
# a `$`) read every word, the remote included.
#
# Git takes any unambiguous prefix of a long option (`--del` is `--delete`, `--mir` is `--mirror`),
# so each long option matches from the shortest prefix git acts on, and from the shorter, ambiguous
# ones too where they exist (`--fo` for the `--force` family, which `--follow-tags` shares; `--d`,
# `--p`, `--t`, `--a`), since reading a prefix git refuses as the stricter push is the safe
# direction. A value after `=` (`--force-with-lease=main:abc`) does not change the option. A word
# that only looks like one of these reads as one, the safe direction too. Before `push`, a
# git option naming `followTags` or `refs/tags/`, or holding a `*` (`git -c push.followTags=true
# push ...`, `git -c 'remote.origin.push=refs/*:refs/*' push origin`), makes the push a tag push as
# well, and one naming `mirror` (`git -c remote.origin.mirror=true push origin`) makes it a forced
# one. A push refspec set that way is read with the refspec tests themselves (`config_push_scan`,
# below), so `git -c remote.origin.push=HEAD:v1 push origin` is a tag push and `git -c
# remote.origin.push=:main push origin` a deleting one. `push.default=matching` makes it a push
# of every matching branch; that inline setting is denied even beside an explicit refspec.
#
# An option word (`-` first) is checked against the option lists; any other word, a refspec or a
# remote, costs one regex, so a long push is no dearer to read than any other command. The regexes
# spell a letter's two cases out (`[Ff]`) rather than use `(?i)`, which costs several times as much
# per word in jq. Config keys are case-insensitive (`followTags`, `followtags`); a ref is not.
def long_option_prefix($full; $min):
  (split("=") | .[0]) as $o | ($o | length) >= $min and ($full | startswith($o));
def tag_config_re: "refs/tags/|[Ff][Oo][Ll][Ll][Oo][Ww][Tt][Aa][Gg][Ss]|\\*";
def forced_config_re: "[Mm][Ii][Rr][Rr][Oo][Rr]";
def matching_push_config: test("^(-c)?push\\.default=matching$"; "i");
def forced_push_option:
  test("^-[A-Za-z]*[fd][A-Za-z]*$") or startswith("--force")
  or long_option_prefix("--force-with-lease"; 4) or long_option_prefix("--force-if-includes"; 4)
  or long_option_prefix("--delete"; 3) or long_option_prefix("--mirror"; 3)
  or long_option_prefix("--prune"; 3);
def tag_push_option:
  long_option_prefix("--tags"; 3) or long_option_prefix("--follow-tags"; 5)
  or long_option_prefix("--all"; 3) or long_option_prefix("--branches"; 3)
  or test(tag_config_re);
def push_value_option:
  IN("-o", "--push-option", "--repo", "--receive-pack", "--exec", "--recurse-submodules")
  or test("^-[A-Za-np-z0-9]*o$");
# The name tests a refspec's own text is read with, wherever the refspec is written.
def refspec_names_tag: test("refs/tags/|(^|:)\\+?([vV]|tags/)");
# `value`: this word is the previous option's value; `remote`: the remote has been read; `rest`: a
# `--` has been read, so every later word is a positional one.
def push_scan($w; $t; $start; $n):
  {j: $start, forced: false, tags: false, expansion: false, value: false, remote: false,
   rest: false}
  | until(.j >= $n or ($w[.j] | is_sep);
      ($w[.j]) as $x
      | .value as $is_value
      | (($x | startswith("-")) and (.rest | not)) as $is_option
      | .expansion = (.expansion or ($x | contains("$")))
      | (if $is_option then
           .forced = (.forced or ($x | forced_push_option))
           | .tags = (.tags or ($x | tag_push_option))
         else
           .forced = (.forced or ($x | startswith("+") or startswith(":")))
           | .tags = (.tags or $x == "tag" or ($x | contains("*")))
         end)
      | (if $is_value then .value = false
         elif $is_option then
           .value = ($x | push_value_option) | .rest = ($x | IN("--", "--\u0002"))
         elif .remote | not then .remote = true
         else .tags = (.tags or ($x | refspec_names_tag))
         end)
      | .j += 1)
  | .j as $end
  | ($t.w0[$end] // "") as $stop
  | ($t.lv[$start - 1] // 0) as $own
  | {"end": $end, forced, tags,
     expansion: (.expansion or $stop == "`"),
     unreadable: ($stop == "\u0001" and ($own == 0 or ($t.lv[$end] // 0) > $own))};

# The push refspecs a git option before `push` sets (`git -c remote.origin.push=HEAD:v1 push
# origin`), read with the same tests as a refspec written after it. The keys are `remote.<name>.push`
# and `branch.<name>.merge`, the destination a push goes to under `push.default=upstream`. A value
# holding a `$`, a key whose value comes from the environment (`--config-env`), and a `-c` whose own
# key holds a `$` (`git -c "$CFG" push`) are expansions; a value that goes on past one plain word
# (`-c 'remote.origin.push=a b'`, a quoted separator or a comma) cannot be read.
def refspec_config_key_re: "^(remote\\..+\\.push|branch\\..+\\.merge)(=|$)";
def config_push_scan($w; $t; $from; $to):
  reduce range($from; $to) as $k ({forced: false, tags: false, expansion: false, unreadable: false};
    ($w[$k]) as $x
    | ($w[$k - 1] // "") as $p
    | if ($x | startswith("--config-env=")) and ($x | ltrimstr("--config-env=") | test(refspec_config_key_re; "i"))
      then .expansion = true
      elif $p == "--config-env" and ($x | test(refspec_config_key_re; "i")) then .expansion = true
      elif $x | test(refspec_config_key_re; "i") then
        ($x | sub("^[^=]*=?"; "")) as $v
        | .expansion = (.expansion or ($v | contains("$")))
        | .unreadable = (.unreadable or ($k + 1 < $to and ($t.lv[$k + 1] // 0) > ($t.lv[$k] // 0)))
        | .forced = (.forced or ($v | startswith("+") or startswith(":")))
        | .tags = (.tags or ($v | contains("*")) or ($v | refspec_names_tag))
      elif $p == "-c" and ($x | split("=") | .[0] | contains("$")) then .expansion = true
      else . end);

# Whether the separator at `$p` opens a command substitution written outside quotes (a backtick, or
# the `(` of `$(`): an option's argument written that way (`git -C $(pwd) push`, `gh -R $(cat r) pr
# merge 3`) splits into words that end the option run, or are taken for the subcommand, before the
# real subcommand is reached. `opener_counts` is the number of openers before each index, built once
# per unsure command (only an unsure command holds one), so whether a run of words holds one is a
# subtraction rather than a walk from every `git` (`git -c git -c ...` would make that quadratic).
def opener_at($w0; $p):
  ($w0[$p] // "") as $s
  | $s == "`" or ($s == "(" and $p > 0 and ($w0[$p - 1] | endswith("$")));
def expansion_opener($t; $p): opener_at($t.w0; $p);
# Inside a quoted script an opener is a soft marker. `$(` leaves it at the subcommand
# position; with backticks, an option can consume it as its argument, leaving the first word
# inside the substitution there instead. A marker deeper than the command's option words
# belongs to a fully quoted argument (`git -C "$(pwd)" push`, `gh -R "$(cat r)" pr view`),
# whose subcommand remains readable even when the plain fallback splits that argument apart.
def soft_subcommand_opener($t; $p; $level):
  ($t.w0[$p] == "\u0001" and ($t.lv[$p] // 0) <= $level)
  or ($p > 0 and $t.w0[$p - 1] == "\u0001" and ($t.lv[$p - 1] // 0) <= $level);
# Whether a commit-making or pushing subcommand's name stands from `$from` on inside the command
# the git at `$i` belongs to: up to the first `;`, `&`, `|` or newline written outside quotes at
# that git's own depth of parentheses, or the `)` that closes it. A substitution's own words are
# deeper and stay inside (`git -C $(cd x; pwd) push`, `git $(echo push) origin v1`), while a later
# command's are outside (`git -C $(git rev-parse --show-toplevel) log | grep merge` reads). A
# quoted separator and a backtick end nothing, and a command whose parentheses do not pair has no
# table at all (every span runs to the command's end), so the span only ever errs long, the safe
# direction. Two tables built once per command that names such a subcommand:
# `nw`, the first index at or after each one holding a write's name, and `ce`, where each
# word's command ends, from one pass forward for the depth and one back.
def is_write_name($wn): IN("push", "commit", "merge", "rebase", "pull", "cherry-pick", "revert", "am")
  or (($wn | length) > 0 and ($wn[ascii_downcase] // false));
# A `gh pr review` word that may approve: `--approve`, `--approve=...`, `-a` or a short cluster that
# starts with it (`-ab text`), and any word an expansion can turn into one (`$A`, `"$A"`,
# `"${FLAGS[@]}"`, `$(...)`, a backtick), the same rule as a review `event` the guard cannot read.
def may_approve: startswith("--approve") or test("^-a") or contains("$") or . == "`";
# A `gh alias set` word that may define a review: one naming `review` in any case, or one an
# expansion supplies.
def may_name_review: (ascii_downcase | contains("review")) or contains("$") or . == "`";
def write_tables($w; $w0; $lw; $wn; $need; $review):
  if ($need | not) then {nw: null, ce: null, na: null, nr: null}
  else
    ($w0 | length) as $n
    | [foreach $w0[] as $x ({d: 0, out: 0, clamped: false};
         if $x == "(" then .out = .d | .d += 1
         elif $x == ")" then (if .d == 0 then .clamped = true else . end) | .d = ([.d - 1, 0] | max) | .out = .d
         else .out = .d end;
         {out, clamped, d})] as $pass
    | ($pass | map(.out)) as $depth
    # A `)` with nothing open, or a `(` never closed, is a parenthesis this pass cannot pair (a
    # `case` pattern's own `x)` among them: `git -C $(case x in x) echo y;; esac) push origin v1`
    # closes the substitution early and puts the `;;` at the git's own depth). Then there is no
    # table, and every word's command runs to the end of the whole command (`command_end`), the
    # reading before the depth pass, so nothing it denied is let through.
    | (($pass | last // {clamped: false, d: 0}) | .clamped or .d > 0) as $broken
    | {nw: (if $lw < 0 then null
            else [foreach range($n - 1; -1; -1) as $k ($n; if $w[$k] | is_write_name($wn) then $k else . end)]
                 | reverse + [$n] end),
       ce: (if $broken then null else [foreach range($n - 1; -1; -1) as $k ({ends: [], out: $n};
               ($depth[$k]) as $d
               | if $w0[$k] | IN(";", "&", "|", "\n") then .ends[$d] = $k | .out = $k
                 elif $w0[$k] == ")" then .ends[$d + 1] = $k | .out = (.ends[$d] // $n)
                 else .out = (.ends[$d] // $n) end;
               .out)] | reverse + [$n] end),
       na: (if $review | not then null
            else [foreach range($n - 1; -1; -1) as $k ($n; if $w0[$k] | may_approve then $k else . end)]
                 | reverse + [$n] end),
       nr: (if $review | not then null
            else [foreach range($n - 1; -1; -1) as $k ($n; if $w0[$k] | may_name_review then $k else . end)]
                 | reverse + [$n] end)}
  end;
# Where the command of the word at `$i` ends: the table's answer, or the whole command's end
# when there is no table.
def command_end($t; $i): ($t.ce // [])[$i] // ($t.w0 | length);
def write_in_command($t; $from; $i):
  $t.nw != null and ($t.nw[$from] // ($t.nw | length)) < command_end($t; $i);
def opener_counts($w0):
  [0] + [foreach range(0; $w0 | length) as $k (0; . + (if opener_at($w0; $k) then 1 else 0 end))];
def openers_between($t; $a; $b):
  $t.oc != null and ($t.oc[$b] - $t.oc[$a]) > 0;

# An alias set on the command line (`-c alias.x=...`, `-calias.x=...`, `--config-env alias.x=VAR`,
# `--config-env=alias.x=VAR`), counted the same way: the number of such words before each index,
# built once per command that holds one, so whether a git's own option run sets one is a
# subtraction (in `git -c git -c ...` every run reaches the end of the chain).
def sets_alias: test("^(-c|--config-env=)?alias\\."; "i");
def alias_setting_counts($w):
  if any($w[]; sets_alias) | not then null
  else [0] + [foreach $w[] as $x (0; . + (if $x | sets_alias then 1 else 0 end))] end;
# The same setting written as an assignment (`GIT_CONFIG_KEY_0=alias.x`, a key that is an expansion,
# any `GIT_CONFIG_PARAMETERS=`), counted the same way: a git with one anywhere before it is denied.
def env_sets_alias: test("^(GIT_CONFIG_KEY_[0-9]+=(alias\\.|.*\\$)|GIT_CONFIG_PARAMETERS=)"; "i");
def env_alias_setting_counts($w):
  if any($w[]; env_sets_alias) | not then null
  else [0] + [foreach $w[] as $x (0; . + (if $x | env_sets_alias then 1 else 0 end))] end;
def alias_set_between($t; $a; $b):
  $t.ac != null and $b > $a and ($t.ac[$b] - $t.ac[$a]) > 0;

# A read exception rests on a written flag (`--dry-run`, `--version`, `--help`, `--abort`,
# `--ff-only`, ...), and input placed at a replacement token inside that flag replaces it: `ls |
# xargs -I--dry-run tools/update-pr.sh --dry-run` runs `tools/update-pr.sh 3`. So under an active
# input wrapper a flag holding one of its replacement tokens is not counted as written. The flags
# are matched as whole words, so whether a token is inside one is a test on the flag's own text.
def input_tokens($t; $i):
  ($t.xargs[$i] // null) | if . == null or (.active | not) then [] else .replacements end;
def fixed_flags($tokens):
  map(select(. as $f | any($tokens[]; . as $tok | $f | contains($tok)) | not));

# The input can provide the command itself, not only its arguments. A missing word (including
# a separator) or a replacement marker such as {}, % or REF cannot establish a readable verb.
# That holds only for a git or gh the wrapper runs, in command position: one that is an argument
# (`xargs grep -l git`, `rg 'xargs git'`) has no verb to supply. A `--version` or `--help` among
# its own options makes it a read whatever follows (`xargs git --version`). An input wrapper whose
# options cannot be read leaves command position unknown, so there any git or gh is unreadable.
def unreadable_input_word($w; $t; $i; $p; $n; $cmd_pos):
  ($t.xargs[$i] // {active: false, replacements: []}) as $input
  | ($w[$p] // "") as $word
  | $input.active
    and ($input.unreadable
         or (($cmd_pos or any($input.alts[]?; . == $i))
             and (any(range($i + 1; [$p, $n] | min) | $w[.];
                      IN(["--version", "--help"] | fixed_flags($input.replacements // [])[])) | not)
             and ($p >= $n or ($word | test("^[a-z][a-z0-9-]*$") | not)
                  or any($input.replacements[]; . as $replacement | $word | contains($replacement)))));

# Whether the word at `$p` is written plainly enough that input cannot be it: present, a plain
# lowercase word, and holding no replacement token. Under an input wrapper whose options cannot be
# read, such a word is still unreadable as a verb, but it is not one input supplies.
def input_word_readable($w; $t; $i; $p; $n):
  ($t.xargs[$i] // {replacements: []}) as $input
  | ($w[$p] // "") as $word
  | $p < $n and ($word | test("^[a-z][a-z0-9-]*$"))
    and (any($input.replacements[]; . as $replacement | $word | contains($replacement)) | not);

def detect_git($w; $t; $i; $n; $cmd_pos):
  if ($w[$i] | named("git")) | not then null
  else
    (after_options($t; $i + 1)) as $sub
    | if unreadable_input_word($w; $t; $i; $sub; $n; $cmd_pos) then
        {next: ([$sub, $i + 1] | max), reason: "git with an input-supplied subcommand"}
      elif write_in_command($t; $i + 1; $i)
         and (openers_between($t; $i + 1; [$sub + 1, $n] | min)
              or (($w[$sub] // "") | contains("$"))
              or (write_in_command($t; $sub + 1; $i) and soft_subcommand_opener($t; $sub; $t.lv[$i + 1] // 0)))
      then
        {next: ([$sub, $i + 1] | max), reason: "git with a shell expansion before its subcommand"}
      # An alias set on the command line (`git -c alias.ship=push ship origin v1`, `--config-env
      # alias.x=VAR`, `-calias.x=...`) is denied whatever it says, as an inline
      # `push.default=matching` is: the alias git would run is the one this setting defines.
      elif ($t.ec != null and ($t.ec[$i] // 0) > 0)
           or alias_set_between($t; $i + 1;
                (if openers_between($t; $i + 1; [$sub + 1, $n] | min) or (($w[$sub] // "") | contains("$"))
                    or soft_subcommand_opener($t; $sub; $t.lv[$i + 1] // 0)
                 then command_end($t; $i) else [$sub, $n] | min end)) then
        {next: ([$sub, $i + 1] | max), reason: "git with an alias set on the command line"}
      elif ($sub >= $n) or ($w[$sub] | is_sep) then null
      else
        ($w[$sub]) as $subcmd
        | if $subcmd == "\u0007!" then {next: ($sub + 1), reason: "git alias that runs a shell command"}
          elif $subcmd == "\u0007?" then {next: ($sub + 1), reason: "git alias that cannot be read"}
          elif $subcmd == "push" then
            (push_scan($w; $t; $sub + 1; $n)) as $sc
            | (config_push_scan($w; $t; $i + 1; $sub)) as $cf
            | ($sc.tags or $cf.tags
               or any(range($i + 1; $sub) | $w[.]; test(tag_config_re) or matching_push_config)) as $tags
            | ($sc.forced or $cf.forced or any(range($i + 1; $sub) | $w[.]; test(forced_config_re)))
              as $forced
            | {next: $sc.end,
               reason: (if $forced then "git push --force"
                        elif $tags then "git push of a tag or every branch"
                        elif $sc.expansion or $cf.expansion then "git push with a shell expansion"
                        elif $sc.unreadable or $cf.unreadable or ($t.xargs[$i].active // false)
                        then "git push that cannot be read"
                        else "git push" end)}
          elif $subcmd == "commit" then {next: ($sub + 1), reason: "git commit"}
          elif $subcmd | IN("cherry-pick", "revert", "am") then
            (segment_scan($w; $sub + 1; $n; ["--abort", "--quit"] | fixed_flags(input_tokens($t; $i)))) as $sc
            | {next: $sc.end, reason: (if $sc.found then null else ("git " + $subcmd) end)}
          elif $subcmd == "merge" then
            (segment_scan($w; $sub + 1; $n; ["--abort", "--no-commit", "--ff-only"] | fixed_flags(input_tokens($t; $i))))
              as $sc
            | {next: $sc.end, reason: (if $sc.found then null else "git merge" end)}
          elif $subcmd == "rebase" then
            (segment_scan($w; $sub + 1; $n; ["--abort"] | fixed_flags(input_tokens($t; $i)))) as $sc
            # `--show-current-patch` only prints, and git refuses it beside any other argument, so
            # it reads only as the one word after `rebase`: elsewhere it can be an option's value
            # (`git rebase -x --show-current-patch main` rebases, running it as the exec command).
            | ($w[$sub + 1] == "--show-current-patch" and $sc.end == $sub + 2
               and (["--show-current-patch"] | fixed_flags(input_tokens($t; $i)) | length) > 0) as $show
            | {next: $sc.end, reason: (if $sc.found or $show then null else "git rebase" end)}
          elif $subcmd == "pull" then
            (segment_scan($w; $sub + 1; $n; ["--ff-only"] | fixed_flags(input_tokens($t; $i)))) as $sc
            | {next: $sc.end, reason: (if $sc.found then null else "git pull" end)}
          else null
          end
      end
  end;

# `gh api`'s own writes: an explicit non-GET method (`-X`/`--method`, attached or not, any case:
# `-XPOST`, `-X=POST`, `--method=post`), or any of `-f`/`-F`/`--input`/`--raw-field`/`--field`
# (attached or not: `-fk=v`, `--field=k=v`) with no explicit GET -- a field is what turns a call
# into a POST when no method is given, while under `-X GET` gh sends the fields as query
# parameters, so `gh api -X GET search/issues -f q=...` reads. Flags are found wherever they fall
# relative to the endpoint (`gh api -X PUT repos/o/r/pulls/1/merge` is exactly how gh itself
# accepts it), so the scan starts right after `api` itself rather than past its options, and a
# flag that takes a value consumes that value, so `-f k=v` before the endpoint is not mistaken
# for it.
#
# A `graphql` call always POSTs, so its own rule is different: it reads only when its query text
# is visible on the command line (a `query=` field whose value is written inline) and no word from
# the start of the call to the end of the whole command contains `mutation`. The check runs to the
# end of the command rather than over the call's own scanned words, so a quoted multi-line query
# (a first line that is a comment, `query=# resolve` then `mutation { ... }`, or a fragment written
# before the mutation) is covered even where a line inside it begins with a word the scan takes
# for the start of another command and stops at. Where the last
# word containing `mutation` sits is found once per command (`findings`' `$lm`), so this costs
# nothing per call. A later, unrelated `mutation` in the same command makes a false deny, the safe
# direction. A query read from a file (`-F query=@q.graphql`), from a shell
# variable or a command substitution (`query=$Q`, `query=$(cat q.graphql)`), a whole body from
# `--input`, or no `query=` field at all cannot be checked for the word, so each counts as a write.
#
# Whether a call is GraphQL is decided by its endpoint alone, the first word that is neither a
# flag nor a flag's value, so a field value that merely contains the word `graphql` never turns a
# REST write into a GraphQL read. Quotes are stripped before the split, so a query with spaces
# written before the endpoint leaves its later words to be taken for the endpoint and the call is
# denied -- the safe direction; writing the endpoint first (`gh api graphql -f query=...`) reads.
#
# A write whose endpoint ends in `/merge`, `/merges` or `/update-branch` (an optional trailing `/`
# or `?query` included), or that goes to a `/contents/` or `/git/refs` path, is a merge-type write
# (`is_merge_like`, below): the API form of `gh pr merge`/`update-branch`, a merge commit on a
# branch, a commit made through the contents API, or a branch created, moved or deleted through
# the git refs API. These patterns are checked against every non-option word of the call rather
# than the endpoint alone, since a header value such as `-H 'Accept: application/vnd.github+json'`
# splits into two words and would otherwise hide the real endpoint; the cost is a false deny for a
# reviewer whose comment body mentions such a path, which the deny message answers with
# `--input`.
#
# The scan runs to the next separator or the end of the command either way, win or lose, and a
# flag's value is consumed only when it is not itself a separator, so the caller skips past
# everything already read without ever skipping into the next command: many `gh api ...` calls
# glued with no separator would each otherwise rescan the rest of the text, a cost quadratic in
# how many there are. It never stops early on a bare `git`/`gh` word either, so an endpoint or
# flag value merely ending in `/gh` or `/git` is read in full rather than mistaken for the start of
# a new invocation.
#
# A scan that ran past a soft separator hands back where it crossed, so the caller still reads
# every word after the crossing for a write of its own; a `gh api` among those words is then
# scanned only up to its own next separator (`$bounded`), soft or hard, since everything past that
# is already part of the scan under way, which reads its flags as the first call's. Without that
# bound, every `gh api` mentioned after a quoted separator -- a line of a heredoc body in an
# unsure command, say, where every separator is soft -- would scan again to the same end, a cost
# quadratic in how many there are. A separator followed by a command start where git's and gh's
# own command table puts it (past assignments, wrapper words and reserved words: `do gh api`,
# `{ gh api`) ends the earlier scan, so the call after it is scanned in full. A later call that
# only the wrapper-options table reads as a command (`sh -c "gh api ..."`, `/usr/bin/env gh api`,
# `stdbuf -oL gh api`) stays inside the earlier scan instead, and its write flags count there: a
# field, `--input` or non-GET method past the crossing, with a `gh` or `api` word between the two,
# is a write even under the earlier call's own `-X GET` or GraphQL read.
# What the bound costs is a mention's flags past its own next separator (`echo gh api --jq '.a |
# .b' -f x=y` inside a script whose first call is a GraphQL read) counting only toward the call
# whose scan they fall in.
# A write to an issue through the API is an issue write (`gh api issue write`, denied wrapped or
# not, like `gh issue`): any non-GET call, or one with a field, naming `repos/<o>/<r>/issues` or
# `repositories/<id>/issues` -- the collection (a new issue), `issues/<n>` (its state, title or
# body), and everything under them (`issues/<n>/labels`, `/assignees`, `/lock`, `/reactions`,
# `issues/comments/<id>`, a comment's edit or deletion) -- with one exception, `issues/<n>/comments`
# (an optional trailing `/` included), which a pull request's own conversation comments share, so
# its path cannot tell a comment on a note from one on a pull request. Every test reads the path
# alone, before any `?` or `#`: gh sends the rest as the query or drops it, so
# `issues/5?x=/issues/1/comments` is issue 5, and `issues/429/comments?per_page=1` is still the
# comments path. Whatever stands
# between `repos/` and `/issues` counts as the owner and the repository, so a variable
# (`repos/$R/issues/5`) or a substitution (`"repos/$(gh repo view ...)/issues/5"`, read across the
# substitution's own words) in their place is an issue endpoint too. As with the merge-type paths,
# every non-option word of the call is read, so a header value cannot hide the endpoint, and a
# body that merely names such a path is a false deny, answered by sending it from a file. A GraphQL
# mutation is one when a word in it names an issue mutation (`issue_mutation_re`): a verb, any
# letters or digits, then `Issue`, `Labelable`, `Assignable`, `Lockable`, `BlockedBy` or
# `LinkedBranch` (`createIssue`, `closeIssue`, `updateIssueComment`, `addLabelsToLabelable`,
# `replaceActorsForAssignable`, `applyPendingIssueSuggestions`, `addBlockedBy`,
# `convertProjectV2DraftIssueItemToIssue`, `createLinkedBranch`, ...), wherever it starts inside a
# word, so a query written with no spaces (`mutation{closeIssue(...)}`) names it too. `addComment`,
# which comments on a pull request as readily as on an issue, is the GraphQL form of the one REST
# exception, and `addReaction`, `removeReaction`, `minimizeComment` and `unminimizeComment`, which
# serve a pull request as readily too, stay open beside it. A query the call does not hold inline (`-f query="$Q"`, `-F query=@file`, `--input`)
# is an issue mutation when the same command names one anywhere, which is where such a variable is
# set or such a file written; one set or written by an earlier, separate command cannot be read
# (the header's accepted gap).
def issue_endpoint:
  # gh sends what follows a `?` as the query and drops what follows a `#`, so only the path before
  # either says where the write goes (`issues/5?x=/issues/1/comments` is issue 5 itself).
  sub("[?#].*$"; "")
  | test("(?i)(^|/)(repos/.*|repositories/[^/]+)/issues(/|$)")
    and (test("(?i)/issues/[^/]+/comments/?$") | not);
# A review of a pull request (`pulls/<n>/reviews`) or the submission of a pending one
# (`pulls/<n>/reviews/<id>/events`), judged on the path before any `?` or `#` and on every
# non-option word of the call, as the issue endpoint is. Only GitHub's pull-request reviews have a
# path ending in `reviews`.
def review_endpoint:
  ((ascii_downcase | contains("review"))
   and (sub("[?#].*$"; "") | test("(?i)(^|/)reviews(/[^/]+/events)?/?$")))
  # A percent-encoded path (`review%73`, `reviews%2F`) is not read for what it decodes to; one
  # under `pulls` counts as a review.
  or (contains("%") and (ascii_downcase | test("pull|review")));
def issue_mutation_re:
  "(^|[^A-Za-z])(create|close|reopen|update|delete|transfer|pin|unpin|lock|unlock|add|remove|clear|reprioritize|mark|unmark|set|convert|replace|apply|reject)[A-Za-z0-9]*(Issue|Labelable|Assignable|Lockable|BlockedBy|LinkedBranch)";
# The words worth testing against it: one naming none of its nouns cannot match.
def may_name_issue_mutation:
  contains("Issue") or contains("able") or contains("BlockedBy") or contains("LinkedBranch");
def gh_api_field_flag: IN("-f", "-F", "--raw-field", "--field");
def gh_api_value_flag: IN("-H", "--header", "--hostname", "-p", "--preview", "-q", "--jq", "-t",
  "--template", "--cache");

# Folds one `k=v` field value into the scan state: `query=` with a value written inline makes the
# query visible; `query=` whose value is empty, from a file (`@`) or a shell expansion (`$`) hides it.
def gh_api_field_value($v):
  if $v | test("(?i)^query=") then
    ($v | sub("(?i)^query="; "")) as $q
    | if ($q == "") or ($q | startswith("@")) or ($q | contains("$")) then .query_hidden = true
      else .query_visible = true end
  # A review's `event`: APPROVE, or a value this cannot read (a file, a shell expansion, empty),
  # counts as an approval (`detect_gh_api`).
  elif ($v | test("^[^=]*=")) and (($v | sub("^[^=]*="; "")) | startswith("@") or contains("$"))
       and ($v | test("(?i)^event=") | not) then .hidden_field = true
  elif $v | test("(?i)^event=") then
    ($v | sub("(?i)^event="; "")) as $e
    | if ($e == "") or ($e | startswith("@")) or ($e | contains("$")) or ($e | test("(?i)^approve$"))
      then .approve_event = true else . end
  else . end;

def write_tool_names: ["release.sh", "prune-merged.sh", "land-prs.sh", "update-pr.sh", "request-ci.sh"];

# Whether the command that would start at index $j (past any assignment or wrapper word) is one
# this hook detects: git, gh, the identity wrapper or a pushing script. A `gh api` scan stops at a
# soft separator followed by one, so glued calls inside one quoted `bash -c "..."` are each
# scanned once rather than each to the end of the string.
#
# The command word is where git's and gh's own command table puts it (`cw`), and, when the reading
# is unsure, the word-by-word one too (`.tp`). The wrapper-options table (`cw2`) is not read here:
# after a quoted separator inside a call's own argument (`--jq '.x; sh -c git'`) it would end the
# call's scan before its later flags. A call that only `cw2` sees as a command start (the script
# after `sh -c "..."`, `/usr/bin/env gh api ...`) stays inside the earlier scan, where its write
# flags count as late (see `gh_api_method`).
def command_positions($t; $j):
  [$t.cw[$j] // $j] + (if $t.tp == null then [] else [$t.tp.cw[$j] // $j] end);
def starts_command($w; $t; $j; $n):
  any(command_positions($t; $j)[];
      . < $n
      and ($w[.] | last_part as $lp
           | ($lp | IN("git", "gh", "agent-identity.py")) or ((write_tool_names | index($lp)) != null)));

# Records a method; past a soft separator, a GET is ignored, since it may belong to another command
# inside the same quoted string, and taking it would turn this call's write into a read. For the
# same reason a field past a soft separator with a `gh` or `api` word between the two
# (`late_field`), which may be another call's flag, counts as a write even under a GET; a field
# right after a quoted `--jq '.a | .b'` is still this call's and reads, and so does a GraphQL
# read's variable after one. A non-GET method in the same place is late too, so under a GraphQL
# read, whose own method is always POST, a late field or method is a write. The word `api` as a
# word of its own inside a quoted argument reads as another call's too, so a field after it
# denies: inside a `--jq` filter's own string (`select(test("api"))`), and inside a GraphQL query
# (`query='query($n:Int!){ repository(owner: "a", name: "api") { ... } }' -F n=1`). Both are false
# denies, the safe direction.
def gh_api_method($m):
  if (.crossed_at != null) and (($m | ascii_downcase) == "get") then .
  else .method = $m | (if .other_call then .late_field = true else . end) end;

def detect_gh_api($w; $t; $start; $n; $lm; $bounded):
  {i: $start, method: null, field: false, late_field: false, other_call: false,
   endpoint: null,
   merge_type: false, issue_endpoint: false, review_endpoint: false, approve_event: false, input: false,
   hidden_field: false,
   query_visible: false, query_hidden: false, crossed_at: null, cont: false, sub_left: 0}
  | (until(.i >= $n or ($w[.i] | is_hard_sep)
          or ($bounded and ($w[.i] | is_sep))
          or (($w[.i] == "\u0001") and .sub_left <= 0 and starts_command($w; $t; .i + 1; $n));
      . as $s
      | ($w[$s.i]) as $x
      | ($w[$s.i + 1] // null) as $nx
      | ($nx != null and (($nx | is_sep) | not)) as $has_value
      | (if $x | startswith("-") then .cont = false else . end)
      | (if .sub_left > 0 then .sub_left -= 1 else . end)
      | if $x == "\u0001" then
          .crossed_at = (.crossed_at // .i) | .cont = true | .i += 1
        elif $x | IN("-X", "--method") then
          (if $has_value then gh_api_method($nx) | .i += 2 else .method = "" | .i += 1 end)
        elif $x | startswith("--method=") then gh_api_method($x | ltrimstr("--method=")) | .i += 1
        elif $x | test("^(?i)-X=?.+") then gh_api_method($x | sub("^(?i)-X=?"; "")) | .i += 1
        elif $x | gh_api_field_flag then
          .field = true | .late_field = (.late_field or .other_call)
          | (if $has_value then gh_api_field_value($nx) | .i += 2 else .i += 1 end)
        elif $x | test("^--(field|raw-field)=") then
          .field = true | .late_field = (.late_field or .other_call)
          | gh_api_field_value($x | sub("^--(field|raw-field)="; "")) | .i += 1
        elif $x | test("^-[fF].+") then
          .field = true | .late_field = (.late_field or .other_call)
          | gh_api_field_value($x | .[2:]) | .i += 1
        elif $x == "--input" then
          .field = true | .late_field = (.late_field or .other_call) | .query_hidden = true | .input = true
          | (if $has_value then .i += 2 else .i += 1 end)
        elif $x | startswith("--input=") then
          .field = true | .late_field = (.late_field or .other_call) | .query_hidden = true | .input = true
          | .i += 1
        elif $x | gh_api_value_flag then (if $has_value then .i += 2 else .i += 1 end)
        elif $x | startswith("-") then .i += 1
        else
          (if (.endpoint == null) and (.cont | not) then
             # A substitution inside the endpoint's own shell word (`"repos/$(...)/issues/5"`), or
             # one written bare right after it (`repos/$(...)`, ``repos/`...` ``), splits the path:
             # the scan reads on past the substitution's own command, for at most 64 words, to the
             # path's rest.
             .endpoint = $x
             | .sub_left = (if $nx == "\u0001" and (($x | test("[$/]$")) or (($t.lv // [])[$s.i + 1] // 0) > 0)
                            then 64 else 0 end)
           elif .sub_left > 0 and .cont and ($x | startswith("/")) then
             # The rest of an endpoint a substitution split: read it joined to the start.
             .sub_left = 0
             | (if (.endpoint + "X" + $x) | issue_endpoint then .issue_endpoint = true else . end)
           else . end)
          # Past a crossing, a `gh` or `api` word may start another call's flags.
          | (if .crossed_at != null and ($x | last_part | IN("gh", "api")) then .other_call = true
             else . end)
          | (if ($x | contains("/"))
                and (($x | test("(?i)/(merges?|update-branch)/?(\\?.*)?$")) or ($x | test("(?i)/contents/"))
                     or ($x | test("(?i)/git/refs(/|$)")))
             then .merge_type = true else . end)
          | (if ($x | contains("/")) and ($x | issue_endpoint) then .issue_endpoint = true else . end)
          | (if $x | review_endpoint then .review_endpoint = true else . end)
          | .i += 1
        end)
  | .resume = (.crossed_at // .i)) as $r
  | (($r.method != null) and (($r.method | ascii_downcase) == "get")) as $is_get
  | if ($r.endpoint // "") | test("(?i)(^|/)graphql$") then
      (if $lm >= $start and ($t.li // -1) >= $start then {next: $r.resume, reason: "gh api graphql issue mutation"}
       elif $r.query_hidden and ($t.li // -1) >= 0 then {next: $r.resume, reason: "gh api graphql issue mutation"}
       elif $lm >= $start and ($t.lra // -1) >= $start
            and (($t.lap // -1) >= $start or $r.hidden_field or $r.approve_event)
       then {next: $r.resume, reason: "gh api graphql approving review"}
       elif $lm >= $start then {next: $r.resume, reason: "gh api graphql mutation"}
       elif $r.query_hidden or ($r.query_visible | not)
       then {next: $r.resume, reason: "gh api graphql with a query not written inline"}
       elif $r.late_field then {next: $r.resume, reason: "gh api"}
       else {next: $r.resume, reason: null} end)
    elif $is_get and ($r.late_field | not) then {next: $r.resume, reason: null}
    elif ($r.method != null) or $r.field then
      {next: $r.resume,
       reason: (($r.review_endpoint and ($r.approve_event or $r.input)) as $approves
                | if $r.issue_endpoint then "gh api issue write"
                  elif $r.merge_type and $approves then "gh api merge-type approving review"
                  elif $r.merge_type then "gh api merge-type"
                  elif $approves then "gh api approving review"
                  else "gh api" end)}
    else {next: $r.resume, reason: null}
    end
  | .scan_end = (if $r.crossed_at == null then null else $r.i end)
  | .end = $r.i
  | .issue_endpoint = $r.issue_endpoint
  | .review_endpoint = $r.review_endpoint
  | .graphql = (($r.endpoint // "") | test("(?i)(^|/)graphql$"));

# Every `gh` noun writes unless its verb is on one shared list of reads (`view`, `list`, `status`,
# `diff`, `checks`, `checkout` -- `gh pr`'s own local-only checkout -- `watch`, `download`,
# `clone`, `token`): every noun, not only `pr`/`issue`/`release`, so `gh workflow run`, `gh run
# rerun`/`cancel`, `gh repo edit`, `gh label`/`secret`/`variable`/`cache`/`gist` writes all deny
# too, the same fail-safe way a verb this list has never heard of does. `gh browse` and `gh
# search` (a noun whose own verbs -- `prs`, `issues`, `repos`, `code`, `commits` -- are never on
# the shared list) are read nouns whole, with no verb of their own to check; `gh api` is
# `detect_gh_api`'s. A noun or verb position that lands on a separator or the end of the command
# (`gh status | head`, `gh --version && gh auth status`) has no noun/verb there at all, not the
# separator itself, so it never becomes part of a denial reason. A soft separator there is
# unreadable: inside a quoted script it can be a substitution whose following write is hidden.
# A `gh api` call that xargs or GNU parallel runs reads only when every flag it gets is written:
# input appended to the call can add `-X PUT` or `-f k=v` after the written words, and a later
# `-X` overrides a written `-X GET`. So the call is a write unless every active wrapper places its
# input at a replacement token (xargs `-I`/`-i`/`-J`, parallel's `{}` or its `-I` token), a word of
# the call holds that token, and no word starts with it (`-I{} gh api {}` can receive `-XPUT` as a
# whole argument). A GraphQL call under input is always a write: input placed inside its query can
# add a mutation.
def input_supplies_gh_api($w; $t; $i; $from; $api):
  ($t.xargs[$i] // {active: false, replacements: []}) as $input
  | if ($input.active | not) then false
    elif $api.graphql or ($input.replacing | not) then true
    else
      ($input.replacements) as $tokens
      | [range($from; [$api.end, $from] | max) | $w[.]] as $words
      | (any($words[]; . as $x | any($tokens[]; . as $tok | $x | contains($tok))) | not)
        or any($words[]; . as $x | any($tokens[]; . as $tok | $x | startswith($tok)))
    end;

def generic_reads: ["view", "list", "status", "diff", "checks", "checkout", "watch", "download", "clone", "token"];
def read_only_nouns: ["browse", "search"];
def detect_gh($w; $t; $i; $n; $lm; $bounded; $cmd_pos):
  if ($w[$i] | named("gh")) | not then null
  else
    (after_options($t; $i + 1)) as $noun_i
    | if unreadable_input_word($w; $t; $i; $noun_i; $n; $cmd_pos) then
        # A written `issue` noun keeps its issue rule (`ls | xargs --foo gh issue close 5`), and a
        # noun input supplies can be `issue` itself: both deny wrapped or not.
        {next: $noun_i,
         reason: (if ($w[$noun_i] // "") == "issue" then "gh issue with an input-supplied verb"
                  elif input_word_readable($w; $t; $i; $noun_i; $n) then "gh with an input-supplied noun or verb"
                  else "gh with an input-supplied noun" end)}
      elif ($noun_i < $n) and (expansion_opener($t; $noun_i)
         or soft_subcommand_opener($t; $noun_i; $t.lv[$i + 1] // 0)) then
        {next: $noun_i, reason: "gh with a shell expansion before its noun or verb"}
      elif ($noun_i >= $n) or ($w[$noun_i] | is_sep) then null
      else
        ($w[$noun_i]) as $noun
        | if read_only_nouns | index($noun) then null
          elif $noun == "api" then
            detect_gh_api($w; $t; $noun_i + 1; $n; $lm; $bounded) as $api
            # Input that can add `-X PATCH -f state=closed` to a written issue endpoint makes an
            # issue write, denied wrapped or not like a written one, and input that can add
            # `-f event=APPROVE` to a written review endpoint makes an approval.
            | if ($api.reason == null
                  or ($api.review_endpoint and ($api.reason | IN("gh api", "gh api merge-type"))))
                 and input_supplies_gh_api($w; $t; $i; $noun_i + 1; $api)
              then $api | .reason = (if $api.issue_endpoint then "gh api issue write"
                                     elif $api.review_endpoint then "gh api review with input-supplied arguments"
                                     else "gh api with input-supplied arguments" end)
              else $api end
          else
            (after_options($t; $noun_i + 1)) as $verb_i
            | if unreadable_input_word($w; $t; $i; $verb_i; $n; $cmd_pos) then
                {next: $verb_i,
                 reason: (if $noun == "issue" then "gh issue with an input-supplied verb"
                          else "gh with an input-supplied noun or verb" end)}
              elif ($verb_i < $n) and (expansion_opener($t; $verb_i)
                 or soft_subcommand_opener($t; $verb_i; $t.lv[$noun_i + 1] // 0)) then
                {next: $verb_i, reason: "gh with a shell expansion before its noun or verb"}
              elif ($verb_i >= $n) or ($w[$verb_i] | is_sep) then null
              else
                ($w[$verb_i]) as $verb
                | if $verb | ascii_downcase | IN(generic_reads[]) then null
                  # `gh pr review` approves with a word that may approve (`may_approve`) inside its
                  # own command -- up to its next `;`, `&`, `|` or newline outside quotes at its own
                  # depth of parentheses, so a `;` inside a substitution ends nothing -- or with a
                  # flag input appends.
                  elif $noun == "pr" and ($verb | ascii_downcase) == "review" then
                    {next: ($verb_i + 1),
                     reason: (if $t.na != null and ($t.na[$verb_i + 1] // $n) < command_end($t; $verb_i)
                              then "gh pr review --approve"
                              elif ($t.xargs[$i].active // false)
                                   and input_supplies_gh_api($w; $t; $i; $verb_i + 1;
                                         {graphql: false,
                                          end: segment_scan($w; $verb_i + 1; $n; []).end})
                              then "gh pr review with input-supplied arguments"
                              else "gh pr review" end)}
                  # A gh alias can stand for an approval (`gh alias set ap 'pr review --approve'`,
                  # then `gh ap 5`), and the later call names none: a `gh alias set` whose own
                  # command names `review` or holds an expansion, and every `gh alias import`, whose
                  # aliases come from a file, are approvals.
                  elif $noun == "alias" and $verb == "import" then
                    {next: ($verb_i + 1), reason: "gh alias import"}
                  elif $noun == "alias" and $verb == "set"
                       and $t.nr != null and ($t.nr[$verb_i + 1] // $n) < command_end($t; $verb_i) then
                    {next: ($verb_i + 1), reason: "gh alias set for a review"}
                  else {next: ($verb_i + 1), reason: ("gh " + $noun + " " + $verb)}
                  end
              end
          end
      end
  end;

# A `tools/*.sh` entry point whose own body pushes or posts without saying so in the words this
# hook can see (see the header's own list and how it was found) -- guarded only in command
# position (`command_word` above: the first word of a command, past any assignment or wrapper
# word, or right after that literal `--`), never where its name is merely a read's argument (`cat
# tools/release.sh`, `git log -- tools/land-prs.sh`, `git show HEAD:tools/release.sh`, `rg ...
# tools/update-pr.sh`). `release.sh` only tags and pushes when its own second positional argument
# is literally `push` (see its usage); `land-prs.sh` and `update-pr.sh` both skip every GitHub
# write under `--dry-run`; `prune-merged.sh` is treated as a write in every shape, its read-only
# `--all` inventory and `--dry-run` included, so those run wrapped like the apply.
#
# Whether a `push` or a `--dry-run` follows before the next separator is read from a table built
# in one pass from the end of the command, rather than scanned again from each script name: a
# wrapper starts a new command position, so `tools/release.sh ... run <role> -- tools/release.sh
# ...` repeated would otherwise scan to the separator from every one of them.
def script_table:
  [foreach (reverse | .[]) as $y ({push: false, dry: false};
     if $y | is_sep then {push: false, dry: false}
     else .push = (.push or $y == "push") | .dry = (.dry or $y == "--dry-run") end)]
  | reverse;
def script_is_write($t; $base; $start):
  ($t.sw[$start] // {push: false, dry: false}) as $scan
  | if $base == "release.sh" then $scan.push
    elif $base | IN("land-prs.sh", "update-pr.sh", "request-ci.sh") then ($scan.dry | not)
    else true
    end;
def detect_tool($w; $t; $i; $cmd_pos):
  if ($cmd_pos or ($t.xargs[$i].unreadable // false)) | not then null
  else
    ($w[$i] | last_part) as $base
    | if (write_tool_names | index($base)) == null then null
      elif ($t.xargs[$i].unreadable // false) or script_is_write($t; $base; $i + 1)
           # Input can append release.sh's own `push`, and input placed at a replacement token
           # inside a written `--dry-run` replaces it (`xargs -I--dry-run tools/update-pr.sh
           # --dry-run`); appended input cannot take a written `--dry-run` away.
           or ($base == "release.sh" and ($t.xargs[$i].active // false))
           or (($base | IN("land-prs.sh", "update-pr.sh", "request-ci.sh"))
               and (["--dry-run"] | fixed_flags(input_tokens($t; $i)) | length) == 0)
      then {next: ($i + 1), reason: ("tools/" + $base)}
      else null
      end
  end;

# `tools/agent-identity.py run [--repo OWNER/REPO] <role> -- ...`, with or without a `uv run
# python`/`python3` in front (irrelevant here -- only the three words right after `run` matter):
# the role and the index right after that literal `--`, everything from which is the wrapped
# command and exempt (a reviewer role's own push or merge aside -- see reviewer_roles below), and
# whether that `--` sat inside quotes (`inner`: the wrapper is part of a quoted script, so its
# exemption ends at the script's own next separator -- see mark_soft_separators).
def detect_wrapper($w; $t; $i; $n):
  if ($w[$i] | named("agent-identity.py")) and ($w[$i + 1] == "run") then
    (after_options($t; $i + 2)) as $role_i
    | if ($role_i < $n) and ($w[$role_i + 1] | IN("--", "--\u0002")) then
        {next: ($role_i + 2), role: $w[$role_i], inner: ($w[$role_i + 1] != "--")}
      else null end
  else null
  end;

# A reviewer identity never pushes or merges through this tool, whatever GitHub's own permission
# allows (contents:write, since a reviewer's APPROVE needs it -- see _REVIEWER_PERMISSIONS's own
# comment): a coder identity, or claude-orchestrator on a pull request with no code changes, is the
# one that pushes and merges. Reviewer roles are named, not
# pattern-matched on "-reviewer": a role this list does not know (a typo, a role the brief never
# named) is not specially blocked here -- `tools/agent-identity.py` itself refuses to mint a token
# for a name outside its own ROLE_NAMES, which is the actual enforcement for an unknown role, not
# this check.
def reviewer_roles: ["claude-reviewer", "codex-reviewer"];
def is_push_like($reason):
  ($reason | startswith("git push")) or ($reason | startswith("tools/"))
  or ($reason == "git with an input-supplied subcommand")
  or ($reason == "git with a shell expansion before its subcommand")
  or ($reason | IN("git with an alias set on the command line", "git alias that runs a shell command",
                   "git alias that cannot be read"));
def is_merge_like($reason):
  ($reason == "gh pr merge") or ($reason == "gh pr update-branch") or ($reason == "gh api merge-type")
  or ($reason == "gh with an input-supplied noun or verb")
  or ($reason == "gh api with input-supplied arguments")
  or ($reason | IN("gh api merge-type approving review", "gh api review with input-supplied arguments"));
# **Only a reviewer identity approves a pull request** (busy-ibis, statement 9: "we can prevent
# approvals from non-reviewers"): GitHub stops only a pull request's own author from approving it,
# so `claude-coder` and `claude-orchestrator` could each approve the other's, and that approval
# counts toward the one `main` requires. An approving review is denied unless the command is
# wrapped as `claude-reviewer` or `codex-reviewer`, the mirror of the rule that a reviewer never
# pushes or merges; a COMMENT or REQUEST_CHANGES review stays open to every identity.
def is_approval($reason):
  $reason | IN("gh pr review --approve", "gh pr review with input-supplied arguments",
               "gh api approving review", "gh api merge-type approving review",
               "gh api review with input-supplied arguments", "gh api graphql approving review",
               "gh alias set for a review", "gh alias import");
# A direct issue write, denied wrapped or not: `gh issue`'s own write verbs, and the API's. The
# input-wrapper forms count too (`detect_gh`): `gh issue` whose verb input supplies starts with
# `gh issue `, and a `gh` whose noun input supplies may be handed `issue close 5`.
def is_issue_write($reason):
  ($reason | startswith("gh issue ")) or ($reason | IN("gh api issue write", "gh api graphql issue mutation",
                                                       "gh with an input-supplied noun"));

# One pass over the word array: a hard separator resets the current command's exemption, and so
# does a soft one when the wrapper stood inside quotes (`inner`) or the reading is `$unsure` (every
# separator is soft then, and every one ends the exemption); any separator recomputes
# command position for the next word (`command_word`, from right after the separator); the wrapper
# pattern sets where its own command's exemption starts (and which role it names), and recomputes
# command position for the wrapped command the same way; anything else is checked against the
# three detectors, and a hit before the exemption (or with none active) is a finding -- as is a
# push- or merge-like hit inside a reviewer's own wrapper. A hit with no reason (a gh api/git
# command read as safe) is not a finding, but its own `next` still lets the pass skip everything
# it already scanned. `scanned_to` is where the last `gh api` scan that crossed a soft separator
# ended: a `gh api` before it is scanned bounded (see `detect_gh_api`). Every run of options,
# assignments and wrapper words, and every script's `push`/`--dry-run`, is read from the tables in
# `$t`, built once, so no word is walked from more than once however the command is built.
# The first of two hits that names a write, else the first; the second is computed only when the
# first names none.
def either(a; b):
  a as $x
  | if $x != null and $x.reason != null then $x
    else (b as $y | if $y != null and $y.reason != null then $y else $x end) end;
#
# Command position is where any of up to four tables puts it: past a non-input wrapper, its options read
# as git's and gh's (`cw`) and as the wrapper's own (`cw2`), each grouped by shell word (`$t`)
# and, when the reading is unsure, also word by word (`$tp`). Every table takes an input
# wrapper's command position from the same bounded option parse.
def command_words($t; $tp; $i):
  [command_word($t; $i)]
  + (if $t.cw2 == null then [] else [$t.cw2[$i] // $i] end)
  + (if $tp == null then []
     else [command_word($tp; $i)] + (if $tp.cw2 == null then [] else [$tp.cw2[$i] // $i] end) end);
def findings($w; $w0; $levels; $unsure; $wn; $has):
  # Levels that are all 0 group nothing, and the plain reading would be the same one again.
  (if $levels | any(. > 0) then $levels else null end) as $lv
  | ($w | length) as $n
  | ([range(0; $n) | select($w[.] | test("(?i)mutation"))] | last // -1) as $lm
  # The last word naming an issue mutation, read only once a mutation is there at all.
  | (if $lm < 0 then -1
     else [range(0; $n)
           | select($w[.] | may_name_issue_mutation and test(issue_mutation_re))]
          | last // -1 end) as $li
  # GraphQL's review mutations (`addPullRequestReview`, `submitPullRequestReview`, not their
  # `...Comment`/`...Thread` relatives) and the word APPROVE, read only once a mutation is there:
  # a GraphQL call is an approving review when both appear from its start on. A later, unrelated
  # APPROVE in the same command makes a false deny, the safe direction.
  | (if $lm < 0 then -1
     else [range(0; $n) | select($w[.] | test("(?i)(add|submit)PullRequestReview([^A-Za-z]|$)"))]
          | last // -1 end) as $lra
  | (if $lra < 0 then -1
     else [range(0; $n) | select($w[.] | test("(?i)approve"))] | last // -1 end) as $lap
  # The last word that names a commit-making or pushing git subcommand: a git whose option run
  # holds a command substitution, or whose subcommand is an expansion, is a write only when one
  # follows (`detect_git`).
  | ([range(0; $n) | select($w[.] | is_write_name($wn))] | last // -1) as $lw
  # A command with no wrapper word needs no table of wrapper options.
  | (if any($w[]; is_wrapper_word(.)) then $w | wrapper_owners else null end) as $owners
  | (if $lv == null then null else {lv: $lv, ends: word_ends($lv)} end) as $g
  | (if any($w[]; is_input_wrapper) then input_wrappers($w0; $g) else null end) as $inputs
  | ($w | options_table($g; null)) as $ao
  | (if $owners == null then null else $w | options_table($g; $owners) end) as $wo
  | (if $wo == null then null else $w | command_table($wo; $g; $inputs) end) as $cw2
  | (if $has.alias then alias_setting_counts($w) else null end) as $ac
  | ($has.review and (any($w[]; . == "review") or any($w[]; . == "alias"))) as $review
  | write_tables($w; $w0; $lw; $wn; $lw >= 0 or $ac != null or $review; $review) as $wt
  | {ao: $ao, cw: ($w | command_table($ao; $g; $inputs)),
     cw2: $cw2,
     sw: ($w | script_table), w0: $w0, lv: $lv, lw: $lw, li: $li, lra: $lra, lap: $lap,
     xargs: (if $inputs != null
             then xargs_context($w0; $lv; $unsure; $inputs) else null end),
     oc: (if $unsure then opener_counts($w0) else null end),
     ac: $ac, ec: (if $has.env then env_alias_setting_counts($w) else null end), nw: $wt.nw, ce: $wt.ce, na: $wt.na, nr: $wt.nr} as $t
  | (if $unsure and $lv != null
     then ($w | options_table(null; null)) as $ao0
       | $t | .ao = $ao0 | .cw = ($w | command_table($ao0; null; $inputs))
       | .cw2 = (if $owners == null then null
                 else $w | command_table($w | options_table(null; $owners); null; $inputs) end)
     else null end) as $tp
  | ($t | .tp = $tp) as $t
  | {i: 0, wrap_from: null, wrap_role: null, wrap_inner: false, wrapped: false,
     cmd_words: command_words($t; $tp; 0), out: [], reviewer_push: false, issue_write: false, approval: false,
     scanned_to: -1}
  | until(.i >= $n;
      . as $state
      | ($w[$state.i]) as $x
      | (detect_wrapper($w; $t; $state.i; $n)
         // (if $tp == null then null else detect_wrapper($w; $tp; $state.i; $n) end)) as $wrap
      | (($state.cmd_words | index($state.i)) != null) as $cmd_pos
      | if $x | is_sep then
          $state
          | (if $unsure or ($x | is_hard_sep) or .wrap_inner
             then .wrap_from = null | .wrap_role = null | .wrap_inner = false else . end)
          | .cmd_words = command_words($t; $tp; $state.i + 1)
          | .i += 1
        elif $wrap != null then
          $state | .wrap_from = $wrap.next | .wrap_role = $wrap.role | .wrap_inner = $wrap.inner
          | .wrapped = true
          | .cmd_words = command_words($t; $tp; $wrap.next)
          | .i += 1
        else
          ($state.i < $state.scanned_to) as $bounded
          | ($t.ao[$state.i + 1]) as $a1
          | (either(detect_git($w; $t; $state.i; $n; $cmd_pos);
                    if $tp == null or $tp.ao[$state.i + 1] == $a1 then null
                    else detect_git($w; $tp; $state.i; $n; $cmd_pos) end)
             // either(detect_gh($w; $t; $state.i; $n; $lm; $bounded; $cmd_pos);
                       if $tp == null or ($tp.ao[$state.i + 1] == $a1 and $w[$a1] == "api") then null
                       else detect_gh($w; $tp; $state.i; $n; $lm; $bounded; $cmd_pos) end)
             // detect_tool($w; $t; $state.i; $cmd_pos)) as $hit
          | if $hit == null then $state | .i += 1
            elif $hit.reason == null then $state | .i = $hit.next | .scanned_to = ($hit.scan_end // .scanned_to)
            else
              ($state
               | .scanned_to = ($hit.scan_end // .scanned_to)
               | if (.wrap_from != null) and ($state.i >= .wrap_from) then
                   (if (is_push_like($hit.reason) or is_merge_like($hit.reason))
                       and ((reviewer_roles | index($state.wrap_role)) != null)
                    then .out += [$hit.reason] | .reviewer_push = true
                    elif is_issue_write($hit.reason) then .out += [$hit.reason] | .issue_write = true
                    elif is_approval($hit.reason) and ((reviewer_roles | index($state.wrap_role)) == null)
                    then .out += [$hit.reason] | .approval = true
                    else . end)
                 else .out += [$hit.reason]
                   | (if is_issue_write($hit.reason) then .issue_write = true else . end)
                   | (if is_approval($hit.reason) then .approval = true else . end) end
               | .i = $hit.next)
            end
        end)
  | {out, reviewer_push, wrapped, issue_write, approval};

# **The three shapes whose text is told apart for certain** (the header's list): the command with
# that text taken out, or the command unchanged, to be read as it stands. Every line of the command
# is matched whole, so anything the header does not name (a command that is no plain read, a group,
# an expansion, a redirection) anywhere makes it no shape at all. `shape_plain` is a word the shell
# neither splits, quotes, expands nor globs; `shape_delim` is a heredoc operator's delimiter, with
# the delimiter in the capture `d`, `q` or `b` where it quotes its body (in single or double
# quotes, or after a backslash, as a whole word) and in `u` where it is a bare name.
def shape_plain: "[A-Za-z0-9_./:@,+=-]+";
def shape_name: "[A-Za-z_][A-Za-z0-9_]*";
# The capture `u` is a delimiter with no quoting at all, a bare name: every regex that uses this
# puts whitespace or the line's end right after it, so `<<EOF-1`, `<<EOF.` and `<<EOF"X"` match
# nothing, and `shape_body_ends` then refuses a body the shell would expand.
def shape_delim:
  "<<[ \t]*(?:'(?<d>[A-Za-z_][A-Za-z0-9_.-]*)'|\"(?<q>[A-Za-z_][A-Za-z0-9_.-]*)\"|\\\\(?<b>" + shape_name
  + ")|(?<u>" + shape_name + "))";
# The file a `cat` writes: a plain path, or one behind a single variable (`$NAME/...`,
# `${NAME}/...`), an expansion that names a path and runs nothing.
def shape_file:
  "(?<f>>>?[ \t]*(?:~?" + shape_plain + "|\\$(?:" + shape_name + "|\\{" + shape_name + "\\})(?:/"
  + shape_plain + ")?))";
def shape_args: "(?:[ \t]+" + shape_plain + ")*";
def shape_quoted: "(?:'[^'\n]*'|\"[^\"$`\\\\\n]*\")";
# One simple command that runs nothing it is given: a plain read (the header's list; `sed`, `awk`,
# `sort`, `find`, `xargs`, `git` and every interpreter are left out because each can run a program
# or a file), or a search with one quoted pattern.
def shape_item:
  "(?:(?:pwd|true|echo|ls|wc|head|tail|cat|cut|mkdir)" + shape_args
  + "|(?:rg|grep)" + shape_args + "[ \t]+" + shape_quoted + shape_args + ")";
def shape_items: shape_item + "(?:[ \t]*(?:&&|\\|\\||;|\\|)[ \t]*" + shape_item + ")*";
# A `cd` to a plain path, only as the command's first word.
def shape_cd_first: "^[ \t]*(?<c>cd[ \t]+" + shape_plain + ")[ \t]*(?:(?:&&|;)[ \t]*(?<r>.*))?$";
def shape_items_line: "^[ \t]*" + shape_items + "[ \t]*$";
# A line that ends in the `cat` writing a file from a heredoc, with nothing before it (`p` empty)
# or simple commands that end in `&&` or `;`, never a pipe into the `cat`.
def shape_cat_lines:
  ("^[ \t]*(?<p>(?:" + shape_items + "[ \t]*(?:&&|;)[ \t]*)?)cat[ \t]+") as $head
  | [$head + shape_file + "[ \t]+" + shape_delim + "[ \t]*$",
     $head + shape_delim + "[ \t]+" + shape_file + "[ \t]*$"];
def shape_commit_line:
  "(?:-[A-Za-z]+|--[a-z][a-z-]*)" as $flag
  # The repository's own wrapper, run by name or by a python the shape can name (`uv run python`,
  # `python3`, `.venv/bin/python`), never any program merely called `agent-identity.py` or
  # `python`, which a planted file could be.
  | "^(?:(?:uv[ \t]+run[ \t]+)?(?:\\./)?(?:\\.venv/bin/)?python[0-9.]*[ \t]+)?"
    + "(?:\\./)?tools/agent-identity\\.py[ \t]+run(?:[ \t]+--repo[ \t]+" + shape_plain + ")?"
    + "[ \t]+(?:claude-coder|codex-coder|claude-orchestrator)[ \t]+--[ \t]+git[ \t]+commit"
    + "(?:[ \t]+" + $flag + ")*[ \t]+(?:-F[ \t]+(?:-|/dev/stdin)|--file=(?:-|/dev/stdin))"
    + "(?:[ \t]+" + $flag + ")*[ \t]+" + shape_delim + "[ \t]*$";
# The index of the line that ends the heredoc opened on line `$i` by the capture `$op`, or null
# where the body is not text for certain: no line that is exactly the delimiter, or a bare
# delimiter over a body holding a `$`, a backtick or a backslash, which the shell would expand.
def shape_body_ends($lines; $i; $op):
  ($op.d // $op.q // $op.b // $op.u) as $d
  | (first(range($i + 1; $lines | length) | select($lines[.] == $d)) // null) as $k
  | if $k == null then null
    elif $op.u != null and any($lines[$i + 1:$k][]; test("[$`\\\\]")) then null
    else $k end;
# A validated line holds quotes only around a search's pattern, so every quoted run is one.
def shape_blank_patterns: gsub(shape_quoted; "''");
def shape_runs_a_program: test("(^|[ \t])--(pre|hostname-bin)");
# The lines of a command made only of the first and third shapes and plain reads, each with its
# text taken out, or null where any line is something else. A heredoc's body is skipped whole: the
# shell reads it from the line after its operator's own to the delimiter, and the next command
# starts on the line after that.
def shape_sequence($lines):
  {i: 0, out: [], ok: true}
  | until((.ok | not) or .i >= ($lines | length);
      .i as $i
      | $lines[$i] as $l
      | if ($l | test("^[ \t]*$")) then .i += 1
        else
          (first(shape_cat_lines[] as $re | $l | capture($re)) // null) as $op
          | if $op != null then
              shape_body_ends($lines; $i; $op) as $k
              | ($op.p | shape_blank_patterns) as $before
              | if $k == null or ($before | shape_runs_a_program) then .ok = false
                else .out += [$before + "cat " + $op.f] | .i = $k + 1 end
            elif ($l | test(shape_items_line)) then
              ($l | shape_blank_patterns) as $read
              | if ($read | shape_runs_a_program) then .ok = false
                else .out += [$read] | .i += 1 end
            else .ok = false end
        end)
  | if .ok then .out else null end;
def text_shape:
  . as $c
  | (split("\n")) as $lines
  | ($lines[0]) as $l1
  | (first($l1 | capture(shape_commit_line)) // null) as $op
  | if $op != null then
      shape_body_ends($lines; 0; $op) as $k
      | if $k != null and all($lines[$k + 1:][]; test("^[ \t]*$"))
        then $l1 | sub("[ \t]*" + shape_delim; "")
        else $c end
    else
      (first($l1 | capture(shape_cd_first)) // null) as $cd
      | (if $cd == null then {pre: [], lines: $lines}
         else {pre: [$cd.c], lines: ([$cd.r // ""] + $lines[1:])} end) as $s
      | shape_sequence($s.lines) as $out
      | if $out == null then $c else ($s.pre + $out) | join("\n") end
    end;

# A command longer than `too_long` is not read at all: the character pass and the word scans are
# linear, but a dense 200 KB heredoc commit takes several seconds, and a hook that runs past its
# 10-second timeout does not block the call in either Claude Code or Codex -- it fails open. 64 KB
# is about three times the longest pull request body this repository has, and even at its densest
# (a separator on every character) is decided in about a quarter of the timeout.
#
# Over it, the check is deliberately dumb and fast rather than a reading of the shell: with every
# backslash-newline pair, lone backslash, quote character and `$` taken out (however the shell
# would have joined, quoted or expanded them -- `g$''it` and `g$""it` are `git` to bash), a command
# in which `git`, `gh` or a pushing script's name appears anywhere, even inside another word, is
# denied with the hint to put the long text in a file; one in which none appears cannot name a
# write and is allowed. A newline on its own is not taken out, since the shell joins two lines
# only at a backslash: prose with a line ending in `g` before one starting with `it` holds no
# `git`.
# The characters are skipped by the regex itself (`(?:\\\n|[\\"'$])*` between every two letters of
# a name) rather than removed from a copy, so the check is one linear regex search: every name
# starts with a letter outside that set, so a run of skipped characters is scanned once per letter
# that precedes it. Over `hard_cap` (1 MB) a command is denied without even that, so the hook's
# own cost stays well under a second whatever it is given.
def too_long: 65536;
def hard_cap: 1048576;
# A case-insensitive regex for a word whose letters may stand apart by any of the characters the
# reading drops (backslash-newline, a backslash, a quote, a `$`), as `names_a_write_tool` reads.
def loose_re($word):
  "(?:\\\\\n|[\\\\\"'$])*" as $skip
  | "(?i)" + ($word | split("") | map(if . == "." then "\\." else . end) | join($skip));
def names_a_write_tool:
  "(?:\\\\\n|[\\\\\"'$])*" as $skip
  | "(?i)" + (["git", "gh", "release.sh", "prune-merged.sh", "land-prs.sh", "update-pr.sh", "request-ci.sh"]
             | map(split("") | map(if . == "." then "\\." else . end) | join($skip))
             | join("|"));

# `$git_in` is `git_table`'s answer, read from a file (`--slurpfile`) rather than an argument.
($git_in[0]) as $git
| if (.tool_name | IN("Bash", "Monitor")) | not then empty else
  (.tool_input.command // "")
  | (if type == "string" then . elif type == "array" then map(tostring) | join(" ") else "" end)
  | if length > hard_cap then
      {out: ["the whole command: over 1 MB, not read at all"],
       reviewer_push: false, wrapped: false, too_long: true}
    elif length > too_long then
      if test(names_a_write_tool)
      then {out: ["the whole command: over 64 KB and naming git, gh or a pushing script"],
            reviewer_push: false, wrapped: false, too_long: true}
      else empty end
    else
      text_shape
      | (swap(">&"; ">") | swap("<&"; "<") | swap("&>"; ">")) as $raw
      | ($raw | swap("${IFS}"; " ") | swap("$IFS"; " ")) as $bare
      # With no quote, backslash or `#` in it, the character pass has nothing to track: only an
      # unquoted comma or bracket becomes glue.
      | ($bare
         | if test("['\"\\\\#]") then mark_soft_separators
           else swap(","; "\u0004") | swap("["; "\u0004") | swap("]"; "\u0004") end) as $marked
      | (($marked | contains("\u0003"))
         or ($bare | drop("\\\n") | test("\\$\\(|`|<<|\\$\\{|\\$\\$'"))) as $unsure
      | ($marked | drop("\u0003") | split_words | leveled_parts | splice_aliases($git)) as $parts
      # Whether the command could hold an alias setting, an assignment setting one, or a `review`
      # or `alias` word at all, each one regex over the whole text (letters apart only by what the
      # reading drops), so a long command holding none builds none of their per-word tables.
      | {alias: ($bare | test(loose_re("alias."))),
         env: ($bare | test("(?i)GIT_CONFIG_(KEY_|PARAMETERS)")),
         review: ($bare | test(loose_re("review") + "|" + loose_re("alias")))} as $has
      | ($parts | map(.w)) as $w0
      | ($w0 | if $unsure then map(if is_sep then "\u0001" else . end) else . end) as $w
      | (findings($w; $w0; $parts | map(.c); $unsure; alias_write_names($git); $has)) as $result
      | if ($result.out | length) == 0 then empty else $result end
    end
end

JQ

# **Every failure of the guard's own machinery denies** (fails closed). A hook that errors or prints
# nothing lets the command through in both Claude Code and Codex, so the guard never answers
# "allow" by breaking: the payload failing to read, no jq at all, the text failing to strip where
# jq is missing, git's aliases failing to list both in the session's directory and outside any
# repository (or that directory failing to read from the payload), the program failing, its
# findings failing to read back, and the answer failing to print are each a deny. The one input
# whose failure does not deny is git's list of its built-ins (`git_table`), since the writing ones
# are counted all the same.
# A decision is never the exit status of a pipe: under `pipefail` a pipe fails when any one of its
# programs does, which a match does not stop (a reader that has matched and left gives the writer
# EPIPE where SIGPIPE is ignored, as on GitHub's runners), so a pipe's text is first read into a
# variable, its failure denies, and the variable is then tested with no pipe at all -- the closing
# ask among them, whose test reads a flag read back with the others rather than a pipe's status.
# No text larger than a few kilobytes is ever an argument to another program -- the program, git's
# answer, the command and the reason all go through stdin or a file -- since Linux refuses any one
# argument over 128 KB (MAX_ARG_STRLEN) where macOS does not, and that refusal is exactly such a
# failure.
deny_unread() {
	printf '%s\n' "{\"hookSpecificOutput\":{\"hookEventName\":\"PreToolUse\",\"permissionDecision\":\"deny\",\"permissionDecisionReason\":\"$1\"}}"
	exit 0
}
if ! input=$(cat); then
	deny_unread "The write guard could not read the hook's payload, so this command is denied unread. See .claude/hooks/github-write-guard.sh."
fi
# With no jq the command cannot be read at all: one naming git, gh or a pushing script anywhere in
# the hook's payload (quotes, backslashes and `$` taken out) is denied, and any other is let
# through, so installing jq is not itself refused. The match is bash's own (`nocasematch` makes it
# any case), so only a clean no-match allows; a regex bash cannot compile denies.
if ! command -v jq >/dev/null 2>&1; then
	if ! stripped=$(printf '%s' "$input" | tr -d "\\\\\"'\$"); then
		deny_unread "The write guard needs jq to read this command, jq is not installed, and the command's text could not be prepared for the search that stands in for it, so this command is denied unread. Install jq. See .claude/hooks/github-write-guard.sh."
	fi
	names_a_write_tool_re='git|gh|release\.sh|prune-merged|land-prs|update-pr|request-ci'
	shopt -s nocasematch
	[[ $stripped =~ $names_a_write_tool_re ]]
	matched=$?
	shopt -u nocasematch
	if [ "$matched" -ne 1 ]; then
		deny_unread "The write guard needs jq to read this command, and jq is not installed, so a command naming git, gh or a pushing tools/ script is denied unread. Install jq. See .claude/hooks/github-write-guard.sh."
	fi
	exit 0
fi

# What git's aliases stand for, read for `splice_aliases` (above): asked of git itself, in the
# directory the session's command runs in (the hook JSON's `cwd`, else this one), so the
# player's global aliases, the repository's own and any file they include all count. Only a
# command of the two guarded tools that names git, with quotes, backslashes, `$` and newlines
# taken out as the reading takes them out, and that is short enough to be read at all, asks;
# every other command reads with no aliases, and so does one where git is not installed.
#
# Where git's config cannot answer in that directory -- any failure but git's own exit 1 with
# nothing listed, which is how it says no alias is set -- it is asked again outside any repository
# (`git -C /`), which gives the global and system aliases alone. git fails in the session's
# directory in ordinary states: a worktree whose admin entry was pruned, or a directory that was
# removed while the session sat in it. A git run there fails too, so the aliases that matter are
# the global ones a `git -C <elsewhere>` would use, and a repository's own aliases reached that way
# are already an accepted gap (the header). Only when that second read fails as well, or the
# payload cannot be read for its directory, is the command denied unread, since an alias the guard
# cannot see may stand for a write (`ci` = `commit`).
#
# The built-ins are asked for only when there is an alias to tell them from, and the ones that
# write (`write_builtins`, the subcommands `is_write_name` lists) are always among them, whether
# git's own list reads or not: every git has them and never runs an alias in their place, and a
# list that failed to read would otherwise let an alias named after one (`push` = `status`, which
# git ignores) read as the read it stands for.
#
# `alias_table <dir>` prints every `alias.*` key git's config gives in <dir> as a JSON object, or
# fails. git's own exit status is kept apart from jq's (`-z` output holds NULs, which a shell
# variable cannot hold): exit 1 with nothing listed is git's "no such key", an empty table, and any
# other failure of either program fails the call.
alias_table() {
	local table status
	table=$(git -C "$1" config -z --get-regexp '^alias\.' 2>/dev/null | jq -Rsc '
		[split("\u0000")[] | select(length > 0)
		 | (index("\n")) as $k
		 | if $k == null then {key: .[6:], value: null} else {key: .[6:$k], value: .[$k + 1:]} end
		 | .key |= ascii_downcase]
		| from_entries' 2>/dev/null
		statuses=("${PIPESTATUS[@]}")
		[ "${statuses[1]:-1}" = 0 ] || exit 2
		exit "${statuses[0]:-2}")
	status=$?
	if [ "$status" = 1 ] && [ "$table" = '{}' ]; then
		:
	elif [ "$status" != 0 ] || [ -z "$table" ]; then
		return 1
	fi
	printf '%s' "$table"
}
git_table() {
	local dir aliases builtins
	local write_builtins='{"push":true,"commit":true,"merge":true,"rebase":true,"pull":true,"cherry-pick":true,"revert":true,"am":true}'
	command -v git >/dev/null 2>&1 || { printf 'null'; return; }
	dir=$(printf '%s' "$input" | jq -r --argjson cap 65536 '
		if (.tool_name | IN("Bash", "Monitor")) | not then "-" else
		  (.tool_input.command // ""
		   | if type == "string" then . elif type == "array" then map(tostring) | join(" ") else "" end) as $c
		  | if ($c | length) > $cap or ($c | test("(?i)g[\\\\\"'\''$\n]*i[\\\\\"'\''$\n]*t") | not) then "-"
		    else (.cwd // "" | if type == "string" and length > 0 then . else "." end) end
		end' 2>/dev/null) || return 3
	if [ "$dir" = "-" ]; then printf 'null'; return; fi
	[ -d "$dir" ] || dir=.
	aliases=$(alias_table "$dir") || aliases=$(alias_table /) || return 3
	if [ "$aliases" = '{}' ]; then
		printf '{"aliases":{},"builtins":{}}'
		return
	fi
	builtins=$(git --list-cmds=builtins 2>/dev/null | jq -Rsc --argjson w "$write_builtins" \
		'$w + ([split("\n")[] | select(length > 0) | {key: ., value: true}] | from_entries)' 2>/dev/null) \
		|| builtins=$write_builtins
	[ -n "$builtins" ] || builtins=$write_builtins
	printf '{"aliases":%s,"builtins":%s}' "$aliases" "$builtins"
}
if ! git_json=$(git_table); then
	deny_unread "The write guard could not read git's aliases: git config failed both in the session's directory and outside any repository (git -C / config), or the hook's payload could not be read for that directory. This command names git, and an alias the guard cannot see may stand for a write, so it is denied unread; check that git config --global --list works. See .claude/hooks/github-write-guard.sh."
fi

# The writes the closing ask may put to the player rather than deny (see the end of this script).
askable_reasons='["git commit","git push","git cherry-pick","git revert","git am","git merge",
"git rebase","git pull","gh pr create","gh pr comment","gh pr edit","gh pr ready"]'
findings_unread="The write guard could not read back what its own reading found, so this command is \
denied. See .claude/hooks/github-write-guard.sh."
if ! result=$(printf '%s' "$input" \
		| jq -c --slurpfile git_in <(printf '%s' "$git_json") -f <(printf '%s' "$check_program") 2>/dev/null); then
	flagged="(the guard's own jq program failed on this command, so it could not be checked)"
	reviewer_push=false
	wrapped=false
	issue_write=false
	approval=false
	too_long=false
	askable=false
elif [ -z "$result" ]; then
	exit 0
else
	flagged=$(printf '%s' "$result" | jq -r '
		.out | reduce .[] as $x ([]; if index([$x]) != null then . else . + [$x] end)
		| join("; ") | if length > 1000 then .[:1000] + " ..." else . end') \
		|| flagged="(the guard could not list what it flagged)"
	# Every flag the answer turns on, and whether each write found is one the player may be asked
	# about, come back from one call. A call that fails, or a flag that is not a plain true or false,
	# denies: an empty flag would read as false, so a reviewer's push would be asked about where the
	# switch is on rather than denied.
	if ! flags=$(printf '%s' "$result" | jq -r --argjson ok "$askable_reasons" '
			[.reviewer_push, .wrapped, .issue_write // false, .approval // false, .too_long // false,
			 ((.out | length) > 0 and all(.out[]; . as $r | $ok | index($r) != null))]
			| map(tostring) | join(" ")' 2>/dev/null); then
		deny_unread "$findings_unread"
	fi
	read -r reviewer_push wrapped issue_write approval too_long askable extra <<<"$flags"
	for flag in "$reviewer_push" "$wrapped" "$issue_write" "$approval" "$too_long" "$askable"; do
		case "$flag" in
			true | false) ;;
			*) deny_unread "$findings_unread" ;;
		esac
	done
	[ -z "$extra" ] || deny_unread "$findings_unread"
fi

# The hint for a long text: a file the command reads is not text the hook has to read.
file_hint="Write the text to a file first and pass the file (git commit -F file, gh pr \
create/comment --body-file file, gh api -F body=@file or --input file), then run a short command."

if [ "$too_long" = "true" ]; then
	reason="The write guard denies this command without reading it ($flagged): over 64 KB, a \
command that names git, gh or a pushing tools/ script anywhere is denied, and over 1 MB any command \
is, because a hook that cannot finish inside its timeout would let the command through unchecked. \
$file_hint See .claude/hooks/github-write-guard.sh."
elif [ "$issue_write" = "true" ]; then
	reason="This command writes an issue directly ($flagged). An agent writes an issue only through \
tools/inbox.py -- capture, append, correct, close --pr, reopen --pr, each running its own write as \
claude-orchestrator (Codex: codex-coder) -- never with gh issue, nor with gh api on an issue \
endpoint (a new issue, issues/N, its labels, assignees or lock, an issue comment's edit) or a \
GraphQL issue mutation, wrapped in an identity or not; the one API route left open is a POST to \
issues/N/comments, which a pull request's own conversation comments share. Run \
'uv run python tools/inbox.py --help', and see the inbox skill. If the command only mentions \
such a write in text (a message, a heredoc body, a comment body naming an issue path), write the \
text to a file with cat > file <<'EOF' as a command of its own and pass the file (git commit -F \
file, --body-file file, gh api -F body=@file)."
elif [ "$reviewer_push" = "true" ]; then
	reason="This command ($flagged) runs as a reviewer identity (claude-reviewer or codex-reviewer), \
but reviewers never push or merge. Wrap it in \
'uv run python tools/agent-identity.py run claude-coder -- <command>' (or codex-coder) instead, \
or claude-orchestrator when the pull request has no code changes. \
If this is a comment or review whose own text only mentions a path such as /merge, /contents/ or \
/git/refs, send the body from a file with --input (or -F body=@file) so its words are not read as \
the endpoint. See committing and pr-review."
elif [ "$approval" = "true" ]; then
	reason="This command approves a pull request ($flagged) outside a reviewer identity. Only a \
reviewer approves: a review's APPROVE runs through 'uv run python tools/agent-identity.py run \
claude-reviewer -- <command>' (Codex: codex-reviewer), under pr-review, and never as claude-coder, \
claude-orchestrator or codex-coder, since GitHub stops only a pull request's own author and that \
approval would count toward the one main requires. Any identity may post a COMMENT or \
REQUEST_CHANGES review. A review whose event or flags the guard cannot read (a body from --input, \
event=@file, a variable or a \$(...) among gh pr review's words) counts as an approval: name the \
event inline (-f event=COMMENT, gh pr review --comment) and send the body from a file (-F \
body=@file, --body-file file). A command that writes to GitHub has no shell variable in it, a body \
file's path included. See committing and pr-review."
else
	reason="This command writes to GitHub ($flagged) outside any agent identity. A write is a git \
push; a commit-making git verb (commit, cherry-pick/revert/am, merge/rebase past --abort, pull \
past --ff-only); any gh noun's write verb (every noun, not only pr/issue/release), gh api with a \
non-GET method or a field outside -X GET, or a GraphQL call whose query is a mutation or is not \
written inline (a file, a variable, --input); or a pushing/posting tools/ script in command \
position. It runs through 'uv run python tools/agent-identity.py run <role> -- <command>' instead \
-- in Claude Code claude-coder for a pull request that changes code, claude-orchestrator for an \
issue or a pull request with no code changes, claude-reviewer for a review; in Codex codex-coder, \
or codex-reviewer for a review -- never directly. A command that writes to GitHub has no shell \
variable in it, a body file's path included. Check first with 'uv run \
python tools/agent-identity.py status <role>'; if it reports \
the role not usable, stop and tell the player rather than running this directly. An admin action \
no bot identity can make (a repository ruleset, a GitHub App's own permissions) is the player's to \
do directly in GitHub's own settings, never something to wrap and retry. See committing and \
pr-review, and .claude/hooks/github-write-guard.sh for the current list of what counts as a write."
	if [ "$wrapped" = "true" ]; then
		reason="$reason If this command is already wrapped, the write named here is probably a \
mention in text the hook reads as commands: a heredoc or \$(...) body (a commit message, a PR \
body) makes every separator end the wrapper's reach, so a later line that names a write reads as \
unwrapped. $file_hint A wrapped git commit -F - <<'EOF' that is the whole command, and a \
cat > file <<'EOF' that is the whole command, read their bodies as text."
	fi
fi

# **Where no identity can work, an ordinary write can be asked about rather than denied.** *(2026-10-02,
# offered "the guard asks you instead of refusing" for a session with no usable identity: "Let's
# do A and make the codex version always refuse".)* A Claude Code cloud session can never use an
# identity (`tools/agent-identity.py`'s own docstring says why), and a machine with no identity
# directory has none set up yet; there the deny above would leave even a local commit impossible.
# So the same command goes to the player as a permission prompt instead: one command, approved or
# refused by the player, never remembered, and never something the agent can answer for itself.
# Only a command whose every write is on `askable_reasons` is asked about -- a local commit or
# history step (`git commit`, `merge`, `rebase`, `pull`, `cherry-pick`, `revert`, `am`), an
# ordinary push of a branch, and `gh pr create|comment|edit|ready`, the pull-request writes a
# session's own work needs. A forced, deleting, mirroring or pruning push, a push of a tag, of
# every branch or of a `*` pattern (a `v*` tag publishes the site), a push with a shell expansion
# among its words (`"$TAG"` can be a `v*` tag) or one the guard cannot read to its end, a `git`
# whose options hold an unquoted command substitution, a `gh pr merge`, any `gh issue` write,
# any other `gh` write, any `gh api` write, a pushing `tools/` script, a reviewer's push, a command
# too long to read and one the guard could not parse stay denied: a release needs the player's go-ahead in conversation and a merge is the
# orchestrating session's under its standing permission (CLAUDE.md), and a prompt is too easy to click through for any of them. The
# prompt's text is this hook's reason alone, so a reason naming only the kind of write left the
# player unable to tell which push, to where, or whether it pushed anything (rosy-marmot,
# minty-hedgehog 15: "it shows me the hook's code instead"); the reason therefore opens with the
# command itself, with every control character (a newline, an ESC) turned into a space, so that it cannot imitate the hook's own lines, cut to its first 200 characters with an ellipsis when cut. A direct `gh issue` write is never asked about because
# the player wants an agent's issue writes to go through a script rather than a direct command
# *(2026-09-27, bouncy-heron statement 14: "if it goes through a script it's safe we just need to
# get it working once -- an agent shouldn't use gh issue directly")*: that script is
# `tools/inbox.py`, a direct `gh issue` write is denied wrapped or not (above), and the script runs
# its own writes through an identity and never as the player, so where no identity can work an
# issue write is not made at all and the session tells the player. Codex never asks
# (`tools/codex-hooks.py` turns an ask into a deny), since Codex has its own approval sandbox and
# keeps "stop and tell the player".
#
# **It is off unless the player switches it on with `NAPPY_ASK_FOR_PLAYER_WRITES=1`**; unset, or
# any other value, and every unwrapped write is denied, exactly as on a machine with identities.
# *(2026-10-02: "Make it so it can be easily turned off and refuse again later. So I can turn it
# on/off without approval hacks"; then "Yes default to refusing".)* It is read from the environment
# the session was started with -- a cloud environment's own variables (its settings, then Edit; a
# new session picks a change up), or the shell that launched Claude Code. It is an environment
# variable because the session sets it, not a command *(busy-ibis, statement 8: "env was chosen
# because it's set by the session and not directly. but even with tricks like updating the
# settings all it will do is prompt the command to me anyway")*. An agent could still switch it on
# with an ordinary file write -- the `env` key of `.claude/settings.local.json`, or making a machine
# with identities look like one without (`NAPPY_AGENTS_DIR`, or moving `~/.config/nappy-agents`) --
# and this hook does not stop that; switched on any of those ways, all it does is put each ordinary
# write in front of the player as a prompt, which only the player can approve. That a session
# leaves the switch alone is **committing**'s rule, not something this hook enforces.
decision="deny"
if [ "${NAPPY_ASK_FOR_PLAYER_WRITES:-}" = "1" ] \
		&& [ "$too_long" != "true" ] && [ "$reviewer_push" != "true" ] && [ -n "${result:-}" ] \
		&& { [ "${CLAUDE_CODE_REMOTE:-}" = "true" ] \
			|| [ ! -d "${NAPPY_AGENTS_DIR:-$HOME/.config/nappy-agents}" ]; } \
		&& [ "$askable" = "true" ]
then
	decision="ask"
	shown=$(printf '%s' "$input" | jq -r '
		(.tool_input.command // "")
		| if type == "string" then . elif type == "array" then map(tostring) | join(" ") else "" end
		| gsub("\\p{Cc}"; " ")
		| if length > 200 then .[:200] + "..." else . end' 2>/dev/null) \
		|| shown="(the command could not be read back)"
	reason="The command to approve: $shown
--
This command ($flagged) would go out under the player's own GitHub account: no agent \
identity can work here (a Claude Code cloud session, or no identities set up on this machine). \
Approve it only if you want this one command run as you; the next one is asked about again. To have \
such writes refused instead, remove NAPPY_ASK_FOR_PLAYER_WRITES=1 from the environment the session \
starts with."
fi

# The reason goes in on stdin, and the answer is built whole before any of it is printed. If even
# this fails, a fixed deny is printed instead, never nothing -- and never after half an answer,
# since two answers on stdout are no answer the harness can read.
if ! answer=$(printf '%s' "$reason" | jq -Rsc --arg decision "$decision" '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: $decision,
    permissionDecisionReason: .
  }
}' 2>/dev/null) || [ -z "$answer" ]; then
	deny_unread "The write guard could not print its own answer, so this command is denied unread. See .claude/hooks/github-write-guard.sh."
fi
printf '%s\n' "$answer"
exit 0
