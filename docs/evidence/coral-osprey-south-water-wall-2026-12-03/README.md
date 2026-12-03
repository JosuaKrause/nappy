# The south water's wall and its cells at half the size, 2026-12-03

**What this shows.** The southern waterfront at play scale (1280x720, zoom 2: a world pixel is two
screen pixels) on seed 4242, day 1, before and after the build for inbox #1949 in coral-osprey:
the bulkhead row is now a sea wall a tile high in the three-quarter view, the coping at the promenade's level and its
face dropping to the water, which begins at its foot; and the south water's Voronoi cells are 24
world pixels across instead of 48, with a still and a burst at 32 for comparison.

| File | What it is |
|---|---|
| `before-edge-s.png`, `before-corner-sw.png` | Main: at the bridge (`--spawn edge:s`) and at the south-west corner (`--spawn corner:sw`), the promenade ending at a course of stone, the water at its foot, cells of 48. |
| `after-edge-s.png`, `after-corner-sw.png` | The build: the sea wall, the rail on its coping, the water from its foot south, cells of 24. At the corner the wall runs on under the fence and the grass. |
| `after-edge-s-cells-32.png` | The build at the bridge with the cells at 32 (`CELL_SIZE` 32, `CELLS` 12), for the cell-size question. |
| `review-sheet-sea-wall.png` | Before and after, at the bridge and at the corner, the same crop of each still. |
| `question-cell-size.png` | The cell-size question's options alone: A 48 (before), B 32, C 24 (built), the same patch of water in each. |
| `water-cells-24.gif`, `water-cells-32.gif` | A 3 s burst of the water by the bridge at 24 and at 32, cropped to the wall and the water west of the bridge (480x300 screen pixels). |
| `water-cells-24.burst.json`, `water-cells-32.burst.json` | The game's own timing record of each burst (36 frames over 3 s). |
| `compose-sheets.py` | Composes the two review pictures from the stills; its docstring gives the crops and the usage. |

**Source revision.** The `after` stills and both bursts are of the tree committed as `ddb7257ab` on
`feature-south-water-wall`: they were taken from the worktree before that commit, and every file
they draw from went into it unchanged. The 32 still and burst are that tree with
`src/city/south_water_tile.gd`'s `CELL_SIZE` 32.0 and `CELLS` 12 for those two captures alone,
put back straight after. The `before` stills are `main` at `d0d10d59c`, taken from the same
worktree before any change.

**Commands.** Each still is `tools/shot.sh <out>.png 3 --seed 4242 --spawn edge:s --invincible`
(`--spawn corner:sw` for the corner). Each burst is `tools/shot.sh <out>.png 13 --seed 4242
--spawn edge:s --invincible --press snapshot_burst 8`, late enough that the touch hint has faded,
and its GIF `ffmpeg -framerate 12 -i <burst>/frame-%04d.png -vf
"crop=480:300:300:420,split[a][b];[a]palettegen=max_colors=64[p];[b][p]paletteuse=dither=none"
<out>.gif`. The sheets are `python -I compose-sheets.py wall before-edge-s.png after-edge-s.png
before-corner-sw.png after-corner-sw.png review-sheet-sea-wall.png` and `python -I
compose-sheets.py cells before-edge-s.png after-edge-s-cells-32.png after-edge-s.png
question-cell-size.png`. Godot 4.7.2, the default (PNG) bake, which draws the wall from its SVG
since the wall has no transfer.

**Limits.** Stills of one moment of day 1 under `--invincible` (the HUD says so) with the debug
readout on, and the touch hint over the middle of the water in the 3 s stills, which the sheets crop
round. They show the drawing, its scale against her and the walkers and where it meets the bridge
and the corner, not how it reads at dusk or on another day. The GIFs show the motion at play scale;
they are not timing evidence, and the frame rate of a burst is the game's, not the GIF's. A still
cannot show pop-in: what keeps the wall from appearing late is that it is ground, laid on the
chunked TileMap with the rest of the ground (`tests/test_no_pop_in.gd` and
`tests/test_scenery_residency.gd` pass on the branch). No phone was looked at.
