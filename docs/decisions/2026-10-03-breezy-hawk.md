# breezy-hawk — The neighbor walks to work and goes in at the station · 2026-12-01

**What it is.** The entry breezy-hawk (band `later`), filed from minty-hedgehog #449: the neighbor on
the mornings before day 10 follows a route to work and disappears at its entrance, never unloaded on
the way, so she can cross paths with him at any point along it. The player's standing instruction is
to build on the orchestrator's picks and judge the stable game (inbox #1831 in dotted-raven; inbox
#1869 in misty-chipmunk).

**The entry's two open questions, and a third the build raised, are settled by picks the player
confirmed** (inbox #1919 in fluffy-sparrow): no guarantee of a way to the station, day 10 unchanged, and an
alley door's guard never holding him, as it holds no walker.

1. *Should there always be a path to the power plant so he can follow it without disruption?*
   **No new city guarantee.** A guaranteed path would constrain the closures, which are checked before
   they are accepted, for the sake of a figure who is scenery. He walks the walkers' way to the
   station's front door (`CityMap.power_station_door_tiles()`) over the ground as closures, seals and
   bodies leave it, and is given a way again from where he stands where ground shuts on his own.
   **A checkpoint's hut holds him as it holds a walker**: he queues in the line
   behind the walkers, is let in one at a time, is not drawn for the walkers' inspection time and comes
   out the far side (`EventDoorQueue`, over the crowd's own `WalkerDoorHold`). Where a walker's
   answer is rolled (held, passes, turns back) he is always held, and he never refuses a long line.
   Where no way reaches the door he walks as far as the way reaches and leaves as a route that ran out
   leaves.
2. *What happens on the day he goes home?* **Day 10 is unchanged**: he walks home from
   `NEIGHBOR_WALK_HOME_SECONDS` (55 s of his walk) away, off her screen, whatever the morning route
   was.
3. *Does a guard at an alley door hold him?* **Never**, as walkers: he queues at a checkpoint hut only
   where a walker would, a hut in a corridor across his line.

**What was built.**
- **`StationWay`** (`src/resistance/station_way.gd`, a `WayIn`): one weighted search, a carriageway
  tile costing 24 and any other walkable tile 1, blocks never. The dawn makes a field over the whole
  map (Dial's bucket queue) and lays the first way down it; a re-plan is an A* guided by that field
  and bounded to 500 tiles, so a ground with no way out never costs a frame more. He keeps off the
  carriageway wherever a way of sidewalks, crossings and open ground reaches the door, and crosses
  where there is none at the fewest carriageway tiles.
- **`EventInstance.go_in_at(WayIn, DoorHolds)`**, carried out by `EventRouteWalk`: where its route
  ends on the door's ground the figure steps into the doorway (half a tile toward the building's
  tile, by hand, since that tile is not ground it walks on) and is gone there, the one ending in her
  view, because the door explains it; a step a body refuses asks `WayIn.way_from()` for another from
  where it stands, at most 8 times. The events layer is handed a typed interface and the crowd's huts
  through `DoorHolds` (`Crowd.door_holds()`, wired in `simulation_builder.gd`), and names nothing of
  the resistance. The hut he queues in is given back on every way out, the instance leaving the tree
  included (**crowd-traffic**).
- **`ResistanceHappenings._send_the_neighbor_to_work()`** lays the way at the dawn. The coin flip of
  the street's direction and the drawing of the units along her street are kept as they were: without
  the draws, `probes/director_placement_fingerprint.gd` prints the day-6 neighbor start of seed 4242
  differently. There is no walk along her street any more: a way is laid whenever the city has a
  station, which every generated city has, and with none the neighbor is not sent. The log says
  whether the way reaches the door.

**Rejected.** A guaranteed route to the station (constrains closures); a departure at the door (it
walks off in sight; going in at a door is its own explanation, stated as the exception in
`docs/EVENTS.md`, "Going away", and the events skill); an arrival test by distance from the door's
middle, which let a walker held beside a shut door count as arrived (the door answers for its
ground); a second any-tile search where sidewalks fail, which walked down the carriageway wherever it
was no longer than the sidewalk and flooded the map twice (3 to 18 ms a re-plan, 125 ms where no way
reaches the door); a flood from the door on every re-plan; the street walk kept for a city with no
station, which nothing reached; walking through the huts, which the review of the first pull request
found was not what a walker does.

**Measured.** `probes/director_placement_fingerprint.gd` prints the same 2359 `DP` lines on main and
on the branch. `probes/breezy_hawk_station_way_cost.gd` prints the dawn's field and first way at
about 75 to 85 ms in the load, before the clock; a re-plan with a body across the way takes 3 to 6 ms,
and one that finds no way spends its whole bound, `REPLAN_EXPANSIONS` (500 tiles), at about 7 ms,
where the first version's unbounded flood took 125 ms (machine busy, 0.3 to 0.5 per core, noted
beside each run with `tools/machine-quiet.py`). A re-plan spread over frames was not built: the
bound is single-digit milliseconds and asked at most eight times a morning.
`tests/test_resistance_neighbor_walks.gd` walks nine cities on days 3, 5 and 9 to the door, a way
laid again round a body, a door no way reaches, no carriageway tile where sidewalks reach, the fewest
carriageway tiles where only the carriageway joins (every crossing shut), a hut with a body inside it
and the step into the doorway.
