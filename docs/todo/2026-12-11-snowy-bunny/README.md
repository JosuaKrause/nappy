priority: next

# snowy-bunny — agent-setup --detach and a short commit hash · filed 2026-12-11

**Where this comes from.** This is the orchestrator's filing from its own use of the tool, not a note of the player's, and it cites no inbox number. The orchestrating session reported that `tools/agent-setup.sh --detach <ref> <name>` hung when `<ref>` was a short commit hash (a 9-digit one) instead of a branch such as `origin/<branch>`, and seemed to take the hash for a branch name.

**What the script does with a ref.** In the `--detach` form (`tools/agent-setup.sh`, the block after "The remote's current head wins over a stale local tracking ref") the ref is first read as a branch name: `fetched="${ref#origin/}"` strips a leading `origin/`, and `git fetch origin "+refs/heads/$fetched:refs/remotes/origin/$fetched"` runs on whatever is left, so a 9-digit hash is fetched as the branch `refs/heads/c6d6e1de1`. That fetch has no timeout and its stderr goes to `/dev/null`, so a fetch that stalls (a network or ssh stall, a credential prompt) shows as a silent hang with nothing to read. Only when the fetch fails does the script fall back to `git rev-parse --verify --quiet "$ref^{commit}"`, the step that resolves a hash, a tag or a local branch. A hash is never recognised as one, and it never skips the fetch.

**What was seen when the filer reproduced it.** The hang did not reproduce. In the main checkout, with a 25 s timeout on each call, the script accepted five 9-digit hashes (the head, three older commits of main and an open branch's head) in about 2 s each and refused two hashes that name no commit (a run of nine digits and a made-up hex string) in about 1.2 s with "cannot resolve <ref> to a commit". So the fetch of a hash-named branch fails fast against origin on this machine, and the hang the orchestrator saw is a stall of that one unguarded fetch or of something else the script runs after it (the worktree add and the sparse checkout come after the resolution). It stays open, as **playtest-feedback** says of a bug that does not reproduce here: the item first makes the stall readable, then removes it.

**Proposed, not asked for** (the filer's, open to the player's overturn): the band `next`, since the tool starts every review agent's scratch checkout and a silent hang in it stalls the orchestrating session; the plainer alternative is `later`. The mechanism is the item's, below.

**The items.**
- `resolve-a-commit-hash-or-refuse-it.md`

**Order.** Nothing it waits on.
