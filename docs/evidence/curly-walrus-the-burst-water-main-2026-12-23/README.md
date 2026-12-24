# The burst water main, designed from scratch

For the queue entry curly-walrus, step 4. The player on the picture in the game today: "for the water main don't use the previous graphic as
reference. start from scratch" (inbox #2763). So neither that picture nor any model or note made from it was opened for this one. Nothing in
the game changes here.

**What it shows.** Two designs, each filling its street from house wall to house wall, on the road and on both sidewalks, and on a street
running across the lower sidewalk down to the wall under the roof of the house below.

- **Water main A, sunk in.** The ground is washed out from wall to wall. The asphalt lies in the hole in tilted sheets, the slabs of both
  sidewalks and their curbs have slid after it, and brown water wells up and runs off over everything.
- **Water main B, still bursting.** The road is torn open along a seam from house to house, its edges heaved up, and water shoots out.

**Limits.** The street, the houses, her and the light are the running game's; the pictures are laid into it by a probe and nothing collides
with them. Day 1, daylight, seed 4242. The drawn street trees, the cars and the people are taken off the streets for the captures.

## What it is made from

Looked at and not kept: news photographs of breaks in Brooklyn and Baltimore streets and in Melbourne, and photographs of burst mains on
Wikimedia Commons. Taken from them:

- The asphalt does not crumble. It breaks into sheets as wide as a person is tall, 20 cm thick, gray above and black at the broken edge, which
  tilt into the hole or stand up over it (Brooklyn, Baltimore).
- The water stands level with the road and wells up in low boils. Deep it is dark olive brown and mirrors the sky in patches (Baltimore).
- Shallow it is the color of sand, the road's markings show through it, and it ends in a thin pale line (Melbourne).
- It runs far along the gutter and less far over the crown of the road, and leaves stones and lumps of asphalt.
- A jet is a white rope at its foot and torn to drops where it falls back (Commons).
- Cones stand where the water ends, set out by hand and not in a row.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
b44a02936aadaa722bf8a7051d7742a4e9d73cb6.

```bash
here=docs/evidence/curly-walrus-the-burst-water-main-2026-12-23
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/render.py -- --out DIR/pictures --card
cp $here/shots.gd tests/probes/shots.gd  # taken away again afterwards
SHOTS=DIR/shots PICTURES=DIR/pictures CLIP=24 godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/shots.gd
uv run python $here/sheets.py stills --shots DIR/shots --out $here
uv run python $here/sheets.py clips --shots DIR/shots --out $here
```

`breaks.py` has the two designs, `flow.py` how the water runs and what color it has where. `pieces.py` is the file of that name of the
dug-up sidewalk, unchanged, for its cone and its stones. `--card` renders on the graphics card, as these were.
