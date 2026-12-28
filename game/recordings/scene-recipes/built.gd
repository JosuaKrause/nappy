extends RefCounted
## The city the old game builds for each recipe, before a day of it begins: a line for each quantity of each file, in
## `built.lines`, as the file's name, the quantity's name and its text, tabs between them. The city is written in the
## form `CITY_FORM` (`../facts/city_file.gd`), a line for each of its fields, and after it what the scene lays on it and
## where the places lie that the file names. The small set holds a text longer than a line as its length and its hash.

const Recipes := preload("recipes.gd")
const CityFile := preload("../facts/city_file.gd")

## The fields of `CITY_FORM` in its order.
const FIELDS: Array[String] = ["seed", "size", "tiles", "main_road", "home_block", "home_rect", "power_station",
	"power_station_door_street", "power_station_door", "block_plans", "block_layouts", "zones", "precincts",
	"absent_streets", "built_over", "big_buildings", "building_lots", "front_yards", "alleys", "squares", "courtyards",
	"region_of_junction", "region_has_calm", "boundary_wall_at_a", "fixtures", "posts", "diagnostics"]

var _write := CityFile.new()


func record(folder: String, is_large: bool) -> void:
	var recipes := Recipes.new()
	var file := FileAccess.open(folder.path_join("built.lines"), FileAccess.WRITE)
	for name in recipes.names():
		var built := recipes.built(name)
		if built["map"] == null:
			OS.crash("the game refuses the recipe %s: %s" % [name, built["errors"]])
		var said := _of(built)
		for quantity: String in said:
			var text: String = said[quantity]
			if not is_large and text.length() > 160:
				text = "%d %d" % [text.length(), text.hash()]
			file.store_line("%s\t%s\t%s" % [name, quantity, text])
	file.close()


func _of(built: Dictionary) -> Dictionary:
	var map: CityMap = built["map"]
	var said := {}
	var text := _write.written(map, map.city_seed()).trim_suffix("}}")
	var at := text.find("\"value\":{") + 9
	for index in FIELDS.size():
		at += FIELDS[index].length() + 3
		var end := text.length()
		if index + 1 < FIELDS.size():
			end = text.find(",\"%s\":" % FIELDS[index + 1], at)
		said[FIELDS[index]] = text.substr(at, end - at)
		at = end + 1
	said["window"] = _write._cells(map.recipe_window()) if map.has_recipe_exterior() else "null"
	said["shown"] = _write._text(map.tile_types().hex_encode())
	said["whole"] = _write._text(_of_the_whole(map))
	said["stretch"] = _write._list(_stretch_of(map), _write._cell)
	said["cracks"] = _write._pairs(map._stretch_cracks, _write._cell, _write._cell)
	said["buildings"] = _write._pairs(map._stretch_buildings, _write._cells, _building)
	said["props"] = _write._list(map.stretch_prop_list(), _prop)
	said["litter"] = _write._list(map.stretch_litter_list(), _litter)
	said["closures"] = _write._list(map.recipe_road_closures(), _closure)
	said["trees"] = _write._list(map.recipe_tree_tiles() if map.has_recipe_dawn_ground() else [] as Array[Vector2i],
		_write._cell)
	said["anchors"] = _write._pairs(built["anchors"], _write._text, _write._place)
	var manifest: Dictionary = built["manifest"]
	said["violations"] = _write._list(manifest["violations"], _write._text)
	return said


## Every tile with the scene's edges off.
func _of_the_whole(map: CityMap) -> String:
	var edges := map.witness_only()
	var types := map.tile_types().hex_encode()
	map.restore_edges(edges)
	return types


func _stretch_of(map: CityMap) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	if not map.has_stretch():
		return tiles
	var size := map.size_in_tiles()
	for y in size.y:
		for x in size.x:
			if map.in_stretch(Vector2i(x, y)):
				tiles.append(Vector2i(x, y))
	return tiles


func _building(look: Dictionary) -> String:
	var district: int = look["district"]
	var condition: int = look["condition"]
	return "[%s,%d,%d,%s]" % [_write._text(str(GameEnums.BlockPurpose.keys()[district])), look["variant"], look["height"],
		_write._text(str(Building.Condition.keys()[condition]))]


func _prop(prop: Dictionary) -> String:
	var kind: int = prop["kind"]
	var at: Vector2 = prop["at"]
	var large: float = prop["scale"]
	return "[%s,%s,%d,%s]" % [_write._text(str(Prop.Kind.keys()[kind])), _write._place(at), prop["variant"],
		_write._bits(large)]


func _litter(piece: Dictionary) -> String:
	var at: Vector2 = piece["at"]
	var texture: int = piece["texture"]
	return "[%s,%s]" % [_write._text(str(SceneRecipe.litter_names()[texture])), _write._place(at)]


func _closure(closure: RoadClosure) -> String:
	return "[%s,%s]" % [_write._text(str(RoadClosure.Kind.keys()[closure.kind()])), _write._street(closure.street_key())]
