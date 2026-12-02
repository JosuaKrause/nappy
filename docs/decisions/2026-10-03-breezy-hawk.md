# breezy-hawk — The neighbor walks to work and goes in at the station · 2026-12-01

**What it is.** The entry breezy-hawk (band `later`), filed from minty-hedgehog, statement 12 (note
#449): the neighbor on the mornings before day 10 follows a route to work and disappears at its
entrance, never unloaded on the way, so she can cross paths with him at any point along it. The
player's standing instruction is to build on the orchestrator's picks and judge the stable game
(inbox #1831 in dotted-raven; inbox #1869 in misty-chipmunk).

**The entry's two open questions, settled by picks open to overturn.** Both are named so in the pull
request and asked of the player in the review item `breezy-hawk`.

1. *Should there always be a path to the power plant so he can follow it without disruption?* Pick:
   **no new city guarantee.** A guaranteed path would constrain the closures, which are checked
   before they are accepted (the **city** skill), for the sake of a figure who is scenery. He walks
   the walkers' way to the station's front door (`CityMap.power_station_door_tiles()`) over the
   ground as closures, seals and bodies leave it, and is given a way again from where he stands where
   ground shuts on his own. A checkpoint's door from day 9 holds him as it holds any walker: it shuts
   nothing to one on foot (`DayReach`: a region door's bodies shut nothing), so he walks through,
   and its hold is on her alone. Where no way reaches the door he walks as far as the way reaches and
   leaves as a route that ran out leaves, as before.
2. *What happens on the day he goes home?* Pick: **day 10 is unchanged**: he walks home from
   `NEIGHBOR_WALK_HOME_SECONDS` (55 s of his walk) away.

**What was built.**
- **`NeighborWay`** (`src/resistance/neighbor_way.gd`): a breadth-first search over the tiles he may
  stand on (`CityMap.passable()`), first without the carriageway, then over every tile, to the first
  tile of the door; the way is traced back keeping its heading, so it is long straight runs. Where
  neither search reaches the door it ends on the tile nearest the door's middle.
- **`EventInstance.go_in_at()`**, carried out by `EventRouteWalk`: a figure given a door goes in
  (`Figure.goes_in()`, the end of the event, not a departure) where its route ends on a tile the door
  answers true of; where a step is refused it asks for a way from where it stands, at most
  `REROUTES` (8) times, and past that, or with no way found, ends its route as every route cut short
  does. Two callables are handed in, so the events layer names nothing of the resistance.
- **`ResistanceHappenings._send_the_neighbor_to_work()`** sends him from beside her door down that
  way. The coin flip of the street's direction and the drawing of the units along the first stretch
  stay exactly as they were, so no later draw of the happenings' stream or of the day moves; where
  the city has no station or no way leaves his start, the old walk off along her street is taken.
  The `go_in_at()` callables are kept on the happenings (`_neighbors_way`), since a `Callable` of a
  method does not keep a `RefCounted` alive: a first version held the finder in a local and every
  re-plan found its callable invalid.

**Rejected.** A guaranteed route to the station (constrains closures); a departure at the door (a
departure walks off in sight, and the door is where a worker is expected to go in, so the figure
ends there, the one place a figure ends in her sight, because the door explains it); a first version
of the arrival test by distance from the door's middle, which let a walker stopped on the tile beside
a shut door count as having arrived (the door now answers for the tile).

**Measured.** `probes/director_placement_fingerprint.gd` prints the same 2359 `DP` lines on main
and on the branch. The `tests/test_resistance_neighbor_walks.gd` cases walk nine cities on days 3, 5
and 9 to the door and see him go in only there, put a body across the middle of his longest leg and
see him walked round, and shut the door's pavement and see him leave without going in. The machine
was busy (load 0.68 per core) for the run; none of it is a timing.
