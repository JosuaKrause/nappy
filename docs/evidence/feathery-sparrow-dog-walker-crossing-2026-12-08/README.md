# feathery-sparrow: the sidewalk-is-blocked thought never sends her into a noise

Evidence of the record `docs/decisions/2026-12-08-feathery-sparrow.md`.

**It proves** the counts below for the probe's bare walks of day 1 (`tests/probes/dotted_hare_glow_cross.gd`, both walks, 450 game seeds: 1 to 150 and 1000 to 1299), before and after the guard, and seven layouts tried on seeds 1 to 30. **It does not prove** how often a player meets any of it: the probe's walker goes through bodies, has no crowd, and crosses the street she walks along at the nearest crosswalk when the dog walker's thought goes up. The burst is one played walk.

## Revisions

- Before: main at `69413448f` (a detached checkout, `tests/probes/dotted_hare_glow_cross.gd` as on main).
- After: this branch on main plus #2070 (merge of `origin/main`, nothing under `src/` differs from main's but `src/player/hints/far_sidewalk.gd`); the probe's DOGWALKER line gains the stall's place at his first whole sight (`tests/probes/curly_puffin_sight.gd`), which the layout table below reads.
- The burst ran at the branch tip before the merge of #2070 (`5092e4dd4`, the guard and its tests; the merge changes docs, a skill and a hook only): `tools/shot.sh out.png 19 --seed 6 --day 1 --player-view --no-save --walk <the striped-newt walk of seed 6> --press snapshot_burst 8.3`, windowed, no `--invincible`.

## What is kept, and why

- `probe/before-...txt`, `probe/after-...txt`: the probe's `SHOWS` line of each walk (the thoughts in order), its `BLOCKED` and `FIRSTASK` lines and the summaries (`NTWSUMMARY`, `HELD`, `BLOCKEDSUMMARY`, `FIRSTASKSUMMARY` and their breakdowns); every number in the record is counted from these. The rest of the probe's per-walk lines (rims, pictures, sights) are left out.
- `layout-options/seeds-1-30.txt`: the seven layouts tried on seeds 1 to 30, one line each, counted from the same probe lines.
- `layout-options/dog-walker-first-sight.txt`: `tests/probes/sunny_tapir_dog_walker.gd`'s `DOGWALKER` lines on the 24 seeds of the city suites for the layouts that move his send or the stall's slot: where she stood and where the stall stood against her at his first whole sight, and the lead to his nearest approach.
- `sheet-every-third-frame.png`, `burst.json`, `cues.txt`: twelve of the burst's 36 frames, the frame timing, and the run log's lines that place it (the dog walker's thought at 4.5 s, the stall near at 8.2 s, no sidewalk-is-blocked thought at all).

## Limits

- The burst's script walks on after the crossing; the **Not on the road** thought at 10.6 s is that script leaving the sidewalk (a `use_zebra` thought, not this change's). A frame proves the one moment it shows.
- The `FIRSTASK` lines count the watcher's own question (`CrossStreetWatcher.asks()`) the first tick after the crossing; after the guard it is asked on 203 of 450 walks and answered by no thought on any of them, because the probe's walker is in the stall's tile and the thought is held by the dog walker's thought and then silenced.
- The seven layouts of `layout-options/` are 30 walks each: they sort the options, they are not rates.

Footprint: about 1.6 MB, the largest file the before-lines, 358,443 bytes.
