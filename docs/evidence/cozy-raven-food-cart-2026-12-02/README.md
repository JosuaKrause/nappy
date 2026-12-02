# cozy-raven food cart — evidence · 2026-12-02

What the build of the food cart row (the record cozy-raven-freckled-dolphin, `tools/decisions.sh
cozy-raven-freckled-dolphin`) was checked with. Branch `feature-cozy-raven-food-cart`; base
`6b44cefeb` (`main` when the branch was made). Everything here is headless but the review sheet,
which is a render of the SVGs, and the two windowed bursts.

## The pinch, measured first

`pinch.txt`, from `tests/probes/cozy_raven_food_cart_pinch.gd` (`tools/test.sh
probes/cozy_raven_food_cart_pinch.gd`): a cart stood at the kerb tile of a sidewalk a route runs
along, in the middle of its block, she walking the lane it leaves (the frontage tile's centre, 32px
from the cart's centre) 160px either side of it, 5 passes each way at each of two sites a day, on six
cities; then the same walk on the same crowd seed with the cart taken away. The crowd is stepped by
its whole live tick (`Crowd._physics_process()`, which is `Crowd.step()` and the tick's player half,
`_meet_the_player()`, the part that decides her bumps).

The question was whether the crowd funnels at the cart, since the design prices the cart by the
lane it takes rather than by its small field. It does, and the toll it adds is small. Run 3, on the
shipped row, 120 passes a day with the cart and 120 without:

| Day (act) | Contacts within 96px of the cart | Points within 96px, a pass | Points over the whole pass |
|---|---|---|---|
| 3 (I) | 154 against 137, +0.14 a pass | 10.72 against 9.82, +0.91 | 17.57 against 16.54, +1.04 |
| 5 (II) | 133 against 115, +0.15 a pass | 9.15 against 8.01, +1.15 | 13.99 against 12.94, +1.05 |
| 9 (III) | 18 against 17 | 1.75 against 1.69 | 2.98 against 2.92 |

What the walkers of the cart's lane did on reaching it: on day 3, 50 of 51 went round it into her
lane; on day 5, 37 of 38; on day 9, 6 of 6. None turned back and none stood waiting; without the cart
every one passed through its place. Run 2 (the design's numbers on a rig row, before the row
existed) gave +0.16 and +0.17 contacts and +0.95 and +1.25 points near the cart on days 3 and 5, and
nothing on day 9; run 1 (four cities, a whole pass only) gave +0.8 and +1.6 points a pass.

Limits: one lane width, the middle of the open lane, and a cart in the middle of a block with a clear
footway; a cart beside another body, or her hugging it, is not measured. The points are what the
crowd's bodies charge her (`Crowd.sources()`) before the walking decay, not her meter.

## The drawings

`food-cart-review-sheet.png` (712×252): `food_cart.svg` (the side, for an east-west street) and
`food_cart_end.svg` (the end, for a north-south street) rendered at 4× by `tools/svg-preview.sh`,
beside the ice-cream van and the market stall, the two rows the design says it must not be read as,
on one ground line. The red bar under each cart is 28px, twice the row's 14px body, the width it must
meet the ground inside. It shows the drawings, not how they read in play.

## The cart in play

Two windowed bursts of seed 4242's day 3, each started beside the first cart the day stands (on the
north sidewalk of an east-west street, at the kerb), on commit `1bdf9d493` with only the review item
and the entry README uncommitted, neither of which the game reads. Each folder is named for its run,
and holds the burst's `burst.json` and a strip of five or four of its frames, cut to the 440×280 or
400×300 box round her.

- `rig-162610-seed4242-v0.30.0-rc.11-125-g1bdf9d493-dirty/walking-past-frames-1-9-18-27-36.png`: `tools/shot.sh end.png 6 --seed 4242 --day 3
  --spawn event:food_cart --walk 1w1n3e --press snapshot_burst 2 --invincible`. She steps west off
  the carriageway, north into the frontage lane, and east along it past the cart, which stands at
  the kerb in its side picture; a walker coming the other way passes beside the pram at the cart
  (frame 18). The thought bubble over her in the first frames is the zebra hint (`use_zebra` in the
  run log), raised because the spawn stood her on the carriageway, not anything of the cart's.
