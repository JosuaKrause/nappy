# snowy-bunny — agent-setup --detach reads a commit hash as a commit and bounds its fetch · 2026-12-11

Built from the orchestrator's own filing (snowy-bunny, no inbox note): `tools/agent-setup.sh --detach <ref> <name>` was reported to hang when `<ref>` was a 9-digit commit hash.

## What was built

- **A ref is read in a fixed order, and the one taken is printed** (`ref:      <ref> read as ...`): a commit hash (4-40 hex digits) that resolves to a commit in the main checkout and is no branch, remote-tracking branch or tag name there is that commit, detached at with no fetch of a branch of that name; otherwise a branch of origin (`origin/<branch>` or a bare name), fetched first so the remote's head wins over a stale tracking ref; otherwise a tag or local ref. A hash that resolves nowhere ends as "neither a branch of origin nor a commit here", with git's own words. A branch whose name looks like a hash (it is not a commit here) is still fetched as a branch.
- **Every fetch the script makes is bounded and spoken.** `bounded_fetch` runs `git fetch` in the background, polls it and kills it after `AGENT_SETUP_FETCH_TIMEOUT` seconds (default 60; a plain whole number or the script refuses before any work), keeping git's stderr instead of `/dev/null`. A stall refuses the ref with a message naming the ref and "no answer within Ns", before any worktree is made; it does not fall back to a local ref, since a stale answer is what the fetch is there to avoid. A fetch that fails otherwise (origin has no such branch) falls back to a local ref as before, and the final refusal carries git's message. The fetch of `origin main` at the start is bounded the same way. The bound is a poll loop in bash, since macOS has no `timeout`.
- **Tests** (`tools/test_agent_setup.sh`, against a scratch clone with a stub `git` in front of the real one that records every fetch's refspec and hangs on a named branch): a short and a full hash land on their commit and no fetch has `refs/heads/<hash>`; an unresolvable hash is refused with the message and no worktree; a tag lands on its commit; a hash-looking branch is fetched; a stalled fetch ends within the bound with the ref and the stall named, a non-zero exit and no worktree; a bad timeout is refused. Run against the previous script, nine of these fail (the hash fetched as a branch, the missing messages and the stalled fetch outliving the test's own 30 s bound).

## Measured

The hang the orchestrator saw did not reproduce against the real origin (the entry says so): the fetch of a hash-named branch fails fast there. The stub's stall reproduces the shape of it, an unbounded fetch that never returns, on the previous script; whether the orchestrator's hang was that fetch or a later step (worktree add, sparse checkout) is not established. The later steps are local and are not bounded.

## Picks left open to overturn

- **60 s default bound**, read from `AGENT_SETUP_FETCH_TIMEOUT`; no flag, since the tool's flags are the player's forms.
- **A stall refuses outright** rather than falling back to the local tracking ref.
- **A short hash that is also a branch only origin has is refused as ambiguous**, not resolved to the branch (a review's fourth finding offered either). The pick: the hash path then stays free of any fetch of a hash-named branch, and the message says how to choose (the full hash for the commit, `origin/<ref>` for the branch). It costs one bounded `git ls-remote --heads origin` per short hash; a full 40-digit hash skips it, and an ls-remote that fails other than by stalling (offline) leaves the commit.
- **The bounded fetch runs in a process group of its own** (`set -m` around the launch), so a stall's kill reaches git's ssh or credential helper, and the script traps INT, TERM and EXIT to kill the group and remove its scratch folder; the kill's job-control line is silenced so the refusal is the only message.
