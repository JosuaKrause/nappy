# The lobby of her building, seen through her street door

Pictures and model for inbox #2763: her street door opened on a private house's hall, with coats, an umbrella stand and a stair
post in the way, and she lives in an apartment building whose lobby the escape shows.

**Claim.** `lobby.py` is that lobby as one model, true to her size, with the escape's layout, and what one sees through her
door is that room.

**Limits.** The model is in the door's pictures alone. The escape draws its own lobby, flat as before.

| Picture | What to compare |
|---|---|
| `1-the-open-door.png` | The open door before she comes: left the hall as it was, right the lobby. Above as large as on the screen, below three times as large |
| `2-she-comes-through-it.png` | The same with her in the doorway: whether she and the stroller stand clear of what is behind them |
| `3-she-stands-before-it.png` | The same once she stands on the steps |

**How they were made.** The running game, day 3, seed 2, at 1280 by 720, recorded with `tests/probes/day_start_frames.gd` (`--fixed-fps 60`,
`DAY_START_DAY=3 DAY_START_STAND=0.8 DAY_START_AFTER=2.5`) at commit 83b90bac42df222ed2add9bc7163a1d616f9757f
(`refs/pull/2756/head`), once with the door's picture of that commit and once with the new one; `sheets.py` lays the frames
side by side.
