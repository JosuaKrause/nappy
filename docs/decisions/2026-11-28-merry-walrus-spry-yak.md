# merry-walrus — The room round a candidate is weighed among the plans near it, and the units along a way a task confirms are worked out ahead of the touch · 2026-12-01

The seventh change of the game's lag item (the player's ask is that the game is very laggy, speckled-elk #1811; the item
`place-the-task-in-pieces.md` is proposed, not asked for). Two costs of the touch of a mark are cut, each placing what it
placed: `StreetInvalidation.room_around()` asked of the plans a box round the candidate could reach (about 1.5 ms of day
11's touch on seeds 4242 and 67), and the units a way confirmation draws, worked out ahead of the touch (day 12's mark
touch on seed 67, 7.9 to 10.0 ms before, 4.5 to 4.6 after).

## What the laps found

Throwaway timings (headless `--route mark,task,calm,home`, never committed), main at `a7bf2c23b`:

- **`room_around()` of the one candidate that passes (day 11, seed 4242) is 1.7 to 1.9 ms** over 350 placed plans, a
  `gap_to()` for each. A prefilter that asked each plan's `bounds()` cost as much as the gap it saved (1.5 to 1.9 ms: the
  box is an array and a rectangle made on every call); a box kept for each plan by its `line_version()` costs a dictionary read.
  With one entry a plan (box, field reach and whether it is placed, in one `PackedFloat64Array`) and the bounds
  compared in the loop, the ask is 0.33 to 0.44 ms.
- **Day 12 seed 67's mark touch asks `WayConfirmation` for the swing's tile, 3146 px from where she read the mark**, so the
  place is beyond the ground drawn round her: two searches of the way from home (1.0 and 1.4 ms) and, in the first pass, the
  units round every 8th tile of the way and the place drawn at once (5.5 ms), a second pass drawing nothing (0.8 ms): 8.9 ms
  in one callback. The place is the pool of one tile (`NarrowTargetPool`), known at the dawn.

## What was built

