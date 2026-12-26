extends RefCounted
## Builds cities of the old game, each on a day of its own, and has all their shade laid and a fire at every front one
## may burn at, so that every outline the game could cut there is cut.

const CITY := preload("res://scenes/world/city.tscn")
const DAYS := 14


static func build(tree: SceneTree, cities: int) -> void:
	for nth in cities:
		var run_seed := 101 + 7919 * nth
		var run := RunCity.started_run(run_seed)
		var city := RunCity.new_city(CITY)
		run.header().set_day(1 + nth % DAYS)
		tree.root.add_child(city)
		RunCity.build(city, run, CityGenerator.generate(run_seed, Lattices.game()))
		_shade(city)
		_burn(city)
		city.free()


## Whatever she walks past: every roof, and every chunk of the ground.
static func _shade(city: City) -> void:
	var map := city.map()
	var roofs: RoofShadows = city.get("_roof_shadows")
	for lot in map.building_lots():
		roofs.on_roof(lot).triangles()
	var ground: BuildingShadows = city.get("_building_shadows")
	var chunks := map.lattice().map_tiles() / BuildingShadows.CHUNK_TILES + Vector2i.ONE
	for y in chunks.y:
		for x in chunks.x:
			ground.call("_tiles_for_chunk", Vector2i(x, y))


static func _burn(city: City) -> void:
	var burning := Shipped.rows().by_id("burning_building")
	var met := {}
	for tile in EventScheduler.row_ground(city.map()).tiles_for(burning):
		var front := city.fronts().facade_behind(city.map().tile_to_world(tile))
		if front != null and not met.has(front.foot()):
			met[front.foot()] = true
			BuildingFire.new(front)
