# Carved stone on the public buildings

For the record `docs/decisions/2026-12-22-plaid-toad.md` (inbox #2616 in merry-alpaca, inbox #2624 in silver-goose, inbox #2631, inbox #2636): what fills the wall over a public building's
portico, and the heads, the lions, the crouched eagles and the notched edge at its ledge, as 33 pictures of the fronts' family,
`art/illustrated/house-fronts/`.

**Claim.** A public building of one, two or three floors has no bare wall over its portico, can be told from a house at the
game's size, and differs from the next public building, in three sets of parts.

**Limits.** `sheet.py` puts the pictures together from the parts; none is a capture of a run, and no house of the game is drawn
from them. The bricks' colors and the choice of windows are the sheet's own. The first sheets
(`first-sets*.png`) are what the player said yes to; their gargoyles hang under the ledge with wings. The eagles and the stepped notches are
after that yes, from the photographs. `plate-or-brick-2.png` and `crouched-eagles-before-and-now.png` are what the player
picked from, with the base plate that is no longer there and with both eagles turned to the west. They and the pictures on
them are of commit 65d0bf7ad9899ad09795b02d48ed851a0898d80d, whose `sheet.py` makes them.

| Picture | What it shows |
|---|---|
| `eagles-outward-3.png` | Set B with its crouched eagles looking outward, at the game's size and three times as large, on five bays, and on three with one eagle |
| `crouched-eagles-before-and-now.png` | The two photographs, and set B's beasts and notches before and after them, at the game's size and three times as large |
| `public-buildings-3.png` | Today's front and the three sets, A, B and C, on one, two and three floors, at the game's size |
| `public-buildings-heads-large-3.png`, `-castle-large-3.png`, `-lions-large-3.png` | A, B and C twice as large |
| `side-by-side-3.png` | Today and the three sets on three floors |
| `plate-or-brick-2.png` | The reliefs on a framed plate and straight on the brick, at the game's size and twice as large |
| `on-three-bricks-3.png` | The reliefs straight on yellow, red and brown brick |
| `notched-all-round-3.png`, `notched-all-round-large-3.png` | Buildings of set B with the notched edge round the whole roof |
| `burnt-3.png` | The three sets after a fire |
| `first-sets.png` and `first-sets-*-large.png` | The sheets first shown |

**The photographs** (`docs/reference/`): `facade-art-deco-heads-01.jpg` (heads, ox skull, garlands, wheels),
`rooftop-eagle-parapet-01.jpg` (a stone eagle crouched on a parapet's corner) and `facade-art-deco-parapet-carvings-01.jpg`
(another under the giant heads, and the notched parapet: blocks with sloped covers and
carved panels between them),
`facade-terracotta-cornice-01.jpg` (lions, wreaths, leaves).

## Make them again

The models are `carved.py`, on the fronts' wall, light and camera in `azure-lynx-all-the-fronts-2026-12-19`. Made on the branch
after commit 65d0bf7ad9899ad09795b02d48ed851a0898d80d, with Blender 5.2.5 LTS on the graphics card, 24 rays to a point, about 6 minutes. From the
root of the repository, with `docs/evidence/` in the checkout:

```bash
tools/render-models.sh house-fronts     # renders the whole family, installs and bakes it
here=docs/evidence/sandy-penguin-carved-stone-on-public-buildings-2026-12-22
blender --background --factory-startup --python-exit-code 1 --python $here/carved.py -- --out /tmp/carved --card   # these alone
uv run python $here/sheet.py --burnt --out /tmp/sheets
```

**The eastern eagle against the western one flipped**: 575 of 2720 pixels differ, by 48 of 255 at most (burnt 530, by 32).
The light stands straight before a front, so the two are near each other; the eastern one is rendered all the same.

`carved.py` writes `places_carved.json` too, where each part's ground point is on its picture and how many bays it takes, which
`tests/test_city_kit.gd` holds the game's table to. `sheet.py` prints how many pictures a front of five and of seven bays is.
