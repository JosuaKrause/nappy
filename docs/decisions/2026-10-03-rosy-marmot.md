# rosy-marmot — The write guard's ask shows the command · 2026-11-30

When `NAPPY_ASK_FOR_PLAYER_WRITES=1` makes the write guard ask instead of deny, the reason it gives opens with
`The command to approve: <command>`, then `--`, then the existing explanation. The command is the
payload's `tool_input.command` (a list-form command joined with spaces), cut to its first 200 characters
with `...` when longer; a payload the guard cannot read back shows "(the command could not be read back)".

**Why:** the reason built from the kind of write alone (`git push`) left the player unable to tell which
push, to where, or whether it pushed anything (minty-hedgehog 15). The hook's comment claimed the mobile
app "shows only the command"; the prompt carries the reason alone, so the comment now says that.

**The cause of "it shows me the hook's code" was not reproduced.** Run by hand, the hook's output holds no
code, only the reason, so the reading is that the explanation was all the prompt had. Showing the command
first holds either way; a player who still sees script text reopens it.

**Left alone:** `tools/codex-hooks.py` and its tests (Codex support is frozen; Codex turns an ask into a deny).
The 200-character cut is the filer's proposal, a pick the player may overturn.
