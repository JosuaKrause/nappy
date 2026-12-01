# merry-walrus — The park cordon's first tick without a 20 to 29 ms frame · 2026-12-01

The fourth change of the game's lag item (the player's ask is that the game is very laggy, speckled-elk
#1811; the item `place-the-task-in-pieces.md` is proposed, not asked for). Day 12's recurring frame of 20 to
29 ms at the swing on seed 4242 is the park cordon's first tick (`ParkCordon._set_out()`, the tick after the
swing's touch), and the tick is cut from 21 ms to 13 ms with the cordon closing the same gap at the same second
with the same officers on the same paths.

## What the laps found

Throwaway timings (a probe that reads the swing and ticks the happenings once, then the same laps in a
headless `--route mark,task,calm,home` walk of day 12, never committed), seed 4242, the first tick on main:

- **The last gap's choice, 10 to 11 ms**: the flood of the city from home under the day's obstruction with the
  park blocked (`_ground_outside()`) 6.2 ms; the 84 stretches sorted nearest her, whose comparator rebuilt
  each stretch's gap point (two arrays a call) about 600 times, 2.5 ms; the one candidate asked of the day's
  bodies about 1 ms; the scan of the city's calm tiles for another one reached 0.8 ms.
- **The officers' paths, 6.8 ms**: three breadth-first searches through the navigator (`Navigator.path()`),
  about 1.5 ms each, in `_lay_the_round()`, one for each leg round the park whose straight line a body cuts.
- **The close's timing, 3.3 ms**: `_first_seen_along()` asks the siting 860 times whether an officer standing
  at a point would be seen, 3.6 us each, since each ask builds an array of five corners and asks the view for
  each.

**Seed 67's frame of 24 to 27 ms at tick 858 is not the cordon.** Its first tick is 12 ms in the probe and 6 ms
in the walk, and the frame the item named is the mark's touch (`_on_contact_completed()`, 24.0 ms at that tick
in a lap of the callback). The cordon's cut does not move it: its frame is 24 to 27 ms on main and on the change.
What the touch holds beyond way confirmation's 4.7 ms is not lapped and stays in the item.

## What was built

- **The ground outside the park is made as she nears it** (`ParkCordonGround`, handed to the cordon by the
  happenings, which ask it once she is within 5 tiles of the park's edge on the park's day). It is the flood the
  cordon made in its first tick, kept with the park and the obstruction it was made for
  (`DayReach.shut()`, the dictionary the director hands `take_the_park()`) and given back only to an ask for
  those two, so a unit drawn as she came on, which shuts more ground, makes it again: the answer is the cordon's
  own either way. The first tick finds it made (0.06 ms); the sweep's 6 ms falls in a tick before the touch.
- **A gap's point is found without building its stretches** (`_is_two_wide()` answers whether the gap is two
  stretches wide, so `_gap_point()` allocates nothing), which is what the sort's comparator in
  `_candidates_nearest_first()` asks about 600 times: the sort drops from 2.5 ms to 0.6 ms, the same order, the same
  gap. The comparator itself is unchanged.
- **A drawing far from the view is answered without its five corners** (`SpawnSiting.draws_on_the_view()`):
  the square holding every corner it asks is tested against the view's edge first, a pixel wide, and only a
  drawing that can touch the view is asked corner by corner. `tests/test_spawn_siting.gd` holds it against the
  corners' own answer on a sweep of feet from 200 px inside the view to 200 past it, for four boxes.

## The cordon is main's

`tests/probes/cordon_placement_fingerprint.gd` prints the same 21609 `CP` lines on main and on the change
(the last gap, the close's deadline, the way out and every officer's phase and position every 15 frames, the
swing park of 41 cities, standing and walking). The run log's cordon lines of a `--route` walk of day 12, seeds
4242 and 67 (the park taken, the police set out with the last gap's point and the second it closes at, the park
cordoned off), are equal on main and on the change.

## What it measured

Headless `--route mark,task,calm,home` walks of day 12, seed 4242, `--frame-record`, main and the change
interleaved, `tools/machine-quiet.py` recording the load before and after each run (0.19 to 0.48 a core: the
machine was not quiet by its 0.25 line, and every run is kept). The cordon's tick is the one frame at 20.2 s
of day time, the same tick on every run.

| tree | cordon tick: frame (without the rig), `resistance` bucket | the next largest `resistance` frames |
|---|---|---|
| main | 35.8 ms (29.5 ms), 27.7 (21.5), 28.0 (21.1), 27.2 (20.9) | 2.1, 1.3, 1.2, 1.2 ms |
| change | 21.2 ms (15.3 ms), 18.1 (12.4), 19.2 (12.7), 19.4 (12.9) | 11.5 and 10.5 ms in the first run, 6.9, 6.8 and 6.7 ms in the others |

The first two runs of the change asked the ground from 12 tiles out, and the unit draws on the way there shut
more ground twice and made the sweep again (the two frames of 10 to 11 ms); at 5 tiles the sweep is made once
or twice, at 6.7 ms in a tick of its own, under the 16.7 ms line. The cordon's tick is 13 ms of that frame: the
officers' paths 6.5 ms, the last gap's choice 4.7 ms (sort 0.6, the candidate 1, the calm tiles' scan 0.8, the
rest the walk of the stretches), the close's timing 1.4 ms, the way out 0.7 ms. The frame the player sees is
about 19 ms, not under the 16.7 ms line; what is left is in the item.

## Rejected

- **The navigator's search made cheaper** (a constant for the four steps it takes, the way built reversed): no
  measurable change on three laps of the cordon, reverted. A flat array for the visited tiles cannot serve a
  map with no edge (`WorldMap.size_in_tiles()` is zero for open ground).
- **A flood that stops when the questions are answered** (`CityMap` giving a sweep that goes on while it is
  asked): the nearest candidate's tile is 107 steps from home on seed 4242, and 9384 of the 16696 reached tiles
  lie within that distance, so about 40 percent of the sweep would be saved, 2.5 ms, for a second
  implementation of the city's most-run arithmetic.
- **Doing the sweep in the touch's tick**: the touch is the frame of the task's own placement, so it moves the
  hitch to a frame that has one.
- **Asking from the dawn**: the day's obstruction grows as units are drawn along her way (the sweep was made
  again twice from 12 tiles out), so a dawn sweep would be made again at the touch.

## Picks open to overturn

- The ground is asked within 5 tiles of the park's edge (`ResistanceHappenings.PARK_GROUND_AHEAD`), chosen
  from the laps above, not from the player's words.
- The happenings ask it, from `ResistanceHappenings.tick()`, with the obstruction the events' own reach gives
  (`EventManager.walk_events().reach()`), rather than the director handing it ahead: the director is another
  agent's file, and the two are the same answer (`tests/test_park_cordon.gd` holds that the happenings ask the
  obstruction `ResistanceReads.day_reachability()` gives).
