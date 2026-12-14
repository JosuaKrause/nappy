extends RefCounted
## Planner's fourth probe: are the front cells the same set in a city built anew on every day of a run,
## over the same map and over a freshly generated one, with a burnt block? Prints GRAF4 lines.
const CITY_SCENE := preload("res://scenes/world/city.tscn")

func run(t: TestRunner) -> void:
	for seed_value: int in [4242, 555, 2024]:
		var kept := CityGenerator.generate(seed_value)
		var run := RunCity.started_run(seed_value)
		var state := CityState.new()
		var first := []
		var same := 0
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			for fresh: bool in [false, true]:
				var map := CityGenerator.generate(seed_value) if fresh else kept
				state.begin_day(map.plans_by_block(), day)
				var city: City = RunCity.new_city(CITY_SCENE)
				t.add_child(city)
				RunCity.build(city, run, map)
				city.start_day(state, day, run.calendar().day_rng(day, "closures"))
				var tiles: Array = RunCity.poster_walls(city).fronts().keys()
				if first.is_empty():
					first = tiles
				same += 1 if tiles == first else 0
				var again: Array = []
				for building in city.buildings():
					again.append(building.blank_ground_floor_cells().size())
				city.free()
		print("GRAF4 seed %d: %d cells, the same list in the same order in %d of 28 cities" % [seed_value, first.size(), same])
	t.check(true, "measured")
