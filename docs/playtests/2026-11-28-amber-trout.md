# Playtest amber-trout — Redo the lag measurements

2026-11-29.

Note #1818, captured into the inbox by the orchestrating session from the player's words in the session.

## #1818

1. **The note.**

   > that's important info -- you probably have to redo a lot of measurements, then

2. **Context** (the assistant's):

   Said in the orchestrating session on 2026-11-29 about merry-walrus (the game is laggy again, speckled-elk #1811), right after the orchestrator explained that the windowed measuring runs never ended on their own (the command's --after only times a capture, so each window waited for tools/run.sh's outside kill), that they were raised with osascript, and that a covered window skips its draws. The measurements in question: the findings at .claude/briefs/designs/merry-walrus/findings.md, the before/after table in #1817 (the crowd's tick), and the hitch builder's table.

3. **Context** (the assistant's, added at filing):

   Later the same night the review of the skill fix (#1819) found the true cause: the measuring walk `4s6e4s6e4s6e4s6e4s6e4s6e` lasts 60 s, `--after 40` ended each run at 40 s, and in every v0.30 run she was wedged at tile (104,89) from 17.4 s to the end. The windows the player saw were her standing stuck; `--quit-when-still` does end a wedged walk.

4. **Read as:** (the assistant's interpretation, not the player's words)

   The lag is measured again, like for like, before the two fixes built on the first measurement merge or its causes are taken as found.
