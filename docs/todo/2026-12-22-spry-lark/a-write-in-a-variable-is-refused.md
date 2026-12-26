# A write in a variable is refused

**What happens:** the guard reads a command's text and looks for the program `git` or `gh` and the word that makes it a write. Where a shell variable holds one of them, it finds nothing and lets the command through. With no wrapper round it, the write goes out as the player. These pass, handed to the guard as text and never run:

| The command | What the variable hides |
|---|---|
| `c="git push origin x"; $c` | the whole write |
| `g=git; $g push origin x`, `g=gh; $g pr merge 5` | the program |
| `c=push; git $c origin x`, also with `"$c"` | the word that makes it a write |
| `eval "$c"`, `bash -c "$c"` | the whole write, in text that is run |

A wrapped write whose role is a variable (`run "$ROLE" -- git push origin x`) passes too. It goes out as an agent, but the guard cannot tell which, and so cannot hold a reviewer to its rule against pushing.

**What is refused already:** `gh` with its noun or verb in a variable (`v=merge; gh pr $v 5`), the wrapper in a variable, and `git` with a command substitution, `$(...)`, before or in place of its subcommand.

**What it should do:** no write to GitHub passes unwrapped because a variable holds it, and the plain local use of variables stays free.

**Proposed, not asked for:**
- `git` with a variable where its subcommand belongs is refused, as `gh` is.
- A command whose program word is a variable, and text run by `eval` or `bash -c` that is a variable, are refused where a write could hide: where the same command names `git`, `gh` or a pushing script, or where nothing in it says what the variable holds.
- A role in a variable is refused.
- A plain local loop or variable stays allowed: `for f in a b; do echo "$f"; done`, `x=ls; $x docs`.
- The plainer alternative is to leave the guard as it is and write the gap down among its accepted ones (the record tall-egret, "Accepted gaps"), since the rule in the skills covers it and the guard is made against mistakes, not against a write hidden on purpose.

**Files:** `.claude/hooks/github-write-guard.sh`, its header, which lists what counts as a write, and `tools/test_rules_hooks.sh`. The Codex adapter is frozen and stays as it is.

**Check:** the commands above as cases of `tools/test_rules_hooks.sh`, the refused and the allowed ones; and the shell commands of some past sessions given to the guard before and after, to count how many harmless ones it newly refuses. That count decides between the proposal and the plainer alternative.
