# Probes of the real-size-streets design (Fable planner)

Read-only; nothing in the repository is changed by them. Run against main at 26f9d0cb7.

- `bodies_today.gd`, output `bodies_today.out.txt` (lines starting `BT`): every catalogue row with a
  body, its ground shape, its reach, how it lies, its sidewalk side, its ground kinds, its role
  (`EventScheduler.role_for()`), and the gap it leaves toward the curb and toward the house on a
  sidewalk of 64 on a street running across (EW) and on one running up (NS). The test runner finds a
  probe only under `tests/`, so it runs on a scratch export:

      mkdir -p DIR && git archive main -- . ':(exclude)docs' | tar -x -C DIR
      mkdir DIR/tests/probes_fable && cp bodies_today.gd DIR/tests/probes_fable/
      (cd DIR && tools/test.sh probes_fable/bodies_today.gd | grep '^BT')

  The gap is worked out for a row standing on a sidewalk band; for a row that stands on a road, a
  square or its own siting (the roadblocks, the crash, the masts) the two columns mean nothing.
- `numbers.py`, output `numbers.out.txt`: footprints by heading at real size, the curb-or-centered
  rule per vehicle, the road for two cars and the line, the horn and the side green by road width,
  the amber, a car's gap and setback by heading, the map's size. `python3 -I numbers.py`.

## For the critique of plan-opus.md

Run on a scratch export of main at 26f9d0cb7 with one line changed, `Tuning.STREET_WIDTH` 6 to 7
(`src/autoload/tuning.gd`, line 193; the patch of `probes-opus/odd-street-width.patch`), outside
the repository, one run at a time.

- `route_tree_at_7.out.txt`: `tools/test.sh test_route_tree test_calm_edge test_corridor
  test_route_lines`. The route tree's suite fails 636 checks; the other three pass.
- `doors_at_7.out.txt`: `tools/test.sh test_regions test_checkpoints
  test_resistance_reach_narrow`. 1,284 failures: a wall crossing stands four bodies and posts eight
  guards, a street door has three huts, and one narrow target (seed 355218, day 14) is not
  reachable.
- `across_224.gd`, output `across_224.out.txt` (lines starting `AX`): what
  `SealPlanner.positions_across()` answers across a street of 192 and one of 224 for the radii 32,
  62 and 96. Copied under `tests/probes_fable/` of the scratch export and run as
  `tools/test.sh probes_fable/across_224.gd`; it needs no patch.
