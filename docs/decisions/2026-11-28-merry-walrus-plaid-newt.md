# merry-walrus — The touch of a mark places its task without the scans it did on that tick · 2026-12-01

The third change of the game's lag item (the player's ask is that the game is very laggy, speckled-elk
#1811; the item `place-the-task-in-pieces.md` is proposed, not asked for). The touch of a mark places the
task it unlocks in one physics callback (`ResistanceDirector._on_contact_completed()`), and three scans of
the whole city sat in that callback. What is left of the item, and one correction of what it said, is the
rewritten item `place-the-task-in-pieces.md`.

## What the laps found

Throwaway timings of the touch (headless `--route mark,task,calm,home`, never committed), on days 6, 7, 8,
10, 11 and 12:

- **Her own path to the place, 6 to 12 ms on every touch.** `WayConfirmation` asks whether a place inside
  the ground drawn round her stands (`_her_own_way_stands()`) by walking every tile of a circle round her
  (`DayReach.paths_within()`, a flood of a thousand tiles and more through a dictionary) and reading one
  key. Day 8's touch spent 8.9 of its 12.2 ms there, day 12's mark touch 12.0 of 12.8, day 7's 6.8 of its 10.
- **Rigging her route for the task, 45 to 50 ms on days 6, 7 and 11.** `EventsAhead.rig_her_route()` makes
  the day's placement context when the day has none (8 to 12 us: the day has one) and then asks it to
  prepare the rigged row's ground (`WalkSiting.prepare()`): `SitedGround.tiles_of()` 41 to 47 ms, which is
  `RowGround`'s scan of every sidewalk and square tile of the city, and the by-cell grouping 1.7 to 4.9 ms.
- **Day 10's neighbor start, 28 ms** (`_send_the_neighbor_home()`): the walk field and the copies of the
  day's shut tiles 7 ms, the scan of the city's sidewalk tiles for a start 18 ms (4.8 ms of it the band
  test of 10668 tiles, 13 ms the ground rules asked of the 1250 tiles in the band), the walk laid and the
  units along it drawn 1.5 ms. The second pass, which keeps its start, asks nothing (20 us).
- **Not the touch: day 12's recurring frames of seed 4242 are `ParkCordon`'s first tick**, the tick after
  the swing's touch (`ResistanceHappenings.tick()`, `ParkCordon._set_out()`): the touch itself,
  `_complete_the_contact()`, takes 1.4 ms and the cordon's first tick 23.7 ms, of which the last gap's choice
  11.3 ms (`_ground_outside()`'s flood of the city under the day's obstruction), the officers' paths 6.1
  ms and the close's timing 2.9 ms. The item had read them as the touch's place.
- **The units a way confirmation draws** are 4.7 ms of seed 67's day 12 touch and the two ways searched
  for it 1.8 ms, which no scan at the dawn can name, since the place the touch fixes is drawn by the
  day's stream.

## What was built

- **`DayReach.path_reaches_within()`** answers whether her paths reach one tile of the circle without
  walking the circle: the tiles are taken up towards the tile (the order `way_from_home()` takes them in), a
  tile that brings the walk nearer before one that does not, and the answer is found after tens of tiles
  (8, 24, 22 and 50 expansions on the laps) where the circle holds thousands. A walk that finds nothing has
  seen the whole circle and then walks it as `paths_within()` does and keeps it. `WayConfirmation` asks it.
  `tests/test_day_reach.gd` sweeps every second tile of a grid of streets cut by two bodies over two circles
  and three seeds, each ask of a circle of its own, against the whole walk's answer.
- **The dawn asks for the rigged row's ground** (`ResistanceDirector._ask_ahead_for_the_task_ground()` asks
  `EventManager.prepare_her_route_for()`, which hands on `EventsAhead.prepare_her_route_for()`), as it asks
  day 8's burnt-front scan. The row is the one her route's bag holds where it holds one, else the
  catalogue's; the rigging's own `_siting.prepare()` finds the scan done, `RowGround` keeping it by what is
  asked of the ground and not by the row. Only where the day has a siting already (the day's plans leave
  one for her walk, `EventsAhead.start_day()`), since a siting made for it grows a corridor a day with
  nothing for her walk never reads; where it has none the rigging makes it, as before. It rolls nothing
  and places nothing.
- **`DayReach.way_from_home()` answers a tile no walk reaches from `reaches()`**, the flood it holds, rather
  than by a search that walks all the open ground before it knows. A way exists exactly where the flood
  reaches (`tests/test_day_reach.gd` holds it before and after a draw shuts more); home walked from where
  it is shut, which `reaches()` does not answer for, is searched as before.

## Placement is main's

