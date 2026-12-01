# merry-walrus — The route rig plans cheaply and a record reads its frames without it · 2026-11-30

**Built.** The route rig (`RouteRig`, `RouteRigPlanner`) makes every plan and every half-second
re-plan check it made before, at about a third of the cost, and a frame record reads its frames with
and without the rig.

**The ask** (the entry's item "the route rig slows down and distorts every --route measurement", filed
by the entry's author, *proposed, not asked for*, open to overturn): make the rig's planning cheap or
spread it over ticks, so a `--route` measurement's frames are the game's; until then report a measuring
walk's frames with and without `rig_usec`. **Both halves are built.** The rig's walk, the route it takes
and the second it takes each step, did not change.

**Where the time went**, read with temporary prints in a headless `--route mark,task,calm,home` walk
of day 8 (seed 12345) and day 12 (seed 4242), none kept:

- The re-plan check (every 0.5 s, 3 to 8 ms a time) was almost all `body_clear_tiles()`: it merged the
  tile set of every planned body of the day (about 370 dictionaries, 2,350 tiles) and re-worked the
  tile set of every standing live body (30 to 40) on every call, then `door_tiles()` (0.2 to 0.4 ms) and
  an `is_hazardous()` of every live instance for each of the 60 to 90 waypoints ahead.
- A new leg (31 to 73 ms) and the day's first tick (70 to 130 ms) were the one-off per-day answers
  worked out in the first plan (the boom's ground 100 ms, the walkable grid and its step costs 24 ms),
  the field sweep over the whole map even after the target was settled (1 to 36 ms), and
  `_simplify()`'s string-pulling (18 to 45 ms for a 50-tile path), which asked `is_hazardous()` of every
  instance for every sample of every candidate cut.

**What was done**, each answering what it did before to the tile:

- `body_clear_tiles()` keeps its union and answers the same dictionary again while the same bodies
  stand where they stood (a signature of the bodies' ids, a plan's `line_version()`, which a plan the
  walk's siting stands elsewhere takes while keeping its identity, and a live body's place and
  facing, which a moved body changes); the day's plans that stand as a fixed body are listed once, the new ones only
  as the day adds them. The rig's check reads the sets instead of copying and editing them.
- `hazard_circles()` hands the live stationary hazards once to a caller with many points to ask
  (`is_within_any()`): the check's waypoints and `_simplify()`'s samples. `is_hazardous()`, which had no
  other reader, is gone.
- The sweep is a class of its own, `WeightedField` (`src/dev/weighted_field.gd`, handed its grid), and
  stops once the target's own distance is settled: the walk back from it only ever steps to a
  nearer tile, so the path is the one the whole sweep gave, tie for tie.
- `RouteRigPlanner.start_day()` works out what the day fixes (the planned bodies' clearance, the
  boom's ground, the precincts' posts, the walkable grid) at the dawn. The frame record does not keep
  the dawn (`_day.is_running()` gates it), so the first tick no longer carries it; the boom's ground
  was compared with what the first plan computed on four days (8, 12, 9 and 13) and matched.
- `FrameLedger.report()`'s summary gives the frame percentiles and the count of frames over the display
  budget again without the `rig` bucket (`frame_without_rig_*`, `frames_over_budget_without_rig`), equal
  to the first set in play; `docs/TELEMETRY.md` says so.

**Measured** (headless `--route mark,task,calm,home --frame-record`, the `rig` bucket over the whole
walk; `tools/machine-quiet.py` read before and after each set and warned every time, the load per core
0.77 to 0.89 before the change, 0.39 to 0.48 after the last, so a time is read as a ratio and not as
quiet-machine milliseconds):

| walk | rig total before | after | worst rig tick before | after | rig mean per frame before | after |
|---|---|---|---|---|---|---|
| day 1, seed 12345 | 427 ms | 125 ms | 129 ms | 18 ms | 0.081 ms | 0.025 ms |
| day 8, seed 12345 | 810 ms | 155 ms | 126 ms | 26 ms | 0.223 ms | 0.042 ms |
| day 12, seed 4242 | 727 ms | 182 ms | 225 ms | 24 ms | 0.231 ms | 0.057 ms |

Two runs between the first and the last change (only the check cached, then the hazards and the
dawn's answers too) read 176/295/362 ms and 127/198/348 ms, the same direction at a load between the two.
The frames over 16.7 ms moved with the load (270 of 5,284 on day 1 before, 6 of 5,756 on a quieter
run, 214 of 4,990 on the last), so they are not a result of this change.

**What stays.** A new leg's first plan is still one tick of 5 to 25 ms (the field sweep and the string
pulling of a long leg); the rig cannot spread it, since delaying a step changes the walk's timing,
which is to the second. The check is about 1 ms every half second. A measuring walk reads the game's
frames from the summary's without-rig figures.

**Checked.** The walk: `tests/test_route_rig.gd` walks three real days (day 6 on run seed 4, day 8 on
777, day 12 on 4242) for 500 ticks at `FAST` and holds her place every tenth tick within 6 px of the
walk the rig made before this change (the golden was recorded on the unchanged code). **The pick for
the margin** (open to overturn): two runs of the unchanged rig were seen to differ by up to 1.13 px
(a first-frame offset and the physics' float noise), so the tolerance is five times that and a
fifth of a tile, and what the walk holds is the route and its timing, which a different plan moves
by tiles; it did not fail when the planner's clearance and door prices were set to 1 or its arrival
radius doubled, which the planner suites below fail. The game itself is not the same twice past
about tick 525 of day 8 (two unchanged runs parted there, filed apart), so the walks stop short of
it. The cache and the sweep: each is held by unit tests that fail on the one-edit mutants of it,
tried by hand and put back. `tests/test_weighted_field.gd` holds the sweep on a hand-drawn grid:
stopping at any tile of the grid, from two starts, gives the full sweep's cost to it and to every
tile as near (an early stop 40 units too early fails it). `tests/test_route_rig.gd` holds the
planner's answers against a planner that has asked nothing before, on a day-6 city streamed as in
play: a live body that `move_to()` moves is kept clear of where it stands (a clearance never
refreshed fails it), a planned plan that `stand_where()` stands elsewhere likewise (a key without
`line_version()` fails it), and `is_within_any()` is true inside a lethal event's reach and false
outside it (an always-false answer fails it).

**Rejected.** Spreading the check over ticks: its answer is what the rig acts on at the tick it is
asked, so a delayed answer is a different walk, and the cached answer is the same one. A search from
the target outwards (A* or bidirectional) in place of the early stop: it could pick another of the
equal-cost paths. Measuring with `--walk` instead (the entry's other proposal): it does not reach a
mark, a task or home by route.

**Open to overturn** (the builder's picks, where the entry's words leave it open): the golden walk's
three days and 500 ticks, the 1.5 px tolerance, and warming the day's answers at the dawn rather than
in the first tick.
