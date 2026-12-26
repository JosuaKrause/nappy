extends RefCounted
## Probe t5 (the Opus side's answer): `t1_city_at_10.gd` with what a one-block court is to the game
## added. The court's width, depth and the rows kept north and south of it come from the environment
## (COURT_WIDE, COURT_DEEP, COURT_KEEPS; `t5_court_shapes.patch` puts them into the generator):
##
##     COURT_WIDE=6 COURT_DEEP=2 COURT_KEEPS=4 tools/test.sh probes/t5_court_shapes.gd
##
## Added: the calm areas a city has and how many the escape's planner counts
## (`FinalePlanner.calm_areas()`, which drops one under 16 tiles), the parks each of its two ways
## passes, and how far from a chalk mark in a court's archway the robber can stand.
##
## Over the 40 seeds the earlier probes used (4400 + 31 i) it prints:
## - whether the seed itself makes a city, how many seeds on from it `generate()` finds one, and
##   every lot under the least rows on a raw seed by what its block is;
## - the courts by size, and how many cities have a one-block court at all;
## - her block's building lots (they are the same on every seed);
## - the plazas by size, and where an alley across a block is cut;
## - every building lot by depth and width, and the lots of homes and shops alone;
## - over the first 8 seeds, whether a pacing beat of 8, 10 and 12 tiles passes a junction box or
##   a side route from every sidewalk tile, both ways;
## - the walk from her door to the nearest calm ground, in tiles;
## - shade under the one-tile rule, and the street trees a city plants.

const SEEDS := 40
const BEAT_SEEDS := 8
const BEATS: Array[int] = [8, 10, 12]

