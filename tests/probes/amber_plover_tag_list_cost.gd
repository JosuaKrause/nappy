extends RefCounted
## Cost probe for amber-plover, graffiti on buildings and posters grows with the resistance's tasks:
## what the tags add to standing a city (`SimulationBuilder.in_the_city()`), on ten seeds. For each
## it builds the city the game builds, then times the three things the builder does for the tags:
## reading the walls for the cells a tag may stand on (`PosterWalls.cells_for_tags()`), making the
## run's list from them (`GraffitiPlaces.of()`), and handing the count to the walls. Run it by path,
## `tools/test.sh probes/amber_plover_tag_list_cost.gd`, with `tools/machine-quiet.py --record`
## before and after, since a time moves with the machine's load. It checks nothing and prints one
## `COST` line a seed.

const MapCache := preload("res://tests/city_map_cache.gd")
const CITY_SCENE := preload("res://scenes/world/city.tscn")

func run(t: TestRunner) -> void:
	for seed_value: int in [1, 2, 3, 4, 5, 6, 7, 8, 9, 4242]:
		var map := MapCache.of(seed_value)
		var run := RunCity.started_run(seed_value)
		var city := RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, map, RunCity.new_builder(), false, AtlasLibrary.new())
		var walls := RunCity.poster_walls(city)
		var start := Time.get_ticks_usec()
		var cells := walls.cells_for_tags()
		var read := Time.get_ticks_usec()
		var places := GraffitiPlaces.of(cells, map.home_tile(), run.run_rng("graffiti"))
		var graffiti := Graffiti.new(places, run.resistance())
		walls.wear(graffiti)
		var done := Time.get_ticks_usec()
		print("COST seed %d candidates %d places %d read %.2f ms list %.2f ms total %.2f ms" % [
			seed_value, cells.size(), places.size(), (read - start) / 1000.0, (done - read) / 1000.0,
			(done - start) / 1000.0])
		city.free()
