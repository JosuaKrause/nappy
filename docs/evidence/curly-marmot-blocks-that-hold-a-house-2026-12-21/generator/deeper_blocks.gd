extends RefCounted
## **What the generator makes of blocks that are deeper**, and how many of the houses in them are deep enough to live in.
## A probe, not a suite: it prints. Run in a throwaway copy of the tree with `depth.patch` laid over it, which gives a
## block a depth apart from its width:
##
##     DEEPER_FROM=0 tools/test.sh probes/deeper_blocks.gd
##
## `DEEPER_FROM` is the first case to run. Each case is a block's columns and rows, the least rows of a house
## (`CityGenerator.MIN_BUILDING_ROWS`) and how many seeds, which are 4400 + 31 i, as the plans' probes used. Floors are
## 64 px, two rows, rolled from `City._HEIGHT_TILES` as the game rolls them, and capped so that `KEEPS` rows of roof are
## left, one floor at the least.
##
## Square blocks of 10 to 14 are laid over 100 seeds with the least rows of the game (2) and of the plan (4), and blocks
## 10 wide and 12 deep over 40, beside those of 10 by 10 over the same 40.
const CASES: Array[Vector4i] = [
	Vector4i(10, 10, 2, 100), Vector4i(11, 11, 2, 100), Vector4i(12, 12, 2, 100), Vector4i(13, 13, 2, 100), Vector4i(14, 14, 2, 100),
	Vector4i(10, 10, 4, 100), Vector4i(11, 11, 4, 100), Vector4i(12, 12, 4, 100), Vector4i(13, 13, 4, 100), Vector4i(14, 14, 4, 100),
	Vector4i(10, 10, 2, 40), Vector4i(10, 10, 4, 40), Vector4i(10, 12, 2, 40), Vector4i(10, 12, 4, 40),
]
const KEEPS: Array[int] = [2, 3]
const HOMES: Array[GameEnums.BlockPurpose] = [
	GameEnums.BlockPurpose.RESIDENTIAL, GameEnums.BlockPurpose.COMMERCIAL, GameEnums.BlockPurpose.COURTYARD,
]

func run(t: TestRunner) -> void:
	for case: Vector4i in CASES.slice(OS.get_environment("DEEPER_FROM").to_int()):
		_measure(case.x, case.y, case.z, case.w)
	t.check(true, "printed")

func _measure(wide: int, deep: int, least: int, seeds: int) -> void:
	var lattice := StreetLattice.new(wide, Tuning.SIDEWALK_WIDTH, Tuning.ROAD_TILES_ACROSS, Tuning.ROAD_TILES_UP,
			Tuning.SIDEWALK_PX_ACROSS, Tuning.ROAD_PX_ACROSS, Tuning.SIDEWALK_PX_UP, Tuning.ROAD_PX_UP, deep)
	var tiles := lattice.map_tiles()
	var raw_ok := 0
	var made := 0
	var problems_by_kind := {}
	var walks: Array[int] = []
	var by_depth := {}
	var roofs := {2: {}, 3: {}, 0: {}}
	var court_bands := {}
	var courts := {}
	var cities_with_a_court := 0
	var alleys := {}
	var yards := {}
	var lots := 0
	var ground := {}
	var where := {}
	for i in seeds:
		var seed_value := 4400 + i * 31
		var map: CityMap = null
		for attempt in CityGenerator.MAX_ATTEMPTS:
			var tried := CityGenerator._attempt(seed_value + attempt, lattice, {}, least)
			var problems := CityGenerator.validation_problems(tried, attempt == 0)
			if attempt == 0:
				raw_ok += int(problems.is_empty())
				for problem in problems:
					_count(problems_by_kind, _kind(problem))
			if problems.is_empty():
				map = tried
				break
		if map == null:
			continue
		made += 1
		walks.append(map.home_to_nearest_calm())
		var blocks := {}
		for x in Tuning.CITY_BLOCKS.x:
			for y in Tuning.CITY_BLOCKS.y:
				for tile in map.rect_tiles(lattice.block_rect(Vector2i(x, y))):
					blocks[GameEnums.TileType.keys()[map.tile_at(tile)]] = int(blocks.get(GameEnums.TileType.keys()[map.tile_at(tile)], 0)) + 1
		for kind: String in blocks:
			ground[kind] = int(ground.get(kind, 0)) + int(blocks[kind])
		var single := 0
		for court in map.courtyard_lots():
			_count(courts, "%dx%d" % [court.size.x, court.size.y])
			if court.size.x < wide:
				single += 1
				var block := lattice.block_rect(lattice.block_of(court.position))
				_count(court_bands, "%d and %d" % [court.position.y - block.position.y, block.end.y - court.end.y])
		cities_with_a_court += int(single > 0)
		for alley in map.alley_lots():
			if alley.size.x > alley.size.y:
				var block := lattice.block_rect(lattice.block_of(alley.position))
				_count(alleys, "%d and %d" % [alley.position.y - block.position.y, block.end.y - alley.end.y])
		for yard in map.front_yard_lots():
			_count(yards, "%dx%d" % [yard.size.x, yard.size.y])
		var home := map.home_block_coordinate()
		for lot in map.building_lots():
			var block := lattice.block_of(lot.position)
			if not HOMES.has(map.starting_purpose(block)) or block == home:
				continue
			lots += 1
			if lot.size.y < 5:
				_count(where, _beside(map, lattice, lot, block))
			_count(by_depth, lot.size.y)
			for keep in KEEPS:
				_count(roofs[keep], lot.size.y - 2 * _floors(map, lot, block, keep))
			_count(roofs[0], lot.size.y - _rows_of_wall_now(map, lot, block))
	print("DEEP == block %d by %d, least rows %d: map %s tiles, %s px, %d tiles in all" % [wide, deep, least, tiles,
			Vector2i(lattice.grid().start_of(tiles)), tiles.x * tiles.y])
	print("DEEP seeds that make a city themselves %d of %d, cities found %d" % [raw_ok, seeds, made])
	_print("problem on a raw seed", problems_by_kind)
	if made == 0:
		return
	walks.sort()
	print("DEEP her door to the nearest calm ground, tiles: median %d, %d to %d" % [walks[walks.size() / 2], walks[0], walks[-1]])
	_print("courts", courts)
	print("DEEP cities with a court inside one block: %d of %d" % [cities_with_a_court, made])
	_print("rows north and south of a court inside a block", court_bands)
	_print("rows north and south of an alley across a block", alleys)
	_print("front yards", yards)
	for kind: String in ground:
		ground[kind] = roundi(float(ground[kind]) / made)
	_print("tiles inside the blocks, a city", ground)
	_print("where a house of under 5 rows stands", where)
	print("DEEP lots of homes, shops and courts, hers left out: %d" % lots)
	_print("their rows", by_depth)
	print("DEEP lots of 5 rows or more, which can hold a floor and a roof of 96: %.1f%%" % _share(by_depth, 5))
	for keep in KEEPS:
		_print("rows of roof, floors capped to leave %d" % keep, roofs[keep])
		print("DEEP houses with a roof of 96 or more, floors capped to leave %d rows: %.1f%%; of 128 or more %.1f%%"
				% [keep, _share(roofs[keep], 3), _share(roofs[keep], 4)])
	print("DEEP houses with a roof of 96 or more as the game draws them today: %.1f%%; of 128 or more %.1f%%"
			% [_share(roofs[0], 3), _share(roofs[0], 4)])

