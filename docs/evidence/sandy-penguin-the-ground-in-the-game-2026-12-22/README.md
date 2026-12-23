# The modelled ground in the game

The pictures of `art/illustrated/ground/`, how they are made, and captures of the game that draws them, for step O of
`docs/todo/2026-12-14-sandy-penguin/plan.md`. The models are those of `docs/evidence/sandy-penguin-the-ground-2026-12-19/`.

**Claim.** The game draws the streets, alleys, squares, her steps and a park's paths from the models, on streets of any width.
**Limits.** The captures are of the city 4242. The sand, the forest, the spoiled calm places and the land round the city have no
model yet and are drawn as before, and so is the grass.

| Picture | What it shows |
|---|---|
| `parks-before-and-now-2.webp` | Whole parks as the generator makes them, on the left as they were before this work and on the right with their paths: one block and four of the game's city, one block and four of a city whose blocks are 10 by 12 tiles (`tests/probes/park_stills.gd`, seed 4242) |
| `parks-first-bends-and-now-2.webp` | The same four parks, on the left with the paths' first bends, quarter circles with a rim of bricks, and on the right as they are |
| `before-and-now.webp` | Eight places, the ground as it was on the left and the new one on the right: her street, the main road, a park, an alley, a square and a precinct on day 1, an alley and the main road on day 13. The people and the clock differ a little from side to side |
| `what-has-to-read.webp` | The resistance's chalk mark and the danger marks in an alley of day 6, a touched mark, cracks and litter on day 13, dusk on day 3, the blackout, the leaf blower on a precinct, a park of day 12 |
| `other-sizes.webp` | Streets and tiles of other sizes: `--tile 28x36 --streets-up 64,96 --streets-across 88,128`; `--streets-up 80,208 --streets-across 72,160`; `--tile 40x28 --streets-up 96,176 --streets-across 64,80` at half the zoom; each with `--block 10x12`; and the game's own street at the bridge |

"As it was" is main at 363acaf8e5b49e15d51efa1f9e8b278623f82df6; the new ground is the branch `feature-sandy-penguin-the-ground-is-drawn-from-the-models` at its
commit ee788dc9d4ded08912eff2c34b6a6a0bab05bc98 and the working tree after it, which differs in the texture padding alone, and whose parks have
straight paths. The two sheets of whole parks are its commit dc27f9903, and the first bends in one of them its commit 4d9aac2e4. The bridge, the blackout and the half-zoom
picture are its commit e5e9f949d9ef07eb4c406a94c5aeb94f8df36c5c, before the line's whole dashes. Taken with
`tools/shot.sh OUT.png SECONDS --seed 4242 --no-save --no-title --no-telemetry --player-view --day N --spawn PLACE`.

**Not seen in a capture**: day 12's cordon round a park and its officers, a courtyard, a quiet square, chalk in the blackout.

## What it costs

The ground at commit dc27f9903 against main at 30afb539f, which cuts pictures to their outline on their pages as the ground's branch
does. `tests/probes/ground_laying.gd` in a window of 1280x720, vsync off, the two builds alternating, six runs of each, three with
main first and three with it second, at a machine load of about 7.5. Each time is the middle one of the runs' medians. The frames
move by a third from run to run and the two builds' runs overlap, so no difference between them is shown; the counts and the memory
were the same in every run. The review's own runs read 45.2 MB for this ground too, and 57.1 for main.

| | Main | Now |
|---|---|---|
| Preparing one region of the ground | 0.8 ms | 1.3 ms |
| Preparing each of the 575 regions of a city for the first time: middle, slowest twentieth, slowest | 0.9, 1.1, 1.1 ms | 1.4, 1.7, 2.0 ms |
| Working out the ground's plan with the paths of all of a city's parks, once at the start of each day | none | 26 ms |
| A frame, still, at the game's view | 4.4 ms | 4.8 ms |
| A frame, still, at twice the view each way | 4.7 ms | 5.7 ms |
| A frame while walking: middle, slowest twentieth | 5.4, 6.8 ms | 5.2, 7.0 ms |
| Draw calls, at the game's view and at twice it | 20, 41 | 20, 41 |
| Objects drawn, the same | 1029, 3772 | 865, 3278 |
| Texture memory | 53.6 MB | 45.2 MB |
| The baked `ground` page on disk | 61 KB | 346 KB |
| Composing the ground's sheet, at the start of each day | 19 ms | 62 ms |
| Day 1 ready | 2.3 s | 2.4 s |

The memory is lower because the tile set's padding is off: with it on, as the engine has it by default, the engine keeps a copy of
the rest of the sheet for every source, and the family has a source for each picture. That was 96.2 MB of textures, measured before
pictures were cut on their pages. The last two rows are the run log's "ground composed" line and the start's own line, three runs of
each.

## How it is made

`tools/render-models.sh ground` runs all of it. By hand, from the repository's root, with Blender 5.2.5:

```sh
blender --background --factory-startup --threads 8 --python-exit-code 1 \
    --python docs/evidence/sandy-penguin-the-ground-in-the-game-2026-12-22/make_alley.py -- \
    --out docs/evidence/sandy-penguin-the-ground-in-the-game-2026-12-22/alley --card
uv run python docs/evidence/sandy-penguin-the-ground-in-the-game-2026-12-22/family.py --out art/illustrated/ground
uv run python docs/evidence/sandy-penguin-the-ground-in-the-game-2026-12-22/tell_apart.py
```

- `make_alley.py` renders the alley again in warmer and lighter stones: in the game the first ones were still too close to the
  road's gray, in the shade of the houses most of all, which is what the player had found of the old alley (inbox #2451 in
  bouncy-finch). `alley/` is what it renders.
- `make_paths.py` renders a park's paths into `paths/`, with the arguments of `make_alley.py`: the two straight lengths, twelve curves
  and the round place in three sizes. Their gravel is the model's; their edge is worn and uneven in the place of the model's rim
  of bricks, which made a path that turns look like a pipe.
- `family.py` lays the lengths of a strip end to end and cuts off what is empty round a piece. It draws and colors nothing.
- `tell_apart.py` measures the alley against the road and the sidewalk, in the open and in a house's shade:

| The alley's paving | To the road | Lighter by | To the sidewalk | Lighter by |
|---|---|---|---|---|
| As first rendered, in the open | 13.0 | 3.8 | 22.5 | -22.3 |
| **Now, in the open** | **24.1** | **12.6** | 14.8 | -13.4 |
| As first rendered, in the shade | 10.6 | 3.1 | 18.3 | -18.1 |
| **Now, in the shade** | **19.6** | **10.3** | 12.1 | -10.9 |

Every step lighter takes from the resistance's chalk mark, which was 58 lighter than the first stones at full strength and 30 at
half (the table "Told apart" of the models' folder); on these it is about 49 and 25, worked out from the table above.
