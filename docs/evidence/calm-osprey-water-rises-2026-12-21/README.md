# The water rises against the sea wall, 2026-12-21

**What this shows.** The south water going up the foot of the sea wall as one water with the rest of it, with a white
splash where a line of its pattern comes up to its edge, and wet stone where it has sunk (`SeaWallWater`,
`SeaWallSplash`, calm-osprey), and the shapes tried on the way there.

## The water as it is built

| File | What it is |
|---|---|
| `game-still.png`, `game-still-3x.png` | One moment in the game, at the size it draws and three times as large, with the rail and the shadows. |
| `game.gif`, `game.burst.json` | The three seconds it is from, twice as large, and their timing record. |
| `game_pictures.py` | Makes these from the burst's folder. |
| `water-arrival-1.6s-3x-no-seam.gif`, `water-arrival-1.6s-game-size-no-seam.gif`, `water-arrival-1.6s-four-moments-no-seam.png` | Six seconds of the wall in a small scene of its own, a splash lasting 1.6 s, as built. |
| `water-arrival-2.4s-3x-no-seam.gif`, `water-arrival-2.4s-four-moments-no-seam.png` | The same with 2.4 s, a trial. |
| `notch-before-after.png` | A notch on a wall with its foot at 7008, six frames in a row, five times as large as the scene's screen: above, a column jumps from one frame to the next; below, as built. |
| `water-arrival-seam-row-over-time.png` | The row of pixels 1 px over the waterline, seven seconds downward: left with the pattern squeezed on the wall, a trial, right as built. |

**Source revision.** The game's pictures are 3e18f49e6c5dcd93deaa5b5bf190ecf37debcaf3 on the branch
`feature-calm-osprey-the-water-rises-against-the-wall-as-a-whole` (`refs/pull/2516/head`). The clips are the working
tree just before e060bcc088635ebef7841daeb2ba53191278dc83, with the same edge and splash; their wall and water are drawn
unfiltered, so the lines are harder than in the game. The measurements and `notch-before-after.png` are
9e2f2fd7d5e59d662bcff817b6585d1a551bdd9a on the same branch. Between it and the pictures' revisions the wall's look differs only in
the columns that hold a fall of the edge ("The fall beside a notch"). Godot 4.7.2.

**Command.** `tools/shot.sh <out>.png 13 --seed 4242 --spawn edge:s --invincible --press snapshot_burst 8`, then
`uv run --with pillow python game_pictures.py <the burst's folder> .`. The small scene, which is not in the
repository, is the running tile, `art/tiles/bulkhead.svg` and the strips at the game's zoom.

**Measured** over 25 s at 60 frames a second and a whole repeat of the picture (384 px of wall), read off the pictures
themselves, for a wall whose foot is at world height 5152, where the map has it, and at 7008, where the new streets will put it:

| | 5152 | 7008 |
|---|---|---|
| lines that arrive, a minute for each 100 px of wall | 57 | 53 |
| the edge's height where one arrives, world px: 10%, half, 90% | 1.9, 4.0, 5.7 | 1.7, 4.3, 5.9 |
| the edge's height anywhere: half, 90% | 3.1, 5.1 | 2.3, 5.1 |
| a splash's height at its tallest, over an edge of 3 to 4 px: middle, most | 1.0, 1.9 | 0.8, 1.7 |
| over an edge of 5 to 6 px: middle, most | 3.8, 5.6 | 2.7, 4.8 |
| crests of the swell over 4.5 px, and how many of them had a splash over 1 px | 21, 18 | 23, 17 |
| moments, one every quarter second, in which the highest splash stood within 6 px of the highest place of the edge, and was over 1 px | 10% (12% over 60 s) | 14% (14% over 60 s) |
| the most the water's top moves in one frame at any place, over 60 s, world px | 0.46 | 0.80 |

Without the pattern's slide, worked out from its formulas over two minutes, 0.3 to 0.5 lines a minute arrive for
each 100 px.

**The row over the waterline**, whole 640 px of wall, seven seconds:

