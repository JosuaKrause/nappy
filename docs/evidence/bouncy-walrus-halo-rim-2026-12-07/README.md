# The halo counts the decay the bar took: probe before and after (2026-12-07)

**Claim:** with `Baby._record_decay()` recording the decay the bar took (after the clamp at its floor), a rim shows what landed; the caret's projection is unchanged and reads lower than the halo from a calm bar. **Limits:** bare walks and walks with the crowd, days 1 and 2, and a busy later day (day 8, with the crowd), on the six seeds 4400, 5152, 71717, 4431, 5165 and 71808; one tick is 0.1 s; the bar's rise is the bar now less the bar five seconds earlier. Crowd bodies wore no rim in any walk. No picture is kept (the record says why).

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
