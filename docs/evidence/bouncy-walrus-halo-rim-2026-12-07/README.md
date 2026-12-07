# The halo counts the decay the bar took: probe before and after (2026-12-07)

**Claim:** with `Baby._record_decay()` recording the decay the bar took (after the clamp at its floor), a rim on day 1's route line shows what landed, and the caret's projection is unchanged. **Limits:** bare walks (no crowd), the six seeds 4400, 5152, 71717, 4431, 5165 and 71808; day 1 is kept (day 2 is in the full output, not kept); one tick is 0.1 s; the bar's rise is the bar now less the bar five seconds earlier. No picture is kept: a real-game still of the same scene (`--force dog_walker`, `--player-view`) cannot tell the two builds apart, because the probe's walk (the tutorial walk rig) cannot be reproduced with `--walk`, and the forced scene's bar is already high from other sources.

**Source revision:** `00932f24b` (main) for "before"; the same tree with this pull request's change to `src/player/baby.gd` for "after".
**Command:** `tools/test.sh probes/curly_puffin_sight.gd` with `probe-instrumentation.patch.txt` applied, `run()` cut to days 1 and 2 bare plus the man shouting's passes. It prints `RIM3` lines: per tick of a drawn rim, its landed, the total landed, the decay window, its net and strength, the bar and its rise over five seconds, and the caret's projected net and level.

| File | What it is |
|---|---|
| `probe-instrumentation.patch.txt` | The temporary probe edit (not committed to the probe). |
| `rim3-day1-before.txt`, `rim3-day1-after.txt` | Every rim tick of day 1's six walks, before and after. |
| `summary-before.txt`, `summary-after.txt` | Per thing: rim ticks, first tick at half strength, top strength, top net, top bar rise, the caret's top projected net and level. |
