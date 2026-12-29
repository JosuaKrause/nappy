extends RefCounted
## The recipes of `scene-recipes/` and what the old game's builder makes of each, on the game's own streets.

const FOLDER := "res://scene-recipes"

var _rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), StreetLattice.new(CitySizes.read({})))


func rows() -> EventCatalogue:
	return _rows


func names() -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(FOLDER):
		if file.get_extension() == "json":
			found.append(file.get_basename())
	found.sort()
	return found


func path_of(name: String) -> String:
	return FOLDER.path_join(name + ".json")


func built(name: String) -> Dictionary:
	return SceneRecipeRuntime.load_recipe(_rows, path_of(name), PackedStringArray())
