# lilac-hare, the caret from a calm bar: the plans and the build's measurement (2026-12-07)

**Claim:** the caret's net steps the bar through the horizon, so a calm-bar approach reads what its rim then shows, and the build of the joint plan (`plan-final.md`) raises the same 25 things' carets as before, sooner and for longer, closing the day-1 dog walker's gap. **Limits:** 22 walks of the tutorial rig's route (days 1, 5, 8 and 11 with the crowd; day 11 has no path on seeds 5152 and 71808), the rig's crowd lands nothing on her, the walk never stops, runs or avoids, one tick is 0.1 s, the cost probe is a headless workload on one machine under other users' load, and the ticks after the one cry (day 8, seed 4431, from 84.0 s) are left out of every figure.

| Path | What it is |
| --- | --- |
| `plan-final.md` | The joint plan both planners signed. Where the working below differs from it, it holds. |
| `design-fable.md`, `plan-opus.md`, `critique-of-fable-by-opus.md`, `critique-of-opus-by-fable.md`, `discussion/` | The two planners' round-1 files, critiques and discussion: the working, not instructions. |
| `probe/`, `probe-fable/` | The planners' probes, with their README: the Opus planner's patch and run, the Fable planner's instrumentation, analyzer, per-day analyses and the raw lines of days 1 and 11 (days 5 and 8 are over 1 MB and left out; `analyze.js` reads any raw file the instrumentation prints). |
| `built/` | The build's own measurement, below. |

## The build's measurement (`built/`)

**Revisions.** Before: `bf1d6ecfe` (main when the build started), a detached checkout with `probe-fable/probe-instrumentation.patch.txt` applied by `git apply`, never committed. After: the build at `03b230f92`, `tests/probes/curly_puffin_sight.gd` with `built/probe-instrumentation-built.patch.txt` (the same edit adapted in two places: `ExcitementSource.sample_count()` is public, and where the edit told the sources the gains' total it plays the halo, reading each series back, stepping `Baby.decay_taken_over()` and telling `set_expected_horizon()`, so column A is the game's own net and column C stays the probe's own stepping; it also leaves out the ticks after a cry by the baby's state). Never committed.

**Commands.** `ZZ_DAYS=<day> tools/test.sh probes/curly_puffin_sight.gd > day<day>-raw.txt` for days 1, 5, 8 and 11; before's ticks are cut at the last tick the after run printed for the same walk (`cut.js`, which removes the 2,765 lines after the one cry, on day 8 seed 4431); `node probe-fable/analyze.js day<day>-raw.txt --things 25` for `day<day>-{before,after}-analysis.txt`; `node compare.js <before> <after>` for `day<day>-compare.json` (things that carry amber, the seconds, the first amber tick of each thing matched by walk, row and first sighting, and the game's net against the probe's column C); `node dog.js <before> <after>` for `dog-walker-day1.txt`. The cost is `tools/test.sh probes/misty_raven_cues_cost.gd` (`cost-cues-halo.txt`) and the fingerprint `tools/test.sh probes/excitement_fingerprint.gd` before and after (`excitement-fingerprint.txt`, read by `fpcmp.js` and `fpcmp2.js`). Rerun into a fresh scratch directory; the walks are deterministic.

**Retained:** the analyses and comparisons, the adapted patch, the cost and fingerprint summaries. **Not kept:** the raw lines of the eight runs and the cost probe's JSON lines (scratch; the analyses and `compare.json` hold what the claim needs).
