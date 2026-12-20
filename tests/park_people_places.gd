extends RefCounted
## **What the script that renders a park's people wrote beside their pictures**
## (`art/illustrated/park-people/places.json`): for each group of pictures the canvas and the point on it
## that lies on the ground under the person, and where the middle of the head is in each pose. A new render
## moves them, so the suites compare the places the game draws by with it. A helper, not a suite: the runner
## loads only `test_*.gd`.

const WRITTEN := "res://art/illustrated/park-people/places.json"
## The folders the pictures and their long shadows are in.
const PICTURES := "res://art/illustrated/park-people"
const SHADOWS := "res://art/illustrated/long-shadows"

## The ground point of `group` among the "pictures" or the "shadows", from the canvas's top left corner.
static func ground_point(among: String, group: String) -> Vector2:
	var groups: Dictionary = _written().get(among, {})
	var of_group: Dictionary = groups.get(group, {})
	return _pair(of_group.get("ground", []))

## Where the middle of the head is from the ground point, by the name of the pose's pictures.
static func heads() -> Dictionary[String, Vector2]:
	var found: Dictionary[String, Vector2] = {}
	var written: Dictionary = _written().get("heads", {})
	for pose: String in written:
		found[pose] = _pair(written[pose])
	return found

## The region names of every picture of a park's people, their shadows among them.
static func every_picture() -> Array[StringName]:
	var found: Array[StringName] = []
	for file in DirAccess.get_files_at(PICTURES):
		if file.ends_with(".png"):
			found.append(AtlasLibrary.region_name_for("%s/%s" % [PICTURES, file]))
	for file in DirAccess.get_files_at(SHADOWS):
		if file.begins_with("park_") and file.ends_with(".png"):
			found.append(AtlasLibrary.region_name_for("%s/%s" % [SHADOWS, file]))
	return found

static func _written() -> Dictionary:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(WRITTEN)) != OK or not parser.data is Dictionary:
		return {}
	return parser.data

static func _pair(pair: Array) -> Vector2:
	return Vector2(float(pair[0]), float(pair[1])) if pair.size() == 2 else Vector2.INF
