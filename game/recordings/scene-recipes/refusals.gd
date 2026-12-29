extends RefCounted
## What the old game says to each changed recipe of `refusals.cases`: `SceneRecipeRuntime.load_recipe()`'s errors, a line
## of JSON to a case, in `refusals.lines`. A recipe that nothing is wrong with is built on the way, so what the city's
## builder refuses is said here too, and an accepted one answers `[]`.
##
## The first line of `refusals.cases` names whole recipes written out there. Each line after it is one case: `of` names one
## of those or a file of `scene-recipes/`, `take` lists the paths of fields that are taken out of it, `put` lists paths with
## the value written there as the last, and `args` is the command line. A path's number is a place in a list. A case with
## `text` is a file of that text, and one with `text` null a file that is not there.

const CASES := "res://game/recordings/scene-recipes/refusals.cases"
const ASKED := "user://asked-recipe.json"

var _files := {}


func record(folder: String, _is_large: bool) -> void:
	var cases := FileAccess.get_file_as_string(CASES).strip_edges().split("\n")
	_files = _read(cases[0])
	var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), StreetLattice.new(CitySizes.read({})))
	var file := FileAccess.open(folder.path_join("refusals.lines"), FileAccess.WRITE)
	for index in range(1, cases.size()):
		var case := _read(cases[index])
		_put_down(case)
		var args: Array = case.get("args", [])
		var loaded := SceneRecipeRuntime.load_recipe(rows, ASKED, PackedStringArray(args))
		# A line of its own to the log, so that an error of the engine's can be told to its case.
		print("case %d" % index)
		file.store_line(JSON.stringify(loaded.get("errors")))
	file.close()
	if FileAccess.file_exists(ASKED):
		DirAccess.remove_absolute(ASKED)


func _put_down(case: Dictionary) -> void:
	if FileAccess.file_exists(ASKED):
		DirAccess.remove_absolute(ASKED)
	var text: Variant = case.get("text") if case.has("text") else JSON.stringify(_changed(case), "", false, true)
	if text == null:
		return
	var file := FileAccess.open(ASKED, FileAccess.WRITE)
	file.store_string(str(text))
	file.close()


func _changed(case: Dictionary) -> Dictionary:
	var name: String = case["of"]
	if not _files.has(name):
		_files[name] = _read(FileAccess.get_file_as_string("res://scene-recipes/%s.json" % name))
	var recipe: Dictionary = (_files[name] as Dictionary).duplicate(true)
	for path: Array in case.get("take", []):
		var holder: Dictionary = _holder(recipe, path)
		holder.erase(path[path.size() - 1])
	for put: Array in case.get("put", []):
		var path := put.slice(0, put.size() - 1)
		var last: Variant = path[path.size() - 1]
		var value: Variant = put[put.size() - 1]
		var holder: Variant = _holder(recipe, path)
		if holder is Array:
			(holder as Array)[int(str(last).to_float())] = value
		else:
			(holder as Dictionary)[last] = value
	return recipe


## What holds the last word of `path`.
func _holder(recipe: Dictionary, path: Array) -> Variant:
	var at: Variant = recipe
	for word: Variant in path.slice(0, path.size() - 1):
		if at is Array:
			at = (at as Array)[int(str(word).to_float())]
		else:
			at = (at as Dictionary)[word]
	return at


func _read(text: String) -> Dictionary:
	var read: Dictionary = JSON.parse_string(text)
	return read
