# Stone fronts for the public buildings

For the entry pebbly-sparrow, stone below and brick above, and entrances with a window (inbox #2631 in grassy-walrus): the
smooth stone of the lower floors, three entrances that belong to the window over them, heavy surrounds of windows and two
reliefs, as pictures of the fronts' family, `art/illustrated/house-fronts/`.

**Claim.** With any of the three entrances a public building has no bare wall between its door and the next floor's windows;
the parts fit fronts four and five bays wide, on yellow, red and brown brick, with stone on no floor, on one and on two.

**Limits.** `sheet.py` puts the pictures together from the parts; none is a capture of a run, and no house of the game is
drawn from them. The bricks' colors and the choice of windows are the sheet's own.

| Picture | What it shows |
|---|---|
| `mixes.png` | Today's front with the gap, and four public buildings A to D, each another mix, at the game's size |
| `mixes-large.png` | A to D twice as large |
| `on-three-bricks.png` | The entrances on two floors and four bays, on the three bricks |
| `burnt.png` | A to D after a fire |

**How far each stands out of the wall**, in units of the model, which are px on the ground (4 cm each). Today's portico has
its lowest step 4.6 out and its pediment 7.

| Part | On the sidewalk | Over it |
|---|---|---|
| `entrance_vase` | 4.4, its step | 7.2, the vase; the pediment 6.6 |
| `entrance_framed` | 4.4, its step and the pilasters' feet | 7.2, the hood |
| `entrance_face` | 4.4, its step | 13.2, the balcony, 91 units (3.6 m) up; under it the face, 12, over the arch |
| `base` | 4.7 | |
| the other parts | | at most 7 |

## Make them again

The models are `stone.py`, on the wall, light and camera of `azure-lynx-all-the-fronts-2026-12-19`. Made on the branch after
commit d7657582a9f050b6a570a7d8515ee7938220cac7, with Blender 5.2.5 LTS on the graphics card, 24 rays to a point. From the root of the
repository, with `docs/evidence/` in the checkout:

```bash
here=docs/evidence/pebbly-sparrow-stone-fronts-2026-12-22
blender --background --factory-startup --python-exit-code 1 --python $here/stone.py -- --out /tmp/stone --card
uv run python $here/sheet.py --stone /tmp/stone --burnt --out /tmp/sheets
```

`stone.py` writes `places_stone.json` too: where each part's ground point is on its picture and how many bays it takes.
