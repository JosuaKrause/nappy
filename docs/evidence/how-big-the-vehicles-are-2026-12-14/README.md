# How big the vehicles are

The modelled vehicles at three sizes on one street, all else the same: the size they have in the game, a quarter larger, and the
size at which somebody of the crowd fits in by the door and the seat (1.9 times). Nothing in the game changes.

## What is here

- `sized.py` renders one vehicle at one size, from the script that models it. The model grows and the line round it, the light
  and the people stay; no picture is ever enlarged. With `--vehicle measures` it writes `measures.json`.
- `render.sh` renders all of them at all sizes, or at the sizes in `SIZES`, and `keep.sh` copies the game's pictures of a render into
  `models/<size>/<vehicle>/`. `repair_van/` has a worker as big as the crowd, `repair_van_fits/` one the van has room for.
- `compose.py` stands them on a street across and one running up. `--sidewalk` and `--lane` are the widths of a sidewalk and of a lane
  in pixels, 64 and 32 by default, and everything finds its place from them.
- `measures.json` has each vehicle's measures at today's size, in pixels of the ground.

- `pictures/numbers.json` has the width, the length and the room around each vehicle at each size.

## The pictures

Every one is at the size on screen but the repair van's two, which are twice that. Every parked vehicle stands along its street, in
the direction its side of the road drives.

| Picture | What it shows |
|---|---|
| `three-sizes.png` | One piece of street: today's size, a quarter larger, true size |
| `street-today.png`, `street-25-percent-larger.png`, `street-true-size.png` | The two streets with every vehicle at one size: cars, police car and fire truck in the lanes, delivery van, repair van and ice cream truck at the curb, people beside doors and the truck's window |
| `repair-van-side-on.png`, `repair-van-end-on.png` | The repair van at the three sizes; above, the worker as big as the man beside the van, below, as big as the van has room for |
| `at-the-curb-half-the-sidewalk.png` | Delivery truck, ice cream truck and repair van a quarter larger: the truck takes half the sidewalk and the parent passes. The cars at today's size above, a quarter larger below |
| `at-the-curb-true-size.png` | The same three at their true size: nobody passes, the parent crosses. The cars as above |

## What they cannot show

- The parent is the hand-drawn mother the game had before #2311, not the modelled parents that are in the game now. The unmarked van, the moving van, the army truck, the crashed
  cars and the taxi are left out.
- The tiles are drawn flat, and the models are seen from 40 degrees above the ground, where a pixel of ground away from the viewer is 0.643 of one. So a
  vehicle on a street from west to east covers less of the sidewalk than the same vehicle on a street from south to north, and its
  height covers the sidewalk behind it.
- 1.9 is worked out and not measured on a person in a seat: a seated one of the crowd is about 22 pixels from seat to head, which takes
  1.85 times the car's inside, and a real car's roof is at 83 percent of a person's height, which takes 1.89.

## Make them again

From the root of the repository, with Blender 5.2 as `blender`. The ice cream truck and the repair van with its site are modelled on
other branches, so their folders are fetched first; `DIR` is a folder outside the repository.

```bash
git archive 44c0cfc125c2e5825df3dbec382a6011f42149ab docs/evidence/rosy-kestrel-ice-cream-van-2026-12-14 | tar -x
git archive e335d214f docs/evidence/quiet-bunny-sewer-repair-van-2026-12-14 | tar -x
here=docs/evidence/how-big-the-vehicles-are-2026-12-14
$here/render.sh DIR/renders
blender --background --factory-startup --python-exit-code 1 --python $here/sized.py -- --vehicle measures --out $here
tools/svg-preview.sh --scale 1 --out DIR/houses art/buildings/{wall,wall_base,roof,roof_edge_n,roof_edge_e,roof_edge_w,entrance_door}.svg
uv run python $here/compose.py --houses DIR/houses --out $here/pictures
```

At the size of today the car's nine pictures are the same pixels as the ones in `art/illustrated/svg-transfer/crowd/`.