| | Pattern squeezed on the wall | As built | Open water |
|---|---|---|---|
| share that is white | 36% | 14% | 10% |
| longest a place stays white, middle of all places | 1.4 s | 0.3 s | 0.3 s |

**Cost**, each part drawn 1000 to 20000 times over in that scene, the least of 30 frames over 5 passes, two runs,
less the scene without it, in thousandths of a millisecond for one:

| Part | |
|---|---|
| the strip before this change, 640 px of wall | 0.16 to 0.22 |
| the strip here, 640 px | 0.45 to 0.53 |
| the picture of the wall | 0.21 to 0.26 |
| the edge now and its splash | 1.17 to 1.29 |
| the record of the edge, five times a second | 2.90 to 3.61 each time |
| the water's tile, drawn with or without the wall's water | 7.6 to 9.3 |

At 60 frames a second the record is drawn on one frame in twelve, so the wall costs about 2.2 thousandths of a millisecond a
frame. That the game draws it so often and no more is held by `tests/test_sea_wall_water.gd`, on a real ground.

**The first frame**, in the booted game with no shader kept from an earlier run (Godot's cache deleted, the driver's off), ms:

| First frame of | Not drawn at boot, 3 runs | Drawn at boot, 8 runs: least, middle, most |
|---|---|---|
| the wall's three pictures | 440, 480, 503 | 37, 59, 103 |
| the strip | 138, 150, 327 | 29, 70, 141 |
| an ordinary frame of the same run | 26, 27, 44 | 25, 29, 56 |

**Limits.** One seed and one place in the game, under `--invincible`, three seconds at the capture's rate and not
the game's. The machine was busy (load 16 to 28), so the times are
rough, and they are a desktop's; a phone is untried.

**The fall beside a notch.** Where a cell leans out over a hollow, the edge falls straight down, by 2.6 to 3.8 px on the wall at
7008. The fall moves sideways as the cell breathes, and a column that takes its height from its middle jumps when it passes. Over 60 s and
384 px of wall:

| | Height from the column's middle | Mean across a column that holds a fall, as built |
|---|---|---|
| 7008: moves of the edge over 1 px in one frame, and the most | 18, 2.8 px | 0, 0.8 px |
| 5152: the same | 0, 0.3 px | 0, 0.4 px |
| 5152: pixels of the wall's picture that differ by over 25 of 255 | | 0.02% |

## Tried on the way

| File | What it is |
|---|---|
| `water-d-alone-3x.gif`, `water-d-alone-game-size.gif` | The edge and the swell alone, no splash and no slide. |
| `water-d-foam-3x.gif`, `water-d-foam-game-size.gif`, `water-d-foam-four-moments.png` | The same with foam thickening on the rising peaks. |
| `water-shapes-side-by-side-3x.png`, `water-shapes-side-by-side-game-size.png` | Four shapes at one moment. |
| `water-shape-{arch,c,d,e}-four-moments.png`, `water-shape-{arch,c,d,e}.gif` | Each at four moments, and for six seconds, three times as large. |
| `four-moments-game-size.png`, `four-moments-3x.png`, `water-rises.gif`, `water-rises.burst.json` | The arch in the game beside `main` at 3ed0f4cb67f653cacf2ef8cfccd7d43ad00c227f. |
| `question-how-high.png` | The arch up to 4 world px (A) and up to 8 (B). |

- **The arch:** each cell's stretch of the waterline carried up as a half ellipse, a wider cell higher.
- **C:** the pattern's own cells and outlines worked out for the rows above the waterline and squeezed into 8 world px.
- **D:** C, lifted and lowered by two slow waves along the wall. The edge here is D's.
- **E:** C, driven by a swell every 3.2 s with foam and wet stone.

The arch is 97acbd6ec11866c9c38264d0e47e0c877ac95371; C, D and E were drawn by a trial shader that is not in the
repository, on the tree of 2b4ef714606a6927a18b1637d5441709b953f767; the two D clips by the working tree of 876b3e9b963f1f01624836790e8e8ac0961992a2.
