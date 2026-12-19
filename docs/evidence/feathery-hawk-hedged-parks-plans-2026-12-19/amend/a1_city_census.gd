extends RefCounted
## Probe a1 (feathery-hawk, the amended plan): **what a city is made of, by its size and its parks.**
## Generation only, no day is planned. Over `A_SEEDS` cities (60) of the earlier probes' seeds
## (4400 + 31 a city), on the lattice `H_BLOCK` names (h1's `lattice()`), with the city's blocks from
## `A_COLS` and `A_ROWS` and the parks' option from `A_PARKS` (both read by the scratch patch
## `scratch.patch` beside this file), it prints:
##
## - how long a city takes to make, how many seeds it tried, and whether the last one passed;
## - the map in tiles, its junctions, its streets and the tiles she can stand on;
## - the calm areas by kind and footprint, the parks by size, the calm ground in tiles;
## - the blocks by what they start as (shops are COMMERCIAL, houses RESIDENTIAL and COURTYARD);
## - her walk from her door, on empty streets, to the nearest calm areas, the nearest park, the park
##   with the swing, the main road, each precinct (the first is the waterfront's), the power
##   station's door, and the escape's two chains;
## - for every park a hedge could stand round: from each corner of its lot onto its lawn with two
##   ways in (the middle of two sides that meet) and with four (the middle of every side), and from
##   one way in round the outside to the nearest other.
##
## Needs `h1_ways_in.gd` beside it in `tests/probes/`. Prints, asserts nothing.
##     H_BLOCK=10 A_COLS=13 A_ROWS=11 A_PARKS=p2 tools/test.sh probes/a1_city_census.gd

const H1 := preload("res://tests/probes/h1_ways_in.gd")

static var SEEDS := 60 if OS.get_environment("A_SEEDS") == "" else OS.get_environment("A_SEEDS").to_int()

static func _add(into: Dictionary, key: String, value: int) -> void:
	if not into.has(key):
		into[key] = [] as Array[int]
	(into[key] as Array[int]).append(value)

static func _least_in(map: CityMap, field: PackedInt32Array, rect: Rect2i) -> int:
	var best := -1
	for tile in map.rect_tiles(rect):
		if map.reaches(field, tile):
			var d := map.distance_at(field, tile)
			if best < 0 or d < best:
				best = d
	return best

## The tiles outside `rect` beside the tiles of `way`.
static func _threshold(map: CityMap, rect: Rect2i, way: Array) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for tile: Vector2i in way:
		for side in H1.SIDES:
			if not rect.has_point(tile + side) and map.is_walkable(tile + side):
				found.append(tile + side)
	return found

## The cities to measure, from `A_CONFIGS`: `COLSxROWS:PARKS:FLAGS` by comma, as `13x11:p2,11x11::h`. PARKS is
## the scratch patch's option (none, `p1`: one more park of two blocks, counted among the calm areas a city
## rolls; `p2`: the same on top of them; `p3`: the first zone, the square, is always a park). The flag `h`
## asks a1 for the hedges' walks. Unset, one city of `A_COLS`, `A_ROWS` and `A_PARKS`.
static func configs() -> Array[Dictionary]:
	var text := OS.get_environment("A_CONFIGS")
	if text == "":
		text = "%dx%d:%s:h" % [Tuning.CITY_BLOCKS.x, Tuning.CITY_BLOCKS.y, OS.get_environment("A_PARKS")]
	var found: Array[Dictionary] = []
	for part in text.split(","):
		var fields := part.split(":")
		var size := fields[0].split("x")
		found.append({"blocks": Vector2i(size[0].to_int(), size[1].to_int()),
				"parks": fields[1] if fields.size() > 1 else "", "flags": fields[2] if fields.size() > 2 else ""})
	return found

## Makes every city from here on one of `config`: the scratch patch reads both.
static func use(config: Dictionary) -> void:
	Tuning.CITY_BLOCKS = config["blocks"]
	OS.set_environment("A_PARKS", str(config["parks"]))

func run(t: TestRunner) -> void:
	# The city's size and the parks' option are put back, so that the run leaves the game's settings as it found them.
	var blocks_before := Tuning.CITY_BLOCKS
	var parks_before := OS.get_environment("A_PARKS")
	for config in configs():
		use(config)
		_run_one(str(config["flags"]).contains("h"))
	Tuning.CITY_BLOCKS = blocks_before
	OS.set_environment("A_PARKS", parks_before)
	t.check(true, "printed")

