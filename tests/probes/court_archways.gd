extends RefCounted
## **What a courtyard's second archway does to the city**, printed so the number of archways
## (`CityGenerator.COURTYARD_ARCHWAYS`) can be turned from one to two knowing what it changes. Not a
## suite: it prints rather than asserts. Run by name:
##
##     COURT_SEEDS=200 COURT_DAYS=14 tools/test.sh probes/court_archways.gd
##
## Over `COURT_SEEDS` seeds (60 when it is not set) and on each of two lattices, the game's and the fixture of
## the plan for the city at people's scale (blocks of 10 on streets of 7 and 6 with the least rows 4), at
## one archway and at two, it prints per configuration:
##
## - `CITIES`: seeds whose first attempt is a city (`CityGenerator._validate()` says nothing), and for each
##   one that is not, what the first problem was;
## - `COURTS`: the blocks with a court (a block's own and an apartment complex's), the courts with one and
##   with two archways, the pairs on opposite sides and on adjacent sides, and the courts that two
##   different streets lead to (`ClosurePlanner.calm_areas()`' access);
## - `ROUTES`: over the first `COURT_DAYS` days of each city (1 when not set), the days a route of the
##   day's tree ends at a court's archway and the days it carries both archways of one court, so runs
##   through it; and how many calm areas a day leaves her within reach of, with the day's own closures
##   (`ClosurePlanner.plan_day()`), counted as `tests/routes_closures_rig.gd` counts them;
## - `FP`, per seed, the hash of the tiles, of the lots and of the layouts. With `COURT_FP_ONLY` set
##   nothing else is printed and only the generator's own number is asked, so `grep ^FP` on main and on a
##   branch tells a change of cities from none.
##
## Probes read private members of the generator (`_attempt()`, `_validate()`), which a suite does not.

const BASE_SEED := 1000
const SEED_STEP := 7919

func run(t: TestRunner) -> void:
	var seeds := _number("COURT_SEEDS", 60)
	var days := _number("COURT_DAYS", 1)
	var fingerprints_only := OS.get_environment("COURT_FP_ONLY") != ""
	var configs: Array[Dictionary] = [
		{"name": "game", "lattice": Lattices.game(), "least": CityGenerator.MIN_BUILDING_ROWS},
		{"name": "fixture", "lattice": Lattices.seven_up_six_across(10, 2), "least": 4},
	]
	var archway_counts: Array[int] = [1, 2]
	if fingerprints_only:
		archway_counts = [CityGenerator.COURTYARD_ARCHWAYS]
	for config in configs:
		for archways in archway_counts:
			_measure(config, archways, seeds, days, fingerprints_only)
	t.check(true, "printed")

func _number(name: String, otherwise: int) -> int:
	var text := OS.get_environment(name)
	return int(text) if text != "" else otherwise

func _measure(config: Dictionary, archways: int, seeds: int, days: int, fingerprints_only: bool) -> void:
	var lattice: StreetLattice = config["lattice"]
	var least: int = config["least"]
	var label := "%s least %d archways %d" % [config["name"], least, archways]
	var made := 0
	var reasons := {}
	var courts := 0
	var by_count := {}
	var opposite := 0
	var adjacent := 0
	var two_streets := 0
	var calm_areas_days := 0
	var calm_in_reach := 0
	var days_with_a_court_route := 0
	var days_through := 0
	var days_asked := 0
	for i in seeds:
		var seed_value := BASE_SEED + i * SEED_STEP
		var map := CityGenerator.generate(seed_value, lattice, least, archways)
		var layouts := ""
		for block: Vector2i in map.blocks_with_layouts():
			layouts += "%s%s" % [block, (map.layout_of(block) as BlockLayout).capture()]
		print("FP %s %d tiles %d lots %d layouts %d" % [label, seed_value, hash(map.tile_types()),
				hash(str(map.building_lots())), hash(layouts)])
		if fingerprints_only:
			continue
		var first := CityGenerator._attempt(seed_value, lattice, {}, least, archways)
		var problem := CityGenerator._validate(first)
		if problem == "":
			made += 1
		else:
			var key := problem.substr(0, 40)
			reasons[key] = int(reasons.get(key, 0)) + 1
		var areas := ClosurePlanner.calm_areas(map)
		for block: Vector2i in map.blocks_with_layouts():
			if map.starting_purpose(block) != GameEnums.BlockPurpose.COURTYARD:
				continue
			var layout: BlockLayout = map.layout_of(block)
			var rects := layout.passage_rects()
			courts += 1
			by_count[rects.size()] = int(by_count.get(rects.size(), 0)) + 1
			if rects.size() == 2:
				var court := layout.open_ground()
				if _side(rects[0], court) / 2 == _side(rects[1], court) / 2:
					opposite += 1
				else:
					adjacent += 1
			for area in areas:
				if area.block == block and area.access.size() >= 2:
					two_streets += 1
		var home := ClosurePlanner.home_street(map)
		for day in range(1, days + 1):
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.repaint(state)
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("closures:%d:%d" % [map.city_seed(), day])
			var tree := RouteTree.for_day(map, day, _tutorial(map, day))
			var closed := {}
			for closure in ClosurePlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), rng, tree):
				closed[closure.street_key()] = true
			var blocked := map.blocked_segments(closed)
			for area in ClosurePlanner.calm_areas(map):
				calm_areas_days += 1
				if map.street_network().route_count(home, area.access, blocked, 1) >= 1:
					calm_in_reach += 1
			days_asked += 1
			var ends := false
			var through := false
			for block: Vector2i in map.blocks_with_layouts():
				if map.starting_purpose(block) != GameEnums.BlockPurpose.COURTYARD:
					continue
				var carried := 0
				for rect in (map.layout_of(block) as BlockLayout).passage_rects():
					for tile in map.rect_tiles(rect):
						if tree.carries_a_route(tile):
							carried += 1
							break
				ends = ends or carried > 0
				through = through or carried > 1
			days_with_a_court_route += int(ends)
			days_through += int(through)
	if fingerprints_only:
		return
	print("CITIES %s: %d of %d first attempts are cities; first problems %s" % [label, made, seeds, reasons])
	print("COURTS %s: %d courts, by archways %s, two archways opposite %d adjacent %d, reached from two streets %d"
			% [label, courts, by_count, opposite, adjacent, two_streets])
	print("ROUTES %s: %d city-days; a route of the tree ends at a court's archway on %d, carries two archways of one court on %d; calm areas in reach %d of %d (%.2f of %.2f a day)"
			% [label, days_asked, days_with_a_court_route, days_through, calm_in_reach, calm_areas_days,
			float(calm_in_reach) / maxf(1.0, float(days_asked)),
			float(calm_areas_days) / maxf(1.0, float(days_asked))])

## Which side of `court` the archway is on: 0 north, 1 south, 2 west, 3 east.
func _side(archway: Rect2i, court: Rect2i) -> int:
	var across := archway.position.x >= court.position.x and archway.position.x < court.end.x
	if across and archway.end.y == court.position.y:
		return 0
	if across and archway.position.y == court.end.y:
		return 1
	if archway.end.x == court.position.x:
		return 2
	return 3

## The tutorial route of the day whose spec walks one, null on every other.
func _tutorial(map: CityMap, day: int) -> TutorialRoute:
	var walk := DaySpec.for_day(day).tutorial_walk()
	if walk == DaySpec.TutorialWalk.NONE:
		return null
	var walks := TutorialWalks.on(map)
	return walks.route_for(walk)