- `rig-162447-seed4242-v0.30.0-rc.11-125-g1bdf9d493-dirty/standing-beside-frames-1-12-24-36.png`: the same start with no walk
  (`tools/shot.sh end.png 8 --seed 4242 --day 3 --spawn event:food_cart --press snapshot_burst 3
  --invincible`). She stands on the carriageway below the cart; the zebra hint's bubble covers the
  umbrella in the first frames and the cart stands clear in the last. Kept because it is the spawn as
  it lands, and the bubble over the cart is something a run can show.

A third burst (`--walk 2w1n4e`) walked her past the junction and up the cross street, never near the
cart; it shows nothing of the row and is not kept.

## The four density measurements

`density.txt`, from `tests/probes/cozy_raven_food_cart_density.gd`: eight cities a day, days 1 to 8,
each day planned on its route tree and every route of every branch walked cell by cell. Columns: day,
carts the day places in the city (summed, then a city), the most within 900px of her at any cell, the
most whose picture's box is in her view at any cell, the mean in view over every cell walked, routes
walked, carts a route meets (a cart whose tile is in one of the route's cells: she walks its
sidewalk), and the share of routes that meet one.

On days 2 to 7: 3.3 to 6.5 carts placed a city a day; at most 3 or 4 within 900px of her and at most 1
or 2 on screen at once, 0.04 to 0.09 on screen on average; a route meets 0.08 to 0.40 of them, and 8%
to 29% of routes meet at least one. None on days 1 and 8.

## Fingerprints, main against the branch

`fingerprints.txt` holds each comparison. In short: the rows and the looks gain only the cart's own
lines; the unit draws move on days 2 to 7 alone and are equal on day 1 and days 8 to 14; the director
placements move on days 6 and 7, where the design expected them equal, because the neighbor's start
and the roadblock guard's spots are redrawn off a standing body and the carts are standing bodies;
placement cells move on street units on days 2 to 7, and by one placement on a few junction and
open-ground units beside them, where the design expected open ground equal; the route mix moves by
one meeting on three seed-days; the zero-cost line holds on every route of every act; and of the
placement rows' 513 cells only the cart's own and friction on her route move beyond two standard
deviations, friction on her route rising by about half on days 2, 3, 5 and 6.

## Each new test, failing under a mutation

Each mutation was made in `src/` or `art/`, the suites named were run with `tools/test.sh`, and the
file restored with `git checkout`. Every check below failed under its mutation and passes on the
branch.

| Mutation | Suite | Check that failed |
|---|---|---|
| Body 22px | `test_events_catalogue.gd`, `test_events_placement.gd` | placed as friction on days 2 to 7; a line past it left on its sidewalk; placed on one of the days asked (0) |
| Peak 13 | `test_events_catalogue.gd` | placed as friction on days 2 to 7; a line past it left on its sidewalk (it denies 32.1px) |
| Peak 6.5 | `test_events_costs.gd` | walking through costs more than walking around (-0.6) |
| `BodyStance` centres a kerb row on the sidewalk band | `test_events_placement.gd` | leaves 18.0px to the frontage, where she needs 28 (eight carts) |
| The kerb lane and the junction weight both left out | `test_events_placement.gd` | stands outside every junction box (44 checks) |
| Pictures swapped | `test_event_views.gd` | on an east-west street drawn in `food_cart`, on a north-south one in `food_cart_end` |
| The front leg moved out to x 35 | `test_event_views.gd` | meets the ground across 29.0px, inside twice its 14px body |

**One mutation fails nothing**: the junction weight of 0 left out alone. The kerb lane already keeps
the cart off every junction tile, since a junction tile has no kerb side (`RowGround._wants_this_side()`
refuses a tile whose `pavement_inward()` is zero), so the weight is a second guard the test cannot
tell from the first. It is kept because the design asks for it. On seed 4242 the placement test
asks 32 carts over days 2 to 7, 11 of them on sidewalks her routes run along.

## Files

Nine files, about 300KB, nearly all of it the two strips: this README, `pinch.txt`, `density.txt`,
`fingerprints.txt`, `food-cart-review-sheet.png`, and the two run folders with a strip and a
`burst.json` each.
