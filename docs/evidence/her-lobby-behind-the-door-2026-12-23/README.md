# The lobby of her building, seen through her street door

Pictures and model for inbox #2763 in spry-hedgehog: her street door opened on a private house's hall, with coats, an umbrella stand and a stair
post in the way, and she lives in an apartment building whose lobby the escape shows. The record is
`docs/decisions/2026-12-23-curly-walrus.md`.

**Claim.** `lobby.py` is that lobby as one model, true to her size, with the escape's layout. What one sees of it through her
door, open or shut, lit or with the power out, is its floor, by the game's own camera, and she walks out on that floor.

**Limits.** The game shows the model in the door's pictures alone. The escape draws its own lobby, flat as before;
`the-whole-lobby.png` is a render of the model and no picture of the game. The clip takes one picture in three of the run. For one
picture between two of those, as she crosses the foot of the wall, the game draws the house over her; the clip does not show it.

| Picture | What to look at |
|---|---|
| `she-comes-out.webp` | The start of day 1 at the game's own pace, 50 ms a picture, as large as on the screen and three times as large: whether she walks on a floor all the way |
| `where-she-walks.png` | The check of it: her feet (yellow) and the stroller's wheels (white) in every third picture of the walk, the lobby's floor tinted blue |
| `the-door-lit.png`, `the-door-power-out.png` | The door shut, open, sealed after the raid, sealed and open, three times as large as on the screen: whether the runner lies on the floor, and whether the seal is seen on the open door |
| `the-whole-lobby.png` | The whole room as the escape looks into it, as large as on the screen: the escape's plan, with the lamps on |

**The scripts.** `lobby.py` is the model and her street door with it behind. `her_door.py` renders the eight pictures of the door the game
has, and `tools/render-models.sh house-fronts` runs it and installs them. `room.py` renders the whole room. The two that render are
run by Blender 5.2.5, no window, nothing installed beside it, from the root of the repository, as
`blender --background --factory-startup --threads 4 --python-exit-code 1 --python SCRIPT -- --out DIR`. `clip.py` and `states.py` lay
pictures out, by `uv run python`; their `--help` says from what.

**How the pictures of the game were made.** Day 1, seed 2, at 1280 by 720, recorded with `tests/probes/day_start_frames.gd` (`--fixed-fps 60`,
`DAY_START_BEFORE=6 DAY_START_AFTER=2`, `DAY_START_PICTURES` a folder) at commit 8eb7a68f47b11d73724bc89f90459c23083ab399
(`refs/pull/2764/head`).
