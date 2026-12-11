# rosy-marmot — The write guard's ask shows the command · 2026-11-30

When `NAPPY_ASK_FOR_PLAYER_WRITES=1` makes the write guard ask instead of deny, the reason it gives opens with
`The command to approve: <command>`, then `--`, then the existing explanation. The command is the
payload's `tool_input.command` (a list-form command joined with spaces), cut to its first 200 characters
with `...` when longer; a payload the guard cannot read back shows "(the command could not be read back)".

**Why:** the reason built from the kind of write alone (`git push`) left the player unable to tell which
push, to where, or whether it pushed anything (minty-hedgehog #459). The hook's comment claimed the mobile
app "shows only the command"; the prompt carries the reason alone, so the comment now says that.

**The cause of "it shows me the hook's code" was not reproduced.** Run by hand, the hook's output holds no
code, only the reason, so the reading is that the explanation was all the prompt had. Showing the command
first holds either way; a player who still sees script text reopens it.

**The adapter changes by one regex only:** `tools/codex-hooks.py` found the flagged writes at the start of the ask's reason, which now opens with the command, so its pattern is matched per line (`MULTILINE`) and searched for (`search`): the least change that keeps the adapter finding them. Codex support is otherwise frozen (Codex turns an ask into a deny) and the adapter's other lag stays.

**The command is shown as one line:** every control character (a newline, ESC, BEL) becomes a space before the cut, so a multi-line command cannot imitate the hook's own `--` line or put terminal escapes into the prompt (the review of the pull request).

The 200-character cut is the filer's proposal, a pick the player may overturn.
