# Worktrees and disk

How an agent's worktree is made and why it is sparse, where a spawn is made from, the one case for
the harness's own isolation, how the orchestrating session writes on a branch without leaving the
main checkout, why a branch never starts from a docs branch, and the disk check before a batch.
**orchestrating** keeps the rules (a sparse worktree from `tools/agent-setup.sh`, a spawn from the
main checkout, a session that never moves its own workspace while a sub-agent runs, and a low-disk
warning stops new work); read this before making a worktree by any other route, before writing on
a branch that a worktree holds, before a checkout, import, build or capture batch, and on any disk
warning.

## The worktree

**Create sparse worktrees before materializing files, with `tools/agent-setup.sh`** (busy-ibis 3).
It runs the disk preflight, `git worktree add --no-checkout --no-track` onto a new branch from
`origin/main` (so the branch inherits no upstream), enables non-cone sparse checkout and only then
materializes HEAD. The patterns are the `gates` job's sparse checkout in `.github/workflows/ci.yml`
— the one list, which keeps back what the repository's own checks read from `docs/evidence/` (the
SVGs `lint.sh` validates and the experiment scripts `pycheck.sh` runs) — followed by
`!/docs/reference/` and `!/docs/style-references/`; `--include <path>` adds a folder back for a task
that needs it (evidence, references or style references are the point of some tasks). A tools-only
task may omit runtime art/assets too. Worktrees share history, so clone depth does not avoid
repeated working files.

The orchestrator runs the tool, which creates the worktree under `.claude/worktrees/<name>` (the
path-triggered rules hook loads only for paths inside the project, so a worktree under `$TMPDIR`
gets no rules), and starts the agent in it; the brief carries the `worktree:` line and the agent's
`agent:` line the moment its id is known, as for any agent started into an existing worktree.

A review agent's scratch checkout is made sparse with `tools/agent-setup.sh --detach <ref> <name>`:
the same patterns, detached at `<ref>`, with no branch and no brief, so `agent-status.sh` never
counts it as an agent. **committing** ("Branches") says how it is removed.

The page of pictures' branch needs no worktree: `tools/page-branch.py` writes to it without a checkout.
What a new evidence picture is, and which go there, is **session-captures**'.

**Spawn from the main checkout, never from a worktree that has just been removed.** The harness
resolves `HEAD` in the shell's current directory before it creates an agent's worktree, so a shell
still standing in a deleted worktree fails every spawn; `cd` back to the repository's own folder
after removing one. The rule holds for every spawn, whichever way the agent's worktree is made:
git itself answers nothing from a deleted directory, so a command run there by a relative path,
`tools/agent-setup.sh` included, fails too.

**The Agent tool's own worktree isolation is not used unless a task needs the folders the sparse
checkout leaves out.** It makes a full checkout, since `.claude/settings.json` sets neither its
`worktree.sparsePaths` (which can only include whole folders) nor a `WorktreeCreate` hook. Each
such spawn leaves a `worktree-agent-*` branch pointing at the worktree's base, which
`tools/prune-merged.sh` deletes once its worktree is gone, keeping a live agent's.

## An agent's user:// folder

**Every worktree made by `tools/agent-setup.sh`, a `--detach` review checkout included, has its own
`user://` folder**, so a headless test, rig, shot or probe run from it never writes into the
player's (logs, telemetry, `user://save.json`). The tool writes a git-ignored `override.cfg` into the
worktree's root, which Godot reads over `project.godot`: `application/config/use_custom_user_dir`
on and `custom_user_dir_name` `Nappy-agent-<worktree name>`. Godot puts that folder directly under
the platform's user-data base (`~/Library/Application Support/` on macOS, `$XDG_DATA_HOME` or
`~/.local/share/` elsewhere), beside the player's `Godot/app_userdata/Nappy/`, not inside it.
`tools/telemetry.sh` and `tools/stats.sh` read the folder of the checkout they belong to, so in a
worktree they show that agent's runs and in the main checkout the player's.

The folder goes with the worktree: `tools/agent-setup.sh --remove` and `tools/prune-merged.sh`
delete it after the worktree, and only a folder named `Nappy-agent-<words>`. A worktree made
before the file existed gets it with `tools/agent-setup.sh --user-dir <name>`; a run already going
keeps the folder it started with. `tools/measure-ground-frames.sh`, which makes a tree of its own,
copies the caller's `override.cfg` into it.

