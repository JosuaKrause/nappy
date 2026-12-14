# Place the task without a hitch in the tick that touches its mark

The touch of a mark places the next task in one physics callback (`ResistanceDirector._begin_step()`, the frame record's `resistance` bucket), and a
hitch is left in it, and after it, on days 8 and 10 to 12. **Every cut keeps the placement it had**, shown by `probes/director_placement_fingerprint.gd`
printing the same lines on main and on the change, and by the run log's `contact`, `roll` and `ahead` lines of a `--route` walk before and after. A cut is
lapped first (a throwaway timing of the pieces, never committed) and measured as a frame record of the walk, main against the change, with
`tools/machine-quiet.py` beside each run. The sizes are those of `docs/evidence/merry-walrus-what-is-left-2026-12-01/` (windowed `--route` walks on seeds 4242, 67
and 1234, two runs each, and headless laps of the same ticks).

- **Day 10's neighbor start is not worked on unless the player still feels a hitch there** (`ResistanceDirector._send_the_neighbor_home()`; the review item merry-walrus-mossy-stork asks). Headless on 43 cities its touch is 7.9 ms at the median and 13.2 at the 90th percentile, and on 4 of them (seeds 1234, 35, 6 and 40) a heavy unit along the walk makes it 17 to 39 ms. Two plans for spreading it keep every placement; which comes first, the figures and what was rejected are in `tools/decisions.sh merry-walrus-silver-gecko`.
- **Day 12's park cordon still sets out in 5.0 to 8.0 ms in the tick after the swing's touch** (windowed `--route` walks, `ResistanceHappenings.tick()`; `tools/decisions.sh merry-walrus-olive-puffin` has the cut and its measurement): what is left of `ParkCordon._set_out()` is the close's timing (1.4 ms on seed 4242, `_first_seen_along()`), the officers' walks (1.9 ms there) and the gap's choice (2.2 to 2.5 ms); the tick's frame is 12 to 15 ms (seed 4242 on main 19 to 20) without the route rig, whose bucket holds the other 20 to 24 ms of the 32 to 42 ms the walk's record shows (`tools/decisions.sh merry-walrus-coral-lynx`). A cut keeps the gap, the officers' places and paths and the close's second (`probes/cordon_placement_fingerprint.gd` prints the same lines on main and on the change).
- **What every touch still holds**: her paths to the edge of the circle round her (`_follow_the_paths_to_the_edge()`, 1.6 to 1.8 ms, a flood of the circle through two dictionaries) and the
  filter of the candidates over it (0.9 ms on day 7, whose pool is 10668 tiles); day 8's touch is 2 to 3 ms, day 11's 5 to 9 ms (seed 1234 8 ms, the mast put up near the mark) and day 12's mark
  touch 4 ms on seed 67.
