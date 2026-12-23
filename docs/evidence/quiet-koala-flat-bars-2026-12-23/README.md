# The bars of a ground floor stand flat

For the record `docs/decisions/2026-12-23-quiet-koala.md` (inbox #2702).

**Claim.** The grille of a ground floor's window stands flat before the wall, so its shadow is straight, and its bars and rails
are on the rows of the picture they were on when the grille's foot bellied out.

**Limits.** The sheet is put together from the pictures and is no capture of a run: no house of the game is drawn from them. It
shows three of the 62 barred windows of `art/illustrated/house-fronts/`.

| Picture | What it shows |
|---|---|
| `flat-bars.png` | A lit kitchen, closed shutters and a burnt window, before and now, on two colors of brick, at the game's size and six times as large. Look at the shadow at the left of the bars |

**Where it comes from.** The pictures of now are those of commit `9aa4080a4555f71547a343e259dd28b604f110c1`, which has the
model and the windows rendered from it; those of before are of commit `7e08c4a6f0e22d416755b83ddcda4558ffe88a95`, which
`sheet.py` reads with `git show`. Neither commit is on `main`: `refs/pull/2716/head` holds both, and a clone fetches that
ref before the sheet is made. The sheet:

    uv run python docs/evidence/quiet-koala-flat-bars-2026-12-23/sheet.py

**The windows** were rendered by the three scripts of the `house-fronts` family that make them, each with `--only` and the barred
names (`tools/render-models.sh` takes families, not pictures), on the graphics card, with Blender 5.2.5:

    blender -t 4 --background --factory-startup --python-exit-code 1 --python SCRIPT -- --out DIR --only NAME ... --card

`SCRIPT` being `make.py` of `azure-lynx-all-the-fronts-2026-12-19` (the four covered windows of `COVERED` in
`tools/render_models.py`, and `window_burnt_bars`), `missing.py` of `sandy-penguin-the-fronts-as-pictures-2026-12-22`
(boarded, broken, burnt under the ledge; it asks for `--today DIR`, which these three parts read nothing from) and
`rooms.py` of `sandy-penguin-rooms-behind-the-windows-2026-12-22` (the other 54).
