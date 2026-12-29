extends "res://game/recordings/houses/houses.gd"
## The houses of the authored scenes whose houses are not a plain city's: those that show a stretch or a window of their
## city, and those whose roofs the recipe furnishes. Each is asked once, on the scene's own day: `scene-<name>.txt`, in the
## form of a city's `houses-<seed>.txt`, and in the large set `scene-<name>-shades.txt` and the scene's city,
## `scene-<name>.json`, as `game/recordings/facts/scene_file.gd` writes it. The small set has one scene, whose city stands
## with the facts' own small set.

const SceneFile := preload("res://game/recordings/facts/scene_file.gd")
const RECIPES := "res://scene-recipes"
## A stretch with a shop its recipe boards up.
const OF_THE_SMALL_SET: Array[String] = ["task-12-swing"]
const SCENE_DAYLIGHT := 0.4


func record(folder: String, is_large: bool, root: Node) -> void:
	_folder = folder
	_is_large = is_large
	var names: Array[String] = []
	for file in DirAccess.get_files_at(RECIPES):
		if file.get_extension() == "json" and _is_asked(_recipe(file.get_basename())):
			names.append(file.get_basename())
	names.sort()
	for name: String in names if is_large else OF_THE_SMALL_SET:
		_a_scene(name, root)


static func _recipe(name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(RECIPES.path_join(name + ".json")))


static func _is_asked(recipe: Dictionary) -> bool:
	var extent: Dictionary = recipe["extent"]
	var setup: Dictionary = recipe["setup"]
	return str(extent["scope"]) != "full" or setup.has("roof_fixtures")


func _a_scene(name: String, root: Node) -> void:
	var scenes := SceneFile.new()
	var map := scenes.built(RECIPES.path_join(name + ".json"))
	if map == null:
		OS.crash("the game refuses the recipe %s" % name)
	# Before the city is built on it, which is what the new game is handed.
	var written := scenes.written(map)
	var run := RunCity.started_run(RUN_SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	root.add_child(city)
	var library := AtlasLibrary.new()
	for group: StringName in [&"buildings", CityKit.ATLAS_GROUP, RoomMoves.ATLAS_GROUP]:
		library.acquire(group)
	RunCity.build(city, run, map, null, false, library)
	_drawer = Noted.new(library)
	_shade = NotedShade.new()
	_shade.drawer = _drawer
	var buildings := city.buildings()
	for building in buildings:
		building.equip(library, RoofDrawer.new(library), _drawer)
		if not building.is_a_front_yard():
			building.stand_in_the_light(city._roof_shadows, _shade)
	var day := scenes.day()
	var arcs := run.attempt_spend().block_arcs()
	arcs.begin_day(map.plans_by_block(), day)
	city.start_recipe_day(arcs, day, run.calendar().day_rng(day, "closures"))
	city.set_daylight(SCENE_DAYLIGHT)
	var setup: Dictionary = _recipe(name)["setup"]
	for roof: Dictionary in setup.get("roof_fixtures", []):
		var refused := city.furnish_a_roof(SceneRecipe.rect(roof["lot"]), roof["fixtures"])
		if not refused.is_empty():
			OS.crash("the game refuses a roof of %s: %s" % [name, refused])
	_lines.clear()
	for line in buildings.size():
		_all_resident(buildings)
		_what_stays(buildings, line, city._roof_shadows)
	_the_day("scene", buildings, city, map)
	_store("scene-%s.txt" % name)
	if _is_large:
		_lines.append(written)
		_store("scene-%s.json" % name)
		_the_shades(city, map)
		_store("scene-%s-shades.txt" % name)
	city.free()
