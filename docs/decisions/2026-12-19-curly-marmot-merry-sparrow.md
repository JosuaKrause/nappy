# curly-marmot — One function says where a body stands across its sidewalk · 2026-12-20

Step S of the plan (`docs/todo/2026-12-19-curly-marmot/plan.md`, section 5), pull request #2477. The player wants a van in the middle of its sidewalk with no way past it that looks open ("it still should be obvious that there is no way through", inbox #2427 in speckled-marmot; "it should be placed further south to not give the impression you could squeeze by", inbox #2428 in bouncy-llama). On main a parked vehicle stood against the curb and 6 to 8 px over the road. On the wider sidewalks of the new streets that leaves her a lane, and the dawn would have read the delivery van and the repair van as bodies she can pass and put them on her routes.

## What was built

- **`SidewalkStance.of(row, street, offset)`** says where a body's middle is and how many px are free on either side, for a street of any width. Placement, the row's role, the check on load, the room round her where she is put down and the dawn's reading all ask it. Two copies of the geometry in the scheduler are gone.
- **A parked vehicle and the skip (`Pavement.PARKED`)** stand in the middle of the sidewalk on a street running up. On one running across at most 27 px are free behind them, up the screen on both sidewalks, and they never reach over the curb or into a house. She needs 28.
- **A row says whether it leaves her a lane** (`leaves_a_lane()`: the food cart, the poster crew), and one whose body says otherwise is refused as it loads.
- **The reversing truck** stays at its wall, and on a wider sidewalk stands out far enough to leave 27 px at its nose.
- **A body put on the middle of a road's tile** stands on its traffic lane's line. One put off it stays where it was put: a door's boom stands on the middle of its road, and the first version moved it.
- **A corner of a block stays open** by a formula. It refuses none of today's rows.
- **The rule for the man who paces counts a parked van as she meets it**, with her 14 px beside it. `PacingOpeningRule` keeps her a way along a street he shouts on, and on a street running across it took a van for one lane, so a van could shut the last way past him; main did too. It asks the functions of `RouteSidewalkRule`. Over 240 days it refuses 14 placements more, and five delivery vans and one shouting man fewer stand, of 86,213 bodies.

| Free px, up the screen or left / down or right | today, up | today, across | new streets, up | new streets, across |
|---|---|---|---|---|
| delivery van and skip, before | 26 / -6 | 26 / -6 | 38 / -2 | 32 / -4 |
| delivery van and skip, now | 10 / 10 | 20 / 0 | 18 / 18 | 27 / 1 |
| repair van, ice cream truck, moving van, before | 24 / -8 | 24 / -8 | 36 / -4 | 30 / -6 |
| repair van, ice cream truck, moving van, now | 8 / 8 | 16 / 0 | 16 / 16 | 24 / 0 |

Beside main, over six cities and seven days: every row stands as often to within a few (the ice cream truck 2 to 5 more on most days, 15 to 20 on day 2), every door and every park tile is reached as before, up to 1% fewer sidewalk tiles beside vans, and the lessons of days 1 and 2 stand in the same cities. Of 2,716 mouths of alleys in eight cities, 21 more are shut than before, mostly by a van or a skip that now stands nearer the mouth on the south sidewalk; no alley is newly shut at both ends.

## Chosen where the plan is silent, open to overturn

- **The night raid's van is parked too.** It stands where it stood. It is no longer offered a junction's box, the houses' side of a sidewalk or a precinct.
- **A person may leave a strip where his noise shuts it:** the man with the leaf blower leaves 21 px today and 29 on the wider sidewalk, and he is a wall by what he charges.
- **The crowd** reads a van on a street running up as standing on both tiles of its sidewalk, and goes round it on the road's side or turns back. Beside one on a street running across, the tile behind it stays open to them until step C.
- **Two rows leave a little less than the plan says** on the new streets, the poster crew 43 to 49 px and the food cart 40 to 46 where it says 42 to 53. Both are a lane she fits through.

## What moved in the tests

- The route rig's recorded walks of days 10 and 12 are new, since the vans stand elsewhere; day 12's is run seed 17, since seed 1 now reaches its goal inside the window. The scripted run's log has one delivery van more on day 1 and one repair van more on day 2.
- The neighbor's walk with every crossing shut was held to the fewest road tiles and is held to the least cost, which is what `StationWay` promises; one city takes one road tile more.
- The case of the man who paces drew his beat with no seed and asked about tiles the day never offers a van; it failed in 34 runs of 60 here. It is seeded, walks him both ways and asks the tiles the day offers.
- No scene recipe's drafted field moved.

**Left:** a parked vehicle's real size (golden-pelican's step I), with which the strip of sidewalk one sees below its tires on a street running across goes, the crowd beside a van (step C), the streets' widths (G). `RouteGroundRule` reads the tile a body was put on and not where it stands, off by up to half a tile, as before. Scaffolding, the moving van and the skip name no ground of their own, so the check on load knows them by `PARKED` alone.

## Evidence

`docs/evidence/curly-marmot-where-a-body-stands-2026-12-20/`: the stills of six bodies before and after, the free strips, the days' counts, and each case seen failing without its line.
