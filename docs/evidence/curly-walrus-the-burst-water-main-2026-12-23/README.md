# The burst water main, designed from scratch

For the queue entry curly-walrus, step 4. The player on the picture in the game today: "for the water main don't use the previous graphic as
reference. start from scratch" (inbox #2763). So neither that picture nor any model or note made from it was opened for this one. Nothing in
the game changes here.

**What it shows.** Two designs, each filling its street from house wall to house wall, on the road and on both sidewalks, and on a street
running across the lower sidewalk down to the wall under the roof of the house below.

- **Water main B, still bursting: the one the player took** ("it is better than what is currently in the game", "it can go in for now"). The
  road is torn open along a seam from house to house, its edges heaved up, and water shoots out of the seam and runs off toward one end of
  the street. It is there for a street running across, for one running up, and for a pedestrian street of each kind, where the same thing
  stands in light paving with no road and no curb.
- **Water main A, sunk in: not taken.** The ground is washed out from wall to wall, asphalt and slabs have slid into the hole, and brown
  water wells up. Its still and its script stay here, on a street running across.

| Picture | What it shows |
|---|---|
| `water-main-{a,b}-street-across.webp` | Both designs as the player first saw them, before the water of B ran toward one end |
| `water-main-b-street-up.webp`, `water-main-b-pedestrian-street-{across,up}.webp` | B as a still on the other streets |
| `water-main-b-moving-*.webp` | B moving, 24 pictures of 50 ms, as large as on the screen |
| `pictures/` | B at the game's size: each picture of the loop, its long shadow, and in `things.json` the middle of the street on both |

**Limits.** The street, the houses, her and the light are the running game's; the pictures are laid into it by a probe and nothing collides
with them. Day 1, daylight, seed 4242. The drawn street trees, the cars and the people are taken off the streets for the captures. The
loops were looked at in pictures and compared across their seam, not on a phone. Beside the shore the river stands still in the clip. Under the shadow of a house the pictures are as bright as in
the open, as every other thing that lies on a sidewalk. A second pass over the water is to follow footage from the player.

## What it is made from

Looked at and not kept: news photographs of breaks in streets of Brooklyn and Baltimore, and photographs of burst mains on Wikimedia
Commons, one of them of a flooded crossing in Melbourne. No footage was looked at. Taken from them:

- The asphalt does not crumble. It breaks into sheets as wide as a person is tall, 20 cm thick, gray above and black at the broken edge, which
  tilt into the hole or stand up over it (Brooklyn, Baltimore).
- The water stands level with the road and wells up in low boils. Deep it is dark olive brown and mirrors the sky in patches (Baltimore).
- Shallow it is the color of sand, the road's markings show through it, and it ends in a thin pale line (Melbourne).
- It runs far along the gutter and less far over the crown of the road, and leaves stones and lumps of asphalt.
- A jet is a white rope at its foot and torn to drops where it falls back (Commons).
- Cones stand where the water ends, set out by hand and not in a row.

## The ground it covers

In pixels of the game along the street, from the middle of the thing, by `measure.py`. On a street running across they count from left to
right, on one running up from above to below. Across the street it reaches from wall to wall everywhere: 240 pixels on a street running
across, the last 16 of them under the roof below, and 288 on one running up.

| Street | Where | Broken ground | Water one cannot see through | All water | Cones |
|---|---|---|---|---|---|
| Across | upper sidewalk | -50 to 46 | -31 to 79 | -54 to 100 | -59 to 73 |
| | road | -58 to 56 | -52 to 140 | -76 to 177 | -61 to 130 |
| | lower sidewalk | -42 to 47 | -31 to 95 | -55 to 117 | -65 to 99 |
| Up | left sidewalk | -39 to 38 | -85 to 30 | -105 to 44 | -106 to 48 |
| | road | -43 to 46 | -125 to 49 | -144 to 62 | -110 to 49 |
| | right sidewalk | -34 to 35 | -72 to 30 | -91 to 46 | -70 to 49 |
| Pedestrian, across | widest | -49 to 48 | -33 to 105 | -57 to 127 | -67 to 128 |
| Pedestrian, up | widest | -43 to 39 | -89 to 31 | -105 to 48 | -106 to 50 |

**Proposed for the body:** the broken ground and the water one cannot see through on the sidewalks, as one rectangle from wall to wall: -58
to 95 on a street running across and -85 to 46 on one running up. The broken ground alone, -58 to 56 and -43 to 46, shuts the street too, and
lets her walk into the brown water as far as the slabs.

## The pictures

All pictures of a loop share one canvas. The shadow beside the water is one picture for the whole loop and leaves out the drops; what falls on
the water is in the pictures. On a street running across the thing is sorted at the lower wall, 118 pixels below the middle of the street,
and on one running up at 24. The pictures of the street running across are those the player saw; a render of them made again differs in the
grain of the light and in nothing one sees.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
b44a02936aadaa722bf8a7051d7742a4e9d73cb6.

```bash
here=docs/evidence/curly-walrus-the-burst-water-main-2026-12-23
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/render.py -- --out DIR/pictures --card
blender --background --factory-startup --python-exit-code 1 --python $here/measure.py
cp $here/shots.gd tests/probes/shots.gd  # taken away again afterwards
SHOTS=DIR/shots PICTURES=DIR/pictures CLIP=24 godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/shots.gd
uv run python $here/sheets.py stills --shots DIR/shots --out $here
uv run python $here/sheets.py clips --shots DIR/shots --out $here
```

`breaks.py` has the two designs, `flow.py` how the water runs and what color it has where. `pieces.py` is the file of that name of the
dug-up sidewalk, unchanged, for its cone and its stones. `--card` renders on the graphics card, as these were.
`--only NAME` renders one of them.
