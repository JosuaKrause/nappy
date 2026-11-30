# silver-penguin — Editing the sound lab's files loads the sound-effects skill · 2026-11-30

Editing `tools/sound-lab.sh` or `tools/sound-lab/passes.json` loads the sound-effects skill, as editing
`tools/synthesize-sfx.py` does: the three paths share one row in `.claude/hooks/project-rules.sh`'s rules
table and in `CLAUDE.md`'s path table, which `tools/test_rules_hooks.sh` compares row for row, and
`assert_sound_lab_files_load_sound_effects` there holds that a first edit of each file is refused naming
sound-effects and cli-tools.

**Where the ask came from:** the review of pull request 384, which found the gap and did not block on it, and the
player's parking of M228 (editing a hook loads the rule that keeps the Codex adapter current) while Codex support
is frozen, with this item split out of it as an entry of its own because it does not serve Codex (tiny-lark #924,
#930).

**Why:** the skill's "the recipe is the source" section governs both files, and each can break it differently.
`tools/sound-lab/passes.json` holds the pass's seed, args and the recorded SHA-256 of every WAV: edited without the
skill, its hashes can stop matching the generator's output, and the runner then refuses to serve the pass.
`tools/sound-lab.sh` holds no hashes; it is the code that builds the pass from the generator, checks the result
against `passes.json` and serves it, so an edit there changes how the guarantee is enforced rather than leaving a
pass out of date.

**Rebuilt on main.** The first draft (PR 1208) added the paths to a `case` block; the hook has since become one
table of rows, so the change was rebuilt as one row on a fresh branch.

**Picks, open to the player's overturn:** the lab files share the generator's row rather than a row of their own
(a second row would name the same skill twice); no row for `*.wav` and the other audio extensions (a tool or a copy
writes those, which no edit tool does, so the table has none).

**Left as is:** the Codex adapter (`tools/codex-hooks.py`) is frozen and lags; the sound-effects skill's body is
untouched.
