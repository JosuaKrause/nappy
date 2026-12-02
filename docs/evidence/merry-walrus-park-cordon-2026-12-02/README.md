# merry-walrus park cordon, 2026-12-02

Evidence of the PR "day 12's park cordon is laid from a ground swept at the dawn" (decision record `docs/decisions/2026-11-28-merry-walrus-olive-puffin.md`).

- `laps/`: headless throwaway timings of `ResistanceHappenings.tick()` (over 2 ms) and of `ParkCordon._set_out()`'s pieces on day 12 seeds 4242, 1234 and 67, main (`main-*.txt`) and the change (`change-*.txt`). The timing code is never committed.
- `placement_checksums.txt`, `cordon_placement_same_on_main_and_change.txt`, `director_placement_same_on_main_and_change.txt`: the placement probes' lines, equal on main and on the change.
- **Not taken:** windowed `--route` frame records and `machine-quiet.py` readings; no frame record is kept here, so the PR's claim is the headless lap only.

Rerun from a fresh checkout: set `GODOT` to the Godot 4.7 binary; `git fetch origin <PR head>` and check it out in one tree and `origin/main` in another; in each run `tools/test.sh probes/cordon_placement_fingerprint.gd` and `tools/test.sh probes/director_placement_fingerprint.gd`, and compare the `CP ` and `DP ` lines. The laps need a throwaway timing patch by hand in `src/resistance/happenings.gd` and `park_cordon.gd`, then a headless `--route` walk of day 12 on each seed.
