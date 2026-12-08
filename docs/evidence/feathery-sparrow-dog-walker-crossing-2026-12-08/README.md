# feathery-sparrow: the sidewalk-is-blocked thought never sends her into a noise

Evidence of the record `docs/decisions/2026-12-08-feathery-sparrow.md`.

**It proves** the counts in the record for the probe's bare walks of day 1 (`tests/probes/dotted_hare_glow_cross.gd`, both walks, 450 game seeds: 1 to 150 and 1000 to 1299) on main, with the guard alone, and with the guard and the send after the stall (2a, as an experiment), and the layouts tried on seeds 1 to 30. **It does not prove** how often a player meets any of it: the probe's walker goes through bodies, has no crowd, and crosses the street she walks along at the nearest crosswalk when the dog walker's thought goes up. The twelve `game-runs-fable.txt` walks are not run: the plan's order of work stops at 2a's gate, and the guard alone is not shipped.

## Revisions

- Main: `69413448f` for `probe/before-...` (a detached checkout, the probe as on main).
- Guard alone: this branch's `src/` (`src/player/hints/far_sidewalk.gd` alone differs from main); `probe/after-...`.
- Guard and send after the stall: the same, with `layout-options/send-after-the-stall.patch` applied to `src/routes/tutorial_route.gd` (the one source change; not committed) and the probe's `REACH` line; `layout-options/send-after-the-stall-guard-seeds-1-150-and-1000-1299.txt`.
- Older 30-seed layouts: this probe without `REACH`, each with the change its name says: the stall's slot from `From.ARRIVAL_BOX` or at the far end of its sidewalk, and the send from 3 tiles past the stall, each with and without the guard where the name says.
- The burst ran at the guard's commit before main's #2070 was merged (`5092e4dd4`; the merge changes docs, a skill and a hook only): `tools/shot.sh out.png 19 --seed 6 --day 1 --player-view --no-save --walk <the striped-newt walk of seed 6> --press snapshot_burst 8.3`, windowed, no `--invincible`.

## What is kept, and why

- `probe/before-...txt`, `probe/after-...txt`: the probe's `SHOWS` line of each walk (the thoughts in order), its `BLOCKED` and `FIRSTASK` lines and the summaries; every number in the record is counted from these.
- `layout-options/`: one file per layout of the record's tables, the same lines (`SHOWS`, `BLOCKED`, `FIRSTASK`, the summaries, and `REACH` where the probe printed it): main, the guard alone, the stall's slot from the arrival box and at the far end (each with and without the guard), the send from 3 tiles past the stall with the guard, the send after the stall with the guard at 450 seeds (reach two tiles) and at 30 (reach 0 and 4 tiles). `seeds-1-30.txt` is the earlier summary of seven of them; `dog-walker-first-sight.txt` is `tests/probes/sunny_tapir_dog_walker.gd`'s `DOGWALKER` lines (where she stood and the stall stood at his first whole sight, and the lead to his nearest approach) for the layouts that move his send or the stall's slot.
- `sheet-every-third-frame.png`, `burst.json`, `cues.txt`: twelve of the burst's 36 frames, the frame timing, and the run log's lines that place it.

## Limits

- **The burst begins at 8.3 s**, after the dog walker's thought (4.5 s) and her crossing (about 6.3 s), so frame 1 holds only the last of his fading cloud; it does not show the crossing. It shows what follows with the guard alone: from frame 1 to 25 she stands pressed against the stall with its rim lit and no thought up, and in frames 31 and 34 she steps into the road, which draws "Not on the road. Let's use the crosswalk." That is the lesson the record reports as open, not a script leaving the sidewalk by accident. A frame proves the one moment it shows.
- `FIRSTASK` counts the watcher's own question (`CrossStreetWatcher.asks()`) the first tick after the crossing: with the guard alone it is asked on 203 of 450 crossing walks and no thought follows, the dog walker's thought holding the line and then the guard silencing it.
- `REACH` is printed when the landing is reached: 441 of 450 crossings under the send after the stall; the other nine are four that said *cross* and never landed (seeds 1110, 1114, 1118 and 1163) and five that said *keep away* with no crossing begun (27, 1129, 1133, 1266 and 1279).
- The layouts of 30 seeds sort the options; they are not rates.

Footprint: about 2.3 MB, the largest file the send-after-the-stall lines, about 424,000 bytes.
