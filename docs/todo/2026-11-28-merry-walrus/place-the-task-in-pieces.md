# Place the task without a hitch in the tick that touches its mark

The touch of a mark places the next task in one physics callback (`ResistanceDirector._begin_step()`, the frame record's `resistance` bucket), and a
hitch is left in it, and after it, on days 8 and 10 to 12. **Every cut keeps the placement it had**, shown by `probes/director_placement_fingerprint.gd`
printing the same lines on main and on the change, and by the run log's `contact`, `roll` and `ahead` lines of a `--route` walk before and after. A cut is
lapped first (a throwaway timing of the pieces, never committed) and measured as a frame record of the walk, main against the change, with
`tools/machine-quiet.py` beside each run. The sizes are those of `docs/evidence/merry-walrus-what-is-left-2026-12-01/` (windowed `--route` walks on seeds 4242, 67
and 1234, two runs each, and headless laps of the same ticks).

- **Day 10's neighbor start holds the units drawn along its walk, 12 to 13 ms on seeds 4242 and 1234 (1.6 to 2.3 ms on seed 67)**, in a touch whose `resistance` bucket is
  19.5 to 21.6 ms (7.4 to 7.6 ms on seed 67; `ResistanceDirector._send_the_neighbor_home()`, `_draw_the_ground_along()`). They cannot move to the dawn: the walk is only known once
  the start is drawn from the day's stream, and a unit drawn earlier or elsewhere changes what the draw places. A cut keeps the start, the walk and the units drawn
  (`probes/director_placement_fingerprint.gd` prints the same lines on main and on the change).
- **Day 12's park cordon is cut in its pieces** (`ParkCordon._set_out()`, `ResistanceHappenings.tick()`): headless the set-out is 4.5 to 6.5 ms where it was 5.7 to 11.8 and the ticks before it under 2 ms, where they were 5.7 to 6.7; windowed (`--route` walks, `docs/evidence/merry-walrus-park-cordon-2026-12-02/`) the resistance's bucket at the set-out is 5.0 to 8.0 ms where it was 5.8 to 13.5 (seed 4242 tick 614 12.0 and 13.5 down to 6.5 and 8.0, its frame 42 to 37 ms; seed 1234 tick 1204 5.9 to 5.0 with its 35 ms frame unchanged; seed 67 tick 2412 6.3 to 5.0) and 0.6 to 2.1 ms before it where it was 5.7 to 8.2. What is left: the close's timing (1.4 ms on seed 4242, `_first_seen_along()`), the officers' walks (1.9 ms there) and the gap's choice (2.2 to 2.5 ms), and the set-out's frame, 32 to 42 ms of which the record names under 20. A cut keeps the gap, the officers' places and paths and the close's second (`probes/cordon_placement_fingerprint.gd` prints the same lines on main and on the change).
- **What every touch still holds**: her paths to the edge of the circle round her (`_follow_the_paths_to_the_edge()`, 1.6 to 1.8 ms, a flood of the circle through two dictionaries) and the
  filter of the candidates over it (0.9 ms on day 7, whose pool is 10668 tiles); day 8's touch is 2 to 3 ms, day 11's 5 to 9 ms (seed 1234 8 ms, the mast put up near the mark) and day 12's mark
  touch 4 ms on seed 67.
