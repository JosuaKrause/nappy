# What stands and lies in a park, as the game's pictures

The hedge in two heights with its gatepost, the lamp, the beds, two fountains, the statue, the playground, the trees, the pond, and the
gravel of a wide round and of a way in, for the parks the player said yes to ("parks look good. long parks look good, too. ponds are fine,
too", inbox #2672 in round-heron).

**Claim.** Each is a model at 25 px a metre under the camera and the light of the street's things, and each picture is what the model
gives. New here are the hedge 32 px deep, the larger fountain, the pond, both fountains' moving water, and the two kinds of gravel; the rest is
modelled in `docs/evidence/sandy-penguin-the-streets-furniture-2026-12-19/` and unchanged.

Made on the tree of main at af67463d0bbd9adc86d218f8cc600f6ebae633ed with the scripts and pictures this folder came with.

**Limits.** The sheets and the clip are put together from the installed pictures by `sheet.py` and are no capture of the game, which draws
none of them yet. Where things stand in them is picked by hand.

| File | What it shows |
|---|---|
| `garden.png`, `garden-twice.png` | A hedged garden: the larger fountain in the wide round, two ways in, the pond. The game's size, and twice as large |
| `things.png`, `things-twice.png` | Every thing on lawn and the same on gravel, both hedges as pieces that join; today's fountain, statue, swings and tree at the right |
| `four-blocks.png`, `four-blocks-twice.png` | The hedge round a park of four blocks, closed on every tile: 32 px in the blocks, and between them the 40 and 44 px wide and 36 and 48 px high tiles of the street the park took in. A way in of another width on each side: 128 px on the north, 132 on the east, 80 on the south, 96 on the west, each filled from post to post |
| `four-blocks.json` | The tiles that picture is laid on, from a city the game generates (seed 8), as `tests/probes/park_rim_tiles.gd` prints them |
| `water-moving.webp` | Seven seconds of the fountain and the pond, twice as large, each picture 110 ms; a breath of wind takes 0.9 s and comes again at its place after 3.7 s |

## How the new ones are built

- **The hedge** is the furniture's, built to a tile 32 px deep in place of 24: the same leaves, heights and gateposts. A piece ends with its
  tile to the north and south. A piece for a longer tile is two of those laid over each other, the half of each on its own side, so that
  its ends are the ones every other piece has.
- **The larger fountain** is 4.8 m across and 3.7 m high with its jet: a basin on a step, a baluster, two bowls. The furniture's is 2.56 m across.
- **The fountains' water** is one still picture in the game today and one in the furniture. Here both have six pictures that go round:
  streams that thicken as a gush passes, foam where they land, rings that run outward, drops off the jet.
- **The pond** is 10.7 by 9.6 m of water, 16 cm under the lawn, in a rim of uneven stones, with shallows along the shore. Its surface is a
  mirror over that ground: what is seen on it is the sky's clouds and the reeds, mirrored by slow swells. A breath of wind is a patch of
  short waves that rises and dies away in eight pictures; there are seven places for one. The reeds are pictures of their own, since they
  stand up before whoever is north of them.
- **The gravel** is the ground's own, with its worn edge (`make_paths.py` of `sandy-penguin-the-ground-in-the-game-2026-12-22`). A
  way in is one strip rendered with and without its path, cut into two ends, a middle that repeats, and the path.

## Make them again

With Blender 5.2 as `blender`, from the root of the repository:

```bash
tools/render-models.sh --check park-things     # --check compares; without it the pictures are installed and baked
tools/svg-preview.sh --scale 1 --out TODAY art/props/{fountain,statue,swing_frame,tree_a}.svg
uv run python docs/evidence/sandy-penguin-the-parks-things-as-pictures-2026-12-22/sheet.py --today TODAY --out DIR
```

`models.py` has the new models, `render.py` renders all but the gravel and every shadow, `gravel.py` the gravel, and `family.py` cuts the
game's files; its header lists what each is.
