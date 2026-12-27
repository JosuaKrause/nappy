priority: next

# olive-magpie — The rules are read before a commit, however a file was written · filed 2026-12-26

**Found by a builder's run, not the player's words.** The hook that names the skills (`.claude/hooks/project-rules.sh`) runs before the edit tools alone, so a file written through a shell command or a script passes it. The builder of the core of a live event (#2974) wrote through the shell first and read the skills after.

**The band `next`** is the filer's proposal.

**Items.**
1. [a-commit-in-a-worktree-asks-for-the-reads.md](a-commit-in-a-worktree-asks-for-the-reads.md)
