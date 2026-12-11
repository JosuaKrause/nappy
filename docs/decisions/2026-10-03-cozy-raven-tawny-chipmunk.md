# cozy-raven — A red crane closes a whole street, as a kind of road closure · 2026-12-02

The player listed a red construction crane blocking the whole street among the events they wanted
(minty-hedgehog #450). The entry filed all six of that list as catalogue rows, each a row of its own,
and read the crane as a closure under the city's checked-before-accepted rule. The design for the
entry's six (its section 4) took the second reading: **the crane is a seventh kind of road
closure** (`RoadClosure.Kind.CRANE`), not a catalogue row. That is the design's pick, built here,
and open to the player's overturn; it overturns the entry's "each a row of its own" for this one
event, since the player's words ask for a crane blocking a street and name no mechanism. The other
five stay rows: the squirrels in the park, built as the record cozy-raven, and four left in the
entry (the schoolchildren, the robber chase, the food cart and the repair van).

## What was built

**A kind of closure, offered by its street.** `RoadClosure.Kind.CRANE` is appended after `PARK`, so
no stored or authored kind moves, with a `KINDS` row: "Crane", first day 1, weight 0, and a new
field every row carries, `offered_by_street`, true for the crane and the fallen tree. A kind offered
by its street is no marble of the act's bag: `ClosureDraw.kinds_for()` and the weights
`ClosurePlanner.name_kind()` takes the fallen tree's odds against now ask that field, where both
compared with `Kind.FALLEN_TREE` before, so every hand and the fallen tree's odds are what they were.

**Which streets can take one.** `RoadClosure.takes_a_crane()` asks the map: the street runs east to
west, and every tile of the block to its north, across a strip `CRANE_REACH_TILES` (7) tiles wide
centred on the street's middle and the block's whole depth (8 tiles), is a building tile with a lot,
inside the map. The tower then rises up the screen over roofs only.

**When one takes a street.** The planner accepts its streets and names their kinds exactly as
before (`ClosurePlanner.name_kind()`, public so the planner and its suite hand it the same stream),
reading its own stream the same number of times in the same order. After that, a street whose
kind is roadworks or an accident (`RoadClosure.a_crane_may_take()`: a kind of the bag first met
before act II starts), on a day the crane has reached, that `takes_a_crane()`, is taken by a crane
on a roll under `CRANE_OFFER` (0.6) from a stream of its own,
`hash("closure-crane:<city seed>:<day>:<street>")` (`ClosurePlanner._crane_offered()`). **A crane
never stands in for a cordon or a collapse**, the escalation `docs/CITY.md` calls the point of the
kinds (act II closing streets by order, act IV by bringing the building down); that is the orchestrator's
pick, open to the player's overturn. The first build let a crane take any kind but the fallen tree,
and over the probe's 18 cities 48 of its 95 cranes stood in for act II's cordons (41) and act IV's
collapses (7). The marble the street drew stays drawn. So every closure keeps its street, and every closure no crane takes
keeps its kind. A crane is one day's, like every closure, and has no last day. A scene recipe names
it `crane`, and `RecipeCityBuilder` refuses one pinned to a street that cannot take it
(`closure.crane: <street> is not an east-west street with building lots behind it`). The words a
recipe may pin a street closure as are read off `RoadClosure.Kind` (`SceneRecipe._street_closure_words()`,
every kind but `PARK`), where a fixed list of five stood before and refused every crane.

**Two pieces.** `ClosureMarker` gains `Piece.TOWER` and a table of the kinds that have one
(`TOWERS`). The base, `art/closures/crane_vertical.svg` (56×70), is the crane's cause picture lying
down the screen (`CAUSES_VERTICAL`), with every convention a cause has: its feet, its shadow, and the
roadworks' width of road where a kind has no across picture (`_lie()`). The tower,
`art/closures/crane_tower.svg` (220×290), stands on the base's mast (`tower_rect()`): its foot is
the base's top, so its top is 328px above the street's middle, inside the 352px from the middle to
the far edge of the block behind. `City._spawn_closure()` stands each piece a kind has
(`_stand_closure_piece()`), asking `cause_picture()` and `tower_picture()` for this axis. The tower
is a scenery sprite sorted at its base's feet; everything standing on the ground draws over the
buildings, so it shows over the roofs with no layer of its own, and the scenery residency's box
round its feet keeps it standing while only its top is in view.

**The drawings**, in the city's projection and the closures' palette, lit from the west. The base:
a cross-shaped steel frame on timber mats, stacked concrete ballast, the first red lattice section of
the mast, and a short run of site fence to either side. The tower: an open red lattice mast the roofs
show through, the slewing ring and a white cab, a long jib east with its trolley, cable and an orange
hook block, a short counter-jib west with grey ballast, and the tie lines over the apex. Red is the
player's word.

## Measured

On 18 cities from seed 90210 in steps of 31, all 14 days, main against the branch
(`docs/evidence/cozy-raven-crane-closure-2026-12-02/`):

- **Every event fingerprint is equal**: `RF`, `LK`, `UF`, `FP`, `DP`, `XF`, `placement_rows.gd` and
  `placement_cells.gd` print the same lines on both trees, over their own seeds and days; a diff of
  each whole log differs only in timing lines.
- **Closures**: over 252 days and 468 closed streets, the streets are equal line for line; 421 keep
  their kind and the 47 that change read "crane" on the branch, all on east-west streets, and on main
  all were roadworks (24) or accidents (23).
- **How often**: 2.61 cranes a run; a crane in act I in 8 runs of 18 (44%), where the design asks
  for about half; 157 of the 468 closed streets (34%) could take one, and 47 (10%) did. By act, the
  cranes are 9 of act I's 54 closed streets, 18 of act II's 144, 18 of act III's 162 and 2 of act
  IV's 108.
- **What it costs**: as a closure the crane takes the place of a tenth of the streets the days close,
  each one the day would have shut with roadworks or an accident, and is met only where a closed
  street lies near her way. The row it was weighed against would be met more often and take a few
  percent of the places the other rows off her routes get.
- **Every day winnable**: on all 252 days home reaches at least two calm areas past every closure,
  three at the fewest.
- **Seen**: on seed 4242, day 5, closing `accident h(10,5), crane h(8,11)` (roadworks on main), the
  jib, hook and upper mast show over the roofs from the near sidewalk of the next street north, where
  main's roadworks shows nothing.

## Tried and set aside

- **A catalogue row, `construction_crane`** (the design's alternative, kept open for the player's
  overturn): built from the closing roadblock's draft without its guards and hunt
  (`closing_its_street()`, `spanning_the_street()`, intensity 0, a band of
  `CLOSING_ROADBLOCK_REACH`), drawn off her routes by the units, with a picture and badge of its
  own. It would be met more often, and would cost the other rows off her routes a few percent of
  their places (the closing roadblock measured 2.9% of every other row there). Set aside because a
  closure kind inherits the planner's guarantees by construction, keeps barriers at both mouths so
  she never commits to a shut street unseen, and moves no density.
- **A crane on any street**: on a north-south street the tower would rise over the street's own
  length and the junction box, ground she walks, or it would need a second, squat crane.
- **A crane the height of a street tree**: a red roadworks, seen only at its mouths.
- **Cranes kept to acts I and II**: no closure kind has a last day; one left standing later is a
  site nobody came back to.
- **A crane that stays on its street for an act**, a landmark she learns: it needs the planner to
  carry a closure across days against each day's corridor.
- **A crane in place of any kind but the fallen tree**: it stood in for act II's cordons and act
  IV's collapses, the escalation the kinds exist for (above).
- **A switch for the offer handed to `plan_day()`**, so the suite could plan each day with cranes and
  without: the kind-naming step made public and handed the planner's stream tests the same promise
  on the step itself, with no member only a test sets.

## What it leaves

- **Picks open to the player's overturn**: a closure kind rather than a row; east-west streets only,
  with solid lots behind the tower; tall enough to show from the next street north; from day 1 with
  no last day, but only in place of roadworks or an accident; one day at a time; `CRANE_OFFER` at
  0.6; and the two drawings.
- **The tower draws over the closed street's own north sidewalk.** Its foot stands on that sidewalk,
  between 38 and 96px north of the street's middle, which stays walkable ground as every closed
  street's does. She reaches it where an alley or a courtyard archway opens onto the shut span from
  the south (`RoadClosure.tiles()` keeps such ground reachable), and other figures stand on it too:
  in `crane-from-its-mouth.png` two seated figures on the north sidewalk inside the barriers are under
  the tower. The tower blocks nothing and casts no shadow, so it draws over whoever stands there.
  Outside the closed street it stands over nothing walkable, as the closure suite checks.
- **The city skill's `references/adding-things.md`** said a closure kind was an enum value, a
  `KINDS` row and two pictures, "nothing else"; it now names the `offered_by_street` field, what a
  kind offered by its street owes, and the tower table.

## How it is held

`tests/routes_closures_rig.gd`, run by `test_routes_closures_a.gd`:
`case_a_crane_names_a_kind_without_reading_the_planners_stream` names each street of real hands over
every day twice from equal states of the planner's stream, a crane offered and not, and holds that
the stream and the hand end in the same state and the kinds agree but for a crane in place of an act
I kind (a crane that reads the planner's stream fails it, 306 checks); `case_a_crane_stands_only_where_its_tower_fits`:
over the suite's cities and days, every crane stands on a street `takes_a_crane()` accepts, its
tower's top inside the block behind, and no tile under the tower is walkable but the closure's own;
the hand case counts a day's cranes against its hand. `tests/test_scene_recipe.gd`: a crane pinned
on a street the planner closes that takes one builds with a crane, and one pinned on a north-south
street is refused as `closure.crane`.
`tests/test_closure_draw.gd`: no hand holds a kind offered by its street, and the bag is the bag
it was. `tests/test_closure_marker.gd`: a crane has a base lying down the screen and none across;
the tower, drawn through a recording drawer, lays one picture no wider than the strip and inside the
block; and the tower casts no shadow.
`tests/test_scenery_residency.gd`: the tower is resident while only its top is in view.
`tests/test_atlas_leaf_consumers.gd` reads the tower pictures as leaves.
