# The escape with two hallways

**What it shows.**

- `right-stairs-mother.mp4`, `right-stairs-father.mp4`: the way down the right stairs at her pace of today, from the end of the
  hallway to the lobby's door, on db1ab8388629b8642399f62e1ffbf6f2350210ed (`refs/pull/2586/head`). She stands for 0.3 s once the
  picture is there, then goes down the landing and runs. The rooms are the drawings that were there before; their models are
  not in the game yet. `right-stairs-pictures.png`: six pictures of the two, the mother above and the father below.
  Recorded with both walker patches below, `STYLE=chase WAIT_LEG=2 WAIT=0 STAND=0.3 godot --path . --resolution 1280x720
  --write-movie <folder>/frame.png --fixed-fps 60 -- --start-escape --seed 7351 --route tunnel --parent mother|father --no-save
  --no-title --player-view`, and cut by `cut.py`: pictures 520 to 860, every third one shown for 50 ms. The game's own clock in the
  pictures goes 3.17 s in 190 of them, so she runs as fast in the clip as in the game.
- `way-down.mp4`: the clip the player saw, from her door on the top floor to the right stairs with the masked man
  coming after her, at the pace she had then. Commit 90521c4da608116120fdb86ddcc28d588c4a6ef4. The way is the same; every
  speed in it is older than her pace of today.
- `floors-before-after.png`, `stairs-before-after.png`: every part of the building with its events, main
  (f06b7fe2a723dce0bb4b2723b0d90af3c33873f2) beside the branch. Drawn by a throwaway scene that stood a camera
  over each part of `InteriorScene`, seed 4242.
- `stairs-as-built.txt`: `tests/probes/escape_stairwell_guard_trigger.gd`, every part of it: her real body, the real
  doors and their fades, the clock from the moment the picture of the stairs is there. The lines and the way back
  were made on fb4d1f3b36b9c549bf49ffdf1104f0573951192a (`refs/pull/2586/head`), the sticks on
  25c7854f7a55f3d1aa324bd78815f7da944c43c6.
- `basement.txt`: the building walked in the game, one headless run a line, on main
  (b765b286500f6cf9a077be2848990e48402fd2f8) and on the branch at 25c7854f7: how long she stands on the first hallway she crosses
  (`wait`) and on the masked man's stairs once she sees them (`stand`), the end, the meter there and its peak, when she
  reached the basement and with what. In a line, `legN@t:m` is the meter `m` as leg N ended at `t`.
- `walker-patch.py.txt`: what it was made with, a change to `src/dev/building_walker.gd` for the measurement alone:
  `STYLE=chase WAIT_LEG=2 WAIT=<seconds> STAND=<seconds> godot --headless --fixed-fps 30 --path . -- --start-escape
  --seed 7351 --route tunnel --no-save --no-title`; `STYLE=all` runs all the way, `--parent father` is the father.
- `walker-patch-down-first.py.txt`: put on top of it for the last block of `basement.txt`.

**What it does not show.** How a person plays it: the walker never hesitates and sees nothing. The building's own walker
cuts the corner from the doorway, down and to the left, toward the masked man, and is caught so after a stand of 0.6 or 0.8 s:
the lines that say `LOST_HARD_FAIL`. The last block of `basement.txt` was made with the walker going straight down out of the
doorway first, on fb4d1f3b3, as the lines of `stairs-as-built.txt` do; with a stand of 0.6 s it gets through at every wait.
