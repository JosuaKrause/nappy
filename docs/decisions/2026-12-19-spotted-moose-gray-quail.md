# spotted-moose — A lamp stands at a corner of every ordinary crossing · 2026-12-20

Step 2 of the plan (`docs/todo/2026-12-19-spotted-moose/plan.md`, sections 1.2 and 2.3). The player likes "street lights" among the new additions and "we need to be careful about placing them" (inbox #2445 in plush-yak).

## What was built

One lamp at one corner of every ordinary crossing, off the main road and off the precincts, the corner rolled on `fixture_lamp:<city>:<crossing>` (`StreetFixturePlan.lamps_at_crossings()`), its foot 6 px behind both road edges, drawn from its pictures with the long shadow of its own shape, its tile refused to the day and to the masts. It has no body: she walks through it, as through a street tree. A `Fixture` in a crossing's box says it stands on no street, and `CityFixtures.streets_with()` leaves it out. 117 to 121 of a city's 124 or 125 ordinary crossings have one (nine seeds). It is dark; the step that lights it at dusk follows, and no release is cut between.

## A part of the rule in px came with it, against the plan's order

The plan let the lamps go first while nothing the day stands touches a lamp's foot. Without a rule four rows reach one: day 10's riot van, a parked body (3 of 300 cities, by 10 px), day 7's task van, which the resistance's director stands by itself and not the dawn (3 of 100 cities, by 20 px), and, wide enough to reach over the lamp from the next tile, the protest of days 12 to 14 and the firefight of day 13. A lamp drawn through a van is what the player's "careful about placing them" rules out, so `FixtureGroundRule` (`src/events/model/street_rules/`) refuses a standing body whose ground reaches a foot, and the director leaves such tiles out of the draw for the things a task stands on the sidewalk.

**The protest and the firefight are passed over, the orchestrating session's pick, open to the player's overturn:** both are crowds of people standing in a street, a lamp among them is what a street looks like, and the lamp has no body to be drawn inside. The step that keeps the day's ground 8 px off a fixture takes the exception away (`EventDef.stands_in_ranks()`).

Planned on cities 1 to 64 on every day and in the escape, and on 1 to 300 on day 10, beside the same cities without lamps: of what the dawn places nothing but those two touches a foot (the protest 195, 204 and 226 times on days 12, 13 and 14, three of four by 2 px or less and at most 22; the firefight 7 times, at most 8). All 300 cities keep their riot van, 256 at another place. Each day places as many as before to within 4 in 64 cities, and 21 of 34,743 fewer on day 10.

**Day 7's task van** is stood by the resistance's director, which the dawn's rule never judges. It now asks the same question before it stands the van (`FixtureGroundRule.stands_over_a_foot()`): of 120 cities 3 had the van over a foot, the worst seen in the game by 20 px, and none has now; no task is lost, and only those 3 vans stand elsewhere, since the draw is the same and only a refused tile is drawn again. What else a director stands by itself has no body to be drawn through (day 6's man shouting, the burnt shell, the robber) or was measured and reaches no foot: the raid's two vans beside her door (0 of 240 places), the roadblock put across a section on day 13 (0 of 40) and the masts. The raid's vans and that roadblock are measured and not guaranteed; step 7c has the directors ask.

## Chosen where the plan is silent, open to overturn

- The same roll picks which of the corner's two roads the arm reaches over, so never a wall; all four pictures are used.
- Only the corners a sidewalk of her walks of days 1 and 2 ends at stay free, not the whole crossing.
- Where all four corners of a crossing are on those walks it has no lamp (one crossing on 2 of 9 cities). Where her line crosses a box corner to corner, a lamp may stand at one of the other two corners and she passes it.
- Under `--polygon-shadows` a lamp casts one oval, as a traffic light does.
- A crossing with no corner between two of the city's streets has no lamp, rather than one against a wall or a lawn.
- The masts keep off every tile the fixtures refuse, the street trees' too; no mast moved on 42 cities.
- A scene recipe's ground has no lamps, since it draws what it lists.

## Measured

Placements on six cities on days 3, 7, 11 and 14: 2241, as on main. Every lesson of days 1 and 2 stands. At its worst the lamp covers 28% of her and the stroller going across and 46 to 49% going up or down, and 66 to 70% of her alone, for about a fifth of a second. Four draws a frame more, and 0.1 to 0.2 ms at the 95th percentile of a scenery update; the first version cost 0.8 ms, since every lamp of the city worked out its bounds at each update.

## Evidence

`docs/evidence/spotted-moose-a-lamp-at-every-crossing-2026-12-20/`: the four ways a lamp faces, a precinct's end and a main road's crossing without one, and a clip of her walking through one.
