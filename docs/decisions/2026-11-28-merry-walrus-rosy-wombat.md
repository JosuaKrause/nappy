# merry-walrus — The reach a task asks is flooded ahead of the touch, in the work-ahead's spare time · 2026-12-01

The fifth change of the game's lag item (the player's ask is that the game is very laggy, speckled-elk
#1811; the item `place-the-task-in-pieces.md` is proposed, not asked for). The touch of a mark places
the task it unlocks in one physics callback (`ResistanceDirector._on_contact_completed()`), and on day
11 (seed 12345) and day 12 (seed 67) 16 to 17 ms of it was one flood of the reach. The flood is now made
before the touch, a step at a frame, and the touch finds it made. What is left of the item, and one
correction of what it said, is the rewritten item `place-the-task-in-pieces.md`.

## What the laps found

Throwaway timings (headless `--route mark,task,calm,home`, never committed), main at `19b8e133d`:

- **Day 11, seed 12345: the touch's 21.2 ms hold one `DayReach._flood()` of 17.0 ms** (4762 keys,
  1282 shut tiles), asked by the second of the live masts' `_ground_beside_a_mast()`: the units drawn
  since the dawn shut more ground (about 30 `shut_more()` calls in the walk, a flood only at the dawn
  and at the touch), the reach was stale and its searches had spent their allowance.
- **Day 12, seed 67: the lead the item held is the finding.** The touch (`_begin_step()` 24.35 ms of
  24.75) holds the same flood: 16.4 ms in the first `reaches()` after the draws, 16.2 of it the flood,
  then two `way_from_home()` searches of 0.9 and 1.2 ms; the rest of its 8 ms is way confirmation's,
  which the earlier lap of the item put at 4.7 ms of drawn units.
- **Day 11 on seeds 4242 and 67 holds a cost the item did not name**: where no live mast stands where her
  paths reach the circle, `_add_a_mast_near()` puts one up, 14.1 ms of seed 4242's 17.1 ms touch (the
  scan of the city's sidewalk and square tiles for a foot with a reached tile beside it 7.9 ms,
  `EventManager.queue_a_mast()`'s siting 6.1 ms) and 21.9 ms of seed 67's 24.2. No flood is in either
  touch once the reach is flooded ahead. It is the item's.

## What was built

- **`ReachabilityFlood`** (`src/routes`): the walk of `ReachabilityGrid.flood()` taken 128 keys at a
  step. `flood()` is `begin_flood()` finished, so there is one implementation of the walk and "whole" is a
  way of running it. `tests/test_reachability_grid.gd` sweeps 36 floods over the seeds' cities, with discs
  of tiles blocked, against the whole flood's keys and answers.
- **`DayReach.keep_flooded_ahead()` and `flood_ahead(spent)`**: a reach the day's task will ask, made
  stale by a draw, is flooded in steps in the time the events' work ahead leaves of its 2 ms a frame
  (`EventsAhead._work_the_reach_ahead()`, after the units' own work ahead). A draw that shuts more
  ground drops a flood under way, which began over ground that is gone; a question that finds one under
  way finishes it rather than searching round it. The flood is the one the question would make, over
  the same ground, so the answers are a fresh reach's (`tests/test_day_reach.gd`: over random draws and
  random step budgets, against a reach made over all the ground shut).
- **The director says at the dawn of a day with a mark that the task will ask the reach**
  (`_ask_ahead_for_the_task_ground()`), the one declaration that starts the flooding. A day with no mark
  floods nothing ahead, and neither does a reach no one has said will be asked.
- **#1902's review note.** `NeighborStarts` keeps its legal-ground answers under the map's
  `day_record_version()`: a soft seal, a hold or a closure written after the dawn's ask has the next offer
  ask the rules afresh and keep the new answers (`tests/test_neighbor_starts.gd`). And the bag's next
  marble, its marbles left and its draws made are unchanged after `EventDirector.routed_row()`
  (`tests/test_event_director.gd`).

## Placement is main's

`tests/probes/director_placement_fingerprint.gd` prints the same 2359 `DP` lines on main
(`19b8e133d`) and on the change, and `tests/probes/cordon_placement_fingerprint.gd` the same 21609
`CP` lines. The run log's `contact`, `roll` and `ahead` lines of a `--route` walk (the lines that say a
draw's readiness left out: they depend on the clock) are equal on both trees on days 11 and 12 of seeds
12345, 4242 and 67 (15 to 21 lines a walk).

## Frames

