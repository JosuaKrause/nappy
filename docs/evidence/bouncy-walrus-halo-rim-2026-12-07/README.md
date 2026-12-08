# The halo counts the decay the bar took: probe before and after (2026-12-07)

**Claim:** with `Baby._record_decay()` recording the decay the bar took (after the clamp at its floor), a rim shows what landed; the caret's projection is unchanged and reads lower than the halo from a calm bar. **Limits:** bare walks and walks with the crowd, days 1 and 2, and a busy later day (day 8, with the crowd), on the six seeds 4400, 5152, 71717, 4431, 5165 and 71808; one tick is 0.1 s; the bar's rise is the bar now less the bar five seconds earlier. Crowd bodies wore no rim in any walk. The stills are real-game frames of the dog walker's rim (below).

**Source revision:** `00932f24b` (main) for "before" (`src/player/baby.gd` put back); the head of this branch for "after".
**Command:** `tools/test.sh probes/curly_puffin_sight.gd` with `probe-instrumentation.patch.txt` applied (`git apply`; `run()` cut to days 1 and 2 bare and with the crowd, day 8 with the crowd, and the man shouting's passes). It prints `RIM3` lines (per tick of a drawn rim: landed, the decay window, its net and strength, the bar and its rise over five seconds, the caret's projected net and level), `CARET2` lines (the projected gross, the net as built and a net with the decay limited to what the bar would hold) and `CROWDRIMS` lines.

| File | What it is |
|---|---|
| `probe-instrumentation.patch.txt` | The temporary probe edit (not committed to the probe). |
| `summary-before.txt`, `summary-after.txt` | Per walk and thing: rim ticks, first tick at half strength, top strength and net, top bar rise, the caret's top projected net and level. |
| `rim-ticks-day1-before.txt`, `rim-ticks-day1-after.txt` | Every rim tick of day 1's six bare walks. |
| `crowd-rims-before.txt`, `crowd-rims-after.txt` | Each walk's end line and how many crowd bodies wore a rim, how many ticks at half strength or more. |
| `calm-bar-passes-40-to-70-caret-and-halo.txt` | The caret beside the halo on passes from a calm bar that raise the bar 40 to 70 points in five seconds. |
| `dog-walker-caret-projection-day1.txt` | The dog walker's caret projection against the halo's 17.4. |
| `dog-walker-rim-before-seed-5152-wait-<w>.png`, `dog-walker-rim-after-seed-5152-wait-<w>.png` | The dog walker's rim in the real game while the bar climbs, waits <w> = 7.6, 8.2 and 8.8 s, before and after. |

## The stills

**Command** (day 1, game seed 5152, `--player-view`, the route's line replayed from the `WALKSCRIPT day 1 seed 5152 [bare] LINE` line of `docs/evidence/sunny-tapir-glow-line-2026-12-07/probe-output.txt`, bearings rounded to whole degrees; the wait is wall time from the process start, so a frame's game time is not reproducible to the tenth of a second):

```sh
tools/shot.sh <file>.png <w> --seed 5152 --day 1 --player-view --no-save --no-telemetry --walk <script>
```

**Source revision.** After: the head of this branch's game code. Before: the same tree with `src/player/baby.gd` put back to `00932f24b`'s (`_record_decay(decay * delta)`).

**What they show.** In both builds the dog walker stands beside her with his thought up and the line "A glow means its noise is reaching her. That's why we cross." The meter reads 11 at 7.6 s, 25 at 8.2 s and 28 at 8.8 s (the first frames of a series at 0.6 s steps from 6.0 s; the others are in scratch space). Before, his rim is pale yellow at every wait, the bar's climb notwithstanding; after, it is orange from 7.6 s and deeper at 8.2 s and 8.8 s. The probe's worlds are not the game's: the figures of this folder name the probe's seed 5152, the frames the game's.

**Limit, found by the record tall-otter:** the probe kept finished things in the world where the game's tick retires them; day 8's rim nets can read high, never low; day 1, the stills and the claim are unaffected; day 2 and the bare walks were not re-run.
