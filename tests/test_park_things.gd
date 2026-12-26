extends RefCounted
## `ParkThings`, the table of what stands and lies in a park, against the pictures it names: every picture it can name is
## on the family's page, every picture installed is named by it, and each lies where the scripts that rendered it say; which
## piece of hedge a tile gets is held to what the render built under that name, and that there is one for each tile the
## game's streets have, since a park that takes a street in has its tiles in its rim.
##
## It reads the family's folder, `places.json`, the region table and the sizes of the game's streets, and builds no other
## game object.

const PICTURES := "res://art/illustrated/park-things"
const SHADOWS := "res://art/illustrated/long-shadows"
const ALONE: Array[StringName] = [&"gatepost", &"park_lamp", &"round_bed", &"long_bed", &"fountain", &"fountain_large",
	&"statue", &"swing", &"slide", &"seesaw", &"sandbox", &"pond"]
const ACROSS: Array[int] = [ParkThings.WEST | ParkThings.EAST, ParkThings.EAST, ParkThings.WEST]
const UP: Array[int] = [ParkThings.NORTH | ParkThings.SOUTH, ParkThings.SOUTH, ParkThings.NORTH]
const CORNERS: Array[int] = [ParkThings.EAST | ParkThings.SOUTH, ParkThings.WEST | ParkThings.SOUTH,
	ParkThings.EAST | ParkThings.NORTH, ParkThings.WEST | ParkThings.NORTH]
const PARTS: Array[StringName] = [&"first", &"middle", &"last", &"path"]

func run(t: TestRunner) -> void:
	var pictures := _pictures()
	var shadows := _shadows()
	_test_names_and_pictures_are_the_same_set(t, pictures, PICTURES, "")
	_test_names_and_pictures_are_the_same_set(t, shadows, SHADOWS, "in_park_")
	var written := _written_by_the_render(t)
	_test_the_places_are_the_ones_the_render_wrote(t, written, pictures, shadows)
	_test_a_tile_gets_the_piece_built_for_it(t, written)
	_test_the_water_is_timed_as_it_was_shown(t, written)
	_test_a_trees_outline_is_its_pictures(t)
	_test_a_foot_is_what_the_model_covers(t, written)

func _pictures() -> Array[StringName]:
	var named: Array[StringName] = []
	for thing: StringName in ALONE + ParkThings.TREES + ([&"park_lamp_lit", &"park_lamp_glass", &"sandbox_front", &"pit", &"round_wide"] as Array[StringName]):
		named.append(ParkThings.picture(thing))
	for tile in _tiles_of_a_rim():
		for low: bool in [false, true]:
			for turn in 3:
				if not ParkThings.hedge(tile.x, low, tile.y, turn) in named:
					named.append(ParkThings.hedge(tile.x, low, tile.y, turn))
	for frame in ParkThings.WATER_FRAMES:
		named.append(ParkThings.water(&"fountain", frame))
		named.append(ParkThings.water(&"fountain_large", frame))
	for breath in ParkThings.BREATHS:
		for frame in ParkThings.RIPPLE_FRAMES:
			named.append(ParkThings.ripple(breath, frame))
	for side: StringName in [&"n", &"s", &"w", &"e"]:
		named.append(ParkThings.opening(side))
		for part in PARTS:
			named.append(ParkThings.way_in(side, part))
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
		for tile in _tiles_of_a_rim():
			named.append(ParkThings.hedge_shadow(tile.x, low, tile.y))
		named.append(ParkThings.hedge_shadow(ParkThings.NORTH | ParkThings.SOUTH, low, Tuning.TILE_SIZE, true))
	return named

# Every tile a hedge can stand on in the game's city: the sides it goes on, and how long the tile is along it. A corner is a
# block's own tile; a straight piece or an end lies on that or on any tile of the street it runs across.
func _tiles_of_a_rim() -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for links in CORNERS:
		tiles.append(Vector2i(links, Tuning.TILE_SIZE))
	var lattice := Lattices.game()
	for way: Array in [[ACROSS, lattice.up()], [UP, lattice.across()]]:
		var street: StreetSection = way[1]
		for links: int in way[0]:
			for coordinate in street.period():
				var tile := Vector2i(links, int(street.axis().size_of(coordinate)))
				if not tile in tiles:
					tiles.append(tile)
	return tiles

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

