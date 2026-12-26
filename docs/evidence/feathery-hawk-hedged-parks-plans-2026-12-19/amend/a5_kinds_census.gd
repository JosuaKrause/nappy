extends RefCounted
## Probe a5 (feathery-hawk, the amended plan): **which kinds of park a city has, and what the pick
## of the swing's park does to that.** Generation only. Over `A_SEEDS` cities of the earlier probes'
## seeds, for every configuration of `A_CONFIGS` (a1's `configs()`), a park is one of three kinds:
##
## - **open**: day 1's park (the first led walk's) and the park with the swing;
## - **two ways in**: every other park of one block, day 2's park among them;
## - **four ways in**: every other park of two blocks or four.
##
## It prints how many of each a city has and in how many cities a kind is missing, twice: with the
## swing's park as the game picks it today (`CityGenerator._plan_the_swing_park()`: a park with a
## playground, one the arc requisitions when there is one, by the seed's hash), and with the pick
## this plan proposes (**"sparing"**: the same pool and the same hash, taken first among the parks
## whose leaving for the open kind keeps a park of two ways in and one of four in the city, and
## then among the others). It prints as well how often the sparing pick names another park than
## today's, and whether that park is one the arc requisitions. A third pick, **"sparing before the
## arc"**, takes every park with a playground, the sparing ones first, and among those the ones the
## arc requisitions. It also prints the calm areas on her
## door's side of the main road and across it.
##
## Needs `a1_city_census.gd` and `h1_ways_in.gd` beside it. Prints, asserts nothing.
##     H_BLOCK=10 A_SEEDS=60 A_CONFIGS="11x11:,11x11:p2" tools/test.sh probes/a5_kinds_census.gd

const H1 := preload("res://tests/probes/h1_ways_in.gd")
const A1 := preload("res://tests/probes/a1_city_census.gd")

static var SEEDS := 60 if OS.get_environment("A_SEEDS") == "" else OS.get_environment("A_SEEDS").to_int()

func run(t: TestRunner) -> void:
	# The city's size and the parks' option are put back, so that the run leaves the game's settings as it found them.
	var blocks_before := Tuning.CITY_BLOCKS
	var parks_before := OS.get_environment("A_PARKS")
	for config in A1.configs():
		A1.use(config)
		_run_one()
	Tuning.CITY_BLOCKS = blocks_before
	OS.set_environment("A_PARKS", parks_before)
	t.check(true, "printed")

## The kinds a city has when `swing` is the park with the swing: [open, two ways in, four ways in].
static func _kinds(parks: Array[Dictionary], day_one: Vector2i, swing: Vector2i) -> Array[int]:
	var found: Array[int] = [0, 0, 0]
	for park in parks:
		var block: Vector2i = park["block"]
		if block == day_one or block == swing:
			found[0] += 1
		elif int(park["size"]) == 1:
			found[1] += 1
		else:
			found[2] += 1
	return found

