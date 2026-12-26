extends RefCounted
## Probe j2 (round 2, the joint plan): the generated city on the lattice and the row rule the
## scratch copy's sources give it.  Copied into the scratch export's `tests/probes/` and run there:
##
##     tools/test.sh probes/j2_city_at_12.gd
##
## once on a block of 12 with the generator as on main (`MIN_BUILDING_ROWS` 2), and once with the
## row rule of the joint plan patched in (`j2_rows_rule.patch`: the fewest rows 4, every cut on a
## storey's rows, the dead end's wall four rows on a street running up, the two pieces beside her
## doorstep no buildings).  Over the 40 seeds the earlier probes used (4400 + 31 i) it prints:
## - whether the seed itself makes a city (`_attempt()` and every problem `validation_problems()`
##   names) and whether `generate()` finds one near it;
## - every building lot by depth and width, and the lots of homes and shops alone (whose roofs
##   roll the water tank), so the tower's size is read against the roofs it stands on;
## - over the first 8 seeds, from every sidewalk tile of a street and both ways along it, whether a
##   pacing beat of 8 and of 12 tiles passes a junction box or a side route;
## - how much ground lies in a building's shadow under the one-tile rule of `BuildingShadows` and
##   under a shadow as long as the front is high (one tile a storey, the people's half of the
##   height), on sidewalks, roads and alleys, and how many alleys lie wholly in shade;
## - the street trees a city plants.

const SEEDS := 40
const RULES: Array[String] = ["one tile", "by height, least storeys", "by height, most storeys"]
const BEAT_SEEDS := 8
const BEATS: Array[int] = [8, 12]
## `City._HEIGHT_TILES` read as storeys (both critiques, section D), least and most.
const STOREYS := {
	GameEnums.BlockPurpose.RESIDENTIAL: Vector2i(2, 3),
	GameEnums.BlockPurpose.COURTYARD: Vector2i(2, 3),
	GameEnums.BlockPurpose.COMMERCIAL: Vector2i(2, 3),
	GameEnums.BlockPurpose.INDUSTRIAL: Vector2i(1, 2),
	GameEnums.BlockPurpose.CIVIC: Vector2i(3, 4),
	GameEnums.BlockPurpose.BIG_BUILDING: Vector2i(5, 6),
}

