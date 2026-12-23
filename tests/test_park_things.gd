extends RefCounted
## `ParkThings`, the table of what stands and lies in a park, against the pictures it names: every picture it can name is
## on the family's page, every picture installed is named by it, and each lies where the scripts that rendered it say.
##
## It reads the family's folder, `places.json` and the region table, and builds no game object.

const PICTURES := "res://art/illustrated/park-things"
const SHADOWS := "res://art/illustrated/long-shadows"
const ALONE: Array[StringName] = [&"gatepost", &"park_lamp", &"round_bed", &"long_bed", &"fountain", &"fountain_large",
	&"statue", &"swing", &"slide", &"seesaw", &"sandbox", &"pond"]
const LINKS: Array[int] = [3, 12, 2, 1, 8, 4, 10, 9, 6, 5]

func run(t: TestRunner) -> void:
	var pictures := _pictures()
	var shadows := _shadows()
	_test_names_and_pictures_are_the_same_set(t, pictures, PICTURES, "")
	_test_names_and_pictures_are_the_same_set(t, shadows, SHADOWS, "in_park_")
	_test_the_places_are_the_ones_the_render_wrote(t, pictures, shadows)

func _pictures() -> Array[StringName]:
	var named: Array[StringName] = []
	for thing: StringName in ALONE + ParkThings.TREES + ([&"park_lamp_lit", &"park_lamp_glass", &"pit", &"round_wide"] as Array[StringName]):
		named.append(ParkThings.picture(thing))
	for links in LINKS:
		for low: bool in [false, true]:
			for turn in 3:
				if not ParkThings.hedge(links, low, turn) in named:
					named.append(ParkThings.hedge(links, low, turn))
	for frame in ParkThings.WATER_FRAMES:
		named.append(ParkThings.water(&"fountain", frame))
		named.append(ParkThings.water(&"fountain_large", frame))
	for breath in ParkThings.BREATHS:
		for frame in ParkThings.RIPPLE_FRAMES:
			named.append(ParkThings.ripple(breath, frame))
	for side: StringName in [&"n", &"s", &"w", &"e"]:
		named.append(ParkThings.opening(side))
		named.append(ParkThings.way_in(side))
	for clump: StringName in ParkThings.REEDS:
		named.append(ParkThings.reeds(clump))
	return named

func _shadows() -> Array[StringName]:
	var named: Array[StringName] = []
	for thing: StringName in ALONE + ParkThings.TREES:
		if thing != &"gatepost":
			named.append(ParkThings.shadow(thing))
	for clump: StringName in ParkThings.REEDS:
		named.append(ParkThings.shadow(StringName("pond_reeds_%s" % clump)))
	for low: bool in [false, true]:
		for links in LINKS:
			named.append(ParkThings.hedge_shadow(links, low))
		named.append(ParkThings.hedge_shadow(ParkThings.NORTH | ParkThings.SOUTH, low, true))
	return named

func _test_names_and_pictures_are_the_same_set(t: TestRunner, named: Array[StringName], folder: String,
		beginning: String) -> void:
	var table := AtlasTable.baked()
	var missing := named.filter(func(region: StringName) -> bool: return not table.has_region(region))
	t.check(missing.is_empty(), "every picture the table names is baked (%d, not %s)" % [named.size(), missing])
	var unnamed: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".png") and file.begins_with(beginning):
			if not AtlasLibrary.region_name_for("%s/%s" % [folder, file]) in named:
				unnamed.append(file)
	t.check(unnamed.is_empty(), "and every picture installed is named by it (not %s)" % [unnamed])

func _test_the_places_are_the_ones_the_render_wrote(t: TestRunner, pictures: Array[StringName],
		shadows: Array[StringName]) -> void:
	var parser := JSON.new()
	var read := parser.parse(FileAccess.get_file_as_string("%s/places.json" % PICTURES)) == OK
	var written: Dictionary = parser.data if read else {}
	t.check(read, "the render's places are read")
	var unlike: Array[StringName] = []
	for region in pictures:
		if ParkThings.ground(region) != _written(written.get("pictures", {}), region):
			unlike.append(region)
	for region in shadows:
		if ParkThings.shadow_ground(region) != _written(written.get("shadows", {}), region):
			unlike.append(region)
	var reeds: Dictionary = written.get("reeds", {})
	for clump: StringName in ParkThings.REEDS:
		if ParkThings.REEDS[clump] != _pair(reeds.get(clump, [])):
			unlike.append(clump)
	t.check(unlike.is_empty(), "every ground point is the render's (not %s)" % [unlike])

# The ground point of the group that lists the picture `region`.
func _written(groups: Dictionary, region: StringName) -> Vector2:
	for group: String in groups:
		var place: Dictionary = groups[group]
		if String(region).get_file() in (place["names"] as Array):
			return _pair(place["ground"])
	return Vector2.INF

func _pair(pair: Array) -> Vector2:
	return Vector2(float(pair[0]), float(pair[1])) if pair.size() == 2 else Vector2.INF
