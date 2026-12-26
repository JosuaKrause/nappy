priority: next

# cozy-beaver — A skill counts as read when a command only names its file · filed 2026-12-25

**Found by the assistant, not asked for by the player.** The hook that refuses the first edit of an area until its skills are read (`.claude/hooks/project-rules.sh`) counts a skill as read when any shell command names its file, so an `echo` of the path passes it. The half that asks for a brief's work items counts only a real read: the Read tool, or a plain `cat` of the file. A helper that tried the `echo` on 2026-12-24 was denied by Claude Code's auto mode.

**It is put to the player as a proposal before it is built**, since it changes what the sessions that work here are refused.

**The band `next`** is the filer's proposal.

**Items.**
1. [the-skills-half-asks-for-a-real-read.md](the-skills-half-asks-for-a-real-read.md)
