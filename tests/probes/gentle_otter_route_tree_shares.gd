extends RefCounted
## Measurement probe for the four shares `tests/test_route_tree.gd` held as floors over generated
## cities, which are measurements and not tests (inbox #2130 in calm-magpie). Not a suite: it prints
## rather than asserting, so it lives under `tests/probes/`, where the runner never discovers it, and
## runs only by name:
##
##     tools/test.sh probes/gentle_otter_route_tree_shares.gd
##
## It plans the same days on the same cities as that suite's sweeps (`SEEDS` cities from `BASE_SEED`,
## each 31 on from the last, on `DAYS`), the day planned as the game plans it: the tree first, then
## the closures against it. One line per measurement:
##
## - `SHARED day cells shared share days-with-none`: the cells of a day's tree that the branches of
##   more than one area carry, summed over the cities (the suite's drawn case holds that two areas
##   do share, exactly, and its floor over cities was a share above 0.2 and a stretch shared on
##   every day);
## - `TWO possible offered share`: the areas with two distinct routes to the home that were offered
##   two (its floor was 0.6);
## - `GAPS rim gaps share-max`: a day's gaps against its rim, the largest share of any day (its floor
##   was that a gap is under half of the rim on every day);
## - `DAYS compared moved share`: the areas reached by a different route on day 5 than on day 1 (its
##   floor was 0.5).

const SEEDS := 6
const BASE_SEED := 4681
const DAYS: Array[int] = [1, 5, 9, 14]

## One planned day: its map (shared by the days of a city and repainted for each), its tree and what
## the closures against it shut.
class Planned extends RefCounted:
	var map: CityMap
	var tree: RouteTree
	var blocked := {}
	var home: StreetNetwork.Segment
	var areas: Array[ClosurePlanner.CalmArea] = []

func run(t: TestRunner) -> void:
	var cells := 0
	var bundled := 0
	var days_with_none := 0
	var possible := 0
	var offered := 0
	var rim_total := 0
	var gaps_total := 0
	var worst_gap_share := 0.0
	var compared := 0
	var moved := 0
	for i in SEEDS:
		var map := CityGenerator.generate(BASE_SEED + i * 31, Lattices.game())
		var first: Planned = null
		for day in DAYS:
			var planned := _plan(map, day)
			cells += planned.tree.cells().size()
			var shared := _bundled_cells(planned)
			bundled += shared
			days_with_none += 1 if shared == 0 else 0
			for branch in planned.tree.branches():
				var area := _area_of(planned, branch.area)
				if not area or planned.map.street_network().route_count(
						planned.home, area.access, planned.blocked, 2) < 2:
					continue
				possible += 1
				offered += 1 if branch.routes.size() >= 2 else 0
			var rim := planned.tree.rim().size()
			var gaps := planned.tree.gaps().size()
			rim_total += rim
			gaps_total += gaps
			worst_gap_share = maxf(worst_gap_share, float(gaps) / maxf(1.0, float(rim)))
			if day == 1:
				first = planned
			elif day == 5:
				for branch in first.tree.branches():
					var other := _branch_for(planned.tree, branch.area)
					if other:
						compared += 1
						moved += 1 if _cells(branch) != _cells(other) else 0
	print("\n== route tree shares: %d cities from %d on days %s ==" % [SEEDS, BASE_SEED, DAYS])
	print("SHARED %d %d %.3f %d" % [cells, bundled, float(bundled) / maxf(1.0, float(cells)),
			days_with_none])
	print("TWO %d %d %.3f" % [possible, offered, float(offered) / maxf(1.0, float(possible))])
	print("GAPS %d %d %.3f" % [rim_total, gaps_total, worst_gap_share])
	print("DAYS %d %d %.3f" % [compared, moved, float(moved) / maxf(1.0, float(compared))])
	t.check(true, "gentle_otter_route_tree_shares probe ran")

## A day planned the way the game plans it: the city becomes today's city first, the tree is grown,
## and the closures are planned against it.
func _plan(map: CityMap, day: int) -> Planned:
	var planned := Planned.new()
	planned.map = map
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	map.repaint(state)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("closures:%d:%d" % [map.city_seed(), day])
	planned.tree = RouteTree.for_day(map, day, null)
	var closed := {}
	for closure in ClosurePlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), rng, planned.tree):
		closed[closure.street_key()] = true
	planned.blocked = map.blocked_segments(closed)
	planned.home = ClosurePlanner.home_street(map)
	planned.areas = ClosurePlanner.calm_areas(map)
	return planned

func _area_of(planned: Planned, block: Vector2i) -> ClosurePlanner.CalmArea:
	for area in planned.areas:
		if area.block == block:
			return area
	return null

func _branch_for(tree: RouteTree, area: Vector2i) -> RouteTree.Branch:
	for branch in tree.branches():
		if branch.area == area:
			return branch
	return null

## How many cells of the day's tree more than one branch carries.
func _bundled_cells(planned: Planned) -> int:
	var found := 0
	for cell in planned.tree.cells():
		if planned.tree.branches_on(_walkable_tile_of(planned, cell)).size() >= 2:
			found += 1
	return found

func _walkable_tile_of(planned: Planned, cell: Vector2i) -> Vector2i:
	var origin := cell * ReachabilityGrid.CELL
	for offset: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var tile := origin + offset
		if planned.tree.reachability_grid().node_at(tile) >= 0:
			return tile
	return origin

func _cells(branch: RouteTree.Branch) -> Array:
	var found: Array = []
	for route: Array in branch.routes:
		found.append_array(route)
	return found
