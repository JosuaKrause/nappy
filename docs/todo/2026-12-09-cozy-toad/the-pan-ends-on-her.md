# The pan ends exactly on her

**What the player gets.** The opening camera pan ends exactly on her, so that nothing jumps when she spawns (inbox #2078 in dappled-otter: "the camera pan doesn't end exactly on the player. there is a jump when the player spawns."). **Read as, from the words, not put to the player:** the view's last frame of the shot and the first frame of her own camera are the same picture.

**Where the jump comes from** (read from the code, not measured). `OpeningShot.line_for()` ends the line at `CityMap.doorstep_world_position()` and the shot's camera is a plain `Camera2D` set there; when it ends, `Main._on_opening_shot_finished()` frees it, her camera (a child of `Stroller`) takes the view and `reset_smoothing()` runs. Her camera's centre is not the doorstep point: it is where she stands, plus her camera's own offset and walking look-ahead (`Stroller`'s camera), clamped by the limits. Any difference is the jump.

**What to build.** The shot's last point is her camera's own screen centre at the hand-back, not a point worked out from the doorstep: `OpeningShot.begin()` (or `Main`, which owns both cameras) asks her camera where it will look when play begins, and the line ends there; the last frame of the shot and the first of hers then match to the pixel, with her camera's smoothing reset. Where she spawns is the door item's (`the-door-opens-she-spawns-the-door-closes.md`), so the end point is read from her spawned position, not from a constant.

**Test.** In `tests/test_opening_shot.gd`: the shot camera's centre in the frame it is freed equals her camera's `get_screen_center_position()` in the next frame, to the pixel, on a rig with her camera's limits near a map edge as well as in the open; and a skip at any point hands over to the same view.
