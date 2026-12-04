# silky-moose — Two probes under tests/ did not parse; both parse and run · 2026-12-04

The entry (filed 2026-11-23 from pull request 1684's builder loading every script under `tests/`) said
`tests/probes/minty_quail_crowd_frames.gd` redeclared `drawn`, so the engine refused it, and asked for
every other script under `tests/` to be parsed too. Neither probe is a suite and no test run loads one,
so nothing had said so.

## What was built

- **`minty_quail_crowd_frames`.** The dictionary the `note` callable fills as a frame finishes drawing is
  `last_drawn`, the name that says what it holds; `drawn` stays the `DrawnView`. The probe parses. It
  is a windowed probe (it reads frames back from the viewport), so it was loaded and not run.
- **`brisk_koala_idle_redraws`.** Parsing every script found a second one: its
  `CountingSceneryDrawer.draw` override stopped at `tint`, and `SceneryDrawer.draw` has taken a
  fifth parameter, `quarter_turns`, since the thought bubble's arrows were turned (cozy-finch). The
  override takes it and passes it on to `super`. The probe runs headless
  (`tools/test.sh probes/brisk_koala_idle_redraws.gd`) and its nine cases print and pass.

## Measured

Every `.gd` under `tests/` (605 files, the probes and rigs included) was `load()`ed from a scene, so
the autoloads exist, since `--script` and `--check-only` skip them and report `Identifier not found:
Tuning` for most of the tree. Before the two fixes two scripts failed; after, none.

## Open to the player's overturn

Both fixes are the plainest that keep the probe's purpose: a rename, and a signature that follows its
parent. Retiring either probe was not chosen, since what each measures (the crowd drawn moving between
ticks; the redraw count of idle events) still exists.
