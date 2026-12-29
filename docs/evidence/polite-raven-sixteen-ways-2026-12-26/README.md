# The parents and the stroller in the eight ways between

The mother, the father and the stroller are drawn in sixteen ways in the game (`SixteenDirection`). This folder holds what makes the eight
new ones and what shows all sixteen. The other eight are made as [the record of the parents in the
game](../golden-magpie-parents-in-game-2026-12-14/README.md) and that of [their walk in 32
pictures](../leafy-stork-parents-walk-in-32-2026-12-21/README.md) say, and nothing of them is changed.

- `between.py` runs those records' own model scripts with eight more views; `pictures.py` reduces the renders to the game's pictures.
  `tools/render-models.sh mother father stroller` runs both with everything before them.
- `mother-sixteen-ways.webp`, `father-sixteen-ways.webp`: from east round by south, eight ways to a block; standing, two pictures of the
  walk, two of the run. The game's own pixels, twice their size, on a plain ground. Made by `sheet.py`.
- `turn-by-the-keys.clip.webp` (by 90, 180, 90 and 180 degrees) and `slow-circle.clip.webp` (once round on a stick in four seconds): the running game,
  eight ways on the left and sixteen on the right, the same walk. Made by `steer.gd` and `cut.py`.

**A clip:** in a worktree of each revision copy `steer.gd` into the git-ignored `build/`, add `[autoload]` and
`Steer="*res://build/steer.gd"` to its git-ignored `override.cfg`, run the game with `--write-movie DIR/f.png --fixed-fps 60 -- --no-title
--no-focus-pause --no-save --invincible --seed 4242 --spawn park --day 1`, take the lines out again, and lay the two together with
`cut.py`: `--from 116 --to 356 --quality 30` and `--from 356 --to 580 --quality 22`. Every second picture stands for its own time, so a clip runs at the game's pace.

**The zzz beside a warning mark:** `cue-with-a-mark.webp` shows her heading south, south-south-east and south-east from
left to right: calm, with a mark before the fix, and with a mark now, the running game with only her and the stroller drawn
on a plain ground, at twice the game's size. `cue.gd` drives the walk (laid in as `steer.gd` is, the game run with
`--write-movie` and the same settings, `--marked` added for the mark) and `cue.py` lays the frames together. Its limit: one
frame of each, held at the start of the mark's flash. Before is 205781d938388ffa3c0266bd5f374304b86357fa, now is
7771df79dddf65c207855f0e87e114bc936bc006.

**Limits:** the clips show 30 pictures a second, not a phone's rate, and nobody but the player can say whether the turn still jumps.

**Source revision:** the eight ways are of 63b779b3d1d938d53bb55186dd18fef3c7148d02, the sixteen of 1d6883eaf4e39e0c02a7be0f736c901862f666df, on `refs/pull/2889/head`.
