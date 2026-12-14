# A patrol car already in a junction box clears it while she waits at the far zebra

**Claim and its limits.** With a patrol car's nose 40px inside a junction box and her waiting at the
zebra on the box's far side but off the car's lane (64 or 96px out on the sidewalk), `main` stops the car
with its nose 114px into the 192px box (78px short of the far edge), standing in the crossing street's
carriageway for as long as she waits; with the change the car drives on and its nose is out of the box
(past 192px) by the third second. With her standing in the car's own lane (0px out) the car holds where
it is before and after: the change does not make it drive at her. The numbers are one car (`police_patrol`)
on the mocked junction `tests/one_box_street.gd`, with no generated city and no seed; they are not a
picture of the game.

**No picture of the moment itself.** The moment was staged in the running game with `tools/record.sh` on this
branch and on `main`'s `event_car_driving.gd`, from `recipe-late-arrival.json` (seed 11, full city,
`context_seed` 1917501, day 12, `police_patrol` at world [1680, 2768] driving east, her at [2080, 2704] walking
east to the far zebra's kerb of the second junction, the walk "19.5p3.5e", camera zoom 0.6). A recording of the
same recipe with an earlier arrival ("13p3.5e") showed her at the far kerb before the car's nose was in the box,
so the car rightly held short of the box on both versions and the two recordings were pixel-identical for every
frame. With the later arrival ("19.5p3.5e") the car had already driven through the box before she came, again
identical on both versions. An arrival between the two
("14.5p3.5e") was recorded as well: the car stood short of the box on both versions and was never in it while she
waited, and the two were identical again for all 24 seconds. So no frame shows the car standing in the box on
`main` and clear of it on the branch, and the moment needs a closer staging than the walk's start time gives. What is kept is the recipe and the trace below, taken through the same suite helpers the new cases use.

**How.** A throwaway suite (not committed) built the cases of `tests/test_police_car.gd`'s two new tests
(`OneBoxStreet`, `_car()`, `_her()`, `_drive()` at 60 steps a second, six seconds) and printed the car's
nose, measured from the box's near edge, once a second, on `main` and on the branch.

**Where.** `nose-trace.txt`. Source revision: base commit c8f011221b6e4613d8eaaf7c5a7d5d849d9a84ec (`main`)
for the "before" lines; the same commit with this pull request's change to
`src/events/simulation/behaviours/event_car_driving.gd` for the "after" lines (`refs/pull/2185/head`).

**Retained.** The trace (3 lines before and 3 after) and the recipe; no recording.

Footprint: 3 files.