func _written_by_the_render(t: TestRunner) -> Dictionary:
	var parser := JSON.new()
	var read := parser.parse(FileAccess.get_file_as_string("%s/places.json" % PICTURES)) == OK
	t.check(read, "the render's places are read")
	return parser.data if read else {}

# `hedges` says of each picture which hedge it is, the sides it goes on, how long its tile is and where the post beside it
# stands.
func _test_a_tile_gets_the_piece_built_for_it(t: TestRunner, written: Dictionary) -> void:
	var unlike: Array[String] = []
	var hedges: Dictionary = written.get("hedges", {})
	for piece: String in hedges:
		var built: Dictionary = hedges[piece]
		var links := int(built["links"] as float)
		var long := int(built["long"] as float)
		var turn := maxi(0, "abc".find(piece.right(1))) if piece.right(2).begins_with("_") else 0
		var named := ParkThings.hedge(links, built["low"] as bool, long, turn)
		var post_is_right := not built.has("post") or ParkThings.gatepost_at(links, long) == _pair(built["post"] as Array)
		if named != ParkThings.picture(StringName(piece)) or not post_is_right:
			unlike.append(piece)
	t.check(not hedges.is_empty() and unlike.is_empty(),
			"a tile gets the hedge that goes on where it does, its post at the way in (%d, not %s)" % [hedges.size(), unlike])

func _test_the_water_is_timed_as_it_was_shown(t: TestRunner, written: Dictionary) -> void:
	var times: Dictionary = written.get("times", {})
	t.check(times.get("picture_seconds") == ParkThings.PICTURE_SECONDS and times.get("breath_every") == float(ParkThings.BREATH_EVERY)
			and times.get("breath_step") == float(ParkThings.BREATH_STEP), "the water moves as fast as in the clip the player judges")

# `things` says of each model the ground it covers, from its left and far edge to its right and near one. A seesaw's foot is all its
# plank hangs over, and a slide's goes on to the end of its chute.
func _test_a_foot_is_what_the_model_covers(t: TestRunner, written: Dictionary) -> void:
	var things: Dictionary = written.get("things", {})
	var unlike: Array[StringName] = []
	for thing: StringName in ParkThings.FEET:
		var covers: Array = (things.get(String(thing), {}) as Dictionary).get("covers", [0.0, 0.0, 0.0, 0.0])
		var foot: Rect2 = ParkThings.FEET[thing]
		var ground := Rect2(_pair(covers.slice(0, 2)), _pair(covers.slice(2, 4)) - _pair(covers.slice(0, 2)))
		if not foot.is_equal_approx(ground) and not (thing in [&"seesaw", &"slide"] and foot.grow(0.01).encloses(ground)):
			unlike.append(thing)
	t.check(things.has("park_oak") and unlike.is_empty(), "each foot is the ground its model covers (not %s)" % [unlike])

# What a tree hides is asked of its outline (`ParkThings.tree_covers()`): it covers what the picture's own px do, but for the
# roughness of strips 8 px high, a tenth of the picture or for the small bush a strip's worth.
func _test_a_trees_outline_is_its_pictures(t: TestRunner) -> void:
	for kind in ParkThings.TREES:
		var region := ParkThings.picture(kind)
		var picture := Image.load_from_file(ProjectSettings.globalize_path("res://art/%s.png" % region))
		var drawn := 0
		var unlike := 0
		for y in picture.get_height():
			for x in picture.get_width():
				var is_drawn := picture.get_pixel(x, y).a > 0.5
				drawn += int(is_drawn)
				unlike += int(is_drawn != ParkThings.tree_covers(kind, Vector2(x + 0.5, y + 0.5) - ParkThings.ground(region)))
		t.check(drawn > 0 and unlike <= maxf(drawn * 0.13, 8.0 * ParkThings.tree_drawn(kind).size.x),
				"'%s' covers what its picture does (%d of %d px differ)" % [kind, unlike, drawn])

func _test_the_places_are_the_ones_the_render_wrote(t: TestRunner, written: Dictionary, pictures: Array[StringName],
		shadows: Array[StringName]) -> void:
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
