extends RefCounted
## What shuts a street stands on its ground alone: once a day's streets are closed and its garbage is put out (`City.put_out_the_garbage()`),
## no sack or heap lies under the barriers, nor where the road is dug up.
##
## **A real city is built**, since what is held spans the closures, the bodies the city stands for them and the garbage it puts out after.

const MapCache := preload("res://tests/city_map_cache.gd")
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEED := 4242
const RUN_SEED := 4242
## How many mornings of the last day are closed, each on its own roll: garbage falls on few of the closed streets.
const MORNINGS := 12

func run(t: TestRunner) -> void:
	var run_state := RunCity.started_run(RUN_SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run_state, MapCache.of(SEED), null, false, AtlasLibrary.new())
	var state := run_state.attempt_spend().block_arcs()
	var day := Tuning.RUN_LENGTH_DAYS
	var bodies := 0
	var rolled := 0
	var under := 0
	for morning in MORNINGS:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("closed-street-garbage:%d" % morning)
		city.start_day(state, day, rng)
		city.put_out_the_garbage([])
		var shut := _shut_ground(city)
		bodies += shut.size()
		for site in GarbageSacks.sites_on(city.map(), day):
			rolled += 1 if _is_on(shut, Rect2(city.map().tile_to_world(site.tile()), Vector2.ONE)) else 0
		for node in city.props():
			var prop := node as Prop
			if prop != null and prop.kind() in [Prop.Kind.SACK, Prop.Kind.SACK_PILE] and not prop.is_queued_for_deletion():
				under += 1 if _is_on(shut, Rect2(prop.position - Vector2(8.0, 4.0), Vector2(16.0, 4.0))) else 0
	t.check(bodies > 0 and rolled > 0, "the mornings shut streets (%d bodies) where garbage is rolled (%d)" % [bodies, rolled])
	t.check(under == 0, "none of it lies under a barrier or where the road is dug up (%d)" % under)
	city.free()

## The bodies that stand in the closed streets: a barrier at either end and the road dug up.
func _shut_ground(city: City) -> Array[Rect2]:
	var found: Array[Rect2] = []
	for closure in city.streets().closures():
		if closure is ParkClosure:
			continue
		var tiles := closure.tiles(city.map())
		var street := Rect2(city.map().tile_rect_to_world(Rect2i(tiles[0], Vector2i.ONE)))
		for tile in tiles:
			street = street.merge(city.map().tile_rect_to_world(Rect2i(tile, Vector2i.ONE)))
		for body: StaticBody2D in city.find_children("*", "StaticBody2D", false, false):
			for shape: CollisionShape2D in body.find_children("*", "CollisionShape2D", false, false):
				var box := shape.shape as RectangleShape2D
				if box != null and not body.is_queued_for_deletion() and street.has_point(body.position):
					found.append(Rect2(shape.global_position - box.size * 0.5, box.size))
	return found

func _is_on(shut: Array[Rect2], ground: Rect2) -> bool:
	return shut.any(func(body: Rect2) -> bool: return body.intersects(ground))