**Three things stay the player's.** The editor's `.recovery_mode_lock` is created in the player's
`Godot/app_userdata/Nappy/` while an import runs and deleted on exit, which `override.cfg` does not
reach, so an import can remove the lock of the player's open editor. On macOS only an import that does
not go through `godot_import` (`tools/lib_godot_import.sh`, which every tool's import pass uses and which
runs Godot with a scratch `HOME`, so the lock lands in a folder removed afterwards) does it, such as a
bare `godot --headless --import` typed by hand; on Linux `godot_import` sets only `XDG_CONFIG_HOME`, so
every import does. The folder is named by the worktree's name alone, so two local clones of this
repository that each have a worktree of the same name (a review checkout called `review-1981`, say)
share `Nappy-agent-<name>`, and retiring one deletes the other's folder: give such worktrees
different names. And the editor, when it
saves project settings in a worktree (opened by hand, or rewriting `project.godot` on its own),
copies the two `override.cfg` keys into `project.godot`; that change is never committed, and
`tools/lint.sh` fails a `project.godot` that sets `use_custom_user_dir` or `custom_user_dir_name`,
since the player's own game would then write to an agent's folder and `tools/prune-merged.sh` would
delete it. A probe of a scratch project gives it a main scene, since Godot shows a "no main scene"
alert window on macOS even under `--headless`.

## The session stays in the main checkout

**A switch of the orchestrating session's workspace holds for every sub-agent it started.** After
`EnterWorktree` with the path of one agent's worktree, the harness refuses every command another
agent runs in its own worktree, a read-only `git` included, with a message naming the worktree
the session is isolated in. An agent in the middle of a fix can neither commit nor push it, and
one waiting on a check cannot read its result. So no such call is made while a sub-agent runs.

**The orchestrator writes on a branch that a worktree holds through the shell, from the main
checkout**, once that branch's agent has reported (**orchestrating**, "What the orchestrator
keeps": nothing is committed into a worktree an agent works in). The queue move, the record and
any other file are written by absolute paths under `.claude/worktrees/<name>`. A file's text
goes in as `cat > <absolute path> <<'EOF'`, the delimiter quoted and the whole command nothing
else: the write guard runs on every shell call and denies any other command whose text names a
GitHub write, as a record may (**committing**, "Text handed to a write goes through a file"). A
Python one-off is for a change whose command names none. Git runs as `git -C <worktree>`, the
commit and the push through the identity wrapper as always (**committing**). **No command `cd`s
into the worktree**:
the orchestrating session's shell keeps a `cd` for its next call, so it would stand in the
worktree, and in a deleted directory once that worktree is pruned ("The worktree", on spawning).
A tool that has to run from the worktree runs in a subshell, `( cd <worktree> && … )`, which
leaves the shell where it was. Written this way, nothing moves the session or its shell.

**A write through the shell meets neither edit hook**: the one that refuses an area's first edit until its
skills are read (`.claude/hooks/project-rules.sh`) and the lint after an edit fire on the edit
tools only. So the skills that govern the files written are read as they would be for an edit
(**committing** for `docs/decisions/**`, **playtest-feedback** for `docs/todo/**` and
`docs/review/**`), and `./tools/lint.sh` runs in the worktree, in a subshell, before the commit
(**committing**, "Before committing").

**After a switch made anyway: `ExitWorktree` with `keep`, at once**, which returns the session to
the main checkout and leaves the worktree and its branch as they are. Then every running agent is
told that its worktree is reachable again, since an agent that met the refusal has stopped or is
waiting, and nothing else tells it to go on.

## Branching from a docs branch

**An agent branches from `main`, never from an open docs branch.** When a milestone's entry
is still in an unmerged docs pull request, wait for it to merge before spawning rather than
telling the agent to branch from the docs branch. That pull request reaches `main` as one
squashed commit, so the agent's branch keeps the docs commits as ancestors `main` never had.
When `main` is merged back, every file those commits added meets `main`'s squashed copy: an
identical one merges silently, one amended since conflicts on a file the agent never edited, and
an item file the branch has since deleted comes back from `main`'s side without any conflict,
reopening finished work. Each is still a three-way review, and the last is found only by
looking.

## Disk

Before checkout, import, build or capture batches, check free space on the destination volume
against the estimated peak working set plus explicit headroom (`tools/lib_disk_headroom.sh` holds
the measured estimates, worktrees' included, and the tools that write a batch source it and refuse
or warn by themselves); an unknown peak or inadequate room means measure or reduce the batch before
starting. **A tool checks its own call only**: a batch made of several calls (twenty captures in a
loop, a build and then an export) is checked as a whole, before its first call, by the orchestrator
or the agent that starts it.

**A low-disk warning from a tool, or a check that leaves less than the reserve, stops new work**
(quiet-yak #496). It is guidance, not a hard hook. The orchestrator starts no new agent or worktree
and an agent starts no new task, build or capture batch until the space is sorted out by
**session-cleanup**'s storage steps (the worktree inventory, job-owned scratch, then `df` again);
work already running may finish, an agent reports the warning in its report and does not leave it
in a log, and the warning is reported to the player if the space cannot be found.

Record scratch paths and cleanup ownership in the brief, and follow **session-cleanup**'s job-owned
storage rules. Release a finished agent's brief only after its processes stop and useful artifacts
are retained (`tools/agent-setup.sh --release <branch>` adds `cleanup: ready`); retirement refuses an
unreleased brief.
