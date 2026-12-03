Day 10's neighbor start offered over a flat list of the sidewalk, tried and not landed: main against the change (the pull request's first two commits), a windowed walk shows no gain. Laps ran on `bfcbb7fee` (the harness's base), windowed walks on `44de48efe` (main) against the change, which is `change.patch`.

**Claim.** The change is not in the tree. `NeighborStarts.offered()` keeps the sidewalk's tiles, flat indices and centres and asks the survivors' open ground in one pass (`SpawnSiting.open_where_legal()`); it returns the same tiles in the same order, and the touch of day 10's neighbor start is not shorter in a windowed `--route` walk: on seed 4242 both change runs (15.5, 15.2 ms) sit about 1 ms above main's (14.6, 14.3), on seed 1234 the change (17.2, 15.5) is inside main's own spread (16.7, 15.2).

**Limits.** One run of each tree per seed per position (main, change, change, main), `tools/machine-quiet.py` reading `quiet: false` each time (load 0.30 to 0.50 a core, other agents' work on the machine), so a difference under about 1.5 ms (main's own spread on seed 1234; 0.3 ms on seed 4242) is not seen. The laps are headless and throwaway.

**Footprint.** Under this folder: `measure.py` and `analyze.py` (copies of `docs/evidence/merry-walrus-neighbor-units-2026-12-02/`'s), `1-main`, `2-change`, `3-change`, `4-main` (each run's frame record `*.record.json.gz`, `*.log`, machine readings before and after, `provenance.json`), `analysis.txt` (`analyze.py`'s output over the four), `change.patch` (the trial: `git diff 44de48efe 35147f23b -- src tests`), `laps/` (the lap harness `lap-harness.patch` against `bfcbb7fee`, its two outputs `lap-4242.txt` and `lap-1234.txt`, and `offered-bench.txt`, the output of the in-process old-against-new benchmark of `NeighborStarts.offered()`, `old 3.43 new 1.12 same true` on its last line; its harness is not kept), `placement_checksums.txt`.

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

The change: in a checkout of `44de48efe`, `git apply change.patch` (paths from the repository root, `-p1`). Laps: in a checkout of `bfcbb7fee`, `git apply laps/lap-harness.patch` from the repository root (`-p1`; it adds timings to twelve files under `src/events/model/`, `src/events/simulation/`, `src/resistance/` and `src/world/`, among them `resistance_director.gd`, `neighbor_starts.gd` and `way_confirmation.gd`), then run a headless `--route` walk of day 10 on each seed and read the `LAP` lines.
