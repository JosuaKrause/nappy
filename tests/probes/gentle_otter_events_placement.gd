extends RefCounted
## gentle-otter: how the day's placement spreads its rows over the routes, on the sampled days of
## generated cities: the measurements `tests/test_events_placement.gd` once held as floors and ceilings.
## Per city (`GENTLE_OTTER_PLACEMENT city ...` lines) and pooled (`... pooled`):
##   walls       placed wall-role rows; `across` how many stand on a route street's far sidewalk
##   friction    placed friction rows; `on_route` how many stand on the corridor; `share` their share
##   unweighted  what a draw with no weight onto the corridor would have put there (per row, the
##               corridor's share of the ground `RowGround.tiles_for()` offers it, summed)
##   narrow      friction rows small enough to stand beside a crossing without taking it
##   lethal / costly   placed walls that end the day / that are very costly, and the share of each two
##               turnings or more off the routes (`deep`)
##   gaps        the gaps between adjacent strands the sampled days hold, and `walled` the share of
##               them that carry a wall
##
## **It is a measurement, not a test**: each figure moves with the catalogue, the weights and the
## city, and has no expected result to fail on. The rules they stood in for are held exactly on
## drawn ground: friction weighed onto a route's streets, a wall never offered a tile a route
## runs along, a costly wall weighed at the rim and a gap again as much, a lethal wall past the rim
## (`tests/test_row_ground.gd`, `tests/test_unit_fills.gd`, `tests/test_ruled_location_ground.gd`).
## It reads generated cities because a measurement must come from a city the generator can produce.
##
## **Its figures are stale when any of these changes**: the declared density (`PlacementDensity`),
## a row's weight or its weight on a ground (`EventDraft.drawn()`, `weighed_on()`), the role-by-view
## weights (`EventScheduler.EVENT_CORRIDOR_WEIGHT`, `EVENT_WALL_RIM_WEIGHT`, `EVENT_WALL_GAP_WEIGHT`,
## `WALL_DEEP_WEIGHT`), what makes a row a wall (`EventScheduler.role_for()`,
## `WALL_WORTH_OF_COST`), the dawn's phases and rules (`StreetInvalidation`, `RouteLineRule`,
## `RouteSidewalkRule`), the route tree (`RouteTree`, `Corridor`, its gaps) or the city generator.
## Run it again and put the figures in a new folder under `docs/evidence/` (the last one is
## `docs/evidence/gentle-otter-events-measurements-2026-12-13/`).
## Run: tools/test.sh probes/gentle_otter_events_placement.gd   (prints GENTLE_OTTER_PLACEMENT lines)

const SEEDS: Array[int] = [4242, 90210, 7, 31337, 555]
const DAYS: Array[int] = [1, 5, 8, 11, 14]
## Half the width of the narrower street, a junction box's shorter side: the reach below which a
## row standing on a street beside a crossing cannot cover the box's own arm however close it
## stands.
static func _a_junction_boxes_half_width() -> float:
	return Lattices.game().narrowest_street() * Tuning.TILE_SIZE * 0.5


func run(t: TestRunner) -> void:
	var crew_draft := Shipped.rows().by_id("poster_crew").redraft()
	crew_draft.not_sited_from_her_walk()
	var crew := crew_draft.build()
	var pooled := _Figures.new()
	for city_seed in SEEDS:
		var map := CityGenerator.generate(city_seed, Lattices.game())
		var sites := MastSites.compute(Shipped.rows(), map)
		var figures := _Figures.new()
		for day in DAYS:
			_read_day(map, sites, crew, city_seed, day, figures)
		print("GENTLE_OTTER_PLACEMENT city %d %s" % [city_seed, figures.line()])
		pooled.add(figures)
	print("GENTLE_OTTER_PLACEMENT pooled %s" % pooled.line())
	t.check(true, "printed")

func _read_day(map: CityMap, sites: Array[MastSites.Site], crew: EventDef, city_seed: int,
		day: int, figures: _Figures) -> void:
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	map.repaint(state)
	var tree := RouteTree.for_day(map, day, null)
	var corridor := Corridor.of(tree)
	for key in tree.gaps():
		figures.gaps["%d:%s" % [day, key]] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d" % [city_seed, day])
	var consumed: Array[String] = []
	var ground := EventScheduler.row_ground(map)
	for plan in GameDawn.of(DaySpec.for_day(day), rng, map).masts(sites).with_row(crew) \
			.spent(consumed).on(tree).plan().placements():
		if not plan.is_placed():
			continue
		var tile := map.world_to_tile(plan.placed_at())
		var away := corridor.depth(tile)
		if plan.role() == GameEnums.BlockerRole.WALL:
			figures.walls += 1
			if corridor.is_in_a_gap(tile):
				var segment := map.street_network().segment_containing(tile)
				if segment:
					figures.gaps_walled["%d:%s" % [day, segment.key()]] = true
			if away == 0:
				figures.across += 1
			figures.placed[plan.ends_the_day()] += 1
			if away >= 2:
				figures.deep[plan.ends_the_day()] += 1
		elif plan.role() == GameEnums.BlockerRole.FRICTION:
			figures.friction += 1
			if away == 0:
				figures.on_route += 1
			var offered := ground.tiles_for(plan.row())
			var on_it := 0
			for offered_tile in offered:
				if corridor.depth(offered_tile) == 0:
					on_it += 1
			figures.unweighted += float(on_it) / maxf(1.0, float(offered.size()))
			if plan.line_reach() <= _a_junction_boxes_half_width():
				figures.narrow += 1

## What the sampled days of one city, or of all of them, placed.
class _Figures:
	extends RefCounted
	var walls := 0
	var across := 0
	var friction := 0
	var on_route := 0
	var unweighted := 0.0
	var narrow := 0
	var placed := {true: 0, false: 0}
	var deep := {true: 0, false: 0}
	var gaps := {}
	var gaps_walled := {}

	func add(other: _Figures) -> void:
		walls += other.walls
		across += other.across
		friction += other.friction
		on_route += other.on_route
		unweighted += other.unweighted
		narrow += other.narrow
		for ends: bool in [true, false]:
			placed[ends] += other.placed[ends]
			deep[ends] += other.deep[ends]
		for key: String in other.gaps:
			gaps["%d:%s" % [gaps.size(), key]] = true
		for key: String in other.gaps_walled:
			gaps_walled["%d:%s" % [gaps_walled.size(), key]] = true

	func line() -> String:
		return ("walls %d across %d | friction %d on_route %d share %.3f unweighted %.1f narrow %d"
				+ " | lethal %d deep %.3f costly %d deep %.3f | gaps %d walled %.3f") % [
				walls, across, friction, on_route, float(on_route) / maxf(1.0, float(friction)),
				unweighted, narrow, placed[true], float(deep[true]) / maxf(1.0, float(placed[true])),
				placed[false], float(deep[false]) / maxf(1.0, float(placed[false])),
				gaps.size(), float(gaps_walled.size()) / maxf(1.0, float(gaps.size()))]
