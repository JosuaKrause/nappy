extends RefCounted
## A recipe's city with what its scene shows of it, as one line of JSON: the city in the form `CITY_FORM`, as `city_file.gd`
## writes one, beside the scene's day, its window (four numbers, or null) and its stretch (runs of tiles, each its row, its
## first column and its last, or null).

const CityFile := preload("city_file.gd")

var _day := 0


## The names of the recipes in `folder` whose scene shows less than the whole city.
func that_show_a_part(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() != "json":
			continue
		var recipe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(file)))
		if recipe["extent"]["scope"] != "full":
			found.append(file.get_basename())
	found.sort()
	return found


## The map of the recipe at `path` as the game hands it out, or null where the game refuses the recipe.
func built(path: String) -> CityMap:
	var lattice := StreetLattice.new(CitySizes.read({}))
	var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
	var loaded := SceneRecipe.load_file(path, lattice)
	var refused: Array = loaded["errors"]
	var result := {"map": null, "errors": refused}
	if refused.is_empty():
		_day = int(loaded.data["setup"]["day"])
		result = RecipeCityBuilder.build(rows, loaded.data)
	if result["map"] == null:
		printerr("%s: %s" % [path, result["errors"]])
	return result["map"]


## The day of the scene built last.
func day() -> int:
	return _day


func written(map: CityMap) -> String:
	var window := "null"
	if map.has_recipe_exterior():
		var rect := map.recipe_window()
		window = "[%d,%d,%d,%d]" % [rect.position.x, rect.position.y, rect.size.x, rect.size.y]
	return "{\"day\":%d,\"window\":%s,\"stretch\":%s,\"city\":%s}" % [_day, window, _stretch(map),
		CityFile.new().written(map, map.city_seed())]


func _stretch(map: CityMap) -> String:
	if not map.has_stretch():
		return "null"
	var runs: Array[String] = []
	var size := map.size_in_tiles()
	for y in size.y:
		var first := -1
		for x in size.x + 1:
			var is_in := map.in_stretch(Vector2i(x, y))
			if is_in and first < 0:
				first = x
			elif not is_in and first >= 0:
				runs.append("[%d,%d,%d]" % [y, first, x - 1])
				first = -1
	return "[%s]" % ",".join(runs)