func _run_one(with_hedges: bool) -> void:
	var lattice := H1.lattice()
	var made := 0
	var failed := 0
	var ms: Array[int] = []
	var tried: Array[int] = []
	var numbers := {}
	var census := {}
	var per_city := {}
	var purposes := {}
	var hedges := {}
	for i in SEEDS:
		var seed_value := 4400 + i * 31
		var start := Time.get_ticks_msec()
		var map := CityGenerator.generate(seed_value, lattice)
		ms.append(Time.get_ticks_msec() - start)
		if map == null:
			continue
		made += 1
		tried.append(map.city_seed() - seed_value + 1)
		if CityGenerator._validate(map) != "":
			failed += 1
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), 1)
		map.repaint(state)
		var walks := TutorialWalks.on(map)
		var day_one := walks.route_for(DaySpec.for_day(1).tutorial_walk()).park_block()
		var swing := CityGenerator.swing_park(map)
		var home := map.world_to_tile(map.doorstep_world_position())
		var field := map.walk_field(home)
		_add(numbers, "tiles she can stand on", map.reach_count(field))
		_add(numbers, "streets the city has", map.street_segments().size())
		_add(numbers, "streets a calm zone or a building took",
				map.street_network().segments().size() - map.street_segments().size())
		# The calm areas.
		var areas := ClosurePlanner.calm_areas(map)
		var walks_to: Array[int] = []
		var park_walks: Array[int] = []
		var counts := {"calm areas": 0, "open calm areas (no courtyard)": 0, "parks": 0,
				"parks of one block": 0, "parks of two blocks": 0, "parks of four blocks": 0,
				"calm areas of two blocks or more": 0, "calm ground, tiles": 0, "park ground, tiles": 0,
				"parks of one block that are neither day 1's nor the swing's": 0,
				"parks of two blocks or more that are not the swing's": 0,
				"day 2's park is the swing's (1) or not (0)": 0, "the swing's park has two blocks or more (1) or not (0)": 0}
		var day_two := walks.route_for(DaySpec.TutorialWalk.SECOND).park_block()
		if day_two == swing:
			counts["day 2's park is the swing's (1) or not (0)"] = 1
		for area in areas:
			var purpose := map.starting_purpose(area.block)
			var name: String = GameEnums.BlockPurpose.keys()[purpose]
			var lot := map.lot_blocks(area.block).size
			var size := lot.x * lot.y
			var tag := "%s %dx%d" % [name, lot.x, lot.y]
			census[tag] = int(census.get(tag, 0)) + 1
			var ground := 0
			for tile in map.rect_tiles(area.rect):
				if Tile.is_calm(map.tile_at(tile)):
					ground += 1
			counts["calm areas"] += 1
			counts["calm ground, tiles"] += ground
			if size > 1:
				counts["calm areas of two blocks or more"] += 1
			if purpose != GameEnums.BlockPurpose.COURTYARD:
				counts["open calm areas (no courtyard)"] += 1
			var d := H1._nearest(map, field, area.rect)
			walks_to.append(d)
			if purpose == GameEnums.BlockPurpose.PARK:
				counts["parks"] += 1
				counts["park ground, tiles"] += ground
				counts["parks of %s" % ("one block" if size == 1 else "two blocks" if size == 2 else "four blocks")] += 1
				park_walks.append(d)
				if area.block == swing:
					_add(numbers, "her door to the park with the swing, tiles", d)
				if size > 1:
					_add(numbers, "her door to a park of two blocks or more, tiles (one line a park)", d)
				if size == 1 and area.block != day_one and area.block != swing:
					counts["parks of one block that are neither day 1's nor the swing's"] += 1
				if size > 1 and area.block != swing:
					counts["parks of two blocks or more that are not the swing's"] += 1
				if size > 1 and area.block == swing:
					counts["the swing's park has two blocks or more (1) or not (0)"] = 1
				# What a hedge round it costs on foot, on empty streets.
				if with_hedges and area.block != day_one and area.block != swing:
					_hedge_walks(map, area.rect, "%dx%d" % [lot.x, lot.y], hedges, seed_value, area.block)
		for key: String in counts:
			_add(per_city, key, counts[key])
		walks_to.sort()
		park_walks.sort()
		_add(numbers, "her door to the nearest calm area, tiles", walks_to[0])
		_add(numbers, "her door to the second nearest, tiles", walks_to[1])
		_add(numbers, "her door to the third nearest, tiles", walks_to[2])
		_add(numbers, "her door to the farthest calm area, tiles", walks_to[walks_to.size() - 1])
		_add(numbers, "her door to the middle calm area of the city, tiles", walks_to[walks_to.size() / 2])
		_add(numbers, "her door to the nearest park, tiles", park_walks[0])
		for reach: int in [80, 120, 160]:
			_add(numbers, "calm areas within %d tiles of her door" % reach,
					walks_to.filter(func(n: int) -> bool: return n >= 0 and n <= reach).size())
		# The blocks by what they start as.
		var by := {}
		for y in Tuning.CITY_BLOCKS.y:
			for x in Tuning.CITY_BLOCKS.x:
				var name: String = GameEnums.BlockPurpose.keys()[map.starting_purpose(map.anchor_of(Vector2i(x, y)))]
				by[name] = int(by.get(name, 0)) + 1
		for name: String in GameEnums.BlockPurpose.keys():
			_add(purposes, name, int(by.get(name, 0)))
		# The main road, the precincts, the station.
		var road := lattice.up()
		var road_rect := Rect2i(road.start_of(map.main_road_corridor()), 0, road.width(), lattice.map_tiles().y)
		_add(numbers, "her door to the main road, tiles", _least_in(map, field, road_rect))
		_add(numbers, "the main road's street, blocks east (+) or west (-) of her block's west side",
				map.main_road_corridor() - CityGenerator.home_block().x)
		var p := 0
		for span in map.precinct_stretches():
			_add(numbers, "her door to the %s, tiles" % ("waterfront's precinct" if p == 0 else "inland precinct"),
					_least_in(map, field, CityGenerator._precinct_rect(span, lattice)))
			p += 1
		if map.has_power_station():
			_add(numbers, "her door to the power station's door, tiles",
					_least_in(map, field, map.power_station_door_tiles().grow(1)))
		# The escape's two chains.
		var escape_start := Time.get_ticks_msec()
		var plan := FinalePlanner.route(map)
		_add(numbers, "the escape planned, ms", Time.get_ticks_msec() - escape_start)
		for chain in plan.chains:
			var which := CityExit.name_of(chain.exit_kind)
			_add(numbers, "the escape's chain to the %s, cells" % which, chain.cells.size())
			_add(numbers, "the escape's chain to the %s, calm areas passed" % which, chain.stops.size())
			_add(numbers, "the escape's chain to the %s, incomplete (1) or whole (0)" % which, 0 if chain.complete else 1)
		_add(numbers, "the escape's open streets", plan.open_streets.size())
	print("A1 block %d, city %s blocks, parks option '%s', map %s tiles (%s px), %d junctions, %d cities of %d seeds, %d of them failing a guarantee"
			% [lattice.block(), Tuning.CITY_BLOCKS, OS.get_environment("A_PARKS"), lattice.map_tiles(),
			lattice.map_tiles() * Tuning.TILE_SIZE,
			(Tuning.CITY_BLOCKS.x + 1) * (Tuning.CITY_BLOCKS.y + 1), made, SEEDS, failed])
	print("A1 a city made, ms: %s" % H1._stats(ms))
	print("A1 seeds tried a city: %s" % H1._stats(tried))
	var tags := census.keys()
	tags.sort()
	for tag: String in tags:
		print("A1 census %-28s %4d  (%.2f a city)" % [tag, census[tag], float(census[tag]) / made])
	for key: String in per_city:
		print("A1 a city, %s: %s; cities with none %d" % [key, H1._stats(per_city[key]),
				(per_city[key] as Array[int]).filter(func(v: int) -> bool: return v == 0).size()])
	for key: String in purposes:
		print("A1 blocks that start as %s: %s" % [key, H1._stats(purposes[key])])
	var keys := numbers.keys()
	keys.sort()
	for key: String in keys:
		print("A1 %s: %s" % [key, H1._stats(numbers[key])])
	keys = hedges.keys()
	keys.sort()
	for key: String in keys:
		print("A1 hedge, %s: %s" % [key, H1._stats(hedges[key])])
	print("A1 ==")

