# Place the task without a hitch in the tick that touches its mark

The touch of a mark places the next task in one physics callback (`ResistanceDirector._begin_step()`, the frame record's `resistance` bucket), and a
hitch is left in it, and after it, on days 8 and 10 to 12. **Every cut keeps the placement it had**, shown by `probes/director_placement_fingerprint.gd`
printing the same lines on main and on the change, and by the run log's `contact`, `roll` and `ahead` lines of a `--route` walk before and after. A cut is
lapped first (a throwaway timing of the pieces, never committed) and measured as a frame record of the walk, main against the change, with
`tools/machine-quiet.py` beside each run. The sizes are those of `docs/evidence/merry-walrus-what-is-left-2026-12-01/` (windowed `--route` walks on seeds 4242, 67
and 1234, two runs each, and headless laps of the same ticks).

- **Every mark's touch is followed by 6.9 to 10.4 ms of `physics_tail`** (the deferred calls the callbacks queued and the physics server's step, after the last
  physics callback of the tick): 24 of 24 touches on days 8, 10, 11 and 12, on every seed, in the tick of the touch; it is 0.2 to 2.0 ms at the same ticks in the headless records (`headless-touch-rows.md`), so it is a windowed
  cost. Every touch frame counts 5 `draws_other` against a median of 2, and `physics_tail` includes the `_draw()` callbacks the physics step queued, which is where the lap starts. It puts a touch whose `resistance` is 2 to 8 ms (days 8, 11 and 12) into a frame of 16 to 29 ms (three of them over 25 ms: day 11 seed 1234, day 12
  seeds 67 and 1234, each in one run). Which deferred call it is is not known; the next lap is windowed, a count of the nodes the touch adds and frees and the time of each
  deferred call of the tick.
- **Day 10's neighbor start is 33 to 38 ms on seeds 4242 and 1234 and 15 to 23 ms on seed 67** (`_begin_step()` of the task, headless lap; a frame of 49 to 55 ms and
  29 to 32 ms, the largest frames of the 42 windowed runs): of the seed 12345 walk, as last lapped, the walk field 5.9 ms (`_map.walk_field()` over the shut ground,
  laid again at the touch since the draws since the dawn shut more), `OPEN_TO_IT` asked of the 1250 tiles in the band 3.7 ms (a body or a soft seal on the tile, which
  the day's draws change: not read off the field, since `CityMap.passable()` answers more than the field's blocked tiles), the band test 2 ms and the walk laid and the
  units along it drawn 1.3 ms. Seeds 4242, 1234 and 67 are not lapped in pieces.
- **Day 12's park cordon has a tick of 12 ms on seed 4242 and ticks of 6 to 10 ms before it** (`ResistanceHappenings.tick()`, headless lap): tick 614 on seed 4242 is the tick
  after the swing's touch (12.4 and 11.9 ms; a frame of 20.1 and 18.5 ms), and the pieces, as last lapped (`ParkCordon._set_out()`): the officers' paths 6.5 ms
  (`_lay_the_round()`'s breadth-first searches through the navigator, about 1.5 ms each, one for each leg round the park whose straight line a body cuts), the last gap's choice 3 to 4 ms
  (sorting the 84 stretches nearest her 0.6 ms, the candidate asked of the day's bodies 1 ms, and the scan of the city's calm tiles for another one reached 0.8 ms), the close's
  timing 1.4 ms and the way out 0.7 ms. The ground the gap is chosen from is made as she nears the park (`ParkCordonGround`), and the happenings' ticks of 6.6 ms (seed 4242 tick
  383), 9.4 ms (seed 67 tick 2286) and 8.5 and 6.1 ms (seed 1234 ticks 1068 and 1204) are taken to be its making, which no lap names. Seed 67's swing touch at tick 2412 has a
  happenings' tick of 9.8 ms. A cut keeps the gap, the officers' places and paths and the close's second (`probes/cordon_placement_fingerprint.gd` prints the same lines on main
  and on the change).
- **What every touch still holds**: her paths to the edge of the circle round her (`_follow_the_paths_to_the_edge()`, 1.6 to 1.8 ms, a flood of the circle through two dictionaries) and the
  filter of the candidates over it (0.9 ms on day 7, whose pool is 10668 tiles); day 8's touch is 2 to 3 ms, day 11's 5 to 9 ms (seed 1234 8 ms, the mast put up near the mark) and day 12's mark
  touch 4 ms on seed 67.
