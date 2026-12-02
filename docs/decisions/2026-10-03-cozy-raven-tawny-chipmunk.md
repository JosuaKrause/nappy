# cozy-raven — A red crane closes a whole street, as a kind of road closure · 2026-12-02

The player listed a red construction crane blocking the whole street among the events they wanted
(minty-hedgehog 13). The entry filed all six of that list as catalogue rows, each a row of its own,
and read the crane as a closure under the city's checked-before-accepted rule. The design for the
entry's six (its section 4) took the second reading: **the crane is a seventh kind of road
closure** (`RoadClosure.Kind.CRANE`), not a catalogue row. That is the design's pick, built here,
and open to the player's overturn; it overturns the entry's "each a row of its own" for this one
event, since the player's words ask for a crane blocking a street and name no mechanism. The other
five stay rows, in the entry.

## What was built

**A kind of closure, offered by its street.** `RoadClosure.Kind.CRANE` is appended after `PARK`, so
no stored or authored kind moves, with a `KINDS` row: "Crane", first day 1, weight 0, and a new
field every row carries, `offered_by_street`, true for the crane and the fallen tree. A kind offered
by its street is no marble of the act's bag: `ClosureDraw.kinds_for()` and the weights
`ClosurePlanner._pick_kind()` takes the fallen tree's odds against now ask that field, where both
compared with `Kind.FALLEN_TREE` before, so every hand and the fallen tree's odds are what they were.

**Which streets can take one.** `RoadClosure.takes_a_crane()` asks the map: the street runs east to
west, and every tile of the block to its north, across a strip `CRANE_REACH_TILES` (7) tiles wide
centred on the street's middle and the block's whole depth (8 tiles), is a building tile with a lot,
inside the map. The tower then rises up the screen over roofs only.

**When one takes a street.** The planner accepts its streets and names their kinds exactly as
before, reading its own stream the same number of times in the same order. After that, a street
whose kind is not a fallen tree, on a day the crane has reached, that `takes_a_crane()`, is taken
by a crane on a roll under `CRANE_OFFER` (0.6) from a stream of its own,
`hash("closure-crane:<city seed>:<day>:<street>")` (`ClosurePlanner._crane_offered()`). The marble
the street drew stays drawn. So every closure keeps its street, and every closure no crane takes
keeps its kind. A crane is one day's, like every closure, and has no last day. A scene recipe names
it `crane`, and `RecipeCityBuilder` refuses one pinned to a street that cannot take it
(`closure.crane: <street> is not an east-west street with building lots behind it`).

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
- **Closures**: over 252 days and 468 closed streets, the streets are equal line for line; 373 keep
  their kind and the 95 that change read "crane" on the branch, all on east-west streets (on main they
  were cordoned off 41, roadworks 24, accident 23, collapsed 7).
- **How often**: 5.28 cranes a run; a crane in act I in 8 runs of 18 (44%), where the design asks
  for about half; 157 of the 468 closed streets (34%) could take one, and 95 (20%) did.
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
- **A test that plans with the crane's offer set to never**: the planner has no such seam, and
  adding one only for a test is a member the game never calls. The probe's main-against-branch
  diff above shows the same thing, and the closure suite holds that a day's cranes are no more than
  its hand's marbles.

## What it leaves

- **Picks open to the player's overturn**: a closure kind rather than a row; east-west streets only,
  with solid lots behind the tower; tall enough to show from the next street north; from day 1 with
  no last day; one day at a time; `CRANE_OFFER` at 0.6; and the two drawings.
- **She can stand under the tower in one case**: where an alley reaches the closed street between
  its barriers from the south, the closed street's own tiles there stay walkable, as for every
  closure, and the tower's foot stands over that street. The tower casts no shadow and blocks
  nothing, so it draws over her there.
- **The city skill's `references/adding-things.md`** said a closure kind was an enum value, a
  `KINDS` row and two pictures, "nothing else"; it now names the `offered_by_street` field, what a
  kind offered by its street owes, and the tower table.

## How it is held

`tests/routes_closures_rig.gd` (`case_a_crane_stands_only_where_its_tower_fits`, run by
`test_routes_closures_a.gd`): over the suite's cities and days, every crane stands on a street
`takes_a_crane()` accepts, its tower's top inside the block behind, and no tile under the tower is
walkable but the closure's own; the hand case counts a day's cranes against its hand.
`tests/test_closure_draw.gd`: no hand holds a kind offered by its street, and the bag is the bag
it was. `tests/test_closure_marker.gd`: a crane has a base lying down the screen and none across,
its tower no wider than the strip and inside the block, and the tower casts no shadow.
`tests/test_scenery_residency.gd`: the tower is resident while only its top is in view.
`tests/test_atlas_leaf_consumers.gd` reads the tower pictures as leaves.
