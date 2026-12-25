# The escape with two hallways

**What it shows.**

- `right-stairs-mother.webp`, `right-stairs-father.webp`: the way down the right stairs, from her step onto the door at
  the end of the hallway below hers to the lobby, on b3a341bc54d6ea6bc241fb3ae015dc1963146ceb (`refs/pull/2586/head`).
  His badge comes up as the door closes, the door puts her down on the landing, she stands for 0.3 s once the picture
  is there and then runs, and he is behind her to the lobby's door. The rooms are the drawings that were there before;
  their models are not in the game yet. `right-stairs-pictures.png`: three pictures of each, the mother above and the
  father below. Recorded with the walker patch below, `STYLE=chase WAIT_LEG=2 WAIT=0 STAND=0.3 godot --path .
  --resolution 1280x720 --write-movie <folder>/frame.png --fixed-fps 60 -- --start-escape --seed 7351 --route tunnel
  --parent mother|father --no-save --no-title --player-view`, and cut by `cut.py`: pictures 576 to 798, every third one
  shown for 50 ms, the box `0,0,1280,576` scaled to 640. The game's own clock goes 3.7 s over those 222 pictures, so
  she runs as fast in the clip as in the game. The door put her down 50px below the doorway's middle on that commit,
  8px higher than `stairs-as-built.txt` and `basement.txt` were made from; what the clip shows happens from either.
- `way-down.mp4`: the clip the player saw, from her door on the top floor to the right stairs with the masked man
  coming after her, at the pace she had then. Commit 90521c4da608116120fdb86ddcc28d588c4a6ef4. The way is the same;
  every speed in it is older than her pace of today, and the door there puts her down in its doorway.
- `floors-before-after.png`, `stairs-before-after.png`: the parts of the building, main
  (f06b7fe2a723dce0bb4b2723b0d90af3c33873f2) beside the branch. Drawn by a throwaway scene that stood a
  camera over each part of `InteriorScene`, seed 4242. They show the layout and the fire, not who is on the stairs.
- `stairs-as-built.txt`: `tests/probes/escape_stairwell_guard_trigger.gd`, every part of it, on
  53c68bf19a022b19cb67242892b62bcc7f31408f (`refs/pull/2586/head`): her real body, the real doors and their fades, the clock from the
  moment the picture of the stairs is there.
- `basement.txt`: the building walked in the game, one headless run a line, on main
  (b765b286500f6cf9a077be2848990e48402fd2f8) and on the branch at 53c68bf19a022b19cb67242892b62bcc7f31408f
  (`refs/pull/2586/head`): how long she stands on the first hallway she crosses (`wait`) and on the masked man's stairs
  once she sees them (`stand`), the end, the meter there and its peak, when she reached the basement and with what. In
  a line, `legN@t:m` is the meter `m` as leg N ended at `t`. The building, her pace and the meter are the same on main
  since its block was made.
- `walker-patch.py.txt`: what both were made with, a change to `src/dev/building_walker.gd` for the measurement alone:
  `STYLE=chase WAIT_LEG=2 WAIT=<seconds> STAND=<seconds> godot --headless --fixed-fps 30 --path . -- --start-escape
  --seed 7351 --route tunnel --no-save --no-title`; `STYLE=all` runs all the way, `--parent father` is the father.

**What it does not show.** How a person plays it: the walker never hesitates and sees nothing, and it takes the one way
down. With a stand of 0.8 s on the masked man's stairs it is caught (the lines that say `LOST_HARD_FAIL`), as six of the
seven lines down the landing in `stairs-as-built.txt` are.
