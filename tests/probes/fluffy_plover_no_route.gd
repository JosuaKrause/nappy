extends RefCounted
## How many day-1 cities have no tutorial route, and which of the route's conditions refuses each
## street and path of one that has none. Printed, not asserted; not a suite, run by name:
##
##     tools/test.sh probes/fluffy_plover_no_route.gd     (prints NO_ROUTE lines and a total)
##
## For each seed the city is `CityGenerator.generate()`'s, as a run starting on that seed gets it,
## and the route `TutorialRoute.for_city()`'s. For a city with none, per length of route
## (`TutorialRoute.LESSON_STREETS` lesson streets, then one more), it prints how many candidate
## streets each rule refused over the whole search, how deep the search got, how many whole paths
## it found and which whole-path rule refused each.

const FIRST_SEED := 1
const LAST_SEED := 400
## Seeds beside the range that a run met: the one the orchestrator found with no route.
const EXTRA_SEEDS: Array[int] = [166299]

func run(t: TestRunner) -> void:
	var rows := Shipped.rows()
	var seeds: Array[int] = EXTRA_SEEDS.duplicate()
	for seed_value in range(FIRST_SEED, LAST_SEED + 1):
		seeds.append(seed_value)
	var none := 0
	var tally := {}
	for seed_value in seeds:
		var map := CityGenerator.generate(seed_value)
		if TutorialRoute.for_city(rows, map):
			continue
		none += 1
		print("NO_ROUTE seed=%d city_seed=%d" % [seed_value, map.city_seed()])
		for length: int in [TutorialRoute.LESSON_STREETS, TutorialRoute.LESSON_STREETS + 1]:
			var facts := _diagnose(rows, map, length)
			print("  len=%d %s" % [length, facts])
			for key: String in facts:
				tally[key] = int(tally.get(key, 0)) + int(facts[key])
	print("NO_ROUTE_TOTAL seeds=%d without_a_route=%d" % [seeds.size(), none])
	print("NO_ROUTE_REASONS %s" % [tally])
	t.check(true, "the probe ran")

## What refused the search on `map` for routes of `length` lesson streets.
func _diagnose(rows: EventCatalogue, map: CityMap, length: int) -> Dictionary:
	var chooser := TutorialRoute._Chooser.new(rows, map)
	var found := {"streets_refused_absent": 0, "streets_refused_home_or_main": 0,
			"streets_refused_precinct_or_open": 0, "streets_refused_areas": 0,
			"boxes_refused": 0, "max_depth": 0, "paths": 0}
	var home: StreetNetwork.Segment = chooser._home
	if not home:
		found["no_home_street"] = 1
		return found
	for first: Vector2i in [home.a, home.b]:
		var seen := {home.a: true, home.b: true}
		var streets: Array[StreetNetwork.Segment] = []
		var junctions: Array[Vector2i] = [first]
		_walk(chooser, map, first, streets, junctions, seen, length, found)
	for parks_first: bool in [true, false]:
		for path: Array in chooser._paths:
			var reason := _refusal(chooser, path, parks_first)
			if reason != "":
				found[reason] = int(found.get(reason, 0)) + 1
	return found

func _walk(chooser: TutorialRoute._Chooser, map: CityMap, at: Vector2i,
		streets: Array[StreetNetwork.Segment], junctions: Array[Vector2i], seen: Dictionary,
		length: int, found: Dictionary) -> void:
	found["max_depth"] = maxi(int(found["max_depth"]), streets.size())
	if streets.size() == length:
		found["paths"] = int(found["paths"]) + 1
		chooser._paths.append([streets.duplicate(), junctions.duplicate()])
		return
	var home: StreetNetwork.Segment = chooser._home
	for segment in map.street_network().at_junction(at):
		if segment.key() == home.key():
			continue
		if not map.has_street(segment.key()):
			found["streets_refused_absent"] = int(found["streets_refused_absent"]) + 1
			continue
		var next := segment.other_end(at)
		if seen.has(next):
			continue
		var last := streets.size() == length - 1
		var first := streets.is_empty()
		if chooser._home_keys.has(segment.key()) or chooser._touches_the_main_road(segment, first):
			found["streets_refused_home_or_main"] = int(found["streets_refused_home_or_main"]) + 1
			continue
		var facts: Dictionary = chooser._street_facts(segment)
		if bool(facts["precinct"]) or bool(facts["open"]):
			found["streets_refused_precinct_or_open"] = \
					int(found["streets_refused_precinct_or_open"]) + 1
			continue
		var areas: Dictionary = facts["areas"]
		if not (areas.size() == 1 if last else areas.is_empty()):
			found["streets_refused_areas"] = int(found["streets_refused_areas"]) + 1
			continue
		if not streets.is_empty() and not chooser._box_keeps(at):
			found["boxes_refused"] = int(found["boxes_refused"]) + 1
			continue
		seen[next] = true
		streets.append(segment)
		junctions.append(next)
		_walk(chooser, map, next, streets, junctions, seen, length, found)
		streets.pop_back()
		junctions.pop_back()
		seen.erase(next)

## The whole-path rule that refuses `path`, or "" where none does. The rules of
## `_Chooser._accepted()`, in its order, each named.
func _refusal(chooser: TutorialRoute._Chooser, path: Array, parks_first: bool) -> String:
	var streets: Array[StreetNetwork.Segment] = []
	streets.assign(path[0])
	var junctions: Array[Vector2i] = []
	junctions.assign(path[1])
	var areas: Dictionary = chooser._street_facts(streets[streets.size() - 1])["areas"]
	var park: int = areas.keys()[0]
	if chooser._is_a_park(chooser._areas[park]) != parks_first:
		return "path_park_kind_not_this_pass"
	var far: Dictionary = chooser._box_border(junctions[junctions.size() - 1])
	var at_far: Dictionary = far["areas"]
	if bool(far["open"]) or at_far.size() > 1 or (at_far.size() == 1 and not at_far.has(park)):
		return "path_far_box"
	var at_doorstep: Dictionary = chooser._street_facts(chooser._home)["areas"]
	if at_doorstep.has(park):
		return "path_park_at_doorstep"
	var route := TutorialRoute.new(chooser._map, chooser._home, streets, junctions,
			chooser._areas[park].block, chooser._areas[park].rect)
	if not chooser._mouths_keep(route, park, junctions.slice(junctions.size() - 2)):
		return "path_side_street_stub"
	if not chooser._second_area_reached(route, park):
		return "path_no_second_area"
	return ""
