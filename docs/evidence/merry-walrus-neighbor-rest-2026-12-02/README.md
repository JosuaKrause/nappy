Day 10's neighbor start offered over a flat list of the sidewalk, tried and not landed: main against the change (the pull request's first two commits), a windowed walk shows the touch level.

**Claim.** The change is not in the tree. `NeighborStarts.offered()` keeps the sidewalk's tiles, flat indices and centres and asks the survivors' open ground in one pass (`SpawnSiting.open_where_legal()`); it returns the same tiles in the same order, and the touch of day 10's neighbor start is not shorter in a windowed `--route` walk (resistance bucket 14.3 to 16.7 ms on main, 15.2 to 17.2 on the change).

**Limits.** One run of each tree per seed per position (main, change, change, main), `tools/machine-quiet.py` reading `quiet: false` each time (load 0.30 to 0.50 a core, other agents' work on the machine), so a difference under about 1.5 ms (main's own spread on seed 4242) is not seen. The laps are headless and throwaway.

**Footprint.** Under this folder: `measure.py` and `analyze.py` (copies of `docs/evidence/merry-walrus-neighbor-units-2026-12-02/`'s), `1-main`, `2-change`, `3-change`, `4-main` (each run's frame record `*.record.json.gz`, `*.log`, machine readings before and after, `provenance.json`), `analysis.txt` (`analyze.py`'s output over the four), `laps/` (the lap harness as a diff against main and its two outputs, seeds 4242 and 1234), `placement_checksums.txt`.

**Measured** (the touch is the frame with the largest `resistance` bucket after the first 60 frames; the route rig's bucket is 0.0 on these walks, so the sum of every bucket is the frame):

| run | seed 4242 resistance / frame ms | seed 1234 resistance / frame ms |
|---|---|---|
| 1 main (44de48efe) | 14.6 / 23.5 | 16.7 / 25.7 |
| 2 change | 15.5 / 24.9 | 17.2 / 25.6 |
| 3 change | 15.2 / 24.2 | 15.5 / 23.3 |
| 4 main | 14.3 / 24.1 | 15.2 / 23.2 |

No dawn cost: `day 10 started in` 1333 to 1368 ms on main, 1335 to 1385 on the change.

**Rerun** (from a fresh checkout of each tree, atlases baked with `tools/bake-atlases.sh`, `godot --headless --import`, no other windowed Godot running):

    GODOT=/Applications/Godot.app/Contents/MacOS/Godot
    python3 measure.py --godot $GODOT --root <tree> --output <dir> --mode windowed --plan 10:4242 10:1234 --repeats 1 --after 80
    python3 analyze.py <dir>...
    tools/test.sh probes/director_placement_fingerprint.gd > <file>   # and unit_draw_fingerprint.gd, placement_fingerprint.gd

Laps: apply `laps/lap-harness.patch` to main's `src/resistance/resistance_director.gd` and run a headless `--route` walk of day 10 on each seed.
