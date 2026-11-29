extends RefCounted
## Measurement probe for the tutorial-first city, the half that reads the laid ground
## (`TutorialGround`): over seeds 1 to 400 and 166299, how many cities' ground holds as the second
## opinion asks it (`CityGenerator._tutorial_ground_problem()`), how often the route the old search
## chooses (`TutorialRoute.for_city()`) is the laid one (`TutorialRoute.on()`) and where it is not,
## the four shapes the seeds give, how often the inland precinct's rolled span is refused for
## touching the tutorial's ground and whether any city runs out of its 24 tries.
##
## Not a suite: it prints rather than asserts. Run by name:
##
##     tools/test.sh probes/tutorial_ground_laid.gd   (prints TG_LAID lines)
##
## The half that reads the same on the generator before and after is
## `tests/probes/tutorial_ground_cities.gd`.

const Cities := preload("res://tests/probes/tutorial_ground_cities.gd")

func run(t: TestRunner) -> void:
	var rows := Shipped.rows()
	var counts := {"cities": 0, "ground holds": 0, "laid route found": 0,
			"searched route is the laid one": 0, "searched route differs": 0,
			"east": 0, "west": 0, "south": 0, "north": 0, "inland precinct missing": 0,
			"first precinct span refused": 0, "spans refused in all": 0, "most refused in one city": 0}
	for seed_value in Cities.seeds():
		var map := CityGenerator.generate(seed_value)
		counts["cities"] += 1
		if CityGenerator._tutorial_ground_problem(map) == "":
			counts["ground holds"] += 1
		var ground := map.tutorial_ground()
		var junctions := ground.junctions()
		counts["east" if junctions[1].x > junctions[0].x else "west"] += 1
		counts["south" if junctions[5].y > junctions[0].y else "north"] += 1
		if map.precinct_stretches().size() < 2:
			counts["inland precinct missing"] += 1
		_count_the_refused_spans(map, counts)
		var laid := TutorialRoute.on(map)
		if laid == null:
			print("TG_LAID no laid route | seed %d" % seed_value)
			continue
		counts["laid route found"] += 1
		var searched := TutorialRoute.for_city(rows, map)
		if searched != null and searched.junctions() == laid.junctions() \
				and searched.park_block() == laid.park_block():
			counts["searched route is the laid one"] += 1
		else:
			counts["searched route differs"] += 1
			if int(counts["searched route differs"]) > 5:
				continue
			print("TG_LAID differs | seed %d | laid %s park %s | searched %s park %s" % [
					seed_value, laid.junctions(), laid.park_block(),
					searched.junctions() if searched else "none",
					searched.park_block() if searched else "none"])
	print("TG_LAID counts | %s" % [counts])
	t.check(true, "a probe asserts nothing")

## Rolls the street-kinds stream again, the way `CityGenerator._assign_street_kinds()` draws it, and
## counts the inland spans `_paves_the_tutorial()` refuses before one is accepted.
func _count_the_refused_spans(map: CityMap, counts: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("street:%d" % map.city_seed())
	var corridors := CrowdLanes.corridor_count(Tuning.CITY_BLOCKS.x)
	rng.randi_range(3, corridors - 4)
	var length := Tuning.PRECINCT_BLOCKS
	rng.randi_range(0, Tuning.CITY_BLOCKS.x - length)
	var refused := 0
	for _attempt in 24:
		var vertical := rng.randf() < 0.5
		var blocks: int = Tuning.CITY_BLOCKS.x if vertical else Tuning.CITY_BLOCKS.y
		var across: int = Tuning.CITY_BLOCKS.y if vertical else Tuning.CITY_BLOCKS.x
		var corridor := rng.randi_range(1, CrowdLanes.corridor_count(blocks) - 2)
		if vertical and absi(corridor - map.main_road_corridor()) <= 1:
			continue
		var start := rng.randi_range(0, across - length)
		var span := Vector4i(1 if vertical else 0, corridor, start, start + length - 1)
		if CityGenerator._paves_the_tutorial(map, span):
			refused += 1
			continue
		break
	counts["spans refused in all"] += refused
	counts["first precinct span refused"] += 1 if refused > 0 else 0
	counts["most refused in one city"] = maxi(int(counts["most refused in one city"]), refused)