func run(t: TestRunner) -> void:
	print("J2 lattice: BLOCK_SIZE %d STREET_WIDTH %d CITY_BLOCKS %s map %s tiles, period %d tiles; MIN_BUILDING_ROWS %d"
			% [Tuning.BLOCK_SIZE, Tuning.STREET_WIDTH, Tuning.CITY_BLOCKS, CityMap.map_tiles(),
			CityMap.period(), CityGenerator.MIN_BUILDING_ROWS])
	var raw_ok := 0
	var made := 0
	var problems_by_kind := {}
	var joint := {}
	var homes_and_shops := {}
	var lots := 0
	var beats: Array[int] = [0, 0]
	var beats_out: Array[int] = [0, 0]
	# Per rule (0 one tile, 1 by height at the least storeys, 2 at the most): tiles shaded by ground.
	var ground_total := {"sidewalk": 0, "road": 0, "alley": 0}
	var shade: Array[Dictionary] = []
	var alleys_whole: Array[int] = [0, 0, 0]
	var alleys_part: Array[int] = [0, 0, 0]
	var alleys_none: Array[int] = [0, 0, 0]
	for _rule in RULES.size():
		shade.append({"sidewalk": 0, "road": 0, "alley": 0})
	var alleys := 0
	var trees: Array[int] = []
	var tree_runs: Array[int] = []
	for i in SEEDS:
		var seed_value := 4400 + i * 31
		var raw := CityGenerator._attempt(seed_value)
		var raw_problems := CityGenerator.validation_problems(raw, true)
		if raw_problems.is_empty():
			raw_ok += 1
		for problem: String in raw_problems:
			var kind := problem
			var cut := problem.find("[")
			if cut > 0:
				var close := problem.find("]")
				kind = problem.substr(0, cut) + problem.substr(close + 1)
			problems_by_kind[kind] = int(problems_by_kind.get(kind, 0)) + 1
		var map := CityGenerator.generate(seed_value)
		if map == null or CityGenerator._validate(map) != "":
			print("J2 seed %d: no city near it (%s)" % [seed_value,
					"null" if map == null else CityGenerator._validate(map)])
			continue
		made += 1
		var union := {}
		var storeys_low := {}
		var storeys_high := {}
		for rect: Rect2i in map.building_lots():
			lots += 1
			var key := Vector2i(rect.size.y, rect.size.x)
			joint[key] = int(joint.get(key, 0)) + 1
			var purpose := map.starting_purpose(City.block_of(rect))
			if purpose == GameEnums.BlockPurpose.RESIDENTIAL \
					or purpose == GameEnums.BlockPurpose.COMMERCIAL \
					or purpose == GameEnums.BlockPurpose.COURTYARD:
				homes_and_shops[key] = int(homes_and_shops.get(key, 0)) + 1
			var span: Vector2i = STOREYS.get(purpose, Vector2i(1, 1))
			var cap := maxi(1, (rect.size.y - 2) / 2)
			for tile in map.rect_tiles(rect):
				union[tile] = true
				storeys_low[tile] = mini(span.x, cap)
				storeys_high[tile] = mini(span.y, cap)
		var size := CityMap.map_tiles()
		var alley_tiles := {}
		for alley: Rect2i in map.alley_lots():
			for tile in map.rect_tiles(alley):
				alley_tiles[tile] = true
		var shaded: Array[Dictionary] = [{}, {}, {}]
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
					shaded[0][tile] = true
				for reach in range(1, 7):
					var from := tile + Vector2i(reach, -reach)
					if not union.has(from):
						continue
					if int(storeys_low[from]) >= reach:
						shaded[1][tile] = true
					if int(storeys_high[from]) >= reach:
						shaded[2][tile] = true
				for rule in RULES.size():
					if shaded[rule].has(tile):
						shade[rule][ground] = int(shade[rule][ground]) + 1
		for alley: Rect2i in map.alley_lots():
			alleys += 1
			var tiles := map.rect_tiles(alley)
			for rule in RULES.size():
				var count := 0
				for tile in tiles:
					if shaded[rule].has(tile):
						count += 1
				if count == tiles.size():
					alleys_whole[rule] += 1
				elif count == 0:
					alleys_none[rule] += 1
				else:
					alleys_part[rule] += 1
		trees.append(StreetTrees.planted(map).size())
		tree_runs.append(StreetTrees.runs(map).size())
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
	print("J2 seeds that make a city themselves: %d of %d; cities found near a seed: %d of %d"
			% [raw_ok, SEEDS, made, SEEDS])
	var kinds := problems_by_kind.keys()
	kinds.sort()
	for kind: String in kinds:
		print("J2   problem named on a raw seed, %d times: %s" % [problems_by_kind[kind], kind])
	for b in BEATS.size():
		print("J2 a beat of %d tiles from a sidewalk tile of a street, each way (%d seeds): %d beats, %d pass a junction box or a side route (%.1f%%)"
				% [BEATS[b], BEAT_SEEDS, beats[b], beats_out[b], 100.0 * beats_out[b] / maxf(beats[b], 1.0)])
	print("J2 ground in the made cities, tiles: %s; alleys %d" % [ground_total, alleys])
	for rule in RULES.size():
		print("J2 shade, %s: sidewalk %.1f%%, road %.1f%%, alley %.1f%% of its tiles; alleys wholly in shade %d, partly %d, not at all %d"
				% [RULES[rule],
				100.0 * int(shade[rule]["sidewalk"]) / maxf(int(ground_total["sidewalk"]), 1.0),
				100.0 * int(shade[rule]["road"]) / maxf(int(ground_total["road"]), 1.0),
				100.0 * int(shade[rule]["alley"]) / maxf(int(ground_total["alley"]), 1.0),
				alleys_whole[rule], alleys_part[rule], alleys_none[rule]])
	trees.sort()
	tree_runs.sort()
	if not trees.is_empty():
		print("J2 street trees planted in a city: median %d, least %d, most %d; runs: median %d"
				% [trees[trees.size() / 2], trees[0], trees[-1], tree_runs[tree_runs.size() / 2]])
	print("J2 lots %d, depth x width : count  %s" % [lots, _joined(joint)])
	print("J2 lots of homes and shops, depth x width : count  %s" % _joined(homes_and_shops))
	t.check(true, "j2 ran")

func _joined(table: Dictionary) -> String:
	var keys := table.keys()
	keys.sort()
	var parts: Array[String] = []
	for key: Vector2i in keys:
		parts.append("%dx%d:%d" % [key.x, key.y, table[key]])
	return " ".join(parts)
