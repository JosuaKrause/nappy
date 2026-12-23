# The fire behind the bars of a ground floor, with the bars flat

For the record `docs/decisions/2026-12-23-quiet-koala-quiet-pelican.md` (inbox #2702).

**Claim.** The loops of a burning ground floor's barred window lay the burnt window's grille, which stands flat before
the wall, its two middle bars bent by the heat. Nothing else in the fire changed: of the pictures of `art/illustrated/front-fire/`, only
`window_barred_*` and `window_open_barred_*` differ, and only inside the barred window.

**Limits.** At the game's size the change is slight: between the two captures a color moves by at most 41 of 255, at the
foot of the grille and along the two bent bars in the middle. The captures are of one house, one day and one frame of the
loop, on seed 11. The loops for a barred window in a public building's stone (`window_open_barred_*`) are in neither
capture, whose house has no stone.

| File | What it is |
|---|---|
| `barred-windows.png` | The two ground-floor windows beside the door, four times as large: burning before and now, what changed marked in green, and burnt on the day after |
| `before.png`, `now.png` | The captures of the burning house, with the loops of the source commit and with the new ones |
| `burnt.png` | The same house burnt. It shows the windows' own pictures, which this change does not touch |
| `fire.json`, `burnt.json` | The scene recipes of the captures |
| `burn_rig.gd` | The script that stands the house burnt for `burnt.png`, run as an autoload for that capture alone |
| `drawings/` | The two drawings of a burnt front at a tile a bay that `drawn.py` and `parts.py` of `burning-building-fire-2026-12-14` draw over, byte for byte those that were in `art/buildings/`; `tools/render_models.py` hands them to the two scripts |
| `sheet.py` | Makes `barred-windows.png` from the three captures |

**Where it comes from.** The model, the recipes' game and the pictures of before are those of commit
`cca8ed4fa80f0408443b921a2246e1a639e515c9`. The new loops are rendered by the family's row of `tools/render_models.py`
with Blender 5.2.5 and four threads, the openings on the graphics card:

    tools/render-models.sh front-fire
    tools/render-models.sh --check front-fire burning-building

The captures, after `tools/check.sh`, which imports the freshly baked pages (`tools/render-models.sh` bakes them and
does not import them, and a capture taken without the import shows the old loops):

    tools/shot.sh OUT/now.png 2.5 --recipe FOLDER/fire.json --recipe-mode scripted --invincible --no-title --no-focus-pause --player-view
    tools/shot.sh OUT/burnt.png 2.5 --recipe FOLDER/burnt.json --recipe-mode scripted --invincible --no-title --no-focus-pause --player-view

`OUT` and `FOLDER` being full paths, `FOLDER` this folder. For `burnt.png`, the checkout's `override.cfg` has for that
one run an `[autoload]` section with `BurnRig="*FOLDER/burn_rig.gd"`. The sheet:

    uv run --with pillow python docs/evidence/quiet-koala-fire-flat-bars-2026-12-23/sheet.py