func run(t: TestRunner) -> void:
	print("T5 lattice: BLOCK_SIZE %d STREET_WIDTH %d CITY_BLOCKS %s map %s tiles, period %d tiles; MIN_BUILDING_ROWS %d; court %d, apartment court %d, plaza %d, park at least %d tiles off"
			% [Tuning.BLOCK_SIZE, Tuning.STREET_WIDTH, Tuning.CITY_BLOCKS, CityMap.map_tiles(),
			CityMap.period(), CityGenerator.MIN_BUILDING_ROWS, CityGenerator.COURTYARD_SIZE_TILES,
			CityGenerator.APARTMENT_COURT_TILES, CityGenerator.SQUARE_SIZE_TILES,
			CityGenerator.MIN_HOME_TO_PARK_TILES])
	var raw_ok := 0
	var made := 0
	var attempts_used: Array[int] = []
	var problems_by_kind := {}
	var shallow_by_place := {}
	var joint := {}
	var homes_and_shops := {}
	var lots := 0
	var courts := {}
	var cities_with_a_small_court := 0
	var small_courts := 0
	var squares := {}
	var alley_cuts := {}
	var home_lots := ""
	var calm_walks: Array[int] = []
	var beats: Array[int] = [0, 0, 0]
	var beats_out: Array[int] = [0, 0, 0]
	var ground_total := {"sidewalk": 0, "road": 0, "alley": 0}
	var shade := {"sidewalk": 0, "road": 0, "alley": 0}
	var trees: Array[int] = []
	var calm_by_city: Array[int] = []
	var escape_by_city: Array[int] = []
	var court_kept := 0
	var ways_short := 0
	var ways_broken := 0
	var robber_at: Array[int] = []
	for i in SEEDS:
		var seed_value := 4400 + i * 31
		var map: CityMap = null
		for attempt in CityGenerator.MAX_ATTEMPTS:
			var tried := CityGenerator._attempt(seed_value + attempt)
			var problems := CityGenerator.validation_problems(tried, attempt == 0)
			if attempt == 0:
				if problems.is_empty():
					raw_ok += 1
				for problem: String in problems:
					var kind := problem
					var cut := problem.find("[")
					if cut > 0:
						var close := problem.find("]")
						kind = problem.substr(0, cut) + problem.substr(close + 1)
					problems_by_kind[kind] = int(problems_by_kind.get(kind, 0)) + 1
				for rect: Rect2i in tried.building_lots():
					if rect.size.y >= CityGenerator.MIN_BUILDING_ROWS:
						continue
					var place := _place_of(tried, rect)
					var key := "%d rows, %s" % [rect.size.y, place]
					shallow_by_place[key] = int(shallow_by_place.get(key, 0)) + 1
			if problems.is_empty():
				map = tried
				attempts_used.append(attempt)
				break
		if map == null:
			print("T5 seed %d: no city within %d seeds" % [seed_value, CityGenerator.MAX_ATTEMPTS])
			continue
		made += 1
		calm_walks.append(map.home_to_nearest_calm())
		var union := {}
		var home_block := map.home_block_coordinate()
		var home_here: Array[String] = []
		for rect: Rect2i in map.building_lots():
			lots += 1
			var key := Vector2i(rect.size.y, rect.size.x)
			joint[key] = int(joint.get(key, 0)) + 1
			var purpose := map.starting_purpose(City.block_of(rect))
			if purpose == GameEnums.BlockPurpose.RESIDENTIAL \
					or purpose == GameEnums.BlockPurpose.COMMERCIAL \
					or purpose == GameEnums.BlockPurpose.COURTYARD:
				homes_and_shops[key] = int(homes_and_shops.get(key, 0)) + 1
			if CityMap.block_rect(home_block).encloses(rect):
				home_here.append("%dx%d at %s" % [rect.size.x, rect.size.y,
						rect.position - CityMap.block_rect(home_block).position])
			for tile in map.rect_tiles(rect):
				union[tile] = true
		if home_lots == "":
			home_lots = "block %s, doorstep %s at %s in it; lots (wide x deep at offset): %s" % [
					CityMap.block_rect(home_block).size, map.home_tile_rect().size,
					map.home_tile_rect().position - CityMap.block_rect(home_block).position,
					", ".join(home_here)]
		var small := 0
		for court: Rect2i in map.courtyard_lots():
			var key := "%dx%d" % [court.size.x, court.size.y]
			courts[key] = int(courts.get(key, 0)) + 1
			if court.size.x <= Tuning.BLOCK_SIZE:
				small += 1
		small_courts += small
		calm_by_city.append(map.calm_blocks_now().size())
		var counted := FinalePlanner.calm_areas(map, ReachabilityGrid.build(map))
		escape_by_city.append(counted.size())
		for court: Rect2i in map.courtyard_lots():
			if court.size.x > Tuning.BLOCK_SIZE or court.size.x * court.size.y > 100:
				continue
			for area in counted:
				if court.has_point(area.tiles[0]):
					court_kept += 1
		for chain in FinalePlanner.route(map).chains:
			if chain.stops.size() < 3:
				ways_short += 1
			if not chain.complete:
				ways_broken += 1
		for y in map.size_in_tiles().y:
			for x in map.size_in_tiles().x:
				var mouth := Vector2i(x, y)
				if map.tile_at(mouth) != GameEnums.TileType.ALLEY or not ResistanceDirector._is_alley_mouth(map, mouth):
					continue
				var mark := ResistanceDirector._mark_tile_of(map, mouth)
				for court: Rect2i in map.courtyard_lots():
					if court.size.x > 8 or not CityMap.block_rect(City.block_of(court)).has_point(mouth):
						continue
					var far := 0.0
					for tile in map.rect_tiles(court):
						far = maxf(far, map.tile_to_world(mark).distance_to(map.tile_to_world(tile)))
					robber_at.append(roundi(far))
		if small > 0:
			cities_with_a_small_court += 1
		for square: Rect2i in map.square_lots():
			var key := "%dx%d" % [square.size.x, square.size.y]
			squares[key] = int(squares.get(key, 0)) + 1
		var size := CityMap.map_tiles()
		var alley_tiles := {}
		for alley: Rect2i in map.alley_lots():
			for tile in map.rect_tiles(alley):
				alley_tiles[tile] = true
			if alley.size.x > alley.size.y:
				var block := CityMap.block_rect(City.block_of(alley))
				var key := "%d rows from the north edge of a lot %d deep" % [
						alley.position.y - block.position.y, block.size.y]
				alley_cuts[key] = int(alley_cuts.get(key, 0)) + 1
		for y in size.y:
			for x in size.x:
				var tile := Vector2i(x, y)
				if union.has(tile):
					continue
				var type := map.tile_at(tile)
				var ground := ""
				if alley_tiles.has(tile):
					ground = "alley"
				elif type == GameEnums.TileType.SIDEWALK and map.is_street(tile):
					ground = "sidewalk"
				elif type == GameEnums.TileType.ROAD or type == GameEnums.TileType.CROSSING:
					ground = "road"
				if ground == "":
					continue
				ground_total[ground] = int(ground_total[ground]) + 1
				if union.has(tile + Vector2i(1, -1)):
					shade[ground] = int(shade[ground]) + 1
		trees.append(StreetTrees.planted(map).size())
		if i < BEAT_SEEDS:
			for y in size.y:
				for x in size.x:
					var tile := Vector2i(x, y)
					if map.tile_at(tile) != GameEnums.TileType.SIDEWALK or not map.is_street(tile):
						continue
					if CityMap.junction_at(tile) != Vector2i(-1, -1):
						continue
					var vertical := CityMap.corridor_offset(tile.x) >= 0
					var forward := Vector2i.DOWN if vertical else Vector2i.RIGHT
					for along: Vector2i in [forward, -forward]:
						for b in BEATS.size():
							beats[b] += 1
							var out := false
							var at := tile
							for _step in BEATS[b] + 1:
								if CityMap.junction_at(at) != Vector2i(-1, -1):
									out = true
								if StreetInvalidation._a_side_route_opens_off(map, at):
									out = true
								at += along
							if out:
								beats_out[b] += 1
	attempts_used.sort()
	var total_attempts := 0
	for used in attempts_used:
		total_attempts += used + 1
	print("T5 seeds that make a city themselves: %d of %d; cities found near a seed: %d of %d; seeds tried in all %d, the farthest city %d seeds on"
			% [raw_ok, SEEDS, made, SEEDS, total_attempts, attempts_used[-1] if not attempts_used.is_empty() else -1])
	_print_table("T5   problem named on a raw seed", problems_by_kind)
	_print_table("T5   a lot under the least rows on a raw seed", shallow_by_place)
	print("T5 her block: %s" % home_lots)
	_print_table("T5 courts (wide x deep)", courts)
	print("T5 cities with a one-block court: %d of %d; one-block courts in all %d" % [cities_with_a_small_court, made, small_courts])
	calm_by_city.sort()
	escape_by_city.sort()
	robber_at.sort()
	print("T5 calm areas a city: %s" % [calm_by_city])
	print("T5 of them the escape's planner counts: %s; one-block courts among them %d of %d; ways with under three parks %d, ways that cannot be walked %d, of %d"
			% [escape_by_city, court_kept, small_courts, ways_short, ways_broken, made * 2])
	print("T5 a mark in a one-block court's archway to the court's farthest tile, px: %s" % [robber_at])
	_print_table("T5 plazas (wide x deep)", squares)
	_print_table("T5 an alley across a block", alley_cuts)
	calm_walks.sort()
	if not calm_walks.is_empty():
		print("T5 her door to the nearest calm ground, tiles walked: median %d, least %d, most %d"
				% [calm_walks[calm_walks.size() / 2], calm_walks[0], calm_walks[-1]])
	for b in BEATS.size():
		print("T5 a beat of %d tiles from a sidewalk tile of a street, each way (%d seeds): %d beats, %d pass a junction box or a side route (%.1f%%)"
				% [BEATS[b], BEAT_SEEDS, beats[b], beats_out[b], 100.0 * beats_out[b] / maxf(beats[b], 1.0)])
	print("T5 ground in the made cities, tiles: %s" % [ground_total])
	print("T5 shade, one tile: sidewalk %.1f%%, road %.1f%%, alley %.1f%% of its tiles"
			% [100.0 * int(shade["sidewalk"]) / maxf(int(ground_total["sidewalk"]), 1.0),
			100.0 * int(shade["road"]) / maxf(int(ground_total["road"]), 1.0),
			100.0 * int(shade["alley"]) / maxf(int(ground_total["alley"]), 1.0)])
	trees.sort()
	if not trees.is_empty():
		print("T5 street trees planted in a city: median %d, least %d, most %d"
				% [trees[trees.size() / 2], trees[0], trees[-1]])
	print("T5 lots %d, depth x width : count  %s" % [lots, _joined(joint)])
	print("T5 lots of homes and shops, depth x width : count  %s" % _joined(homes_and_shops))
	t.check(true, "t5 ran")

## What stands where a shallow lot is: its block's purpose, or a street (a dead end's wall).
func _place_of(map: CityMap, rect: Rect2i) -> String:
	var block := City.block_of(rect)
	var lot := map.lot_rect(block)
	if not lot.encloses(rect):
		return "in a street (a dead end's wall or a street built over)"
	var purpose: int = map.starting_purpose(block)
	var name: String = GameEnums.BlockPurpose.keys()[purpose]
	if block == map.home_block_coordinate():
		name += ", her block"
	if lot.size.x > Tuning.BLOCK_SIZE or lot.size.y > Tuning.BLOCK_SIZE:
		name += ", a lot of several blocks"
	return name

func _print_table(label: String, table: Dictionary) -> void:
	var keys := table.keys()
	keys.sort()
	for key: String in keys:
		print("%s: %s, %d times" % [label, key, table[key]])

func _joined(table: Dictionary) -> String:
	var keys := table.keys()
	keys.sort()
	var parts: Array[String] = []
	for key: Vector2i in keys:
		parts.append("%dx%d:%d" % [key.x, key.y, table[key]])
	return " ".join(parts)
