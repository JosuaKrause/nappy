# speckled-gecko — The run log says when the glow line is said · 2026-12-08

## The player's words

- The player must learn that a halo marks a source of noise and that noise is the reason to cross, which is not taught sufficiently (inbox #2041 in dappled-hawk). The glow line, the sentence on the HUD's teaching line that says what a glow means, is the build for it. Whether a played run was told, which text and when, was invisible in the run log, so no played run could say how often the build reaches the player.
- The player is not showered with information (inbox #2040 in dappled-hawk). The glow line's own rules are not touched here; this only writes down what they do.

## What was built

`HudLines` says on the event bus when the glow line goes up (`EventBus.glow_line_said(cross)`: the plain text or the cross text) and when it ends (`EventBus.glow_line_ended(cross, seconds, given_back)`: the seconds it was shown, which leave out the seconds it stood under the run lesson, and whether it was shown less than `GLOW_COUNTED_AFTER_SECONDS` and its show went back to the ledger), as `ExcitementHalo` says a rim. `HudLines` is handed the bus the way the halo is (the HUD hands the game's, a suite its own, none says nothing). `TelemetryObserver` hears both and writes a `cue` line each, as it writes the screen-edge badge: `glow line: cross text up`, `glow line gone: cross text after 3.0s`, with `, its show given back` after a short one. A kind reused; no roll; `docs/TELEMETRY.md` states the form. A line a new day finds standing is dropped by `begin_day()` and writes no `gone` line, as its show is not refunded there either.

## The pick, open to the player's overturn

The planners' proposal, built as the orchestrator's pick; the player did not ask for it. Rejected: leaving the log as it is and measuring with the probe only (`tests/probes/dotted_hare_glow_cross.gd`). The probe has no crowd, physics or player, and a played day 2 has day 1's thoughts spent, so its count is not a played run's, and no played run could show whether the glow line came. Also rejected: handing `HudLines` the run's trace and writing the line from the HUD, since nothing in `src/ui` holds the run's trace and game logic writes through the trace it is handed, not through the log (the telemetry rules); the bus report keeps the HUD's layer from naming the log.

## Verified

`tests/test_hud_lines.gd` and `tests/test_telemetry_observer.gd` each hold a new case, and each fails with the emission or the observer's connection removed. A played day 1 (`tools/run.sh --seed 63 --day 1 --route calm,home --invincible`) wrote `glow line: cross text up` after the thought bubble `walk_wide/dog_walker` (case cross) went obsolete, and `glow line gone: cross text after 3.0s` three seconds of play later.
