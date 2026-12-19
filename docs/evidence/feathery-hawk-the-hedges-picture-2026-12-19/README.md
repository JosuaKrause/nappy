# Where a park's hedge is open

Pictures for the queue entry `docs/todo/2026-12-19-feathery-hawk/`: a park with a hedge round it that she cannot walk through, open at two places
alone (inbox #2388). The player chooses from them where those two places are. Nothing in the game changes.

**The question:** should some parks have a hedge she cannot walk through, with only two ways in? If so, A or B? The third answer is a park
with no such hedge, open all round as today; it has no picture.

| Picture | What it shows |
|---|---|
| `sheet.png` | All five, under a few words each |
| `a-1-whole.png` | **A, the middle of two sides that meet**: the whole block |
| `b-1-whole.png` | **B, two opposite corners**: the whole block |
| `a-2-arrives.png` | A, one screen: she comes from the west to the park's corner. The yellow on the curbs, which marks the streets of her way, goes on beside the hedge to the opening, 4 tiles ahead and in view |
| `b-2-arrives.png` | B, the same: the yellow ends where the crossing begins, and the opening is at the corner in front of her |
| `c-closed-corner.png` | One screen, the worst place in either: hedge both ways and no opening in view. A has one such corner, B has two. Drawn with A's park |

The five panels are as large as on the screen, two pixels to each of the game's. The sheet has them at the same size in 256 colors.

**Claim.** This is how big the two parks, their openings and her way to them are on one screen, and how a hedge of that height looks from the
game's camera. **Limits.** The pictures are put together and not captured from a run. They say nothing about how the way round feels.

## What is modelled, and its size

- **The hedge** takes one tile of the park's edge: 32 pixels on the east and west sides, 24 on the north and south ones. It is 30 units or
  1.2 m high and shows 23 pixels of that. Its top is level and lit, its side is dark, it throws a shadow, and some thousands of leaves are
  laid over a solid body, each about 5 pixels long.
- **An opening** is two tiles: 64 pixels in a north or south side and 48 in an east or west one. At a corner it is the corner tile and the
  next one along each side. She needs 28.
- **Stone gateposts**, higher than the hedge, stand at its ends beside an opening. **Gravel paths** run from the openings to the round bed,
  as wide as the opening there and about 40 pixels further in, with a row of dark stones where they leave the sidewalk.
- **The lawn, the low stone round it and the bed** are modelled here too, in the colors of the modelled ground.
- **The park is 320 by 320.** The streets have the sizes the player chose (inbox #2425 and #2427): sidewalks of 80 and a road of 128 where
  one runs up the screen, 72 and 96 where it runs across.

From other folders: the streets' ground, drawn out to those sizes; her, the walkers, the trees, the house and the bench.

## What looks weak

- **An opening in an east or west side is hard to see.** It is 48 deep; the hedge south of it stands up
  before it and hides a quarter, and the gatepost there hides more. An opening of three tiles, 72, would show about as much as the one to
  the north. B's openings do not have this trouble.
- **The hedge on the north side hides the last 19 pixels of the sidewalk behind it**, so the legs of somebody who walks close to it are
  behind it.
- **In B the closed corner is only just closed.** This park is half a screen wide: as she steps off the crossing the next gatepost is at the
  edge of the view, and 16 pixels further the opening begins to show. In A no opening is in view from the middle of its closed corner;
  the east one shows in the upper right of the view once she is within 32 pixels of the hedge's corner.
- The yellow on the curbs is as faint as the game has it, and in the sheet made small it is hardly seen.
- The slabs of the sidewalks are the 64 pixel ones drawn out to 80 and 72, so a few joints are soft.
- One stretch of hedge looks like the next; no branch or bare place breaks it.

## Choices nobody asked for

- The yellow lies on both curbs of the street beside the park, as on every street of her way, and ends at the far side of the opening.
- The hedge is 1.2 m high, so that one sees the lawn over it and she is seen over it.
- The bench beside A's path that runs north and south. B has none, since the benches face a path that runs up and down the screen.
- The same four trees in both parks, two walkers, and the openings to the north and east in A, north-west and south-east in B.
- The steel plates the modelled ground has in some sidewalks are left out, since one lay half under the hedge.

## Make them again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made from `main` at
d24b86fb88cb5acca0c144a2ef626c035786130b and the ground from a09b67948439167e75b9d21fbd4bdd4375fd849f of `refs/pull/2410/head`. The streets
follow `chosen.py` and `wider.py` at f791aec5326abc44aa3e4f9abe6b5d76da8044bf of `refs/pull/2422/head`.

```bash
here=docs/evidence/feathery-hawk-the-hedges-picture-2026-12-19
ground=docs/evidence/sandy-penguin-the-ground-2026-12-19
git fetch origin refs/pull/2410/head
git archive a09b67948439167e75b9d21fbd4bdd4375fd849f $ground | tar -x -C DIR
git archive d24b86fb88cb5acca0c144a2ef626c035786130b docs/evidence/azure-lynx-all-the-fronts-2026-12-19 \
  docs/evidence/azure-lynx-one-shop-one-door-2026-12-15 | tar -x -C DIR
blender --background --factory-startup --threads 8 --python-exit-code 1 --python $here/park.py -- \
  --ground DIR/$ground --out $here/renders --card
uv run python $here/panels.py --ground DIR/$ground
```

`--card` renders on the graphics card, as the files in `renders/` were. A second run gave the same files but for
one pixel of `renders/a_rest.png`, which was off by 1 of 255.