Headless `--route mark,task,calm,home --invincible --no-title --frame-record --no-save`, the walk's own
length, main (`19b8e133d`) against the change (`56a0603e4`) in alternation, the order swapped in the
second round; `tools/machine-quiet.py` before and after every run (load per core, the bar is 0.25, so
every run was on a busy machine, the seed 67 walk's second round up to 0.71, and is read for its size).
The touch's `resistance` bucket, and the frame it is in without the walker's own planning (`rig`, zero in
play), ms:

| walk | tree | touch, `resistance` | frame without the rig | load per core, before-after |
|---|---|---|---|---|
| 12345/d11 | main | 19.9 / 21.8 | 26.6 / 29.8 | 0.30-0.31 / 0.59-0.45 |
| 12345/d11 | change | 2.6 / 2.7 | 9.0 / 9.6 | 0.31-0.33 / 0.53-0.59 |
| 67/d12 | main | 23.6 / 24.8 | 32.8 / 34.4 | 0.30-0.29 / 0.43-0.46 |
| 67/d12 | change | 7.9 / 9.4 | 16.9 / 19.6 | 0.29-0.52 / 0.71-0.43 |
| 12345/d12 | main | 16.4 | 23.2 | 0.36-0.30 |
| 12345/d12 | change | none above 6.9 (the cordon's) | | 0.30-0.39 |
| 4242/d11 | main | 23.0, and 17.0 a half second on | 31.9 | 0.34-0.36 |
| 4242/d11 | change | 16.8, and 1.9 | 26.1 | 0.33-0.34 |
| 67/d11 | main | 47.3 | 52.8 | 0.38-0.37 |
| 67/d11 | change | 24.4 | 29.9 | 0.32-0.38 |

Reading, said plainly:

- **The flood is gone from the touch**: day 11's falls from 20 to 22 ms to under 3, day 12 seed 67's from
  24 to 25 to 8 to 9 (way confirmation's, which the item's line on the units a way confirmation draws holds), and the
  16 ms touch of day 12 seed 12345 is not in the change's walk. The frame the player sees at seed 67's
  day-12 touch is 17 to 20 ms, not yet under the 16.7 ms line.
- **Day 11 on seeds 4242 and 67 keeps a touch of 17 and 24 ms**: `_add_a_mast_near()` (above), not the
  reach. Seed 4242's second frame of 17 ms, half a second after the touch, is not in the change's walk.
- **The walk's frames are level**: `frame_without_rig_p99_ms` is 9.7 on both trees (day 11, seed 12345),
  and the largest other frames of a walk (the crowd's tick of 30 ms in one, the walker's own planning)
  are the same kind on both.
- **The flood is made once for each draw that shut ground and a task will read, not once for each
  draw**: three floods ahead in a day-11 walk (seed 12345) in the place of the one the touch made.

## Not built

- **A faster flood alone.** 3.5 us a key (a call and an array a key through `neighbour_keys()`): twice as
  fast still leaves 8 ms in the touch's tick, by the lap's figures. Not tried, since the flood ahead
  removes the whole cost.
- **An incremental update where ground only shuts.** A key that stays reached can only be known to by
  walking from home, so the update walks what the flood walks.
- **The far masts' reach asked only where the near ones leave none** (`_place_at_a_mast()`): `offered` is
  read whole by `_nearest_confirmed_mast()` and the empty test, and the sides' order decides which tile a
  contact stands on, so a skipped ask is a changed placement.
- **Flooding ahead after every draw, whatever the day.** A day-11 walk has about 30 draws that shut
  ground, 16 ms of flood each; the director's word that the task will ask is the trigger, so a day that
  reads no reach floods none.

## Picks, open to the player's overturn

The player's words ask that the game be sorted out of its lag (speckled-elk #1811) and name neither the
flood nor its place. Built on the builder's pick, named in the pull request as open to overturn:

- **The trigger is the director's declaration at the dawn of a pickup step**, not the reach's own demand
  (a reach asked once is asked again), because the touch is the first ask on some days.
- **A question finishes a flood under way rather than searching round it**: what is left of it costs less
  than a flood and ends every search after it, where a search of 1.5 ms is repeated for each ask.
- **A step takes 128 keys** (about half a millisecond at the lap's 3.5 us a key), and the flood works in
  what the units' own work ahead leaves of its 2 ms budget, after it: a flood ahead never delays a unit's
  draw.
- **A flood is dropped, not repaired, where a draw shuts more**: a flood under way over ground that is
  gone is begun again, the `DayReach` rule that a question's answer is a fresh flood's.
