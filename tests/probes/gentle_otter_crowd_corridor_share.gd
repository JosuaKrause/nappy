extends RefCounted
## gentle-otter: how the crowd's walkers divide between the corridors of a city, on an ordinary day
## and on a scene recipe's uniform one.
##
## For each generated city and each of `MORNINGS` day seeds it builds a crowd round the pavement beside
## the main road (`CrowdLanes.arterial_pavement()`, where the main road is in the field) the
## way a task scene's rig does (`tests/crowd_street_rig.gd`'s `a_crowd()`), starts day 1 once as an
## ordinary day and once as a uniform one (`Crowd.start_day()`'s `uniform_walkers`, the walkers
## doubled as the trailer recipe asks), and counts the walkers on each corridor from their own lane
## key. Reported per city, over its mornings, as the main road's walkers against the busiest other
## corridor's (`GENTLE_OTTER_SHARE`: ordinary, then uniform), and over all cities and mornings as the
## mean and the worst of each (`GENTLE_OTTER_ALL`). One more line reads the recipe map the old check
## stood on (`trailer-dog.json`, built by `RecipeCityBuilder`). It also reads, on the uniform day, the
## share of sidewalk lanes that hold both headings and the share of walkers that move in a second
## (`GENTLE_OTTER_UNIFORM`, per city, and the recipe city's), the two majority checks the suite's
## recipe case held.
##
## **It is a measurement, not a test**: a share with a margin has no expected result to fail on (the
## old check held the uniform day under 1.25 of the busiest other corridor and the ordinary day
## above 1.25 times the uniform figure, on one city, and one city's noise can cross either). The
## rules it stood in for are `tests/test_crowd_coverage.gd`'s, on a hand-drawn map of streets: a
## uniform day's corridors of one axis differ by at most one walker, each walker walks the heading its
## place rolls and walks, and an ordinary day's walker stands on the corridor its own draw weighs out
## by `CrowdLanes.busyness_for()`, the main road's weight being the largest. It reads generated
## cities because a measurement must come from a city the generator can produce.
##
## **Its figures are stale when any of these changes**: `CrowdLanes.ARTERIAL_BUSYNESS` or the
## busyness of an ordinary corridor (`CrowdLanes._busyness()`), `CrowdLanes.pick_corridor_in_range()`,
## `WalkerStrategy.choose_lane()`, `Crowd._populate()` or `Crowd._populate_uniform_walkers()`, the
## field's size (`Tuning.CROWD_FIELD_RADIUS`, `CrowdField.corridor_range()`), the day's walkers
## (`Tuning.crowd_pedestrians()`) or the city generator (the main road's corridor, the precincts that
## raise a corridor's pavement). Run it again and put the figures in a new folder under
## `docs/evidence/` (the last one is `docs/evidence/gentle-otter-crowd-corridor-share-2026-12-13/`).
## Run: tools/test.sh probes/gentle_otter_crowd_corridor_share.gd   (prints GENTLE_OTTER lines)

const Rig := preload("res://tests/crowd_street_rig.gd")
const LANE_KEYS := preload("res://tests/lane_key_search.gd")
## The cities the figures are read over.
const SEEDS := [4242, 90210, 7, 31337, 555, 1234, 98765, 2024, 4248, 90215, 1917501]
## The day seeds each city's morning is started from.
const MORNINGS := [11, 12, 13, 14, 15]

var _rig := Rig.new()

