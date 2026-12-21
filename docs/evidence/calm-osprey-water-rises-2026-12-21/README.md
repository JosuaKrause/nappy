# The water rises against the sea wall as a whole, 2026-12-21

**What this shows.** Each Voronoi cell of the south water that meets the sea wall goes on up its face as a
region, blue inside its white outline (`SeaWallSplash`, calm-osprey), beside the same moments of the
wall as `main` draws it, where only the outlines' white goes up. Seed 4242, day 1, west of the bridge
(`--spawn edge:s`), 1280x720, zoom 2, where a world pixel is two on the screen.

| File | What it is |
|---|---|
| `four-moments-game-size.png` | Four moments of the wall, `main` above and the new water below, at the size the game draws it. |
| `four-moments-3x.png` | The same four moments of a narrower piece of the wall, three times as large. |
| `water-rises.gif`, `water-rises.burst.json` | The burst both rows are taken from, twice as large, and the new water's timing record. |
| `question-how-high.png` | One moment with the regions climbing up to 4 world pixels (A, built) and up to 8 (B), three times as large. |
| `compose.py` | Makes the pictures from the three bursts. |
| `region_heights.py` | Works out how high the regions climb, from the two shaders' formulas. |

**Source revision.** The new water is 97acbd6ec11866c9c38264d0e47e0c877ac95371, the first commit of the branch
`feature-calm-osprey-the-water-rises-against-the-wall-as-a-whole`, and "today" is `main` at
3ed0f4cb67f653cacf2ef8cfccd7d43ad00c227f. B is the first with `SeaWallSplash.REACH` at a quarter of a ground cell,
put back straight after. Godot 4.7.2.

**Commands.** Each burst: `tools/shot.sh <out>.png 13 --seed 4242 --spawn edge:s --invincible --press
snapshot_burst 8`. Pictures: `uv run --with pillow python compose.py <today> <new> <B> .`, each argument a
burst's folder. Heights: `uv run --with numpy python region_heights.py`.

## Three trials of another shape

The player chose the height of B and not the arch. These draw three other shapes at that height beside the arch, as
trials: nothing here says one is installed.

| File | What it is |
|---|---|
| `water-shapes-side-by-side-3x.png`, `water-shapes-side-by-side-game-size.png` | The arch, C, D and E at one moment, three times as large and at the game's size. |
| `water-shape-{arch,c,d,e}-four-moments.png` | Each shape at four moments 1.2 s apart, three times as large. |
| `water-shape-{arch,c,d,e}.gif` | Each shape for six seconds, three times as large. |

- **C:** the water's own cells and outlines worked out for the rows above the waterline, squeezed about three to one and
  harder near the top so none passes 8 world px. The water is the cells whose centers lie in the pattern's row at the
  foot or below it; its top edge is their own upper outlines.
- **D:** C, its height scaled along the wall between a quarter and the whole by two slow waves (210 world px long passing in
  4.5 s, and 131 px in 7.3 s the other way).
- **E:** C, its height driven by a swell every 3.2 s that runs along the wall: up in 0.45 s, back over the rest, the
  top edge thickened to foam as it rises and the stone it reached left dark until the next.

They are drawn by a trial shader that is not in the repository, over the running water tile and
`art/tiles/bulkhead.svg` in a scene of their own at the game's zoom and the map's own place for the wall, on the
same water clock for all four, on the tree of 2b4ef714606a6927a18b1637d5441709b953f767. The rail, the lanterns and the shadows are not in it.

Heights of the water's top edge over those six seconds and 640 px of wall, in world px, read off the pictures:

| | 5% | half | 95% | highest |
|---|---|---|---|---|
| arch | 0 | 5.5 | 7.5 | 7.5 |
| C | 3 | 5.5 | 6.5 | 8 |
| D | 1.5 | 3.5 | 5.5 | 8 |
| E | 1.5 | 2.5 | 5 | 7.5 |

## How high the regions climb

The arch at the height of A, over sixty seconds and every row of the tile a 32 px wall row's foot can fall on:

| | 5% | 25% | half | 75% | 95% |
|---|---|---|---|---|---|
| a cell's width along the wall, world px | 4.9 | 12.9 | 19.4 | 26.0 | 33.9 |
| its region's height, world px | 1.2 | 2.4 | 3.3 | 4.0 | 4.0 |

A third of the regions stand at the full 4 px, and water stands over 87% of the wall's columns, against
the outlines' few before. In 384 px of wall about one region a second parts or joins within a single frame:
the water's own cells close or open that fast there, and the region follows its cell.

## The frame's cost

Six 14 s windowed runs of `tools/shot.sh <out>.png 14 --seed 4242 --spawn edge:s --invincible
--frame-record`, `main` and the new water in turn, the first 150 frames dropped, in ms a frame. The machine was
busy (load 0.33 a core), so the figures are comparable with each other at most, not with a quiet run's.

| Run | Frames | Mean | Middle | 95% | Render mean |
|---|---|---|---|---|---|
| `main` 1 | 724 | 15.66 | 12.53 | 23.43 | 7.13 |
| new 1 | 687 | 16.42 | 13.04 | 28.31 | 7.28 |
| `main` 2 | 680 | 16.12 | 12.73 | 23.20 | 7.21 |
| new 2 | 728 | 15.52 | 12.28 | 22.64 | 6.95 |
| `main` 3 | 698 | 16.21 | 13.04 | 22.88 | 7.34 |
| new 3 | 502 | 20.87 | 20.87 | 34.93 | 8.40 |

The first two pairs differ less than two runs of the same water do. The third new run is slower in every
column; nothing in it says whether that is the machine or the water, so the strip was also drawn
alone: a scene of the tile, the wall and 400 copies of the strip over one another, 1280 px wide, against
the same scene without them, 200 frames, three passes. The 400 copies added 0.82, 0.27 and 0.22 ms a
frame with `main`'s shader and 0.57, 0.30 and 0.58 ms with the new one, so one strip's cost is about a
thousandth of a millisecond either way on this desktop.

**Limits.** One place, one seed, one stretch of three seconds, under `--invincible`. The bursts are
separate runs, matched frame by frame, so a pair is the same moment to within about a tenth of a
second. A burst's rate is the capture's, not the game's. The heights are worked out from the
formulas, not read off the screen. Every time is a desktop's; a phone's renderer is untried.
