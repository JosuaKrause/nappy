# A house door boarded up, for sheets to hang on (polite-moose, 2026-12-22)

**Claim.** The four doors a house or a workshop has, each boarded up from its sill to right under the glass over it, read
as given up beside the same door in use, and hold one sheet or two over each other on their boards. The player: "you can
place posters on boarded up windows / doors" (inbox #2651). `doors.png` shows, from the top, each door in use, boarded
up, with one sheet and with two; the last column is a ground floor's window in use, boarded up and with its one sheet,
its boards being 25 px wide and 33 high, which is no room for two. On the left the game's own size, on the right four
times enlarged in hard pixels.

**Limits.** The sheet is put together from the game's pictures on a flat color, not taken in the game. The bells and the
lamp beside a door stay. The sheets' places on it are `CityKit.boarded_door()`'s and `CityKit.two_high()`'s, copied into
`sheet.py`.

**Where.** The commit that adds this folder, on top of 38200f017d4395522ca57eeac4e28e90953d0900. The doors are the models of
`azure-lynx-all-the-fronts-2026-12-19`, their lamps put out as in `sandy-penguin-the-fronts-as-pictures-2026-12-22`.

**How.** `tools/render-models.sh house-fronts` renders the whole family, these four with `boarded.py`; alone, and then
the sheet:

    blender --background --factory-startup --threads 8 --python-exit-code 1 \
        --python docs/evidence/polite-moose-boarded-house-doors-2026-12-22/boarded.py -- --out DIR --card
    uv run --with pillow python docs/evidence/polite-moose-boarded-house-doors-2026-12-22/sheet.py --doors DIR --out FILE
