# A patrol car already in a junction box clears it while she waits at the far zebra

**Claim and its limits.** With a patrol car's nose 40px inside a junction box and her waiting at the
zebra on the box's far side but off the car's lane (64 or 96px out on the sidewalk), `main` stops the car
with its nose 114px into the 192px box (78px short of the far edge), standing in the crossing street's
carriageway for as long as she waits; with the change the car drives on and its nose is out of the box
(past 192px) by the third second. With her standing in the car's own lane (0px out) the car holds where
it is before and after: the change does not make it drive at her. The numbers are one car (`police_patrol`)
on the mocked junction `tests/one_box_street.gd`, with no generated city and no seed; they are not a
picture of the game.

**No picture.** The moment could not be staged in the running game in the attempts made. A scene recipe
(`police_patrol` placed with its nose in a box, her at the far kerb, recorded with `tools/record.sh`) is
accepted and validated, but a recipe event takes the day's own route for that spot, and the car drove off
north along the street instead of east through the box, so the recording shows neither case; `--press
snapshot_burst` is refused with a recipe (`--press conflicts with recipe-owned setup/playback`). What is
kept is the trace below, taken through the same suite helpers the new cases use.

**How.** A throwaway suite (not committed) built the cases of `tests/test_police_car.gd`'s two new tests
(`OneBoxStreet`, `_car()`, `_her()`, `_drive()` at 60 steps a second, six seconds) and printed the car's
nose, measured from the box's near edge, once a second, on `main` and on the branch.

**Where.** `nose-trace.txt`. Source revision: base commit c8f011221b6e4613d8eaaf7c5a7d5d849d9a84ec (`main`)
for the "before" lines; the same commit with this pull request's change to
`src/events/simulation/behaviours/event_car_driving.gd` for the "after" lines (`refs/pull/N/head` once
opened).

**Retained.** The one text file, 3 lines before and 3 after; nothing else the runs wrote.

Footprint: 2 files.
