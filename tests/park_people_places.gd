extends RefCounted
## **What the script that renders a park's people wrote beside their pictures**
## (`art/illustrated/park-people/places.json`): for each group of pictures the canvas and the point on it
## that lies on the ground under the person, and where the middle of the head is in each pose. A new render
## moves them, so the suites compare the places the game draws by with it. The pictures of who is at the swings are a folder of
## their own, written the same way (`AT_THE_SWINGS`). A helper, not a suite: the runner loads only `test_*.gd`.

## The folders the pictures and their long shadows are in, and what the names of a folder's shadows begin with.
const PICTURES := "res://art/illustrated/park-people"
const AT_THE_SWINGS := "res://art/illustrated/park-swings"
const _SHADOWS_OF := {PICTURES: "park_", AT_THE_SWINGS: "swings_"}
const SHADOWS := "res://art/illustrated/long-shadows"

## The ground point of `group` among the "pictures" or the "shadows", from the canvas's top left corner.
static func ground_point(among: String, group: String, folder := PICTURES) -> Vector2:
	var groups: Dictionary = _written(folder).get(among, {})
	var of_group: Dictionary = groups.get(group, {})
	return _pair(of_group.get("ground", []))

## Where the middle of the head is from the ground point, by the name of the pose's pictures.
static func heads(folder := PICTURES) -> Dictionary[String, Vector2]:
	var found: Dictionary[String, Vector2] = {}
	var written: Dictionary = _written(folder).get("heads", {})
	for pose: String in written:
		found[pose] = _pair(written[pose])
	return found

## The region names of every picture in `folder`, their shadows among them.
static func every_picture(folder := PICTURES) -> Array[StringName]:
	var found: Array[StringName] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".png"):
			found.append(AtlasLibrary.region_name_for("%s/%s" % [folder, file]))
	var begins: String = _SHADOWS_OF[folder]
	for file in DirAccess.get_files_at(SHADOWS):
		if file.begins_with(begins) and file.ends_with(".png"):
			found.append(AtlasLibrary.region_name_for("%s/%s" % [SHADOWS, file]))
	return found

static func _written(folder: String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string("%s/places.json" % folder)) != OK or not parser.data is Dictionary:
		return {}
	return parser.data

static func _pair(pair: Array) -> Vector2:
	return Vector2(float(pair[0]), float(pair[1])) if pair.size() == 2 else Vector2.INF