## What cut a shallow house: its rows and what lies in its block.
func _beside(map: CityMap, lattice: StreetLattice, lot: Rect2i, block: Vector2i) -> String:
	if not lattice.block_rect(block).encloses(lot):
		return "%d rows, over a street" % lot.size.y
	var round_it := lot.grow(1)
	var what: Array[String] = []
	for alley in map.alley_lots():
		if round_it.intersects(alley) and alley.size.x > alley.size.y:
			what.append("an alley across")
	for court in map.courtyard_lots():
		if round_it.intersects(court):
			what.append("a court")
	for square in map.square_lots():
		if round_it.intersects(square):
			what.append("a plaza")
	return "%d rows, beside %s" % [lot.size.y, " and ".join(what) if not what.is_empty() else "something else"]

## The floors of the plan's fronts, two rows each.
func _floors(map: CityMap, lot: Rect2i, block: Vector2i, keep: int) -> int:
	return maxi(1, mini(_rolled(map, lot, block), (lot.size.y - keep) / 2))

## The rows of wall the game gives a lot today (`City._height_for()`): one for each floor rolled, half as high as the plan's.
func _rows_of_wall_now(map: CityMap, lot: Rect2i, block: Vector2i) -> int:
	return mini(_rolled(map, lot, block), mini(lot.size.y - 1, floori(lot.size.y * City.MAX_HEIGHT_FRACTION)))

func _rolled(map: CityMap, lot: Rect2i, block: Vector2i) -> int:
	var range_of: Vector2i = City._HEIGHT_TILES[map.starting_purpose(block)]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("h:%d:%d:%d" % [map.city_seed(), lot.position.x, lot.position.y])
	return rng.randi_range(range_of.x, range_of.y)

func _count(table: Dictionary, key: Variant) -> void:
	table[key] = int(table.get(key, 0)) + 1

func _share(table: Dictionary, from: int) -> float:
	var all := 0
	var over := 0
	for key: int in table:
		all += int(table[key])
		over += int(table[key]) if key >= from else 0
	return 100.0 * over / maxf(all, 1.0)

## A problem with its numbers and places left out, so that alike ones are counted together.
func _kind(problem: String) -> String:
	var plain := RegEx.create_from_string("\\[[^\\]]*\\]|\\([^)]*\\)").sub(problem, "", true)
	return RegEx.create_from_string("\\d+ of \\d+").sub(plain, "N of N", true)

func _print(label: String, table: Dictionary) -> void:
	var keys := table.keys()
	keys.sort()
	var parts: Array[String] = []
	for key: Variant in keys:
		parts.append("%s: %d" % [key, table[key]])
	print("DEEP %s: %s" % [label, "; ".join(parts) if not parts.is_empty() else "none"])
