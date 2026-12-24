extends RefCounted
## `ParkKit`, the table of the park's bench and who sits on it, against the pictures it names: every picture it can name is
## on the family's page and every picture installed is named by it, and each is laid where the script that rendered it says.
##
## It reads the family's folder, `places.json` and the region table, and builds no game object. `ParkPersonLook` and
## `ParkPersonClock` are asked for their lists of people and poses, which are values.

const PICTURES := "res://art/illustrated/park-benches"
const SHADOWS := "res://art/illustrated/long-shadows"
## The ways who sits faces in this family's pictures; to the south they are `ParkPersonLook`'s.
const SIDES: Array[StringName] = [ParkPersonLook.EAST, ParkPersonLook.WEST, ParkPersonLook.NORTH]

func run(t: TestRunner) -> void:
	var named := _everything_named()
	_test_names_and_pictures_are_the_same_set(t, named)
	_test_the_places_are_the_ones_the_render_wrote(t)

func _poses() -> Array[StringName]:
	var found: Array[StringName] = [ParkPersonClock.RESTS, ParkPersonClock.LEANS, ParkPersonClock.CROSSES]
	for number: int in [1, 2, 3]:
		found.append(StringName("to_lean_%d" % number))
		found.append(StringName("to_cross_%d" % number))
	return found

func _everything_named() -> Dictionary[StringName, bool]:
	var named: Dictionary[StringName, bool] = {}
	for way: StringName in [ParkPersonLook.SOUTH, ParkPersonLook.EAST, ParkPersonLook.WEST, ParkPersonLook.NORTH]:
		named[ParkKit.bench(way)] = true
		named[ParkKit.shadow(way, &"")] = true
		for pose in _poses():
			named[ParkKit.shadow(way, pose)] = true
	for way in SIDES:
		named[ParkKit.before_the_sitter(way)] = true
		for who in ParkPersonLook.GROWN_UPS:
			for look: StringName in [ParkPersonClock.AHEAD, ParkPersonClock.EYES_SHUT, ParkPersonClock.TURNED[0],
					ParkPersonClock.TURNED[1]]:
				named[ParkKit.head(way, who, look)] = true
			for pose in _poses():
				named[ParkKit.trim(way, pose, who)] = true
				for up: bool in [false, true]:
					named[ParkKit.coat(way, pose, up)] = true
	return named

func _test_names_and_pictures_are_the_same_set(t: TestRunner, named: Dictionary[StringName, bool]) -> void:
	var table := AtlasTable.baked()
	var missing := named.keys().filter(func(name: StringName) -> bool: return not table.has_region(name))
	t.check(missing.is_empty(), "every picture the table names is baked (%d, not %s)" % [named.size(), missing])
	var unnamed: Array[String] = []
	for folder: String in [PICTURES, SHADOWS]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".png") and (folder == PICTURES or file.begins_with("bench_")):
				if not named.has(AtlasLibrary.region_name_for("%s/%s" % [folder, file])):
					unnamed.append(file)
	t.check(unnamed.is_empty(), "and every picture installed is named by it (not %s)" % [unnamed])

func _test_the_places_are_the_ones_the_render_wrote(t: TestRunner) -> void:
	var parser := JSON.new()
	var read := parser.parse(FileAccess.get_file_as_string("%s/places.json" % PICTURES)) == OK
	var written: Dictionary = parser.data if read else {}
	t.check(read, "the render's places are read")
	var points := {"pictures/bench": ParkKit.BENCH_GROUND, "pictures/sitter": ParkKit.SITTER_GROUND,
			"shadows/bench": ParkKit.SHADOW_GROUND}
	var unlike: Array[String] = []
	for key: String in points:
		var of_group: Dictionary = (written.get(key.get_slice("/", 0), {}) as Dictionary).get(key.get_slice("/", 1), {})
		if points[key] != _pair(of_group.get("ground", [])):
			unlike.append(key)
	var heads: Dictionary = written.get("heads", {})
	for way in SIDES:
		for pose in _poses():
			if ParkKit.head_at(way, pose) != _pair(heads.get("sitter_%s_%s" % [way, pose], [])):
				unlike.append("%s %s" % [way, pose])
	t.check(unlike.is_empty(), "the ground points and the heads are the render's (not %s)" % [unlike])

func _pair(pair: Array) -> Vector2:
	return Vector2(float(pair[0]), float(pair[1])) if pair.size() == 2 else Vector2.INF
