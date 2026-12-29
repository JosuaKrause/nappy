priority: next

# cozy-beaver — A skill counts as read when a command only names its file · filed 2026-12-25

**A proposal to put to the player before anything is built: it waits for their word.** It would replace a check they approved. The hook that refuses the first edit of an area until its skills are read (`.claude/hooks/project-rules.sh`) lets a retried edit pass once the transcript shows each skill read, "a shell or script command naming its file" among the ways, and they answered "okay" to the check in exactly those words (inbox #1588 in teal-quail; the record sandy-trout).

**Found by the assistant, not asked for by the player:** by that way an `echo` of a skill's path counts as a read. The hook's other half, which asks for a brief's work items, counts only a real read: the Read tool, or a plain `cat` of the file. A helper that tried the `echo` on 2026-12-24 was denied by Claude Code's auto mode.

**The band `next`** is the filer's proposal.

**Items.**
1. [the-skills-half-asks-for-a-real-read.md](the-skills-half-asks-for-a-real-read.md)
