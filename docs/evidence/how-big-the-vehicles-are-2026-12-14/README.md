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
