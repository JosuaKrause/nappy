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
- `home-before-after-2.png`: the front of her home, `tools/shot.sh <file> 4 --seed 4242 --day 12`, main
  (76545e56e31a0db7fe4d7d4fa5f9aa2052a3fd7c) beside the branch (dd84cf5b0ecd91d97ef42df42a747057d23b196f). `home-before-after.png` is the
  same from before main's wider blocks, main f06b7fe2a723dce0bb4b2723b0d90af3c33873f2 beside
  9d1708ce68d015e084ec2b86bc9d6b42ad1b70aa.
- `stairs-as-built.txt`: `tests/probes/escape_stairwell_guard_trigger.gd`, every part of it, at
  07784862f763d4f3d4f867de349533eb8c206ebb: her real body, the real doors and their fades.
- `basement-by-arrival.txt`: the meter by when she arrives, on main and on the branch at
  26efb72dc649c6ca244c24da8fab285b4346769c, whose first bang still came on the stairs: the clocks as they
  were and the clocks 9.2 s ahead.
- `basement-as-built.txt`: the same on main (76545e56e31a0db7fe4d7d4fa5f9aa2052a3fd7c) and on the branch
  (dd84cf5b0ecd91d97ef42df42a747057d23b196f), with no bang on the right stairs, and the two other ways that was tried.
- `walker-patch.py.txt`: what both tables were made with, a change to `src/dev/building_walker.gd` for the
  measurement alone (how long she stands on the first hallway she crosses, whether she runs all the way, the
  line printed). One headless run of the game a line: `STYLE=chase WAIT_LEG=2 WAIT=<seconds> godot --headless
  --fixed-fps 30 --path . -- --start-escape --seed 7351 --route tunnel --no-save --no-title`. In a line, `legN@t:m`
  is the meter `m` as leg N ended at `t`.

**What it does not show.** How a person plays it: the walker never hesitates and sees nothing.
