# tawny-moose — Her line ends where the route leaves the street · 2026-12-12

The defect was found by the design of gentle-badger's way-across rule, which kept it out of that rule on purpose: `RouteLineGround` (the ground `RouteLineRule` and
`WayAcrossRule` share) made a piece of every box `RouteTree.junctions()` names, which includes the far end of every street the tree runs along, and took the whole walked sidewalk
of a route street as the arm. A route can leave a street by an alley or a park cut before its far box; the rule then held a row to a free line through a box she never reaches,
read ground she never walks as her line broken, and read a seal on that stretch as cutting it. The fix is before acceptance, never a repair.

**Built.** In `RouteLineGround`:
- **Which boxes are pieces**: a box a route cell stands in, or an end of the home street (`_is_a_crossing()`). The far end of a tree street a route left short of, or ended beside, is none.
  **This is the orchestrator's reading of the entry, open to the player's overturn**: the entry's defect is "junction boxes her routes never reach", and the item's step 2 also lists a box "an arm is
  walked to"; a builder's first version kept a box a walked sidewalk reaches (201 boxes in the 560 city-days) and a review sampled 22 of them: in all 22 the arm's far end and the mouths join over their
  own tiles without the box, so asking a free box tile there refused rows for ground she never walks. A box only a sidewalk reaches is no piece.
- **Where an arm ends**: a route street's arm is the four-connected run of its walked sidewalk's tiles that carry a route (`Corridor.carries_a_route()`, the cell grain) from the tiles
  touching the box (`_joined_part()`); a street no walked cell of which touches the box is no arm of it. Every sidewalk of the street not joined to the box, another route's included, is the
  sidewalk across from the arm's and is kept to the arm's reach: it is what a pacing man is passed on (a first version dropped a far sidewalk another route walks from the street's far box, and
  refused a man pacing her walked sidewalk where main passed him). The home street's two sidewalks stay whole: a door is not a route. Every piece is asked the way-across question, so `_Piece.is_asked` is gone.
- **The readers of the list**: `RouteLineRule` and `WayAcrossRule` ask the ground's pieces, so both are fixed and neither inherits the defect. `OpeningShot` reads `TutorialRoute.junctions()`, the day-1
  walk's own ordered list, a different thing, and is untouched. `Corridor._is_beside_the_routes()` keeps the whole list and nothing changed for it; its sentences, and `Corridor.view_of()`'s and the
  route-adjacent bullet of `docs/EVENTS.md`, said a route crosses the box, and now say what the list holds: a box a route crosses or the far end of a street a route runs along. **Carried over, for
  the orchestrator to file**: a street that meets only the far end of a route street the route left short of is classed route-adjacent today (where dawn stands day 13's roadblocks); whether it should
  be is a placement question, since narrowing the list moves the views everywhere, and it is beyond this item.
- The tests: `tests/test_route_line_ground.gd`, on a mocked city, holds a route that leaves a street by an alley and by a park cut before the far box, and a sidewalk walked to the box's edge with no
  route cell in it (no piece: a van whose field covers the box stands, and is refused where a route cell stands in it); a crossed box with a part-walked arm (a stall and a seal, scaffolding, past the
  alley stand; a stall between the box and the alley, and the same stall where the whole sidewalk is walked, are refused); and a second route on the far half of the far sidewalk (the man pacing her
  walked sidewalk stands). **Each of the first two fails on main**: the first in four checks (the van's two rounds, alley and park cut, and the sidewalk walked to the edge in the same two), the
  second in two (the stall and the scaffolding past the alley); the third fails on the head before its fix and passes on main. `tests/test_seals.gd`'s own statement of the rule over the list asks
  only boxes a route cell stands in. The probe `tests/probes/unwalked_boxes_pieces.gd` prints the figures.

**Measured** (`docs/evidence/tawny-moose-unwalked-boxes-fix-2026-12-12/`, 40 cities, days 1 to 14, 560 city-days, the routes the same on both sides): pieces 38,182 to 35,853, the 2,329 at boxes
with no route cell falling to none; pieces where her line fails with everything standing 128 to 0, of which 70 had nothing standing; the five named examples read as the item says. Density by the
four counts: placed 54,974 to 55,097 (+0.22%), met on a route 13,752 to 13,835, live inside the stream radius 8.480 to 8.508 a cell, on screen at once 0.925 to 0.929. No balance number moves, so
`docs/COSTS.md` is unchanged.

**Rejected.** Narrowing `RouteTree.junctions()` itself (the placement views read it); keeping the box a walked sidewalk reaches as a piece (above); a repair or an exemption for the broken cases;
loosening the rule at a box a route does cross.

**Still open.** Asking a seal's site the line questions, which this makes possible (the 17 seal-alone pieces no longer read as cuts), has no queue entry: the entry gentle-badger settles the leaf blower under the dog walker's thought and says nothing of it.
