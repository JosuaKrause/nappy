# The wrong-way bubble, day 1, 2026-12-03

**Claim.** On day 1 going the wrong way shows the park tree beside the blue U-turn arrow, its head pointing the way back, and never the crosswalk's picture: walking the route backwards (A, D), off the route in the road and round a corner (B, C). The correct walk (E) and standing on her front step (G) raise no wrong-way bubble, and the crosswalk keeps its job on the route (F).

**Limits.** One windowed run per folder, with `--invincible` (the clock stands still, so every log line reads 0.0). Each `sheet.png` is a contact sheet cropped around her from the burst's frames (36 frames, three seconds at about 12 fps, 256-colour), made by `make-sheet.py`; it is not game output and not an approved visual reference. The correct walks (E) are a hand-set waypoint path, not a player's. Judging whether the arrow reads as "go back that way" is a person's: `u-turn-up-and-down-at-bubble-size-5x.png` shows the bubble at five times its size, the arrow pointing up (from D) and down (from B).

**Source.** Folders B, C, D and G and the zoom image were captured on the branch `feature-wrong-way-bubble` at c4eb3a95d with the review's changes (the crosswalk's bubble held down off the route before the park, and her front step on the route's ground) uncommitted on top, godot 4.7. Folders A, E and F were captured at 69eddbe8a, before those changes, which do not touch them (a wrong way from the door, the route's own roads).

**Command.** `tools/shot.sh out.png <wait> --seed N --invincible --walk "<secs@degrees@...>" --press snapshot_burst <at> --quit-when-still 2`, degrees 0 north, 90 east, 180 south, 270 west (walk speed 92 px/s). Seed 4242 walks:

- A, wrong way from the door: `4.87@90@` (seed 4400 mirrors it, `4.87@270@`), burst at 1.6 s.
- B, off the route in the road: `2.61@270@2.78@0@` (seed 4400 mirrors the first leg, `2.61@90@2.78@0@`), burst at 2.8 s. The log holds `way_to_park` then `back_to_route` and no `use_zebra`.
- C, round a corner: `2.61@270@4.17@0@4.00@90@`, burst at 5.2 s. The log holds no `use_zebra`, before or after the wrong-way bubble.
- D, the route walked backwards: `6.78@270@2.78@0@3.48@180@`, burst at 11.4 s.
- E, the correct walk, door to park: waypoint walks of the rig, bursts at the park's end; the logs hold no `back_to_route` cue. The waypoint walk crosses roads, so these logs hold `use_zebra` shows and, on 4242 and 16, one mark-over-her-head line for a car with her in the road (the run is `--invincible`); that is the walk, not the bubble.
- F, the crosswalk keeps its job: `0.80@180@`, a step into the road on the route with no wrong way.
- G, standing on her front step (the notch between the doorstep and her door): `0.5@0@` north onto it and held, burst at 0.8 s, `--quit-when-still 5`; the log holds `way_to_park` and no `back_to_route` over the five seconds.

**Retained per folder.** `sheet.png` (the frames, to be read), `burst.json` (the frame times), `run-log-excerpt.txt` (the cue lines and any `blocked` line, which show the order of bubbles). Everything else the runs wrote is left out as unrelated.

**Folders:** `A-16-wrong-way-from-the-door`, `A-4242-wrong-way-from-the-door`, `A-4400-wrong-way-from-the-door`, `B-16-off-the-route-in-the-road`, `B-4242-off-the-route-in-the-road`, `B-4400-off-the-route-in-the-road`, `C-4242-round-a-corner`, `D-4242-walking-the-route-backwards`, `E-16-the-correct-walk`, `E-4242-the-correct-walk`, `E-4400-the-correct-walk`, `F-4242-the-crosswalk-keeps-its-job`, `G-4242-standing-on-the-front-step`.

`make-sheet.py` builds a sheet from a burst folder (`uv run python -I make-sheet.py <burst folder> <out.png>`).
