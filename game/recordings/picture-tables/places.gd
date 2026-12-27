extends RefCounted
## The boxes a day's placement asks about, on cities made as `../facts/city_file.gd` makes them: every row of the
## catalogue stood by the game's own plan builder at tiles of each kind of ground, and a vehicle turned each of the four
## ways besides. The doorway a checkpoint hut would have at the same tiles.

const Writing := preload("writing.gd")
const CityFile := preload("../facts/city_file.gd")

var _pictures := PlacementPictures.new()
var _rng := RandomNumberGenerator.new()


func record(folder: String, is_large: bool, _tree_root: Window) -> void:
	var seeds: Array[int] = [4242]
	if is_large:
		seeds.append_array([4245, 4247])
	for seed_value in seeds:
		var map := CityFile.new().made(seed_value)
		var file := FileAccess.open(folder.path_join("places-%d.answers" % seed_value), FileAccess.WRITE)
		_places(file, map, 12 if is_large else 1)
		file.close()


## Up to `each` tiles of every kind of ground, spread evenly over the city: a kind is the tile's type, which streets
## cross it and which way its sidewalk faces the houses.
func _tiles(map: CityMap, each: int) -> Array[Vector2i]:
	var kinds := {}
	var size := map.size_in_tiles()
	for y in size.y:
		for x in size.x:
			var tile := Vector2i(x, y)
			var offsets := map.corridor_offsets(tile)
			var inward := map.pavement_inward(tile)
			var kind := "%d %s %s %s" % [map.tile_at(tile), offsets.x >= 0, offsets.y >= 0, inward]
			if not kinds.has(kind):
				kinds[kind] = []
			(kinds[kind] as Array).append(tile)
	var found: Array[Vector2i] = []
	for kind: String in kinds:
		var all: Array = kinds[kind]
		var taken := mini(each, all.size())
		for i in taken:
			found.append(all[(2 * i + 1) * all.size() / (2 * taken)])
	return found


func _places(file: FileAccess, map: CityMap, each: int) -> void:
	var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), map.lattice())
	var builder := GamePlanBuilder.over(map)
	var tiles := _tiles(map, each)
	for tile in tiles:
		var at := map.tile_to_world(tile)
		var doorway := EventFootprints.hut_doorway(map, at)
		file.store_line("doorway\t%s\t%d\t%d" % [Writing.place(at), doorway.x, doorway.y])
	for def in CatalogueRows.of(rows):
		for tile in tiles:
			_rng.seed = hash("%s %s" % [def.id(), tile])
			var plan := builder.build(def, tile, _rng)
			if plan == null:
				continue
			var answered := _ask(file, map, plan)
			if not def.body().vehicles().is_empty():
				for way: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
					plan.face(way)
					_ask(file, map, plan)
			# A row with no picture that a placement asks about is asked at one tile.
			if not answered:
				break


## One line for `plan`, and whether it drew anything a placement asks about.
func _ask(file: FileAccess, map: CityMap, plan: EventPlan) -> bool:
	var route: Array[String] = []
	for point in plan.walks():
		route.append(Writing.place(point))
	var vehicle := _pictures.vehicle_of(plan, map)
	var reach := _pictures.people_reach(plan, map)
	var people := _pictures.people_of(plan, map)
	var words: Array[String] = ["plan", plan.row().id(), Writing.place(plan.placed_at()), Writing.place(plan.faces()),
			str(route.size())]
	words.append_array(route)
	if vehicle == null:
		words.append("0")
	else:
		words.append("1")
		words.append(_drawn(vehicle))
	words.append(Writing.rect(reach))
	words.append(str(people.size()))
	for person in people:
		words.append(_drawn(person))
	file.store_line("\t".join(words))
	return vehicle != null or reach != Rect2()


func _drawn(box: DrawnBoxes.Drawn) -> String:
	return "%s\t%s\t%s" % [Writing.rect(box.box()), Writing.bits(box.sorts_at()), Writing.bits(box.get("_may_be_covered"))]
