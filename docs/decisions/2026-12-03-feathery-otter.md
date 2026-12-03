# feathery-otter — The yellow kerb tint is drawn on day 1 too · 2026-12-03 · not from an entry

Inbox #1953 in misty-panda, said while playing day 1: day 1 has no yellow markings, and the yellow should show on
every day or on none. The player decided: keep the tint for now, on all days, and remove it later if the tutorial
comes to teach the way without it. Day 1 had none because a builder's switch (golden-sparrow, plush-alpaca) turned it
off for the day that walks the tutorial, through `DaySpec.tints_the_route()`; the player's later words supersede it.
Inbox #1841 in merry-wombat's aim (day 1 teaches finding a park with what exists every day) stands: no sign at a
junction, nothing that stands only on day 1 points.

## What was built

- **The switch is gone.** `DaySpec.tints_the_route()` and its field are deleted, since the only day that answered
  false was day 1; `City._close_streets()` hands the day's tree to the ground on every day and `DayDirector` hands
  the escape's walk the same way. Nothing else changed: the tint is still `RouteSource.marks_the_kerb_at()`, so
  day 1 is tinted where its tree walks.
- **What day 1 shows**: both kerbs of the four lesson streets and the junction boxes between them, up to the box on
  the park's corner; not the park's street (a route ends at the park's junction); and the streets of the day's
  other branches, which leave the two ends of her own street toward other parks. Her own street is on no tree and
  is plain, as on every day.
- **Tests**: `tests/test_routes_kerb_tint.gd` draws day 1 with the run's tutorial route handed to the city and
  checks every kerb tile of the lesson streets is the route twin and none of the park's street is.
- **Docs**: `docs/CITY.md` ("Guiding her to the calm", "The streets point the way on day 1") says the tint is drawn
  on every day, and the review item golden-sparrow asks the run to look at it on day 1.

## The pick

The tint on every day is the player's decision. **The builder's pick, open to overturn**: the switch is deleted
rather than kept set true. Removing the tint later is an alpha of zero (`GroundLayers.ROUTE_KERB_TINT_ALPHA`) away,
or the call put back.

## Rejected

Keeping the switch with day 1 set true: a field that answers true for every day is a setting nobody reads.
