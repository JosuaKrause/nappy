# Stone fronts for the public buildings

For the entry pebbly-sparrow, stone below and brick above, and entrances with a window (inbox #2631 in grassy-walrus): the
smooth stone of the lower floors, three entrances that belong to the window over them, heavy surrounds of windows and two
reliefs, each big and small, as pictures of the fronts' family, `art/illustrated/house-fronts/`.

**Claim.** With any of the three entrances a public building has no bare wall between its door and the next floor's windows;
while it burns the stone stays whole round the fire;
the parts fit fronts four and five bays wide, on yellow, red and brown brick, with stone on no floor, on one and on two.

**Limits.** `sheet.py` puts the pictures together from the parts; none is a capture of a run, and no house of the game is
drawn from them. The bricks' colors and the choice of windows are the sheet's own. The photos are the cut-outs
`sheet.py` names with their boxes; the brands on the cooling machines in two of the photos are outside the boxes.

| Picture | What it shows |
|---|---|
| `mixes.png` | Today's front with the gap, and four public buildings A to D, each another mix, at the game's size. A has stone on two floors, the rare one; the rule is one |
| `mixes-large.png` | A to D twice as large |
| `on-three-bricks.png` | The entrances on two floors and four bays, on the three bricks |
| `burnt.png` | A to D after a fire |
| `burning.webp`, `burning.png` | A, B and C while they burn: one round of the fire at the game's size and speed (0.8 s), and its first picture twice as large |
| `faces.png` | The woman's head as it was at first, and two later ones, at the game's size, twice and four times as large |
| `small-and-big.png` | The two small reliefs beside their photo and the big ones, three times as large; all four on smooth stone and on the three bricks, whole and burnt; two buildings with the small ones at the game's size and twice as large |
| `beside-the-photos.webp` | Cut-outs of the photos in `docs/reference/`, each beside the same thing in the game's own pixels, enlarged |

**How large the small ones are.** Both carvings are on one house, photographed within a minute, so its windows and its
courses of stone are the measure. `measure.py` lays the wall of a photo flat by the four corners of a window and reads the rest
in that window's width and height.

| | In the photos | On a window of the game (26 by 33 px) | Small | Big |
|---|---|---|---|---|
| The winged figure's ring | 0.77 of a window wide, 0.59 of it high, three courses | 20 by 20 px | 22 by 22 | 42 by 43 |
| The horns' panel | two courses wide, one and a third high: about half a window wide, 0.27 of it high | 14 by 9 px | 22 by 13 | 48 by 35 |

The steeper photo of the ring says 0.61 for its height and 0.99 for its width. The width is not used: a round ring 0.99 by
0.61 would make the window three fifths higher than wide, and the photo from the front, where 0.77 by 0.59 makes it a third
higher, shows that it is not. The horns' width is read off the courses alone, since no window is whole in their photo. At 18 by 10 px the
two horns look like one bow, and 22 by 13 is the smallest that showed two horns with fruit; the ring was made at 20, 22 and 24 px,
and at 22 her wing, robe and lyre stand apart.

**Where they are in the photos.** The ring is in the wall between two windows, its middle at theirs, right under the
balustrade (`facade-stone-below-brick-above-01`, `ornament-roundel-relief-01`). The horns are over an opening, one course
above its head, with smooth stone above them (`ornament-cornucopia-relief-01`). In the game they stand over a window and never
over an entrance, the player's correction: on smooth stone right over the lintel, on brick on the band, under the next window's sill.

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
uv run python $here/sheet.py --stone /tmp/stone --burnt --beside --burning --small --out /tmp/sheets
uv run --with numpy==2.3.5 python $here/measure.py
```

`--beside` reads `docs/reference/`. The installed parts are what `tools/render-models.sh house-fronts` makes. A second
render of `stone.py` alone on the graphics card gave the same file for 31 of its 32 pictures and one pixel of the other
one step of 255 apart, which that tool counts as a renderer's noise.

**The fire** is `tools/render-models.sh front-fire`'s: `doorways.py` renders the three doorways with nothing where one looks in
and without the boards of the days after, and `fire.py` puts the simulated fire of the fronts (`loops.py` of
`crisp-toad-the-fire-in-the-new-fronts-2026-12-22`) into them and into the windows, with nothing of the plain window's frame. It is 88
pictures: eight windows' loops and three doorways'.

**The head in `faces.png`**: 1 is `entrance_face.png` at 209685e8a2716318b8d09abe3d09d42589712f24, 2 the installed one, and 3 the same model
with 0.58 for 0.26 in the blend that `face()` in `stone.py` gives her hair. `sheet.py --faces` takes the three folders.

`stone.py` writes `places_stone.json` too: where each part's ground point is on its picture and how many bays it takes.
