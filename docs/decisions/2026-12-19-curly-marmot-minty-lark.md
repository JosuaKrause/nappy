# curly-marmot — A wall's road barrier is as long as its road · 2026-12-20

Step E2 of the plan (`docs/todo/2026-12-19-curly-marmot/plan.md`, section 6). On the player's wider streets (inbox #2427 in speckled-marmot) a wall of three barriers of 64 px leaves two holes she walks through, which the planners found. Every street is still 64 px of sidewalk and road, so nothing moves and the player sees nothing.

## What was built

The road's barrier of a region's wall takes the span a door's boom takes (`BodySpec.Span.ROAD`, in `SealPlanner.place_hard_on()`), so it is as long as its street's road. It posts no guard and stays 64 px deep along the street. Its picture follows its body.

## Counted on the player's widths

The widest strip no solid body covers, on six cities, all days and the escape; she passes through 28 px:

| | Street running up | Street running across |
|---|---|---|
| A region's wall, before | 40 px, every one | 20 px at most |
| A region's wall, after | 8 | 4 |
| Every other hard seal of the days, and the escape's | 0 | 0 |
| The crash | 124.2 at most | 96.4 at most |

The other hard seals needed nothing, since they already count their bodies from the street's px. A soft seal leaves at least 120 px of road open up and 84 across.

**The crash stays open until the streets change (step G).** Its noise keeps her out and no body does (PLAYTEST-63); on today's streets the strips are already 76.2 and 72.4 px. Step G fits its two cars to the wider road.

## Rejected

Several barriers of 64 px side by side. One body that spans is how the boom does it, and leaves one seam a side. **What it costs:** the day's rules read a body as a disc of its reach, so on a road of 128 px the barrier counts as 64 px along the street where it is 32. In 32 dawns the review planned on the player's widths that shut nothing which should be open. What is sited while she walks reads the same disc: with her in front of the barrier's middle, 46 to 60 px from it, all 72 starts round her were refused, where a road of 64 px refuses 27 to 31. Step U has it.

## Measured against main

On today's streets, fifty cities, all days and the escape: the walls' and doors' 32,700 bodies, the seals' 161,388 and the escape's 29,567 are main's. 42 dawns and three crowds are equal.

## Evidence

`docs/evidence/curly-marmot-wall-and-seal-spans-2026-12-20/`: one wall and one seal on the player's widths, the game's widths set for the pictures alone, so some floor is missing.