`tests/probes/director_placement_fingerprint.gd` prints the same 2359 `DP` lines on main
(`e9fda8720`) and on the change. On the walks measured below the run log's `contact`, `roll` and
`ahead` lines are the same on both trees (days 6, 7, 8, 10, 11 and 12 of the seeds below, the texture
timings, the units a tick drew with its draw stale and the pixel lead of one sent dog left out: those depend
on the clock, as `EventsAhead` says of them, and the same walk of one tree differs in them from run to run).

## Frames

Headless `--route mark,task,calm,home --invincible --no-title --frame-record --no-save`, the walk's own
length, main (`e9fda8720`) against the change in alternation, the order swapped in the second round;
`tools/machine-quiet.py` before and after every run (load per core in the last column; the bar is 0.25).
The `resistance` bucket's largest frames of the walk, tick: ms, the touch first.

| walk (seed/day) | tree | resistance, largest frames | load per core, before-after |
|---|---|---|---|
| 4242/d8 | main | t158 11.5 (and t8 9.7, the day's start) / t158 11.8 | 0.35-0.28 / 0.60-0.40 |
| 4242/d8 | change | t158 3.3 / t158 3.4 | 0.28-0.25 / 1.13-0.60 |
| 12345/d7 | main | t299 59.5, t133 9.1 / t299 56.9, t133 9.2 | 0.25-0.24 / 0.33-0.25 |
| 12345/d7 | change | t299 3.9, t133 0.8 / t299 3.8, t133 0.6 | 0.24-0.25 / 0.40-0.33 |
| 12345/d6 | main | t1606 55.6, t1459 9.9 | 0.22-0.29 |
| 12345/d6 | change | t1606 5.0, t1459 1.9 | 0.29-1.29 |
| 12345/d11 | main | t515 80.3, t342 10.9 | 0.21-0.23 |
| 12345/d11 | change | t515 70.3, t342 1.1 | 0.23-0.22 |
| 12345/d10 | main | t490 32.7, t220 5.6 | 0.25-0.22 |
| 12345/d10 | change | t490 28.8, t220 1.2 | 0.27-0.38 |
| 4242/d12 | main | t614 27.5, t80 13.4 | 0.25-0.23 |
| 4242/d12 | change | t614 29.0, t613 1.9 | 0.24-0.25 |
| 67/d12 | main | t737 28.2, t2291 16.1 | 0.19-0.26 |
| 67/d12 | change | t877 25.0, t2290 16.3 | 0.23-0.19 |

Reading, said plainly:

- **The touch of a mark no longer holds a scan of the city on days 6, 7 and 8**: 55 to 60 ms falls to 4 to 5
  on days 6 and 7, 11.5 to 11.8 to 3.3 to 3.4 on day 8, and the mark's own touch (day 7's t133, day 10's
  t220, day 11's t342, day 12's t80) falls from 5.6 to 13.4 ms to 0.6 to 1.2. The first round of day 6
  carried the machine's load from 0.29 to 1.29 after it ended; the other rounds were taken at 0.2 to 0.4.
- **Day 11's touch is 70 ms against 80, which is the mast's ground that the dawn does not scan**: the
  rigging offers the mast the sidewalk and the square (`EventDirector._with_ground()`), which is another
  question of the ground than the catalogue's own row asks, so the dawn's scan warms nothing the touch
  reads. The row the rigging makes is the director's to hand out, a method of `EventDirector` (a live
  agent's file at the time); the item holds it.
- **Day 12's frames of seed 4242 and 67 are the cordon's first tick**, not a touch (above), and are not
  changed; day 10's neighbor start is not changed (28.8 against 32.7 ms is the units' path alone).
- Frames over 16.7 ms a minute and the walk's p99 are level between the trees (`frame_without_rig_p99_ms`
  9.3 to 10.5 on both), as they must be: the cuts move a hitch of one frame in a walk.

## Picks, open to the player's overturn

The player's words ask that the game be sorted out of its lag (speckled-elk #1811) and name neither the
scan nor the circle. Built on the builder's pick, named in the pull request as open to overturn:

- The dawn asks only where the day has a siting, and prepares the row as her route's bag holds it, else as
  the catalogue has it. Making a siting at the dawn of every day was turned down: its corridor is a cost
  of the days that read it.
- The path to a tile of a circle is asked towards the tile and falls back to the whole circle where nothing
  is found, so a refusal costs the walk and then the circle once, as it did. A cache of every tile the
  task's own walk (`_follow_the_paths_to_the_edge()`) found inside the circle, read as "her own way
  stands", was turned down: it holds only while no unit has drawn since, which the director would have
  to tell `WayConfirmation` (a second owner of the draw's effect on the ground), and the answer would be
  the cache's and not the reach's.
- `way_from_home()` keeps the search where home itself is shut: `reaches()` answers no there where the walk
  still goes out from it. No draw shuts home in any run measured; the exemption keeps the answer what it
  was and costs nothing.
