# merry-walrus — The mast's ground is prepared as the row the rigging reads, and the neighbor's start asks its day-fixed ground at the dawn · 2026-12-01

The fourth change of the game's lag item (the player's ask is that the game is very laggy, speckled-elk
#1811; the item `place-the-task-in-pieces.md` is proposed, not asked for). Two touches of a mark left a
hitch in their physics callback after `merry-walrus-plaid-newt`: day 11's (65 to 70 ms) and day 10's
(28 to 47 ms). The item's cuts for both were built; what is left is in the item.

## What the laps found

Throwaway timings (headless `--route mark,task,calm,home`, seed 12345, never committed):

- **Day 11's touch: 45 ms were the mast's ground, and the dawn scanned another row's.** The rigging
  makes the mast's row with ground offered (`EventDirector._with_ground()`: sidewalk and square, a
  question of its own) and `WalkSiting` keys a row's ground by the row's object, so what the dawn
  prepared for the catalogue's mast row was not what the rigging read. `_with_ground()` made a fresh
  copy at each call, so even the same question asked twice was two objects.
- **The other 20 ms of day 11's touch are one flood.** `_place_at_a_mast()` asks `_ground_beside_a_mast()`
  of each of the 326 plans: the six live masts take 0.03 ms each but the second takes 19.7, where
  `DayReach.reaches()` is stale (units streamed in since the dawn shut more, `DayReach.shut_more()`),
  its searches have spent their allowance (the earlier asks 1.5 ms each) and the flood is made again:
  16.7 ms for 4762 keys, 1282 shut tiles (`ReachabilityGrid.flood()`, dirty cells answered at tile
  granularity through a call and an array a key). The rest is her paths to the edge of the circle (1.6
  ms) and `_draw_the_ground_round_her()` (0.1 ms, nothing drawn).
- **Day 10's neighbor start, 28 ms:** the walk field 5.9 ms and the copies of the shut tiles 0.7, the
  scan of the 10668 sidewalk tiles 15.7 to 17 ms (the 1250 tiles in the band asked `LEGAL_GROUND` 6.6 ms,
  5.3 us a tile, and `OPEN_TO_IT` 3.7 ms, 3 us; the rest the band test and the call a tile), and the
  walk laid and the units along it drawn 1.3 ms. The second pass, which keeps its start, asks 0.

## What was built

- **`EventDirector.routed_row(id, heat)`** hands out the row her route's bag would make for an id,
  without keeping it in the bag. `_routed()` keeps one copy of a heated row's grounded shape for the
  run (`_grounded`), so the object the dawn prepares is the object `rig_her_route()` keeps in the bag.
  `EventsAhead.prepare_her_route_for()` asks it where the bag holds no row yet, at the heat the run has
  (`resistance().progress()`).
- **`NeighborStarts`** (`src/resistance/neighbor_starts.gd`) owns the neighbor's offered starts. The band
  is tested over the walk field's own array (one read a sidewalk tile, the rest asked only of the tiles
  that pass it); `LEGAL_GROUND` (closures, held streets, the home block, walled alleys: fixed at the dawn)
  is asked of the band the dawn's walk field offers (`ResistanceDirector._ask_ahead_for_the_neighbors_ground()`,
  beside the carriageway listing the dawn already does) and kept for the day (`forget()` in `start_day()`);
  `OPEN_TO_IT` (a body or a soft seal on the tile, which the day's draws change) is asked of every tile in the
  band at the start's own tick. A tile the dawn's band did not hold is asked at the start as before.
  Order, tiles and the refused count are what `_a_neighbor_start()` and `_is_a_neighbor_start()` gave,
  since the draw takes the n-th offered tile.

## Placement is main's

`tests/probes/director_placement_fingerprint.gd` prints the same 2359 `DP` lines on main
(`ae14b0fdc`) and on the change. The run log's `contact`, `roll` and `ahead` lines of the walks below
are the same on both trees (seeds 12345 and 4242, days 10 and 11; the lines that name a time, a texture
or a lead left out, as in `merry-walrus-plaid-newt`), among them the neighbor's start tile
(day 10, 12345: 84 tiles of walk at (127,47)).

## Frames

Headless `--route mark,task,calm,home --invincible --no-title --frame-record --no-save`, the walk's own
length, main (`ae14b0fdc`) against the change in alternation, the order swapped in the second round;
`tools/machine-quiet.py` before and after every run (load per core, before-after; the bar is 0.25, so
every one of these ran on a busy machine and is read for its size, not its decimals). The `resistance`
bucket's largest frame of the walk, the touch:

| walk (seed/day) | tree | touch, ms | load per core |
|---|---|---|---|
| 12345/d10 | main | 28.0 / 28.4 | 0.37-0.37 / 0.39-0.36 |
| 12345/d10 | change | 16.8 / 17.7 | 0.37-0.32 / 0.46-0.39 |
| 12345/d11 | main | 65.1 / 66.0 | 0.32-0.45 / 0.52-0.44 |
| 12345/d11 | change | 20.6 / 20.9 | 0.45-0.53 / 0.53-0.51 |
| 4242/d10 | main | 46.8 | 0.35-0.34 |
| 4242/d10 | change | 33.4 | 0.34-0.43 |
| 4242/d11 | main | 69.6 | 0.43-0.35 |
| 4242/d11 | change | 23.2 | 0.35-0.31 |

Day 11's touch loses the mast's 45 ms, day 10's loses 11 ms on seed 12345 and 13 on seed 4242. The dawn
of day 10 pays what the touch no longer does: the walk field (5.9 ms) and the legal ground of the band
(6.6 ms), from the laps, in the day's start.

## Picks, open to the player's overturn

The player's words ask that the game be sorted out of its lag (speckled-elk #1811) and name neither
scan. Built on the builder's pick, named in the pull request as open to overturn:

- **The dawn's walk field for the start is laid over the dawn's shut ground**, a prime only: the
  start still lays its own at the touch (5.9 ms), since the draws since the dawn shut more ground. Keeping
  the dawn's field for a touch whose shut ground is the same was not tried.
- **`OPEN_TO_IT` is asked live of every tile of the band** rather than read off the field. The field's blocked
  tiles are the reach's shut ground and the bodies standing, but `CityMap.passable()` answers more (the
  soft seals, the mover's own kinds), and an answer read off the field could differ.
- **The flood is not cut.** It lies in `DayReach` (a live agent's file at the time) and `ReachabilityGrid`,
  and the cuts that keep its answers (a faster flood, asking only the masts that can be near) are the
  item's.
