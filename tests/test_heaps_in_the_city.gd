extends RefCounted
## **`City` and the large garbage heaps it stands**: the tiles of every one are on the map's record of solid bodies
## (`CityMap.obstructed_tiles()`) from when the garbage is put out, go off it as a heap makes way for a row put down later, and
## are written once however often the garbage is put out, none keeps her from a sheet that hangs, and none
## stands on a sidewalk the day's routes are walked along. A direct test of the city, on a generated map; where a heap may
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
	var streets: DayStreets = city.get("_streets")
	var walked := streets.route_tree().corridor().walked_sidewalks(map)
	var narrowed := walked.filter(func(sidewalk: Array) -> bool: return map.rect_tiles(sidewalk[1] as Rect2i).any(func(at: Vector2i) -> bool: return first.has(at)))
	t.check(not walked.is_empty() and narrowed.is_empty(), "none narrows one of the %d sidewalks the day's routes are walked along" % walked.size())
	city.put_out_the_garbage([])
	t.check(map.obstructed_tiles() == first, "and are once, however often the garbage is put out")
	var tile: Vector2i = first.keys()[0]
	city.make_way_for(EventPlan.new(Shipped.rows().by_id("food_cart"), map.tile_to_world(tile)))
	t.check(not map.is_obstructed(tile) and map.obstructed_tiles().size() < first.size(), "one that makes way goes off it")
	for left: Vector2i in map.obstructed_tiles():
		t.check(first.has(left), "and none comes to stand elsewhere")
	map.clear_day_obstructions()
	city.free()