## For one park's lot, on empty streets: the walk from each corner of the lot onto the lawn, and from one
## way in round the outside to the nearest other, with two ways in and with four.
static func _hedge_walks(map: CityMap, rect: Rect2i, shape: String, hedges: Dictionary, seed_value: int,
		block: Vector2i) -> void:
	var base: Array[Vector2i] = []
	for tile: Vector2i in map.post_tiles():
		base.append(tile)
	for kind: String in ["mid2adj", "mid4"]:
		var ways := H1._ways_in(rect, kind, absi(hash("%d:%s" % [seed_value, block])))
		var posts := base.duplicate()
		posts.append_array(H1._hedge(rect, ways))
		map._blocked.lay_posts(posts)
		var name := "park %s, %s" % [shape, "two ways in" if kind == "mid2adj" else "four ways in"]
		var worst := 0
		for corner in H1._corners(rect):
			var d := H1._nearest(map, map.walk_field(corner), rect)
			_add(hedges, "%s, from a corner onto the lawn, tiles" % name, d)
			worst = maxi(worst, d)
		_add(hedges, "%s, from its worst corner onto the lawn, tiles" % name, worst)
		var shut := {}
		for tile in map.rect_tiles(rect):
			shut[tile] = true
		for g in ways.size():
			var from := _threshold(map, rect, ways[g])
			if from.is_empty():
				continue
			var round_it := map.walk_field_from(from, shut)
			var nearest := -1
			for h in ways.size():
				if h == g:
					continue
				for tile in _threshold(map, rect, ways[h]):
					if map.reaches(round_it, tile):
						var d := map.distance_at(round_it, tile)
						if nearest < 0 or d < nearest:
							nearest = d
			_add(hedges, "%s, from one way in round the outside to the nearest other, tiles" % name, nearest)
	map._blocked.lay_posts(base)