func _run_one() -> void:
	var lattice := H1.lattice()
	var made := 0
	var numbers := {}
	var tallies := {}
	for i in SEEDS:
		var seed_value := 4400 + i * 31
		var map := CityGenerator.generate(seed_value, lattice)
		if map == null:
			continue
		made += 1
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), 1)
		map.repaint(state)
		var walks := TutorialWalks.on(map)
		var day_one := walks.route_for(DaySpec.for_day(1).tutorial_walk()).park_block()
		var day_two := walks.route_for(DaySpec.TutorialWalk.SECOND).park_block()
		var swing := CityGenerator.swing_park(map)
		var parks: Array[Dictionary] = []
		# The two sides of the main road: the calm areas on her door's side and across it.
		var road_x := lattice.up().start_of(map.main_road_corridor())
		var home_x := map.world_to_tile(map.doorstep_world_position()).x
		var her_side := 0
		var across := 0
		for area in ClosurePlanner.calm_areas(map):
			if (area.rect.get_center().x < road_x) == (home_x < road_x):
				her_side += 1
			else:
				across += 1
		A1._add(numbers, "calm areas on her door's side of the main road", her_side)
		A1._add(numbers, "calm areas across the main road", across)
		for area in ClosurePlanner.calm_areas(map):
			if map.starting_purpose(area.block) != GameEnums.BlockPurpose.PARK:
				continue
			var lot := map.lot_blocks(area.block).size
			var plan: BlockPlan = map.plan_of(area.block)
			var layout: BlockLayout = map.layout_of(area.block)
			# Whether the arc takes it by itself: a requisition that is not the swing's own step.
			var arc_takes := false
			for step in plan.steps_in_order():
				if step.purpose == GameEnums.BlockPurpose.REQUISITIONED and step.cause != GameEnums.BlockCause.TAKEN:
					arc_takes = true
			parks.append({"block": area.block, "size": lot.x * lot.y,
					"playground": layout != null and layout.has_playground(), "arc": arc_takes})
		var with_playground := 0
		var day_two_size := 0
		var day_one_size := 0
		for park in parks:
			if park["playground"]:
				with_playground += 1
			if park["block"] == day_two:
				day_two_size = park["size"]
			if park["block"] == day_one:
				day_one_size = park["size"]
		A1._add(numbers, "parks a city", parks.size())
		A1._add(numbers, "parks with a playground a city", with_playground)
		_tally(tallies, "day 1's park has blocks: %d" % day_one_size)
		_tally(tallies, "day 2's park has blocks: %d" % day_two_size)
		if day_one == day_two:
			_tally(tallies, "day 1's park is day 2's")
		# The sparing pick: the game's pool and hash, the parks that leave both hedged kinds standing first.
		var pool: Array[Dictionary] = []
		for park in parks:
			if park["playground"] and park["arc"]:
				pool.append(park)
		if pool.is_empty():
			for park in parks:
				if park["playground"]:
					pool.append(park)
		var sparing: Array[Dictionary] = []
		for park in pool:
			var kinds := _kinds(parks, day_one, park["block"])
			if kinds[1] > 0 and kinds[2] > 0:
				sparing.append(park)
		if sparing.is_empty():
			# No park leaves both: keep the larger kind, which fewer cities have.
			for park in pool:
				if _kinds(parks, day_one, park["block"])[2] > 0:
					sparing.append(park)
		if sparing.is_empty():
			sparing = pool
		var spared: Vector2i = swing
		if not sparing.is_empty():
			spared = sparing[posmod(hash("swing park:%d" % map.city_seed()), sparing.size())]["block"]
		# The sparing pick put before the arc's: every park with a playground, the sparing ones first, and among
		# those the ones the arc requisitions.
		var every: Array[Dictionary] = []
		for park in parks:
			if park["playground"]:
				every.append(park)
		var first: Array[Dictionary] = []
		for park in every:
			var kinds := _kinds(parks, day_one, park["block"])
			if kinds[1] > 0 and kinds[2] > 0:
				first.append(park)
		if first.is_empty():
			for park in every:
				if _kinds(parks, day_one, park["block"])[2] > 0:
					first.append(park)
		if first.is_empty():
			first = every
		var arc_first: Array[Dictionary] = []
		for park in first:
			if park["arc"]:
				arc_first.append(park)
		if not arc_first.is_empty():
			first = arc_first
		var spared_first: Vector2i = swing
		if not first.is_empty():
			spared_first = first[posmod(hash("swing park:%d" % map.city_seed()), first.size())]["block"]
		for rule: String in ["today's pick", "the sparing pick", "sparing before the arc"]:
			var chosen := swing if rule == "today's pick" else spared if rule == "the sparing pick" else spared_first
			var kinds := _kinds(parks, day_one, chosen)
			A1._add(numbers, "%s: open parks a city" % rule, kinds[0])
			A1._add(numbers, "%s: parks with two ways in a city" % rule, kinds[1])
			A1._add(numbers, "%s: parks with four ways in a city" % rule, kinds[2])
			if kinds[1] == 0:
				_tally(tallies, "%s: cities with no park of two ways in" % rule)
			if kinds[2] == 0:
				_tally(tallies, "%s: cities with no park of four ways in" % rule)
			if kinds[1] > 0 and kinds[2] > 0:
				_tally(tallies, "%s: cities with all three kinds" % rule)
			if day_two != chosen and day_two != day_one and day_two_size == 1:
				_tally(tallies, "%s: cities where day 2's park has a hedge with two ways in" % rule)
			if chosen == day_one:
				_tally(tallies, "%s: cities where the swing's park is day 1's" % rule)
			if chosen == day_two:
				_tally(tallies, "%s: cities where the swing's park is day 2's" % rule)
			for park in parks:
				if park["block"] == chosen:
					_tally(tallies, "%s: the swing's park has blocks: %d" % [rule, park["size"]])
					if park["arc"]:
						_tally(tallies, "%s: cities where the arc takes the swing's park by itself" % rule)
		if spared != swing:
			_tally(tallies, "cities where the sparing pick names another park than today's")
	print("A5 block %d, city %s blocks, parks option '%s', %d cities of %d seeds" % [
			lattice.block(), Tuning.CITY_BLOCKS, OS.get_environment("A_PARKS"), made, SEEDS])
	var keys := numbers.keys()
	keys.sort()
	for key: String in keys:
		print("A5 %s: %s" % [key, H1._stats(numbers[key])])
	keys = tallies.keys()
	keys.sort()
	for key: String in keys:
		print("A5 %s: %d of %d" % [key, tallies[key], made])
	print("A5 ==")

static func _tally(into: Dictionary, key: String) -> void:
	into[key] = int(into.get(key, 0)) + 1
