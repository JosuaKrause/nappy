# Carved stone on the public buildings

For the record `docs/decisions/2026-12-14-sandy-penguin-sandy-bunny.md` (inbox #2616): what fills the wall over a public building's
portico, and the heads, the lions, the gargoyles and the notched edge at its ledge, as 37 pictures of the fronts' family,
`art/illustrated/house-fronts/`.

**Claim.** A public building of one, two or three floors has no bare wall over its portico, can be told from a house at the
game's size, and differs from the next public building, in three sets of parts.

**Limits.** `sheet.py` puts the pictures together from the parts; none is a capture of a run, and no house of the game is drawn
from them. The bricks' colors and the choice of windows are the sheet's own. The first sheets
(`first-sets*.png`) are what the player said yes to; their gargoyles hang under the ledge with wings, and were changed after.

| Picture | What it shows |
|---|---|
| `public-buildings.png` | Today's front and the three sets, A, B and C, on one, two and three floors, at the game's size |
| `public-buildings-heads-large.png`, `-castle-large.png`, `-lions-large.png` | A, B and C twice as large |
| `side-by-side.png` | Today and the three sets on three floors |
| `plate-or-brick.png` | The reliefs on a framed plate and straight on the brick, at the game's size and twice as large |
| `on-three-bricks.png` | The reliefs straight on yellow, red and brown brick |
| `notched-all-round.png`, `-large.png` | Buildings of set B with the notched edge round the whole roof |
| `burnt.png` | The three sets after a fire |
| `first-sets.png` and `first-sets-*-large.png` | The sheets first shown |

**The photographs** (`docs/reference/`): `facade-art-deco-heads-01.jpg` (heads, ox skull, garlands, wheels),
`facade-art-deco-parapet-carvings-01.jpg` and `rooftop-eagle-parapet-01.jpg` (eagle, upright panels),
`facade-terracotta-cornice-01.jpg` (lions, wreaths, leaves). The notched edge and the gargoyles are after none of them.

## Make them again

The models are `carved.py`, on the fronts' wall, light and camera in `azure-lynx-all-the-fronts-2026-12-19`. Made on the branch
after commit 009e268b2432b9adf78d94dc1fec46e890edcecb, with Blender 5.2.5 LTS on the graphics card, 24 rays to a point, about 7 minutes. From the
root of the repository, with `docs/evidence/` in the checkout:

```bash
tools/render-models.sh house-fronts     # renders the whole family, installs and bakes it
here=docs/evidence/sandy-penguin-carved-stone-on-public-buildings-2026-12-22
blender --background --factory-startup --python-exit-code 1 --python $here/carved.py -- --out /tmp/carved --card   # these alone
uv run python $here/sheet.py --burnt --out /tmp/sheets
```

`carved.py` writes `places_carved.json` too, where each part's ground point is on its picture and how many bays it takes, which
`tests/test_city_kit.gd` holds the game's table to. `sheet.py` prints how many pictures a front of five and of seven bays is.
