# jolly-panda: the waterfront's edge, 2026-12-01

**What this shows.** The southern waterfront at play scale (1280x720, zoom 2: a world pixel is two
screen pixels) before and after the guard rail and lanterns on the bulkhead, on two seeds, and the
same frame with mooring bollards in place of the rail, for the player's choice between the two.

| File | What it is |
|---|---|
| `before-4242.png`, `before-67.png` | The waterfront on `main` (7d097b625): the promenade ends at a course of stone, then water. |
| `rail-4242.png`, `rail-67.png` | The build: the guard rail along the bulkhead, lanterns in its line, the rail stopping at the bridgehead. |
| `rail-corner-4242.png` | The build at the south-west corner: the rail and a lantern carry on past the end of the map, under the fence and grass band, with no seam. |
| `bollards-4242.png` | Option B, not built: the same frame with a mooring bollard every four bulkhead cells in place of the rail, the lanterns unchanged. |
| `option-b-mooring-bollards.svg` | The picture option B was drawn from (128x32, one bollard in the first of four cells), evidence only: no atlas group holds it. |
| `review-sheet-rail-or-bollards.png` | Today, A (the rail, built) and B (the bollards), the same crop of each seed-4242 still, lettered. |
| `compose-review-sheet.py` | Composes the review sheet from the three seed-4242 stills; its docstring gives the usage and the crop. |

**Source revision.** The `rail-*` stills are of the tree committed as c7a036659 on
`feature-jolly-panda-waterfront-edge`: they were taken from the worktree before that commit, and
every file they draw from (the two pictures, `assets/atlases/membership.json`, `src/city/`) went
into it unchanged. `bollards-4242.png` is that same tree with the one picture swapped, as below.
The `before` stills are `main` at 7d097b625.

**Commands.** Each still is `tools/shot.sh <out>.png 3 --seed <seed> --spawn edge:s --invincible`
(`--spawn corner:sw` for the corner), taken from the worktree of
`feature-jolly-panda-waterfront-edge`. The `before` stills come from the same worktree before any
change, at `main`'s 7d097b625. `bollards-4242.png` was taken with `art/props/quay_rail.svg`
replaced by `option-b-mooring-bollards.svg` for that one capture and put back straight after, so
`QuayRail` laid the bollard picture every 128px exactly where it lays the rail. The sheet is
`python -I compose-review-sheet.py before-4242.png rail-4242.png bollards-4242.png
review-sheet-rail-or-bollards.png`.

**Limits.** Stills of one moment of day 1, under `--invincible` (the HUD says so), with the debug
readout on: they show the drawing, its scale against her and the walkers, and where it stops, not
how it reads at dusk or on another day. A still cannot show pop-in; what keeps the rail from
appearing piecemeal is that each run is one node resident along its whole length (`QuayRail`),
and the corner still shows the rail and a lantern already drawn past the map's end. Option B's
spacing (four cells) is a pick for the sheet, not a measured or tuned number.
