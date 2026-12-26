# Recovering agents

The steps behind two of **orchestrating**'s rules: an agent that died mid-task is replaced in its
own worktree, and after a limit or an outage the pause's length decides whether each agent is nudged
or replaced. It also holds what to do when asking for a CI run starts none. Read it before replacing an
agent, and at the start of a session that finds agents stopped.

## An agent that died mid-task is replaced in its own worktree

A usage limit or an API error kills the agent and leaves every edit it made, usually uncommitted.
Past the cache window (woolly-finch 22), start the fresh agent in the dead agent's worktree. The
brief it needs comes from `.claude/briefs/<branch>.md` — the file the orchestrator wrote before
spawning, kept current by every amendment sent since; the previous session's transcript under
`~/.claude/projects/` is only the fallback when no such file exists. The replacement agent's prompt
is "read `.claude/briefs/<file>`, then what changed: …", plus what the orchestrator verified on
disk: which files are modified, what was never run, and where the dead agent stopped, read from its
own transcript's last tool calls. Its first two steps are to commit the inherited work as it stands
and to merge `origin/main`. Say plainly that nothing inherited has been reviewed, and that it may
not even compile.

**Starting the replacement includes updating ownership.** Right after spawning it, run
`tools/agent-setup.sh --agent <branch> <new id>` to append `agent: <new id>` to the worktree's
brief, and write the `worktree:` line if it is missing. If no brief exists, create one with the
header and a pointer to where the original brief is. `agent-status.sh` reads the last `agent:`
line, so skipping this step leaves the worktree credited to the dead agent.

**Before inheriting anything, compare the worktree with its own branch on the remote.** Another
session can pick the same branch up while the agent is dead: the remote then carries pushed
commits the worktree never saw, and committing the inherited edits on top of the stale head
forks the branch. Fetch, and count `git rev-list HEAD..@{u}`. If it is not zero, diff the
inherited edits against what was pushed; where the pushed commits already do the same work,
save the inherited diff under `$TMPDIR`, discard it, fast-forward, and brief the fresh agent
from the pushed state instead.

## An agent a restart stopped is resumed while it is warm

**An agent a restart of the session stopped is resumed, not rebriefed, while it is warm.**
`SendMessage` addressed to the id on the newest `agent:` line of its brief resumes it with its
context, and its worktree still holds its uncommitted work. `tools/agent-status.sh` prints that id
per worktree only when it finds the agent's transcript, and reports warm or cold. A cold one is
replaced as the first section says, with a fresh agent briefed from the brief and the worktree's state.

**When the session itself is gone** (the machine went down and a new one was started),
`SendMessage` answers `No transcript found for agent ID`: the new session does not hold the agents'
transcripts, which lie under `~/.claude/projects/<project>/<old session id>/subagents/`.

1. **Check first that git's store and the worktrees are whole**: empty object files, open merges,
   files of zero length, uncommitted work. Damage in git's store and a cut-off file are repaired or
   fetched again before any agent is woken.
2. **Pick who is resumed, never the whole folder**: the agent on the newest `agent:` line of each
   brief whose work is unfinished, and whoever else was running when the session ended (a transcript
   that does not end in the agent's hand-back). Never one that a newer agent has replaced.
3. **Decide warm or cold from the original, before anything is copied**: the timestamp of its last
   whole line, against **orchestrating**'s 55 minutes. A cold one is not copied; it is replaced as the
   first section says. After the copy, `tools/agent-status.sh`'s warm or cold is not to be trusted
   for these agents: it reads a file's time, which is the copy's, and of two files with one id it
   takes whichever it lists first.
4. **Copy each warm one's `agent-<id>.jsonl` and `agent-<id>.meta.json`** into the new session's own
   `subagents/` folder, the originals untouched, and **only when the old session is not running**:
   never two sessions with the same agents.
5. **Drop from a copy a last line the crash cut in half.** A bad line anywhere else: that agent is
   not resumed but replaced from its brief.
6. **`SendMessage` to the same id.** Every shell and background task is gone, and everything under
   `/tmp`, so the message says so, gives the state found in the agent's worktree (head, open merge,
   uncommitted files, a run whose log has no end) and what to do first: commit and push what exists
   nowhere else.

**Resume first, new work after.**

## After a limit or an outage

**A limit or an outage stops every agent at once, and the pause's length decides what happens
next.** The player usually tries to hand the session off before a limit hits, so the next one starts
fresh at the reset, but not every limit is seen coming (woolly-finch 26).

1. **Run `tools/agent-status.sh` before touching anything.** It covers every worktree's branch,
   uncommitted files, how far it is ahead of and behind its own upstream (another session may have
   pushed to it), its PR's CI state, its brief file, and its credited agent's warm/cold verdict in
   one pass — across this checkout and any other local clone of the repo it is told about or finds
   from Codex's own session history, each block naming which one it is in, with a warning when the
   same branch is checked out in more than one. What it cannot show is where an agent stopped
   inside an item — for that, read its transcript's last tool calls, the file `agent-status.sh`
   named.
2. **Take the pause's kind from the player.** If they have not said, it is long when the
   agent's last request is older than the cache window less five minutes (**orchestrating**, "A
   finished agent is not resumed after it has gone cold"), and brief otherwise.
3. **Brief pause: nudge each agent with `SendMessage`**: the limit is over, what its worktree
   and branch now hold if that moved, and continue. The cache is warm, so the agent's own
   context is the cheapest brief there is. **This changes no ownership** — the agent named on the
   brief is still the one working, so append nothing. **In Codex, check the live agent status:**
   `send_message` only queues a message and does not start an idle or interrupted agent's turn.
   Resume a warm idle or interrupted agent with `followup_task`; use `send_message` for a running
   agent. A queued reply is not evidence that work resumed.
4. **Long pause: replace each agent** in its own worktree, as the first section says, with a brief
   updated to what step 1 found, and its ownership updated the moment the replacement's id is
   known. Never resume a cold one.
5. **Tell the player what was found per agent and which way each went**, before waiting on any
   of them.

## An ask that starts no CI run

**"No checks reported" is the usual state of a pull request**, since a push starts nothing. When
`tools/request-ci.sh`, or `tools/land-prs.sh` through it, says that no run started, that is diagnosed,
not waited on: inspect the workflow runs and the PR's mergeability.
GitHub cannot run a pull-request merge check while the branch conflicts with main: fetch
current main, reconcile it under **merging-main**, and review the result before proceeding.
If the PR is mergeable but no run exists, ask again (`tools/request-ci.sh <n>`); a commit starts none.
Waiting or asking repeatedly does not resolve a merge conflict.

## Proposed, not asked for

- **That an agent a restart stopped is resumed, not rebriefed, while it is warm** is the filer's
  proposal, open to the player's correction. The player's words are that a cold agent is not
  resumed (woolly-finch 5) and that state is kept where a fresh session finds it (inbox #986 in
  brisk-pelican).
- **How the agents of a session that is gone are resumed** (the checks, the copied transcripts and
  what the message says) is the orchestrating session's way, used once, open to the player's
  correction; that warmth is read from the original, who is picked and what follows a stop are its
  pull request's review's. The player asked for what a crash had lost to be recovered and whether the
  agents could be resumed (inbox #2820 in curly-pelican).
