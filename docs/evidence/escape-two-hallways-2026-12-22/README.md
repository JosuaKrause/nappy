# The escape with two hallways

**What it shows.**

- `way-down.mp4`: the clip the player saw, from her door on the top floor to the right stairs with the masked man
  coming after her at 148 px/s. Commit 90521c4da608116120fdb86ddcc28d588c4a6ef4.
- `way-down-2.mp4`: the same way as built, at 140 px/s, to the basement. Commit
  9d1708ce68d015e084ec2b86bc9d6b42ad1b70aa, `tools/record.sh --out way3.mp4 -- --start-escape --seed 7351 --route tunnel
  --no-title --after 21`, scaled to 960 wide without sound, as the first was with `--after 17`.
- `floors-before-after.png`, `stairs-before-after.png`: every part of the building with its events, main
  (f06b7fe2a723dce0bb4b2723b0d90af3c33873f2) beside the branch. Drawn by a throwaway scene that stood a camera
  over each part of `InteriorScene`, seed 4242.
- `home-before-after.png`: the front of her home, `tools/shot.sh front.png 4 --seed 4242 --day 12`, the same two.
- `stairs-at-140.txt`: `tests/probes/escape_stairwell_guard_trigger.gd` on every line down.
- `basement-by-arrival.txt`: the meter by when she arrives, on main and on the branch, one headless run of the game
  per line (`--start-escape --seed 7351 --route tunnel --no-save --no-title`, `--fixed-fps 30`), with
  `src/dev/building_walker.gd` changed for the measurement by `walker-patch.py.txt` (how long she stands, whether
  she runs all the way, the line printed) and nothing else.

**What it does not show.** How a person plays it: the walker never hesitates and sees nothing.
