# silver-penguin — Editing the sound lab's files loads the sound-effects skill · 2026-11-30

Editing `tools/sound-lab.sh` or `tools/sound-lab/passes.json` loads the sound-effects skill, as editing
`tools/synthesize-sfx.py` does: the three paths share one row in `.claude/hooks/project-rules.sh`'s rules
table and in `CLAUDE.md`'s path table, which `tools/test_rules_hooks.sh` compares row for row, and
`assert_sound_lab_files_load_sound_effects` there holds that a first edit of each file is refused naming
sound-effects and cli-tools.

**Why:** the runner and the pass list are what the skill's "the recipe is the source" section governs (a pass's
seed, args and recorded hashes). A change to either without the skill is a pass whose hashes no longer match.

**Rebuilt on main.** The first draft (PR 1208) added the paths to a `case` block; the hook has since become one
table of rows, so the change was rebuilt as one row on a fresh branch.

**Rejected:** a row of its own for the lab files (it would repeat the skill in two rows); `*.wav` and the other
audio extensions (a tool or a copy writes those, which no edit tool does, so the table has no row for them).

**Left as is:** the Codex adapter (`tools/codex-hooks.py`) is frozen and lags; the sound-effects skill's body is
untouched.
