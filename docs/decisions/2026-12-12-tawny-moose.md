# tawny-moose — Her line ends where the route leaves the street · 2026-12-12

The defect was found by the design of gentle-badger's way-across rule, which kept it out of that rule on purpose: `RouteLineGround` (the ground `RouteLineRule` and
`WayAcrossRule` share) made a piece of every box `RouteTree.junctions()` names, which includes the far end of every street the tree runs along, and took the whole walked sidewalk
of a route street as the arm. A route can leave a street by an alley or a park cut before its far box; the rule then held a row to a free line through a box she never reaches,
read ground she never walks as her line broken, and read a seal on that stretch as cutting it. The fix is before acceptance, never a repair.

**Built.** In `RouteLineGround`:
- **Which boxes are pieces**: a box a route cell stands in, a box a walked sidewalk joins (a route cell of it touches the box), or an end of the home street. The far end of a tree street
  a route left short of is none (`_route_pieces()`).
- **Where an arm ends**: a route street's arm is the four-connected run of its walked sidewalk's tiles that carry a route (`Corridor.carries_a_route()`, the cell grain) from the tiles
  touching the box (`_joined_part()`); a street no walked cell of which touches the box is no arm of it. The sidewalk across from the walked one, which a pacing man opens, is kept to the
  arm's reach. The home street's two sidewalks stay whole: a door is not a route.
- **The readers of the list**: `RouteLineRule` and `WayAcrossRule` ask the ground's pieces, so both want boxes she walks to and neither inherits the defect. `Corridor._is_beside_the_routes()`,
  which classes a street off the tree as route-adjacent where one of its two junctions is on the list, wants every box the tree meets and keeps the whole list: narrowing it would move
  the placement views everywhere, which the item does not ask. `OpeningShot` reads `TutorialRoute.junctions()`, the day-1 walk's own ordered list, a different thing, and is untouched.
  The comments on `RouteTree.junctions()` and `Corridor.route_junctions()`, and `docs/CITY.md`, say what the list is.
- The tests: `tests/test_route_line_ground.gd` holds a route that leaves a street by an alley and by a park cut before the far box (the far box is no piece: a van whose field covers it stands,
  and is refused where the sidewalk is walked on to the box) and a crossed box with a part-walked arm (a stall and a seal, scaffolding, past the alley stand; a stall between the box and the
  alley, and the same stall where the route walks the whole sidewalk, are refused); the first fails on main in four checks. `tests/test_seals.gd`'s own statement of the rule over the list
  asks only boxes she walks to. The probe `tests/probes/unwalked_boxes_pieces.gd` prints the figures.

**Measured** (`docs/evidence/tawny-moose-unwalked-boxes-fix-2026-12-12/`, 40 cities, days 1 to 14, 560 city-days, the routes the same on both sides): pieces 38,182 to 36,054, the 2,329 at boxes
with no route cell falling to 201, each a box a walked arm joins; pieces where her line fails with everything standing 128 to 0, of which 70 had nothing standing; the five named examples
read as the item says. Density by the four counts: placed 54,974 to 55,088 (+0.21%), met on a route 13,752 to 13,826, live inside the stream radius 8.480 to 8.505 a cell, on screen at once 0.925 to 0.929.
No balance number moves, so `docs/COSTS.md` is unchanged.

**Rejected.** Narrowing `RouteTree.junctions()` itself (the placement views read it); a repair or an exemption for the broken cases; loosening the rule at a box a route does cross.

**Still open.** The way-across design's step of asking a seal's site the line questions, which this makes possible, is a follow-up for gentle-badger.
