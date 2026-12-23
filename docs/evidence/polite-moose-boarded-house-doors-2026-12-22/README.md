# A house door boarded up, for sheets to hang on (polite-moose, 2026-12-22)

**Claim.** The four doors a house or a workshop has, each boarded up from its sill to right under the glass over it, read
as given up beside the same door in use, and hold one sheet on their boards, as high as on the wall beside them. The player: "you can
place posters on boarded up windows / doors" (inbox #2651 in crisp-panda). `doors.png` shows, from the top, each door in use, boarded
up and with its sheet; the last column is a ground floor's window in use, boarded up over its bars and with its sheet. On the left the game's own size, on the right four
times enlarged in hard pixels.

**Limits.** The sheet is put together from the game's pictures on a flat color, not taken in the game. The bells and the
lamp beside a door stay. The sheet's place on a door is `CityKit.boarded_door()`'s, copied into `sheet.py`.

**Where.** The commit that adds this folder, on top of 38200f017d4395522ca57eeac4e28e90953d0900. The doors are the models of
`azure-lynx-all-the-fronts-2026-12-19`, their lamps put out as in `sandy-penguin-the-fronts-as-pictures-2026-12-22`.

**How.** `tools/render-models.sh house-fronts` renders the whole family, these four with `boarded.py`; alone, and then
the sheet:

    blender --background --factory-startup --threads 8 --python-exit-code 1 \
        --python docs/evidence/polite-moose-boarded-house-doors-2026-12-22/boarded.py -- --out DIR --card
    uv run --with pillow python docs/evidence/polite-moose-boarded-house-doors-2026-12-22/sheet.py --doors DIR --out FILE
