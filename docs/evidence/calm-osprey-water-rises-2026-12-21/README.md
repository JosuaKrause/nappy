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
| `water-arrival-seam-row-over-time.png` | The row of pixels 1 px over the waterline, seven seconds downward: left with the pattern squeezed on the wall, a trial, right as built. |

**Source revision.** The game's pictures are 3e18f49e6c5dcd93deaa5b5bf190ecf37debcaf3 on the branch
`feature-calm-osprey-the-water-rises-against-the-wall-as-a-whole` (`refs/pull/2516/head`). The clips are the working
tree just before e060bcc088635ebef7841daeb2ba53191278dc83, with the same edge and splash; their wall and water are drawn
unfiltered, so the lines are harder than in the game. Godot 4.7.2.

**Command.** `tools/shot.sh <out>.png 13 --seed 4242 --spawn edge:s --invincible --press snapshot_burst 8`, then
`uv run --with pillow python game_pictures.py <the burst's folder> .`. The small scene, which is not in the
repository, is the running tile, `art/tiles/bulkhead.svg` and the strips at the game's zoom.

**Measured** over 25 s at 60 frames a second and a whole repeat of the picture (384 px of wall), read off the pictures
themselves, for a wall whose foot is at world height 5152, where the map has it, and at 7008:

| | 5152 | 7008 |
|---|---|---|
| lines that arrive, a minute for each 100 px of wall | 57 | 53 |
| the edge's height where one arrives, world px: 10%, half, 90% | 1.9, 4.0, 5.7 | 1.7, 4.3, 5.9 |
| the edge's height anywhere: half, 90% | 3.1, 5.1 | 2.3, 5.1 |
| a splash's height at its tallest, over an edge of 3 to 4 px: middle, most | 1.0, 1.9 | 0.8, 1.7 |
| over an edge of 5 to 6 px: middle, most | 3.8, 5.6 | 2.7, 4.8 |
| crests of the swell over 4.5 px, and how many of them had a splash over 1 px | 23, 20 | 24, 16 |
| the most the water's top moves in one frame, world px | 0.41 | 0.46 |

Without the pattern's slide, worked out from its formulas over two minutes, 0.3 to 0.5 lines a minute arrive for
each 100 px.

**The row over the waterline**, whole 640 px of wall, seven seconds:

| | Pattern squeezed on the wall | As built | Open water |
|---|---|---|---|
| share that is white | 36% | 14% | 10% |
| longest a place stays white, middle of all places | 1.4 s | 0.3 s | 0.3 s |

**Cost**, each part drawn 20000 times over (the tile 1000) in that scene, the least of 30 frames over 5 passes, two runs,
less the scene without it, in thousandths of a millisecond for one:

| Part | |
|---|---|
| `main`'s strip, 640 px of wall | 0.10 to 0.18 |
| the strip here, 640 px | 0.47 to 0.55 |
| the picture of the wall | 0.21 to 0.25 |
| the edge now and its splash | 0.55 to 0.60 |
| the record of the edge, five times a second | about 3.4 each time, from an earlier run on a tree that drew sixteen rows of it |
| the water's tile, which `main` draws too | 7.6 to 8.4 |

That is about one and a half thousandths of a millisecond a frame against `main`'s one or two ten-thousandths.

**Limits.** One seed and one place in the game, under `--invincible`, three seconds at the capture's rate and not
the game's. The machine was busy (load about 28), so the costs are rough, and they are a desktop's; a phone is untried.
At 7008 a two-pixel column beside a notch in the edge jumps by 2 to 3 px in one frame three times in the first second; the
table's last row takes the smaller move of each two neighboring columns and does not show it.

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
