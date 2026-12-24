# The lobby of her building, seen through her street door

Pictures and model for inbox #2763: her street door opened on a private house's hall, with coats, an umbrella stand and a stair
post in the way, and she lives in an apartment building whose lobby the escape shows. The record is
`docs/decisions/2026-12-23-curly-walrus.md`.

**Claim.** `lobby.py` is that lobby as one model, true to her size, with the escape's layout, and what one sees through her
door, open or shut, lit or with the power out, is that room.

**Limits.** The game shows the model in the door's pictures alone. The escape draws its own lobby, flat as before;
`5-the-whole-lobby.png` is a render of the model and no picture of the game.

| Picture | What to compare |
|---|---|
| `1-the-open-door.png` | The open door before she comes: left the hall as it was, right the lobby. Above as large as on the screen, below three times as large |
| `2-she-comes-through-it.png` | The same with her in the doorway: whether she and the stroller stand clear of what is behind them |
| `3-she-stands-before-it.png` | The same once she stands on the steps |
| `4-the-door-lit.png` | The door shut, open, sealed after the raid, sealed and open: above with the hall, below with the lobby, three times as large as on the screen |
| `4-the-door-power-out.png` | The same four with the power out |
| `5-the-whole-lobby.png` | The whole room by the game's camera as the escape looks into it, as large as on the screen: the escape's plan, with the lamps on |
| `6-she-comes-out.webp` | The start of day 3 at the game's own pace, 50 ms a picture |

**The scripts.** Blender 5.2.5, no window, nothing installed beside it, from the root of the repository:

| Script | What it does |
|---|---|
| `lobby.py` | The model, and her street door with it behind |
| `her_door.py -- --out DIR` | The eight pictures of the door the game has. `tools/render-models.sh house-fronts` runs it and installs them |
| `room.py -- --out DIR` | The whole room |
| `states.py`, `sheets.py`, `clip.py` | The sheets and the clip, by `uv run python`; their `--help` says from what |

The two that render are run as
`blender --background --factory-startup --threads 4 --python-exit-code 1 --python SCRIPT -- --out DIR`.

**How the pictures of the game were made.** Day 3, seed 2, at 1280 by 720, recorded with `tests/probes/day_start_frames.gd` (`--fixed-fps 60`,
`DAY_START_DAY=3 DAY_START_STAND=0.8 DAY_START_AFTER=2.5`, `DAY_START_PICTURES` a folder) at commit 83b90bac42df222ed2add9bc7163a1d616f9757f
(`refs/pull/2756/head`, where she walks out of the door herself), once with the door's pictures of that commit and once with these.
The clip is the same run at commit 36d46404cd3081ec569813c9e9fd7bbe071f1ede of this change's branch, with main's walk through the door in it.
