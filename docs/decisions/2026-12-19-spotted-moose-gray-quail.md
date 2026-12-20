# spotted-moose — A lamp stands at a corner of every ordinary crossing · 2026-12-20

Step 2 of the plan (`docs/todo/2026-12-19-spotted-moose/plan.md`, sections 1.2 and 2.3). The player likes "street lights" among the new additions and "we need to be careful about placing them" (inbox #2445 in plush-yak).

## What was built

One lamp at one corner of every ordinary crossing, off the main road and off the precincts, the corner rolled on `fixture_lamp:<city>:<crossing>` (`StreetFixturePlan.lamps_at_crossings()`), its foot 6 px behind both road edges, drawn from its pictures with the long shadow of its own shape, its tile refused to the day and to the masts. It has no body: she walks through it, as through a street tree. A `Fixture` in a crossing's box says it stands on no street, and `CityFixtures.streets_with()` leaves it out. 117 to 121 of a city's 124 or 125 ordinary crossings have one (nine seeds). It is dark; the step that lights it at dusk follows, and no release is cut between.

## It went in before the rule in px, against the plan's condition

The plan let the lamps go first while nothing the day stands touches a lamp's foot. Planned on days 1 to 14, three rows reached one. Day 10's riot van, a parked body, did so on 3 of 300 cities by 10 px; a lamp drawn through a van is what the player's "careful about placing them" rules out, so it is kept off here. On days 12 to 14 two more do, wide enough to reach over the lamp from the next tile: the protest (62 of 227 over six cities, 47 of them by 1 to 2 px, 15 by 22; 81 of 360 over forty others) and the firefight on day 13 (4 of 40, by up to 8). **The orchestrating session let them go in, open to the player's overturn:** both are crowds of people standing in a street, a lamp among them is what a street looks like, and the lamp has no body to be drawn inside. The rule that keeps the day's ground off a fixture takes the exception away (`REACHES_A_LAMP` in `tests/test_events_placement.gd`).

## Chosen where the plan is silent, open to overturn

- The same roll picks which of the corner's two roads the arm reaches over, so never a wall; all four pictures are used.
- Only the corners her walks of days 1 and 2 turn round stay free, not the whole crossing.
- Where all four corners of a crossing are on those walks it has no lamp (one crossing on 2 of 9 cities). Where her line crosses a box corner to corner, a lamp may stand at one of the other two corners and she passes it.
- Under `--polygon-shadows` a lamp casts one oval, as a traffic light does.
- A crossing with no corner between two of the city's streets has no lamp, rather than one against a wall or a lawn.
- The masts keep off every tile the fixtures refuse, the street trees' too; no mast moved on 42 cities.
- A scene recipe's ground has no lamps, since it draws what it lists.

## Measured

Placements on six cities on days 3, 7, 11 and 14: 2241, as on main. Every lesson of days 1 and 2 stands. At its worst the lamp covers 28% of her and the stroller going across and 46 to 49% going up or down, and 66 to 70% of her alone, for about a fifth of a second. Four draws a frame more, and 0.1 to 0.2 ms at the 95th percentile of a scenery update; the first version cost 0.8 ms, since every lamp of the city worked out its bounds at each update.

## Evidence

`docs/evidence/spotted-moose-a-lamp-at-every-crossing-2026-12-20/`: the four ways a lamp faces, a precinct's end and a main road's crossing without one, and a clip of her walking through one.
