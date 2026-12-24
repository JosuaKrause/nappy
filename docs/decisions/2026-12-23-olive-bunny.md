# 2026-12-23-olive-bunny: No ladder from the fire escape to the roof · not from an entry

**The fire escape ends at its top landing.** The player asked, of the houses with fire escapes, for the ladder from
the escape to the roof to be removed, since the ladder drawn up at the bottom toward the street is enough and no roof
access is needed (inbox #2747 on GitHub).

**What went.** The piece `CityKit.Escape.TO_THE_ROOF`, its picture `art/illustrated/house-fronts/escape_roof.png` with
its lines in `places.json` and `assets/atlases/membership.json`, its name in `tools/render_models.py`, and its model in
the fronts' record (`RoofLadder` in `azure-lynx-all-the-fronts-2026-12-19/houses.py` and its part in `make.py` there),
so that a later render does not bring it back. `HouseFront.standing_out()` counts one floor up for each piece, with no
top floor to hold the last piece at.

**What stays.** The landings, the flights, the flower pots and the ladder drawn up at the lowest landing. The top
landing's picture needed no mending: the ladder was a picture of its own laid after the landing, and the landing's
rail is whole.

**Nothing else was kept clear for the ladder.** The rules that hang on a fire escape are the landing's or the drawn-up
ladder's: which windows may stand behind a landing (no tall one, no cooling machine, no flowers), no moving room there,
and no rain pipe at the west end of a house whose escape hangs in its first bay. No roof unit, ledge stretch or
extended roof asked about the ladder.

**What could stand where it did**, between the two windows over the top landing, which is bare brick up to the ledge:
nothing is needed, and nothing is added. The row of windows is as it was.

**Not changed:** the pictures and comparison scripts of the earlier records that show or lay the roof ladder
(`sheets.py` of the fronts' record, `house.py` of `crisp-toad-the-fire-in-the-new-fronts-2026-12-22`) stay as records
of their day; run again as they are, they ask for a part that is not there.

Pictures: `docs/evidence/sandy-penguin-no-ladder-to-the-roof-2026-12-23/`.
