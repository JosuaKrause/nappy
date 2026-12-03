# cozy-raven repair van — evidence · 2026-12-02

What the build of the repair van row (the record cozy-raven-crisp-trout, `tools/decisions.sh
cozy-raven-crisp-trout`) was checked with. Branch `feature-cozy-raven-repair-van`; base `44de48efe`
(`main` when the branch was made, and still `main` when the probes ran). Everything here is headless
but the review sheet, which is a render of the SVGs, and the two in-play stills, taken windowed after
`main` (531d62f71, the route rig's first-tile aim) was merged in, with no other Godot running.

## The drawings

`repair-van-review-sheet.png` (1404×584): the seven pictures rendered at 4× by `tools/svg-preview.sh`
(Godot's own SVG parser): on the top line the three crews' side pictures (sewer, cable, power) beside
the delivery van, the moving van and the unmarked van; below, the three end pictures beside the
unmarked van's end, the moving van's vertical picture and `repair_site.svg`, the badge silhouette.
The red bar under each crew is 48px, twice the row's 24px body, the width each must meet the ground
inside. The other vans are at their native size, not fitted to a body as the game draws them. It shows
the drawings, not how they read in play.

## In play

Two stills of seed 4242, cut to the box round her and the van from the 1280×720 frame, each taken
with `tools/shot.sh <out>.png 5 --seed 4242 --day <d> --spawn event:repair_van --invincible` on commit
`a8f0a1df7` (the merge), which stands her beside the first van the day plans:

- `in-play-east-west-day5-cable.png`: day 5, the cable crew side on at the kerb of an east-west street,
  its site east of the van along the sidewalk, she on the same sidewalk beside the frontage.
- `in-play-north-south-day4-power.png`: day 4, the power crew end on in the kerb column of a
  north-south street, its site in front of the van down the street, she on the frontage column.

The van reads about one and a half pram lengths long. They show the van at rest as drawn; they say
nothing of how it reads from down a street while she walks. Day 2 on that seed plans no van (the
rig warned and left her on the doorstep) and day 3's frame is a north-south one like day 4's; neither
is kept.

## Density and the crews

`density.txt`, from `tests/probes/cozy_raven_repair_van_density.gd`: eighteen cities a day, days 1 to
14, each day planned on its route tree and every route of every branch walked cell by cell, as the
food cart's density probe does, with three more columns: the vans on a tile a route runs along, and
how many each crew's pictures draw. **A route's cell is one sidewalk, the one she walks, so for a wall
"met" and "on-route" are zero by construction** (`RowGround` offers a wall none of that ground): those
columns check the guarantee rather than measure. Where the vans stand relative to her routes is
`placement_rows`' view of the street, which counts both sidewalks of a route's street.

None on day 1. On days 2 to 14: 1.5 to 3.7 vans placed a city a day; at most 2 or 3 within 900px of her
and at most 1 or 2 on screen at once, 0.015 to 0.055 on screen on average. **No route meets one, and
none stands on a tile a route runs along**, on any day: the vans stand on the far sidewalk of the
streets her routes use (`placement_rows` counts 0.86 a city a day on such a street) and on streets
beside and off them. The crews over days 2 to 14: sewer 170, cable 174, power 205 of 549, about a third each.

## Fingerprints and the placement rows, main against the branch

`fingerprints.txt` holds each comparison and `placement-rows-compare.txt` what
`tools/compare-placement-rows.py` printed over 18 cities. The fingerprints ran on the branch at
`e213e4239`, whose code still had the getter `LookSpec.variants()`, later removed; a run at a later
commit prints no such line. In short: the rows and the looks gain only
the new `variants` answer on every row and the van's own lines; unit draws, placement cells and the
placement rows move from day 2 on street units and are equal on day 1, every alley unit and every
open-ground unit, with six junction cells moving by one placement; the director's picks move on days 6
to 14, where the design expected them equal, because the neighbor's start, the roadblock guard's spots
and a few resistance picks are redrawn when they land on a standing body, and the vans are standing
bodies; of the placement rows' 530 cells only the van's own move beyond two standard deviations, and
the other street rows give up about 1 to 4% of their places in each view, friction on her route
within noise; the zero-cost line holds on every route of every act.

## Each new test, failing under a mutation

`mutations.txt` has the runner's FAIL lines for each. Every check below failed under its mutation and
passes on the branch.

| Mutation | Suite | Check that failed |
|---|---|---|
| Body 14px, a lane left beside it | `test_events_catalogue.gd`, `test_event_views.gd`, `test_events_placement.gd` | placed as a wall on days 2 to 14; leaves no line along its sidewalk; each picture meets the ground inside twice its body; stands on no sidewalk a route runs along (day 5) |
| Peak 40, a noisy site | `test_events_catalogue.gd` | no wall by cost (79 points to walk through, where 48 makes a wall) |
| Two crews share an end picture | `test_events_catalogue.gd` | each crew's picture drawn by no other crew |
| Every van the first crew | `test_event_views.gd` | every crew drawn along twelve tiles of an east-west street and of a north-south one |
| `LookSpec._copy()` drops the count | `test_event_views.gd` | the same two checks: the shipped row's `casting_no_shadow()` after `in_variants(3)` copies the count or loses it |
| The crew hashed from the pixel, not the tile | `test_event_views.gd` | a van stood again, and at another pixel of its tile, is the same crew |
| A one-picture row hashed as three | `test_event_views.gd` | a row with one picture is drawn in it wherever it stands |
| `LookSpec.variant_at()` read off the flock's roll (a fraction of 4096) | `test_look_spec.gd` | along each north-south street every picture is drawn, and none holds more than four tiles in a row |
| Its finalizer left out (the bare XOR of the two multipliers) | `test_look_spec.gd` | no picture holds more than four tiles in a row (five, along one street) |
| A one-picture look hashed | `test_look_spec.gd` | a look with one picture is drawn in it on every tile |
| `_copy()` drops the count | `test_look_spec.gd` | a refined look keeps its three pictures and draws each tile as the look did |
| Always the first picture | `test_look_spec.gd` | every picture drawn along a street either way |

**One mutation fails nothing**: the junction weight of 0 left out alone. The kerb lane already keeps
the van off every junction tile, as it keeps the food cart (a junction tile has no kerb side), so the
weight is a second guard the test cannot tell from the first. It is kept because the design writes it.

## Files

This README, `density.txt`, `fingerprints.txt`, `placement-rows-compare.txt`, `mutations.txt`,
`repair-van-review-sheet.png` and the two `in-play-*.png` stills.
