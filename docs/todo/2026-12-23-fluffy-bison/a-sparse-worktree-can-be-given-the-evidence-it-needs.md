# A sparse worktree can be given the evidence it needs

**What it is.** An agent's worktree leaves most of `docs/evidence/` out. Some work reads it: `tools/render-models.sh` runs scripts that live there. The agent contract says how a worktree is made with it (`--include`), and no skill says that a worktree already made gets it with `git sparse-checkout add <folder>`.

**Built when:** the agent contract, or the file on worktrees it points at, says so.
