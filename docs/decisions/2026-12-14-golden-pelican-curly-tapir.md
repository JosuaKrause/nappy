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
- **Nothing stands in a parked vehicle, and a vehicle stands in nothing.** The 64 px the day keeps between two places is
  shorter than a vehicle, so where one of two things is a vehicle their grounds are asked against each other before
  either is put down (`EventPlan.shares_ground_with()`), the seals' and the region wall's included. A loudspeaker's mast,
  which is put down after the seals, asks it too and gives way for the day to a seal's van (`DawnMasts`). Day 10's two vans at
  her door keep off street trees' pits and lamps' feet.
- **No vehicle of a seal stands across the power station's door** (`SealPlanner._shuts_the_station_door()`), where the
  neighbor goes in to work (minty-hedgehog #449). The door lies at the middle of its street, where a seal stands first,
  and a van at its real size covers both its tiles. The van, or the row of burnt-out cars, now stands beside the door with
  one tile left open, and not past the street's end either. It is asked before a place is taken, and the street is
  sealed as before.
- **The raid's men get out beside their van**, before the sliding door or at the back doors, never inside its body. The
  door is not drawn opening: that is the entry pebbly-egret, which follows this work.
- **The old drawings are out**, in the archive of rejected graphics (`parked-vehicles-2026-12-23`), with their code.
- **The ice cream seller and the sewer worker move**, on a clock of their own.

**Choices the words left open, each open to the player's overturn.**

- The strip a vehicle hides behind it on a street running across is solid too, so nobody squeezes through where nothing
  shows a way. The plainer alternative is the footprint alone, which leaves 30.5 px there, enough for her.
- What is left over of a row of wrecks, 5 to 6 px, lies at each of the two walls.
- A mast on the ground of a seal's van is missing for that day, as one is over a closed or a held street. The
  alternative is that the seals ask the masts' sites, so the van takes another tile and the mast stays.
- The pages of the vehicles that stand on many days are held on all of them, 4.4 MB of texture; the raid's van's on its
  day alone. The day's events hold them, so a city built without the game's own start draws them too.
- The neighbor who leaves for work can still fail to get in: no way to the station is promised to him (inbox #1919 in
  fluffy-sparrow), and only the seals' vehicles keep off its door. A vehicle the day itself puts down there would shut
  it; none did in the 30 cities counted.
- On the street of that door the moving van seals nothing, since it is too long to stand beside the door: the narrowest
  of the day's other pictures stands there, the café tables in the four cities counted.

**Asked of the player, not settled.**

- **One crew where there were three.** The player asked for sewer, cable and electricity repair vans (inbox #450 in
  minty-hedgehog). Only the sewer crew's van is modelled and drawn, on every site; the event is as frequent as before.
  The cable crew and the power crew are owed until their vans are modelled.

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

- **The neighbor goes in at the station's door** on 28 of 30 mornings (seeds 1 to 30, day `1 + seed % 9`,
  `tests/probes/golden_pelican_the_neighbors_door.gd`), on 22 without the rule and on 29 on `main` at 6f12e9db4. In one
  of the other two (seed 17, day 9) no way to the door is left, a row of burnt-out cars standing beside it, and in the
  other (seed 2, day 3) his search for a new way gives up with one open, its bound (`StationWay.REPLAN_EXPANSIONS`) spent.
- **Vehicles in vehicles**, 16 cities on days 2, 5, 9 and 13, with `main`'s routes out of the alleys (#2725): none, and
  none that a walk sets out or turns in, none standing in another body and none on a tree's pit or a fixture's foot.
  With the masts not asking, one moving van of a seal stands on a loudspeaker's mast on one of the 64 days (day 9). With
  the rule that asks the two grounds taken out, the same days have 84 vehicle pairs and 352 other overlaps.
- **The ice cream truck stands less often**: 307 on those days, 344 with that rule taken out, so 11% fewer. A truck
  without room is not given up: every sidewalk of its unit and every tile on it is asked, as for every row, and only
  then does its marble stay in the bag for a later street. Nothing is tuned.
- She walks at every parked vehicle along lines 4 px apart, on both kinds of street and both sidewalks, and gets past none
  (`tests/test_sidewalk_is_shut.gd`).
- The crowd's cars at real size pass the cones, as many as with no van there, with 0.8 px to spare on a street running up
  and 3.9 px on one running across. The unmarked van, the fire truck and the army truck will reach over them on a street
  running up when step J draws them at real size.
- **The days beside the same city with only the crowd's cars at real size**, six cities, nine days, counted before the
  rule that keeps things out of vehicles and before #2725: she reaches 2 to 7% fewer sidewalk tiles, because the
  vehicles stand on them; parks and squares, the lessons of the first two walks and the district doors as before.
- **The recorded run log of `tests/test_observers.gd`** differs from `main`'s by what a vehicle covers: on seed 4243
  day 1 has four moving vans fewer and two café tables, a scaffolding and a skip more, and the neighbor gets to the
  station's door as he does there. The rig's recorded walks are
  `main`'s.
- The warnings' times (`tests/probes/m207_warning_lead.gd`) are the same to the digit.
- **Cars past the cones**, driven again on the finished work: the crowd's cars that get past and that turn round are the
  same with the repair van there and without it, and the four event cars pass.
- **The guard after day 7's hand-over** starts off the screen from every side of the task van she can stand at: at 12
  o'clock, 214 px off, from its left and from above, at 3 o'clock, 366 px, from below; its right side is building.
- **On the last night**, in the blackout at its last light, the four vehicles read in a still from the running game.
- **The power station's door** was shut to her on day 2 in 5 of 20 cities, where it was in 2 with only the crowd's cars
  at real size; on day 14 both its tiles were reached in all 20 (counted before #2725 and before the rule for that door).
- **Day 7's task van** has thousands of places: in the city of `tests/test_resistance_placement_kinds.gd`, 808 of 13,990
  sidewalk tiles would put it over a fixture's foot and 249 over a street tree's pit. From every walkable point round it
  where she touches it, the guard the hand-over sends has a start.

**Not measured:** what the units draw while she walks, and the routes one by one.

**Left out.** The skip, which has no model and stays a drawing. People beside the moving van: none is modelled. A car
that hits who goes round a van on the street side is sunny-hare's, after the car rule.
