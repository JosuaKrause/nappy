extends RefCounted
## **`City` and the large garbage heaps it stands**: the tiles of every one are on the map's record of solid bodies
## (`CityMap.obstructed_tiles()`) from when the garbage is put out, go off it as a heap makes way for a row put down later, and
## are written once however often the garbage is put out, none keeps her from a sheet that hangs, and none
## is left on the way a task sends her. A direct test of the city, on a generated map; where a heap may
## stand is `tests/test_garbage_sacks.gd`'s and `tests/test_taken_ground.gd`'s.

const CITY_SCENE := preload("res://scenes/world/city.tscn")

func run(t: TestRunner) -> void:
	var state_of := RunCity.started_run(5)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	var map := CityGenerator.generate(4242, Lattices.game())
	RunCity.build(city, state_of, map, null, false, AtlasLibrary.new())
	city.start_day(state_of.attempt_spend().block_arcs(), Tuning.RUN_LENGTH_DAYS, RandomNumberGenerator.new())
	map.clear_day_obstructions()
	city.put_out_the_garbage([])
	var first := map.obstructed_tiles().duplicate()
	t.check(not first.is_empty(), "the large heaps are on the record (%d tiles)" % first.size())
	var overlooked := first.keys().all(func(at: Vector2i) -> bool: return map.passable(at, Mover.of(Mover.BODIES_THAT_STAY)) and not map.passable(at, Mover.of(Mover.BODIES)))
	t.check(overlooked, "each as one that gives way to a figure put down there")
	var sheets := 0
	var behind := 0
	for front: Vector2i in RunCity.poster_walls(city).fronts():
		sheets += int(state_of.posters().has_intact_sheet(front))
		behind += int(state_of.posters().has_intact_sheet(front) and first.has(front))
	t.check(sheets > 0 and behind == 0, "none keeps her from one of the %d sheets that hang" % sheets)
	var before_walls := first.keys().filter(func(at: Vector2i) -> bool: return CityFronts.is_a_front(map, at))
	t.check(not before_walls.is_empty(), "though some stand on the sidewalks where posters are pasted (%d tiles)" % before_walls.size())
	city.put_out_the_garbage([])
	t.check(map.obstructed_tiles() == first, "and are once, however often the garbage is put out")
	var tile: Vector2i = first.keys()[0]
	city.make_way_for(EventPlan.new(Shipped.rows().by_id("food_cart"), map.tile_to_world(tile)))
	t.check(not map.is_obstructed(tile) and map.obstructed_tiles().size() < first.size(), "one that makes way goes off it")
	for left: Vector2i in map.obstructed_tiles():
		t.check(first.has(left), "and none comes to stand elsewhere")
	var streets: DayStreets = city.get("_streets")
	var door := map.stepping_out_position()
	var task := map.power_station_door_position()
	var way := NeededWay.new(map, streets.route_tree()).ground(door, task)
	var on_it := func(at: Vector2i) -> bool: return way.any(func(street: Rect2) -> bool: return street.intersects(map.tile_rect_to_world(Rect2i(at, Vector2i.ONE))))
	var before := map.obstructed_tiles().keys()
	t.check(before.any(on_it), "some stand on the way a task sends her")
	city.keep_the_way_wide(door, task, func(_box: Rect2) -> bool: return true)
	t.check(map.obstructed_tiles().size() == before.size(), "none goes from it while she looks")
	city.keep_the_way_wide(door, task, func(_box: Rect2) -> bool: return false)
	t.check(not map.obstructed_tiles().keys().any(on_it), "and none is left on it once she does not")
	t.check(before.all(func(at: Vector2i) -> bool: return on_it.call(at) or map.is_obstructed(at)), "the others stay")
	map.clear_day_obstructions()
	city.free()
