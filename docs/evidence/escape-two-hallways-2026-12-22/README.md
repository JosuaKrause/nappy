# The escape with two hallways

**What it shows.**

- `way-down.mp4`: the clip the player saw, from her door on the top floor to the right stairs with the masked man
  coming after her, at the pace she had then. Commit 90521c4da608116120fdb86ddcc28d588c4a6ef4. The way is the same; every
  speed in it is older than her pace of today.
- `floors-before-after.png`, `stairs-before-after.png`: every part of the building with its events, main
  (f06b7fe2a723dce0bb4b2723b0d90af3c33873f2) beside the branch. Drawn by a throwaway scene that stood a camera
  over each part of `InteriorScene`, seed 4242.
- `stairs-as-built.txt`: `tests/probes/escape_stairwell_guard_trigger.gd`, every part of it: her real body, the real
  doors and their fades, the clock from the moment the picture of the stairs is there. Made on
  25c7854f7a55f3d1aa324bd78815f7da944c43c6 (`refs/pull/2586/head`) but for the door, which then still took her back in when
  she crossed its tile on her way down: the lines that end `back` after a wrong flight are that.
- `basement.txt`: the building walked in the game, one headless run a line, on main
  (b765b286500f6cf9a077be2848990e48402fd2f8) and on the branch at 25c7854f7: how long she stands on the first hallway she crosses
  (`wait`) and on the masked man's stairs once she sees them (`stand`), the end, the meter there and its peak, when she
  reached the basement and with what. In a line, `legN@t:m` is the meter `m` as leg N ended at `t`.
- `walker-patch.py.txt`: what it was made with, a change to `src/dev/building_walker.gd` for the measurement alone:
  `STYLE=chase WAIT_LEG=2 WAIT=<seconds> STAND=<seconds> godot --headless --fixed-fps 30 --path . -- --start-escape
  --seed 7351 --route tunnel --no-save --no-title`; `STYLE=all` runs all the way, `--parent father` is the father.

**What it does not show.** How a person plays it: the walker never hesitates and sees nothing. In the walks of 0.6 and
0.8 s of standing on two hallways it is caught because it cuts the corner from the doorway, down and to the left, toward the
masked man, where the lines of `stairs-as-built.txt` go down the landing first and get through at 0.6 s. So what a stand of
0.6 s costs in the basement is not in it.
