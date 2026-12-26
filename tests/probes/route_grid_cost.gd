extends RefCounted
## **What the route search costs on this machine, in ms**: the grid's build, one flood of it, the tree
## and a whole day's planning of routes. Not a suite: it prints rather than asserts. Run by name, and
## before and after a change in turns with nothing else running, since a machine's own swing is larger
## than most changes:
##
##     tools/test.sh probes/route_grid_cost.gd
##
## Over `SEEDS` cities of the game's lattice (the fingerprint probe's family, `route_fingerprint.gd`),
## the least of `TAKES` goes at each question summed over the cities: the least is the question's own
## time, where a mean holds whatever else the machine did. A day is the tree, the region plan, the
## closures and the seals of days 1, 5 and 12, one of each act.

const SEEDS := 8
const FIRST_SEED := 31013
const SEED_STEP := 7907
const DAYS: Array[int] = [1, 5, 12]
const TAKES := 7

func run(t: TestRunner) -> void:
	var build := 0.0
	var flood := 0.0
	var blocked_flood := 0.0
	var grown := 0.0
	var planned := 0.0
	for i in SEEDS:
		var map := CityGenerator.generate(FIRST_SEED + SEED_STEP * i, Lattices.game())
		var from := map.world_to_tile(map.doorstep_world_position())
		var blocked := _discs(map)
		build += _least(func() -> void: ReachabilityGrid.build(map))
		var grid := ReachabilityGrid.build(map)
		flood += _least(func() -> void: grid.flood([from]))
		blocked_flood += _least(func() -> void: grid.flood([from], blocked))
		for day in DAYS:
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.repaint(state)
			grown += _least(func() -> void: RouteTree.for_day(map, day, null))
			planned += _least(func() -> void: _plan_a_day(map, day))
	var days := SEEDS * DAYS.size()
	print("RGC build %.2f | flood %.2f | flood round discs %.2f | tree %.2f | day %.2f"
			% [build / SEEDS, flood / SEEDS, blocked_flood / SEEDS, grown / days, planned / days])
	t.check(build > 0.0, "the grid was timed (%.2f ms over %d cities)" % [build, SEEDS])

func _plan_a_day(map: CityMap, day: int) -> void:
	var spec := DaySpec.for_day(day)
	var tree := RouteTree.for_day(map, day, null)
	var region := RegionPlanner.plan_day(Shipped.rows(), map, spec, tree)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("closures:%d:%d" % [map.city_seed(), day])
	ClosurePlanner.plan_day(Shipped.rows(), map, spec, rng, tree, region)
	var boundary := {}
	for segment in region.wall_segments() + region.door_segments():
		boundary[segment.key()] = true
	SealPlanner.plan_day(Shipped.rows(), map, spec, tree, rng, boundary,
			map.held_streets(), null, region.door_plans())

## Twelve discs of blocked tiles, as a day's obstructions lie about a city.
func _discs(map: CityMap) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = map.city_seed()
	var blocked := {}
	for _k in 12:
		var centre := Vector2i(rng.randi_range(0, map.size_in_tiles().x - 1),
				rng.randi_range(0, map.size_in_tiles().y - 1))
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				blocked[centre + Vector2i(dx, dy)] = true
	return blocked

## The least of `TAKES` goes at `question`, in ms.
func _least(question: Callable) -> float:
	var least := INF
	for _take in TAKES:
		var began := Time.get_ticks_usec()
		question.call()
		least = minf(least, float(Time.get_ticks_usec() - began) / 1000.0)
	return least
