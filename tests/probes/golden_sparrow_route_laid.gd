extends RefCounted
## Measurement probe for golden-sparrow's day-1 route (the city is laid round the tutorial, and day 1
## walks the laid route, `TutorialRoute.on()`): over seeds 1 to 400 and 166299, whether every generated
## city has a route of five lesson streets and a park, whether a second calm area stays reachable
## with its ground out, and whether any side street the seals close at its mouth is a precinct (the
## burst water main's case, `SealPlanner`); and over the city suites' 144 seeds (the lessons
## probe's), how often the tutorial park is day 12's swing park and how often its arc is open to
## requisition. For the record, not as targets.
##
## Not a suite: it prints rather than asserts. Run by name:
##
##     tools/test.sh probes/golden_sparrow_route_laid.gd   (prints LAID lines)

## Seeds 1 to 400 and 166299.
static func _all_seeds() -> Array[int]:
	var found: Array[int] = []
	for i in range(1, 401):
		found.append(i)
	found.append(166299)
	return found

## The city suites' 144 seeds, as the lessons probe walks them.
static func _suite_seeds() -> Array[int]:
	var found: Array[int] = []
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
	var routes := 0
	var whole := 0
	var second := 0
	var mouths := 0
	var precinct_mouths := 0
	for seed_value in _all_seeds():
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var route := TutorialRoute.on(map, map.tutorial_ground().walks()[0])
		if route == null:
			print("LAID seed %d: no route" % seed_value)
			continue
		routes += 1
		if route.lesson_streets().size() == 4 and route.park_block() == map.tutorial_ground().walks()[0].park_block():
			whole += 1
		if route.reaches_a_second_area():
			second += 1
		for mouth in route.side_street_mouths():
			mouths += 1
			if TutorialRoute.is_a_precinct(map, mouth[0]):
				precinct_mouths += 1
	print("LAID %d cities: %d with a route, %d with four lesson streets and the ground's park, "
			% [_all_seeds().size(), routes, whole] + "%d with a second calm area reachable; %d side-street mouths, %d on a precinct"
			% [second, mouths, precinct_mouths])
	var swing := 0
	var open := 0
	var cities := 0
	for seed_value in _suite_seeds():
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var route := TutorialRoute.on(map, map.tutorial_ground().walks()[0])
		if route == null:
			continue
		cities += 1
		if CityGenerator.swing_park(map) == route.park_block():
			swing += 1
		for step in map.plan_of(route.park_block()).steps_in_order():
			if step.becomes() == GameEnums.BlockPurpose.REQUISITIONED:
				open += 1
				break
	print("LAID %d suite cities: the tutorial park is day 12's swing park in %d, open to requisition in %d"
			% [cities, swing, open])
	t.check(true, "a probe asserts nothing")
