extends RefCounted
## **`City` and the large garbage heaps it stands**: the tiles of every one are on the map's record of solid bodies
## (`CityMap.obstructed_tiles()`) from when the garbage is put out, go off it as a heap makes way for a row put down later, and
## are written once however often the garbage is put out. A direct test of the city, on a generated map; where a heap may
## stand is `tests/test_garbage_sacks.gd`'s and `tests/test_taken_ground.gd`'s.

const CITY_SCENE := preload("res://scenes/world/city.tscn")

func run(t: TestRunner) -> void:
	var state_of := RunCity.started_run(5)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	var map := MapCache.of(4242)
	RunCity.build(city, state_of, map, null, false, AtlasLibrary.new())
	city.start_day(state_of.attempt_spend().block_arcs(), Tuning.RUN_LENGTH_DAYS, RandomNumberGenerator.new())
	map.clear_day_obstructions()
	city.put_out_the_garbage([])
	var first := map.obstructed_tiles().duplicate()
	t.check(not first.is_empty(), "the large heaps are on the record (%d tiles)" % first.size())
	city.put_out_the_garbage([])
	t.check(map.obstructed_tiles() == first, "and are once, however often the garbage is put out")
	var tile: Vector2i = first.keys()[0]
	city.make_way_for(EventPlan.new(Shipped.rows().by_id("food_cart"), map.tile_to_world(tile)))
	t.check(not map.is_obstructed(tile) and map.obstructed_tiles().size() < first.size(), "one that makes way goes off it")
	for left: Vector2i in map.obstructed_tiles():
		t.check(first.has(left), "and none comes to stand elsewhere")
	map.clear_day_obstructions()
	city.free()