func run(t: TestRunner) -> void:
	var ordinary_all: Array[float] = []
	var uniform_all: Array[float] = []
	for seed_value: int in SEEDS:
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var crowd := _rig.a_crowd(t, map)
		var ordinary: Array[float] = []
		var uniform: Array[float] = []
		for morning: int in MORNINGS:
			ordinary.append(_main_road_share(crowd, map, morning, false))
			uniform.append(_main_road_share(crowd, map, morning, true))
		print("GENTLE_OTTER_UNIFORM seed ", seed_value, " lanes with both headings ",
				"%.2f" % _both_headings_share(crowd, map, CrowdLanes.arterial_pavement(map)),
				" walkers moving ", "%.2f" % _moving_share(crowd, CrowdLanes.arterial_pavement(map)))
		_rig.free_crowd(crowd)
		ordinary_all.append_array(ordinary)
		uniform_all.append_array(uniform)
		print("GENTLE_OTTER_SHARE seed ", seed_value, " main road ", map.main_road_corridor(),
				" ordinary ", "%.2f" % _mean(ordinary), " (", "%.2f" % ordinary.min(), " to ",
				"%.2f" % ordinary.max(), ") uniform ", "%.2f" % _mean(uniform), " (",
				"%.2f" % uniform.min(), " to ", "%.2f" % uniform.max(), ")")
	print("GENTLE_OTTER_ALL cities ", SEEDS.size(), " mornings ", MORNINGS.size(),
			" ordinary mean ", "%.2f" % _mean(ordinary_all), " lowest ", "%.2f" % ordinary_all.min(),
			" uniform mean ", "%.2f" % _mean(uniform_all), " highest ", "%.2f" % uniform_all.max())
	var recipe: Dictionary = SceneRecipe.load_file("res://scene-recipes/trailer-dog.json", Lattices.game()).data
	var built := RecipeCityBuilder.build(Shipped.rows(), recipe)
	var recipe_map: CityMap = built.map
	var recipe_crowd := _rig.a_crowd(t, recipe_map)
	print("GENTLE_OTTER_UNIFORM trailer-dog lanes with both headings ",
			"%.2f" % _both_headings_share(recipe_crowd, recipe_map, Vector2(1952, 1936)),
			" walkers moving ", "%.2f" % _moving_share(recipe_crowd, Vector2(1952, 1936)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	recipe_crowd.start_day(1, rng, Vector2(1952, 1936), true, false, true, 2)
	var uniform_share := _share_of(recipe_crowd, recipe_map)
	recipe_crowd.start_day(1, rng, Vector2(1952, 1936))
	var ordinary_share := _share_of(recipe_crowd, recipe_map)
	_rig.free_crowd(recipe_crowd)
	print("GENTLE_OTTER_RECIPE trailer-dog ordinary ", "%.2f" % ordinary_share, " uniform ",
			"%.2f" % uniform_share)

## The main road's walkers against the busiest other corridor's on day 1 round the main road, started
## from `morning`, as an ordinary day or a uniform one with the walkers doubled.
func _main_road_share(crowd: Crowd, map: CityMap, morning: int, uniform: bool) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = morning
	crowd.start_day(1, rng, CrowdLanes.arterial_pavement(map), true, false, uniform,
			2.0 if uniform else 1.0)
	return _share_of(crowd, map)

## The main road's walkers against the busiest other corridor's, by each walker's own lane key.
func _share_of(crowd: Crowd, map: CityMap) -> float:
	var counts := {}
	for agent in crowd.agents():
		if agent.lane().kind() == CrowdAgent.Kind.CAR:
			continue
		var parts := LANE_KEYS.parts_of(agent.lane_key())
		var key := "%s%d" % ["v" if parts[0] else "h", parts[1]]
		counts[key] = int(counts.get(key, 0)) + 1
	var main_key := "v%d" % map.main_road_corridor()
	var busiest := 1
	for key: String in counts:
		if key != main_key:
			busiest = maxi(busiest, int(counts[key]))
	return float(int(counts.get(main_key, 0))) / float(busiest)

## The share of the uniform day's sidewalk lanes (axis, corridor, lane) whose walkers walk both ways.
func _both_headings_share(crowd: Crowd, _map: CityMap, focus: Vector2) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	crowd.start_day(1, rng, focus, true, false, true, 2.0)
	var ways := {}
	for agent in crowd.agents():
		if agent.lane().kind() == CrowdAgent.Kind.CAR:
			continue
		var parts := LANE_KEYS.parts_of(agent.lane_key())
		var lane := "%s:%d:%d" % [parts[0], parts[1], parts[2]]
		if not ways.has(lane):
			ways[lane] = {}
		ways[lane][parts[3]] = true
	var both := 0
	for directions: Dictionary in ways.values():
		both += int(directions.size() == 2)
	return float(both) / float(maxi(ways.size(), 1))

## The share of the uniform day's walkers that cover more than a pixel and less than a step and a
## half of the fastest walker in a second, the field held on `focus`.
func _moving_share(crowd: Crowd, focus: Vector2) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	crowd.use_focus(FakeCrowdFocus.new(focus))
	crowd.start_day(1, rng, focus, true, false, true, 2.0)
	var before := {}
	for agent in crowd.agents():
		if agent.lane().kind() == CrowdAgent.Kind.WALKER:
			before[agent] = agent.position
	for frame in 30:
		crowd.step(1.0 / 30.0)
	var moving := 0
	for agent: CrowdAgent in before:
		var distance := agent.position.distance_to(before[agent])
		moving += int(distance > 1.0 and distance < Tuning.PEDESTRIAN_SPEED.y * 1.5)
	return float(moving) / float(maxi(before.size(), 1))

func _mean(values: Array[float]) -> float:
	var total := 0.0
	for value in values:
		total += value
	return total / float(maxi(values.size(), 1))
