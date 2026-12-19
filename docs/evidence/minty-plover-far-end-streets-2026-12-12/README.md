# minty-plover: streets route-adjacent only through the far end of a route street (the probe's figures)

Evidence for the record minty-plover (`docs/decisions/2026-12-12-minty-plover.md`), a queue entry the player has since decided, filed from the record tawny-moose. It measures how many streets the
corridor calls route-adjacent (`Corridor.view_of()`, which `_is_beside_the_routes()` decides from every box `RouteTree.junctions()` lists) only because
of a box no route cell stands in, the far end of a route street that the route leaves early by an alley or a park cut, and where day 13's roadblock
phase stands its roadblocks among them.

## Source revision

- **main**: `5c14340e4225448c4f8492da3da917125989356c` (tawny-moose, #2148). The probe `seal_and_far_end_probe.gd.txt` of `docs/evidence/velvet-wombat-seal-site-2026-12-12/` (part two of it) was copied into a
  worktree of that commit as `tests/probes/seal_and_far_end_probe.gd`; nothing else differs from main.

## Claim and limits

- **Claim**: a street is told apart by the boxes it touches: **firm** where a route cell stands in the box or the box is an end of the home street (a piece of
  `RouteLineGround`), **far-end** where the box is on the corridor's list and no route cell stands in it. Over the 40 cities of
  `PlacementProbeDay`'s family and days 1 to 14 (560 city-days), a route-adjacent street is far-end only in 6.3% of the cases, and on day 13 7.9%; 71 of the 767 `roadblock` rows the dawn stands
  on day 13 stand on such a street (9.3%).
- **Limits**: the figures are one count of each street a day, so a street counts once for each of the days it is route-adjacent. A `closing_roadblock` row
  is counted by the probe too (73 on day 13, 68 of them on streets off the route) and is no part of the figures above; what that row is placed by is not
  read here. "Nearest route cell" is the straight distance in pixels from a roadblock to the nearest cell centre of the day's route tree, not the walk a close-by
  check takes along her paths. The probe makes no claim about how often she walks near a far-end street; it counts what the view decides.

## How to run

From a worktree of the commit above, headless, never the editor, with the probe copied in:

```
ZQ_DAYS=1:14 ZQ_SEEDS=40 tools/test.sh probes/seal_and_far_end_probe.gd > probe.txt                 (about 10 minutes)
grep "^ZQ " probe.txt | awk '{k=""; for(i=3;i<NF;i++) k=k" "$i; s[k]+=$NF} END {for(k in s) print s[k], k}' | sort -k2
```

## What it printed

Streets by class, summed over the 560 city-days (one count of each street a day):

| | days 1 to 14 | day 13 only |
|---|---|---|
| a route runs along the street | 38,086 | 2,075 |
| route-adjacent through a firm box | 52,031 | 2,944 |
| route-adjacent only through a far-end box | 3,485 | 251 |
| off the route | 54,238 | 5,290 |

Day 13's roadblocks (the dawn's, `RoadblockPhase`), by the class of street each stands on, over the 40 cities:

| | on a firm-adjacent street | on a far-end-only street |
|---|---|---|
| `roadblock` rows | 696 | 71 |
| mean straight distance to the nearest route cell | about 210 px (701 rows, the 5 `closing_roadblock` among them) | about 389 px (71 rows) |
| farther than the close-by circle (1,024 px, `RuledRoadblockGround.TASK_ROW_CLOSE_BY`) from every route cell | 0 | 0 |

The named cases, which the record tawny-moose names for the fix (`ZE` lines; a city is the probe's seed, `90210 + 31 * seed`): day 2, city 2, box (4, 9), the street `(3, 9, 0)` is
route-adjacent only through it; day 2, city 4, box (2, 9), the street `(2, 8, 1)`; day 5, city 7, box (3, 8), the streets `(3, 8, 0)` and `(3, 7, 1)`. Each box is on the corridor's list and has no route cell.

## Files

- `probe-far-ends-40-cities.txt`: the `ZQ` lines of part two (streets by class, day by day; roadblocks, day 13) and the `ZE` lines of the named cases.

**Footprint:** 2 files, 7.0 KB, none over 1 MB.