- **`PlanBoxes`** (`src/events/model`) answers "which of these plans could matter to this box" (`near()`): for each
  plan the box round what it measures a distance from, the reach of its field and whether it is placed, kept by the
  plan's `line_version()` (which moves wherever a plan's place or route does: `stand_where()`, `came_at()`) in a packed
  entry whose layout is its own, and the one slack and gap arithmetic. `StreetInvalidation` holds one, makes the entries
  of the plans at the dawn's read ahead (`read_ahead()`) and weighs the room among them (`room_around(candidate,
  already, boxes)`); **`NearbyPlans` builds on it too** (its boxes and its gap were the same derivation written a
  second time, and are `PlanBoxes`' now), a change that moves no sweep's answer (the director's fingerprint).
- **`room_around()` asks the gap only of the plans whose box is within the largest distance a line of the answer reads**.
  The proof: the answer reads a gap in four places, `gap < EVENT_SPACING_ANY` (64), `plan.keeps_its_field_clear() and
  gap < plan.field_reach()`, `candidate.keeps_its_field_clear() and gap < candidate.field_reach()`, and the minimum over
  the plans of the same row, which is `INF` when it is at least `EVENT_SPACING_SAME` (256) and the minimum otherwise. A plan
  whose gap is at least the largest of those distances can set no `-INF` and cannot lower the minimum below the value the
  rest give, or below 256, so it can be left out. A plan's gap to the candidate is at least the gap between their boxes
  (`bounds()` holds the route's points, or the one place, that `distance_from()` and `gap_to()` measure from, and a route's
  segments lie inside the box of their points), so a plan whose box is at least that distance away (plus `PlanBoxes.SLACK`, 0.5 px, for a rounding) is left out. The answer without `boxes` is the answer asking every plan, and
  the suite compares the two (below). A candidate with no place has no box and is asked of every plan.
- **A way a task will have confirmed is kept ahead** (`DayReach.keep_a_way_ahead_to()`, `way_kept_ahead()`,
  `keep_no_way_ahead()`): the reach finds the way from home to the tile with the search `way_from_home()` makes, when no
  flood is owed and the frame has time, and keeps it until a draw shuts more. `way_from_home()` answers a copy of the kept way
  while it is current, which is the very search over the very ground, so the touch's first pass does not search again
  (1.0 ms to 5 us).
- **The events' work ahead works out the draws of the units along that way** (`EventsAhead._work_the_way_ahead()`), after
  her own units and the reach's flood, with what the frame's 2 ms leave: the units within `Tuning.EVENT_DRAW_AHEAD` of the
  points a pass draws round (`WayConfirmation.ground_round()`, the pass's own list: home, every 8th tile of the way and the
  place). The touch takes those units in the same order on the same tick as before, and a kept draw serves a unit's turn
  only where the unit reads what the draw read (`UnitDraw`), so a draw made for a way that is not the one confirmed, or one a
  beat made stale, costs the work and nothing else.
- **The director says it at the dawn** (`_ask_ahead_for_the_task_ground()`): a day whose task has a pool of one place
  known at the dawn (`NarrowTargetPool.tiles()` answers one tile: today the swing), and it says no more once the task step
  is placed (`_begin_step()`, after the confirmation, so the touch's own ask still finds the kept way).

## Placement is main's

`tests/probes/director_placement_fingerprint.gd` (2359 `DP` lines), `cordon_placement_fingerprint.gd` (21609) and
`unit_draw_fingerprint.gd` (21436 lines of its output) print the same on main (`a7bf2c23b`) and on the change. The run
log's `contact`, `roll` and `ahead` lines of a `--route` walk (the lines that say a draw was not worked out left out: they
depend on the clock) are equal on both trees on days 10, 11 and 12 of seeds 12345, 4242 and 67 (14 to 21 lines a walk,
every run of both trees equal). `tests/test_street_invalidation.gd` compares `room_around()` with and without its boxes over
1044 candidates (every catalogue row, and places a whisker either side of each distance the answer reads), plans moved
between rounds; `tests/test_event_manager_units.gd` walks a day with a way kept and draws it whole after: the units' draws
equal the day drawn whole's.

## Frames

Headless `--route mark,task,calm,home --invincible --no-title --frame-record --no-save`, the walk's own length, main
(`a7bf2c23b`) against the change in alternation, the order swapped in the second round for the walks measured twice;
`tools/machine-quiet.py` before and after every run (load per core, the bar is 0.25: **every run was on a busy machine**, 0.16
to 0.41, and is read for its size). The touch's `resistance` bucket, and the frame it is in without the walker's own planning
(`rig`), ms, first round / second; the mark's touch of 67/d12 is the first of its two (the second is the swing's, where the
park cordon sets out):

| walk | tree | touch | frame without the rig | load per core, before-after |
|---|---|---|---|---|
| 4242/d11 | main | 6.97 / 9.86 | 14.2 / 18.9 | 0.288-0.238 / 0.257-0.226 |
| 4242/d11 | change | 6.11 / 7.21 | 13.4 / 15.3 | 0.239-0.268 / 0.159-0.203 |
| 67/d11 | main | 7.09 / 10.36 | 12.6 / 18.7 | 0.268-0.316 / 0.208-0.23 |
| 67/d11 | change | 5.95 / 6.65 | 11.5 / 13.3 | 0.316-0.352 / 0.226-0.208 |
| 67/d12, the mark's touch | main | 7.9 / 10.0 | 16.3 / 20.2 | 0.299-0.349 / 0.334-0.159 |
| 67/d12, the mark's touch | change | 4.6 / 4.5 | 15.0 / 14.6 | 0.349-0.411 / 0.398-0.334 |
| 67/d10 | main | 16.57 / 20.87 | 22.7 / 28.4 | 0.204-0.234 / 0.256-0.245 |
| 67/d10 | change | 21.41 / 22.40 | 29.9 / 30.4 | 0.234-0.329 / 0.23-0.256 |

One round only, main / change, touch in ms: 12345/d10 16.51 / 16.66, 4242/d10 33.35 / 33.34, 12345/d11 2.63 / 2.63,
12345/d12 6.63 / 7.17, 4242/d12 12.55 / 11.86 (load per core 0.20 to 0.37).

Reading, said plainly:

- **Day 11's touch falls by 1 to 4 ms** (seed 4242 7.0 and 9.9 against 6.1 and 7.2, seed 67 7.1 and 10.4 against 6.0 and 6.7),
  by the lap's figure (about 1.5 ms of `room_around()`) and the noise of a busy machine, which moves main's own touch by
  3 ms between two rounds.
- **Day 12 seed 67's mark touch falls from 7.9 to 10.0 ms to 4.5 to 4.6**, the way confirmation's lap from 8.9 ms to 3.2
  (the first pass finds its way kept and the units drawn; what is left is the second pass's search after the draws, 1.2 ms,
  and its scan for units, 0.7 ms). The frame it is in is 15 ms against 16 to 20.
- **The other days and seeds are level**, as they should be, since nothing here reaches them. Day 10's walks differ by the noise
  (seed 67's 16.6 and 20.9 on main against 21.4 and 22.4 on the change, whose day 10 holds none of what changed).
- **The swing's touch of seed 67's day 12 (9.0 to 9.4 ms on the change, 6.4 to 9.6 on main) is the park cordon's first tick**,
  not what this changes.

## Does the swing's way hold up the units near her?

`UnitDraw` works on one draw at a time, so a far unit's draw begun when the budget ran out stays under way across frames
while her own nearer units wait behind it. Counted: the run log's "is drawn on a tick with its draw not begun, under way or
stale" lines of `--route mark,task,calm,home` walks, main (`a7bf2c23b`) against this change, days 11 and 12 of seeds 4242
and 67: **0 on every walk of both trees**. The walker is a fast one and the machine was busy, so the figure says the way's
work is not seen to hold up a draw at her pace, not that it cannot.

## What is left

Day 10's neighbor start (the walk field, `OPEN_TO_IT` over the band, 17 to 33 ms) is not lapped further here: a cut that is
exact is a flood ahead of the same kind as #1906's over the shut ground the draws since the dawn change, which is its own
change. The second pass of a way confirmation (a search after the draws, 1.2 ms, and its scan, 0.7 ms) is what is left of
it. The park cordon's first tick and her paths to the edge of the circle stay as the item holds them.

## Not built

- **`room_around()` through `NearbyPlans`.** `NearbyPlans` is in the simulation layer, `room_around()` in the model; the
  box a plan keeps is `PlanBoxes`, which the model holds.
- **A box cached in `EventPlan`.** `event_plan.gd` is another live agent's file (#1908); `PlanBoxes` keeps it by
  `line_version()` beside it instead.
- **The way kept for every day's task.** Only a task whose place is one tile known at the dawn (the swing) says it; a
  pool of several places has no one way to work ahead.
- **The way's units drawn at the dawn.** Drawing them whole at the dawn is the `START_DRAW_AHEAD` hitch the work ahead
  exists to avoid, and a draw made then is stale as soon as a unit it reads draws differently.

## Picks, open to the player's overturn

The player's words ask that the game be sorted out of its lag (speckled-elk #1811) and name neither the cost nor its cure.
Built on the builder's pick, named in the pull request:

- **The way is kept by the reach** (`DayReach`), because the reach is what the director and the events' work ahead already
  share (`keep_flooded_ahead()`) and `EventManager`, the other way to hand it over, is another live agent's file.
- **The rule is the pool of one tile, not the swing by name**: the station's door and the doors have pools of several tiles (or none at the dawn) and keep no way ahead.
- **A way the touch finds current is the kept one**: `way_from_home()` answers a copy of the way kept ahead, which is the
  search it would make.
