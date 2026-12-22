# Stone fronts for the public buildings

For the entry pebbly-sparrow, stone below and brick above, and entrances with a window (inbox #2631 in grassy-walrus): the
smooth stone of the lower floors, three entrances that belong to the window over them, heavy surrounds of windows and two
reliefs, as pictures of the fronts' family, `art/illustrated/house-fronts/`.

**Claim.** With any of the three entrances a public building has no bare wall between its door and the next floor's windows;
while it burns the stone stays whole round the fire;
the parts fit fronts four and five bays wide, on yellow, red and brown brick, with stone on no floor, on one and on two.

**Limits.** `sheet.py` puts the pictures together from the parts; none is a capture of a run, and no house of the game is
drawn from them. The bricks' colors and the choice of windows are the sheet's own. The photos are the eight cut-outs
`sheet.py` names with their boxes; the brands on the cooling machines in two of the photos are outside the boxes.

| Picture | What it shows |
|---|---|
| `mixes.png` | Today's front with the gap, and four public buildings A to D, each another mix, at the game's size |
| `mixes-large.png` | A to D twice as large |
| `on-three-bricks.png` | The entrances on two floors and four bays, on the three bricks |
| `burnt.png` | A to D after a fire |
| `burning.webp`, `burning.png` | A, B and C while they burn: one round of the fire at the game's size and speed (0.8 s), and its first picture twice as large |
| `faces.png` | The woman's head as it was at first, and two later ones, at the game's size, twice and four times as large |
| `beside-the-photos.webp` | Cut-outs of the photos in `docs/reference/`, each beside the same thing in the game's own pixels, enlarged |

**How far each stands out of the wall**, in units of the model, which are px on the ground (4 cm each). Today's portico has
its lowest step 4.6 out and its pediment 7.

| Part | On the sidewalk | Over it |
|---|---|---|
| `entrance_vase` | 4.4, its step | 7.2, the vase; the pediment 6.6 |
| `entrance_framed` | 4.4, its step and the pilasters' feet | 7.2, the hood |
| `entrance_face` | 4.4, its step | 13.2, the balcony, 91 units (3.6 m) up; under it the face, 12.5, over the arch |
| `base` | 4.7 | |
| the other parts | | at most 7 |

## Make them again

The models are `stone.py`, on the wall, light and camera of `azure-lynx-all-the-fronts-2026-12-19`. Made on the branch after
commit d7657582a9f050b6a570a7d8515ee7938220cac7, and the fire, the soot over the openings and the woman's head after
209685e8a2716318b8d09abe3d09d42589712f24 (`refs/pull/2642/head`), with Blender 5.2.5 LTS on the graphics card, 24 rays to a point. From the root of the
repository, with `docs/evidence/` in the checkout:

```bash
here=docs/evidence/pebbly-sparrow-stone-fronts-2026-12-22
blender --background --factory-startup --python-exit-code 1 --python $here/stone.py -- --out /tmp/stone --card
uv run python $here/sheet.py --stone /tmp/stone --burnt --beside --burning --out /tmp/sheets
```

`--beside` reads `docs/reference/`. The installed parts are what `tools/render-models.sh house-fronts` makes. A second
render of `stone.py` alone on the graphics card gave the same file for 27 of its 28 pictures and one pixel of the other
one step of 255 apart, which that tool counts as a renderer's noise.

**The fire** is `tools/render-models.sh front-fire`'s: `doorways.py` renders the three doorways with nothing where one looks in
and without the boards of the days after, and `fire.py` puts the simulated fire of the fronts (`loops.py` of
`crisp-toad-the-fire-in-the-new-fronts-2026-12-22`) into them and into the windows, with nothing of the plain window's frame. It is 88
pictures: eight windows' loops and three doorways'.

**The head in `faces.png`**: 1 is `entrance_face.png` at 209685e8a2716318b8d09abe3d09d42589712f24, 3 the installed one, and 2 the same model
with 0.26 for 0.58 in the blend that `face()` in `stone.py` gives her hair. `sheet.py --faces` takes the three folders.

`stone.py` writes `places_stone.json` too: where each part's ground point is on its picture and how many bays it takes.
