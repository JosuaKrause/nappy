# spry-raven — The main road is never closed: a region line crossing it is a guardhouse whose boom stays up for cars · 2026-11-30

Built from the player's words that no barricade stands on the main road ever, that a region line
crossing it becomes a guardhouse, that its traffic runs from the tunnel to the bridge unhindered,
and that the escape is exempt (gentle-owl #1186); answers: the boom stays up for cars (option A)
and the guardhouse stands two tiles in from the junction (move it in so she does not accidentally
trigger it).

**What was built.**

- **Every main-road crossing of a region boundary is a door from day 9**, whether or not the day's
  routes cross there (`RegionPlanner.plan_day`). Its three bodies stand
  `RegionPlanner.MAIN_ROAD_DOOR_INSET` (2) tiles in (`RegionPlanner.door_positions()`, which
  `MastSites` reads too), so a corner crossing never takes her in.
- **No gate holds a car there**: `GateState.holds_cars()` is false on the main road, its boom starts
  raised and never lowers, and `Crowd.set_gates()` keeps only the gates that hold cars.
- **`ClosurePlanner` leaves the main road out**; `SealPlanner` never seals it (the escape does,
  `DaySpec.seals_off_the_main_road()`).
- **An alley-mouth body beside a gatehouse stands a tile deeper** (`SealPlanner.alley_mouth_body_rect()`),
  since the gatehouse's 64px body would overlap one at the end row of an alley that opens on tiles
  2-3 or 4-5 of the street.
- **`MainRoadOpenRule`** (a `StreetRule` in `StreetInvalidation` for a day's walk, not the escape's)
  refuses a placed row that closes ground and whose disc reaches the main road's carriageway
  (`CityMap.main_road_covered_by()`, the one answer the rule and the seal planner ask).
- **A fallen tree stays off the carriageway**: `SealPlanner` fells the nearest pit whose bodies
  do not reach it, and a street whose every pit would is not offered the fallen tree.

**The pinned run log moved with it**: `tests/fixtures/observed_run_log.txt` (seed 4242, day 1) holds the day's closure on the street v(4,10) as an accident instead of roadworks, since `ClosurePlanner`'s candidate pool lost the main road's segments and its seeded draw falls differently; five lines changed, nothing else in the log.

**Measured**, 40 seeds x days 9-14 (240 seed-days, `tests/probes/main_road_open.gd`): 528
main-road crossings, all doors; 0 gates holding a car; 0 closures on the main road; bodies closing
its carriageway 18 before the rule, 1 after the rule alone (a soft fallen tree at a side street's
end whose one pit is the street's first tile, seed 179218 day 11), 0 once the seal planner picks
the pit (`tests/test_seals.gd` holds it on that seed).

**Rejected.** Reporting the last fallen tree and leaving it (the player's "unhindered" covers it);
a rule in `StreetInvalidation` for seals (they are not drawn through it, so the planner picks the
site); no boom on the main road (option B).

**Open to overturn** (picks, the player has not judged them): the carriageway rule as a placement
rule for every row that closes ground, which the entry read the player's "unhindered" to mean; the
fallen tree dropped from a street whose pits all reach the main road, rather than moved onto a
non-pit tile; `RegionPlanner.region_of_junction` made internal. An alley-mouth body a tile deeper
can share the tile the chalk mark uses one step into its alley; the resistance director already
refuses a mark on obstructed ground and re-places it, so no fix was built for it.

Evidence: `docs/evidence/spry-raven-main-road-guardhouse-2026-11-30/`.
