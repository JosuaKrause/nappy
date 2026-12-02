# dotted-puffin — agent-status.sh takes seconds, not minutes: one transcript index, one jq, parallel pull request reads · 2026-12-02 · not from an entry

## What was slow

`tools/agent-status.sh` took 516 s (a second run, 618 s) over 49 worktrees on a busy machine
(load 0.4 to 1.3 per core), with 174 s user and 244 s system time. A traced run attributed
about 460 s of it to one loop, `agent_id_from_meta`: for every worktree whose brief names no
agent (31 of them), it ran `find` over the transcripts directory (3,530 `agent-*.meta.json`
files among about 7,300 sub-agent transcripts, 14 GB) and then one `jq` process per meta file,
about 6 ms each, so about 15 s per worktree. The rest was small: a `gh pr view` per branch
(0.6 s each, about 27 s in sequence), a `find` per transcript lookup (0.3 s), `git status` run
twice per worktree (0.3 s), one `rg` over the 3.1 GB of Codex sessions for the worktree hits
(1.4 s), and two more per clone for its `cwd`.

## What it does now

- One `find` per clone lists every sub-agent file once; the transcript lookup is a match on that
  list.
- A `grep` picks the meta files that hold a `worktreePath` (212 of 3,538), each is read by its own
  `jq` (a malformed one fails alone), each distinct path is resolved once, and a worktree's
  lookup is a join on that map. Ties between equally new meta files still go to the first in `find`'s order.
- Every branch's pull request is read up front, 6 `gh pr view` calls at a time, into a cache
  directory; the block loop reads the cache. The output is the same as the per-branch call's.
- `git status --porcelain` is read once per block and serves both the uncommitted count and the
  activity time.
- A clone's two `cwd` spellings are looked for in one `rg` pass over the Codex sessions.

Measured with `tools/machine-quiet.py` beside each run (busy on all three): 25 s, then 38 s
and 36 s without the fetch (load 10.75 on 8 cores at the second), against 618 s for the old
script run between them. The outputs, ages ignored, differ only where a live agent's worktree
changed in between (an uncommitted count, a pull request's CI state, a worktree created or
removed); the other blocks are identical.

## Tried and rejected

- One `jq -rR 'fromjson? ...'` over all the meta files: each file is one line with no trailing
  newline, so `-R` joins the last line of one file to the first of the next, `fromjson?` drops
  the joined text and the map is empty. `tools/test_agent_status.sh` holds two such files.
- `awk -v` for a worktree's path: it expands backslashes, so a path holding one never matches;
  the path goes through `ENVIRON`.
- One `gh pr list --state all --json ...,statusCheckRollup` for every branch: GitHub's GraphQL
  endpoint answered 502 after 20 s for 400 pull requests, so the per-branch read stays and only
  its waiting is overlapped.
- Replacing the Codex branch-name fallback (one `rg` over the sessions per worktree with no
  other credit) by a single pass: it ran once in the traced run and costs 0.5 s a time, so it is
  left as it is.
