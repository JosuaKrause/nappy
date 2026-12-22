priority: later

# spry-lark — The write guard sees a write that is held in a shell variable · filed 2026-12-22

**Nobody asked for this**: it is a finding, not the player's words, and the band `later` is the assistant's proposal. Found by the [review](https://github.com/JosuaKrause/nappy/pull/2594#pullrequestreview-6458970179) of pull request #2594 (no shell variables in a command that writes to GitHub), and older than that change.

**The write guard** is `.claude/hooks/github-write-guard.sh`, the hook that refuses a command which writes to GitHub outside an agent's own identity, so that nothing an agent writes goes out as the player.

**Items.**
1. [a-write-in-a-variable-is-refused.md](a-write-in-a-variable-is-refused.md)

**Beside it** stands the rule from the player's words "how about telling claude's that they can't use env variables?" (inbox #2590 in tiny-pelican), which pull request #2594 writes into the skills. An agent that keeps it never meets this gap. The gap is what is left when one forgets it.
