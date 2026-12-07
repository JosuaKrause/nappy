# probe-fable: the caret from a calm bar, the Fable planner's measurement (2026-12-07)

**Claim:** stepping the bar through the caret's five-second horizon raises the amber caret on the same things as the caret as built, sooner on about half of them, and closes the dog walker's gap to his rim; it adds and removes no caret in these walks. **Limits:** 22 walks of the tutorial rig's route (days 1, 5, 8, 11 with the crowd; day 11 has no path on seeds 5152 and 71808); the rig's crowd lands nothing on her; the walk never stops, runs or avoids; one tick is 0.1 s.

**Source revision:** origin/game-bouncy-walrus-halo at 13a344d53, in a detached checkout, with probe-instrumentation.patch.txt applied (git apply), never committed.
**Command:** ZZ_DAYS=<day> tools/test.sh probes/curly_puffin_sight.gd > day<day>-raw.txt, then node analyze.js day<day>-raw.txt --things 25 > day<day>-analysis.txt.

| File | What it is |
|---|---|
| probe-instrumentation.patch.txt | The temporary probe edit: per tick a ZT line (the bar, the present incoming, the summed gross, the projected landing L, the stepped decay T, the halo's window) and per thing a ZP line (kind, id, present rate, gross, whole projected landing, the nets A, C, C2 and B of design-fable.md section 2, landed, the rim's net, the gap in px). |
| analyze.js | Reads the raw lines: per thing the top figures and the seconds each caret is up, per rule the difference to the rim five seconds on, the first amber tick per thing, the per-kind differences. |
| day1-raw.txt, day5-raw.txt, day8-raw.txt, day11-raw.txt | The probe's whole output per day (not kept in the repository; see the evidence folder's README). |
| day1-analysis.txt, day5-analysis.txt, day8-analysis.txt, day11-analysis.txt | analyze.js over each. |
| critique-check.js, critique-check.txt | For the critique step: things already on her under each rule, full-red thing-ticks with a caret, the ticks amber under the whole landing and not under the pick, and the rates a standing mother would meet. `node critique-check.js day1-raw.txt day5-raw.txt day8-raw.txt day11-raw.txt`. |
| day8-analysis-without-the-cry.txt, critique-check-without-the-cry.txt | Round 2: the same two scripts with day 8's ticks after the one cry left out (seed 4431 from 84.0 s, where the baby cries at the full bar, her meters stop and the rig walks on). Day 8 then has 13 things amber and 17.0 s of caret as built against 20.6 s stepped. |
