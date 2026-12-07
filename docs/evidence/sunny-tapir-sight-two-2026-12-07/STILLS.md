# Stills of the new clouds

Revision `f8e6749cf`. Windowed bursts (`tools/shot.sh`, no `--invincible`: that flag stands the clock still and the walk never
starts), 3 seconds of 36 frames each, her walked from the doorstep by the probe's `WALKSCRIPT` as letters (`--walk` with
`n`/`e`/`s`/`w` legs; the `@bearing@` form does not move her). Each still is a frame of the burst, two of the 36 kept per
case (the one just before the thought and the one it is first up in): the rest of each burst, its `burst.json` and the run logs
stay in scratch space, the logs' thought lines being quoted below. **The game's own events are not the probe's**: it draws its
own events and crowd, so these are the moments the real game raised a cloud, whose time its run log gives.

- Dog walker, *cross*, day 1, seed 4400 (the run log: `4.5 thought bubble: walk_wide/dog_walker (show 1), case cross`):
  `tools/shot.sh out.png 8 --seed 4400 --day 1 --walk 1.7e0.2s4.9e1.3n --press snapshot_burst 3.6`.
  `still-cross-dog-walker-day1-seed4400-before-first-sight.png` is frame 13, the man not yet in view at the top edge and no
  cloud; `still-cross-dog-walker-day1-seed4400-first-sight.png` is frame 14, the first with the cloud, the cloud up as he comes into view at the top edge,
  three sound lines, "That's loud. Let's cross at the crosswalk."
- Man shouting, *between*, day 1, seed 5152 (the run log: `17.6 thought bubble: walk_wide/homeless_yeller (show 1), case between`):
  `tools/shot.sh out.png 21 --seed 5152 --day 1 --walk 1.7w1.6s4.9w3.5s1.4w8.9s --press snapshot_burst 16.6`.
  `still-between-man-shouting-day1-seed5152-before-first-sight.png` is frame 13 and
  `still-between-man-shouting-day1-seed5152-first-sight.png` is frame 16, the first with the cloud, up with the man at the corner ahead,
  "Loud in bursts. Let's pass between them."

A still proves the picture at that frame in that run (a thought up as the thing is in view), not the timing of the thought over
seeds: that is the probe's table in `README.md`.

Not captured: *keep away*, *not that way*, *fine, far*, *fine, with room* and *fine, quiet*.
