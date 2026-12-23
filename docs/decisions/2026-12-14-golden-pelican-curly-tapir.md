# golden-pelican — Every parked vehicle stands at its real size on its footprint · 2026-12-23

Step I of [the plan](../todo/2026-12-14-golden-pelican/plan.md). The player, 2026-12-23: "move what we have already in
the game so we don't constantly get old versions of things in mockups" (inbox #2706 in spry-marten). The pictures are in
[the evidence folder](../evidence/golden-pelican-a-parked-vehicle-is-its-footprint-2026-12-23/).

**What is built.**

- **One table of the vehicles' ground**, `VehicleFootprint`, in px before the camera shortens it, every width over the
  body. `VehicleKit` holds the pictures and no size, the police car's included.
- **A parked vehicle's body is a rectangle** (`BodySpec.vehicle()`), its ground as seen on the street it stands on. Its
  noise still comes from a point at its middle, with the radii it had.
- **Where it stands is the player's latest word** (inbox #2554 in fluffy-koala), built at once in place of the plan's
  middle: 6.5 px from the curb on the upper sidewalk of a street running across, 12.5 px from the houses on the lower
  one, in the middle on a street running up (`SidewalkStance`).
- **The dawn asks a plan which ground it shuts** (`EventPlan.shut_ground()`): the vehicle's rectangle, everything else's
  disc. Before, each rule read a body as a circle, and a van's half length as a circle would shut the road too.
- **A delivery is one of three vehicles**, picked from its place in the plan, so the dawn, the body and the picture are
  the same one.
- **The repair van's cones** stand on the road at the curb and stop her; the cars' lane stays open.
- **The truck backing into a building** is solid from the houses to the curb. Its field and the distance at which it
  ends the day did not move, nor did what the day's rules read of it.
- **The burnt-out cars** are the four modelled wrecks in turn, each touching the next, as many as fit.
- **The old drawings are out**, in the archive of rejected graphics (`parked-vehicles-2026-12-23`), with their code.
- **The ice cream seller and the sewer worker move**, on a clock of their own.

**Choices the words left open, each open to the player's overturn.**

- The strip a vehicle hides behind it on a street running across is solid too, so nobody squeezes through where nothing
  shows a way. The plainer alternative is the footprint alone, which leaves 30.5 px there, enough for her.
- What is left over of a row of wrecks, 5 to 6 px, lies at each of the two walls.
- The pages of the vehicles that stand on many days are held on all of them, 4.4 MB of texture; the raid's van's on its
  day alone. The day's events hold them, so a city built without the game's own start draws them too.
- A vehicle may stand on the sidewalk in front of the power station's door on the days before the station's own, and
  then the neighbor who leaves for work stops short of the door and is gone as one whose way ran out. No way to the
  station is promised to him, and on the last night, when she is sent to that door, it is open. The alternative is a rule
  that keeps the parked vehicles off the door's two tiles every day.

**Tried and rejected.**

- **What is left over shared out between the wrecks**, so that the outer two stand flush with the walls: a gap of 2 to 4 px
  then lies over the middle of a sidewalk lane, and the crowd's walkers, who ask only whether a lane's middle is covered,
  took it as a way through a seal on a pedestrian street.
- **The wrecks as close as their circles touch**, as every other body of a seal stands: on a street running across they
  stood on top of each other by 9 px.
- **The middle of the sidewalk on a street running across** (the plan's own place): the player had moved it.
- **A second tile kept from a junction**: a vehicle loses the tile beside a junction by the plan's rule (28 px of the
  crossing street's sidewalk stay free) with the real lengths. On a street running across that is every vehicle (136 px is
  the limit, the shortest is 142), on one running up the repair van and the moving van (187 px). The plan named fewer, as
  it took some for shorter.

**Measured.**

- She walks at every parked vehicle along lines 4 px apart, on both kinds of street and both sidewalks, and gets past none
  (`tests/test_sidewalk_is_shut.gd`).
- The crowd's cars at real size pass the cones, as many as with no van there, with 0.8 px to spare on a street running up
  and 3.9 px on one running across. The unmarked van, the fire truck and the army truck will reach over them on a street
  running up when step J draws them at real size.
- **The days beside the same city with only the crowd's cars at real size** (#2713 at a18261986), six cities, days 1, 2, 3, 5,
  7, 9, 10, 11 and 14 (`tests/probes/curly_marmot_days_beside_main.gd`, run with days 5 and 9 added). She reaches 2 to 7% fewer
  sidewalk tiles (day 1: 71,792 of 83,612, where it was 77,113), because the vehicles stand on them: 5,335 more tiles lie
  under a body on day 1, and 14 fewer are cut off behind one. Days 9 and 14 have more cut off, 830 for 725 and 6,274 for
  5,693. The parks and squares, the lessons of the first two walks and the district doors are reached as before.
- **What a day places** stays within 3% for every row that parks (delivery vans 1,618 to 1,610 over the nine days, ice cream
  trucks 242 to 238, moving vans 1,546 to 1,532, backing trucks 75 to 76). The burnt-out cars go from 2,283 to 2,046, since a
  row across a street running across is four and no longer five.
- **The rig's recorded walk of day 10 on run seed 2 is recorded again.** Its first 33 samples are the same, the way to the
  mark. From there she goes to the neighbor, whose start is one draw from the sidewalk tiles a set walk from her door, laid
  round every body: the vans' real ground changes which tiles those are, and the same draw names tile (51, 76) where it named
  (151, 95).
- The repair van of day 2's first walk stands one tile further from its junction in the recorded log of
  `tests/test_observers.gd`, by the rule of the tile beside a junction.
- The warnings' times (`tests/probes/m207_warning_lead.gd`) are the same to the digit.

- **The power station's door** is shut to her on day 2 in 5 of 20 cities, where it is in 2 with only the crowd's cars at
  real size; on day 14 both its tiles are reached in all 20. In the recorded log of `tests/test_observers.gd` the
  neighbor's walk on seed 4243 ends one tile short, a delivery van covering the door.
- **Day 7's task van** has thousands of places: in the city of `tests/test_resistance_placement_kinds.gd`, 808 of 13,990
  sidewalk tiles would put it over a fixture's foot and 249 over a street tree's pit. From every walkable point round it
  where she touches it, the guard the hand-over sends has a start.

**Not measured:** what the units draw while she walks, and the routes one by one.

**Left out.** The skip, which has no model and stays a drawing. People beside the moving van: none is modelled. The
cable and power crews' vans, which are not modelled either, so every repair van is the sewer crew's. A car that hits who
goes round a van on the street side is sunny-hare's, after the car rule.
