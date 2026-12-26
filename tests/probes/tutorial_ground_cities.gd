extends RefCounted
## Measurement probe for the tutorial-first city (the city is laid round day 1's tutorial), the half
## that reads the same on the generator before and after it: over seeds 1 to 400 and 166299 (or the
## 144 seeds of the city suites), how many attempts `generate()` walks per city and what refuses
## each attempt, the calm areas a city holds by kind, the hard-blocked streets and
## big buildings, the calm areas and courtyards a city (least and median), in how many cities each
## laid park is day 12's swing park, and the milliseconds a city takes. A refusal of the tutorial's
## ground names the walk it is about.
##
## Not a suite: it prints rather than asserts. Run by name, on either tree:
##
##     tools/test.sh probes/tutorial_ground_cities.gd   (prints TG_CITIES lines)
##
## `SWEEP_LONG` picks the sweep: true is seeds 1 to 400 and 166299, false the 144 of the city
## suites.

const SWEEP_LONG := true
const EXTRA_SEEDS: Array[int] = [166299]

static func seeds() -> Array[int]:
	var found: Array[int] = []
	if SWEEP_LONG:
		for seed_value in range(1, 401):
			found.append(seed_value)
		found.append_array(EXTRA_SEEDS)
		return found
	for i in 6:
		found.append(4400 + i * 31)
	for i in 12:
		found.append(5150 + i * 13)
	for i in 6:
		found.append(71717 + i * 91)
	for i in range(1, 121):
		found.append(i)
	return found

func run(t: TestRunner) -> void:
	var digits := RegEx.create_from_string("-?[0-9]+")
	var counts := {"cities": 0, "walked on (attempts past the first)": 0, "no valid city": 0}
	var reasons := {}
	var calm := {"areas": 0, "open (park, forest, square)": 0, "courtyards": 0, "zones": 0,
			"cities with the square": 0, "hard-blocked streets": 0, "big buildings": 0,
			"parks": 0}
	var started := Time.get_ticks_msec()
	var worst := 0
	var areas_a_city: Array[int] = []
	var courtyards_a_city: Array[int] = []
	var swings: Array[int] = [0, 0]
	for seed_value in seeds():
		var began := Time.get_ticks_msec()
		var map: CityMap = null
		var valid := false
		for attempt in CityGenerator.MAX_ATTEMPTS:
			map = CityGenerator._attempt(seed_value + attempt, Lattices.game())
			var problem := CityGenerator._validate(map)
			if problem == "":
				valid = true
				break
			counts["walked on (attempts past the first)"] += 1
			var reason := digits.sub(problem, "N", true)
			reasons[reason] = int(reasons.get(reason, 0)) + 1
		worst = maxi(worst, Time.get_ticks_msec() - began)
		counts["cities"] += 1
		if not valid:
			counts["no valid city"] += 1
		var courts_before: int = calm["courtyards"]
		var areas_before: int = calm["areas"]
		_count_the_calm(map, calm)
		areas_a_city.append(int(calm["areas"]) - areas_before)
		courtyards_a_city.append(int(calm["courtyards"]) - courts_before)
		_count_the_swing(map, swings)
	print("TG_CITIES counts | %s" % [counts])
	print("TG_CITIES calm and blockers over all cities | %s" % [calm])
	print("TG_CITIES refusals by reason | %s" % [reasons])
	print("TG_CITIES a city, least and median | calm areas %s | courtyards %s" % [
			_least_and_median(areas_a_city), _least_and_median(courtyards_a_city)])
	print("TG_CITIES day 12's swing park | the first walk's park in %d cities | the second's in %d" % [
			swings[0], swings[1]])
	_print_the_recipe_cities()
	print("TG_CITIES time | %d ms for %d cities | slowest %d ms" % [
			Time.get_ticks_msec() - started, counts["cities"], worst])
	t.check(true, "a probe asserts nothing")

## Counts, for each laid park, whether it is the city's day-12 swing park (`CityGenerator.swing_park()`).
func _count_the_swing(map: CityMap, swings: Array[int]) -> void:
	var ground := map.tutorial_ground()
	if ground == null:
		return
	var swing := CityGenerator.swing_park(map)
	var parks := ground.park_blocks()
	for index in parks.size():
		if parks[index] == swing:
			swings[index] += 1

## The least and the median of `values`, as text.
static func _least_and_median(values: Array[int]) -> String:
	var sorted := values.duplicate()
	sorted.sort()
	if sorted.is_empty():
		return "none"
	return "%d, %d" % [int(sorted[0]), int(sorted[sorted.size() / 2])]

## A hash of the tiles of a recipe-style city (made from pins, `context_seed` alone here) for each of a
## few seeds: the same numbers on both trees say a recipe city is tile for tile what it was.
func _print_the_recipe_cities() -> void:
	var size := Lattices.game().map_tiles()
	for seed_value: int in [1, 2, 3, 7, 12, 40, 1917501]:
		var map := CityGenerator._attempt(seed_value, Lattices.game(), {"context_seed": seed_value})
		var bytes := PackedByteArray()
		for y in size.y:
			for x in size.x:
				bytes.append(int(map.tile_at(Vector2i(x, y))))
		print("TG_CITIES recipe tiles | seed %d | hash %d" % [seed_value, hash(bytes)])

func _count_the_calm(map: CityMap, calm: Dictionary) -> void:
	var square := Vector2i.ONE * Tuning.CALM_ZONE_BLOCKS
	var has_square := false
	for anchor: Vector2i in map.calm_blocks_now():
		calm["areas"] += 1
		match map.starting_purpose(anchor):
			GameEnums.BlockPurpose.COURTYARD:
				calm["courtyards"] += 1
			GameEnums.BlockPurpose.PARK:
				calm["parks"] += 1
				calm["open (park, forest, square)"] += 1
			_:
				calm["open (park, forest, square)"] += 1
	for anchor: Vector2i in map.zone_anchors():
		calm["zones"] += 1
		if map.starting_purpose(anchor) != GameEnums.BlockPurpose.COURTYARD \
				and map.zone_footprint(anchor).size == square:
			has_square = true
	calm["cities with the square"] += 1 if has_square else 0
	for segment: StreetNetwork.Segment in map.street_network().segments():
		if map.is_hard_blocker(segment.key()):
			calm["hard-blocked streets"] += 1
	calm["big buildings"] += map.big_building_pairs().size()
