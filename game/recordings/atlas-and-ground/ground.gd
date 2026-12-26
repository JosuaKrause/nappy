extends RefCounted
## The ground the old game lays in a recorded city on days 1, 5, 9 and 14, piece by piece, and what the new game's
## ground has to be given to lay the same: the day's tiles as they differ from the city as made, what
## `GroundTiles.source_for()` answers for every tile of the map, and the size of every picture on the composed sheet.
## `crates/atlas-and-ground/src/ground/tests/old_game.rs` reads the files.
##
## A file is the pictures' sizes, the tiles the day changed, the day's ground for every tile, what the city paints
## every tile and those round the map with, and the regions.
##
## The large set also holds cities with other questions (`EXTRAS`), whose city files it writes beside its answers.
##
## The pieces are read off the old game's own classes: `City.scenery_ground_source()` chooses, `SceneryGround`
## prepares whole regions, and each `SceneryRegion` holds the rectangle and the part of the sheet of every picture it
## draws. A `NamingSheet` stands in for the sheet, so that the part is told apart from the picture.

const CityFile := preload("res://game/recordings/facts/city_file.gd")
const DAYS: Array[int] = [1, 5, 9, 14]
## Two cities whose tiles are 32 px and one whose streets' tiles are not.
const SEEDS: Array[int] = [4242, 4245, 4247]
## The small set, at most 1 MB: every day of the first city, and a day of each of the others, the uneven one's the last.
const SMALL := {4242: [1, 5, 9, 14], 4245: [9], 4247: [14]}
## Cities asked for the large set alone: other seeds, days and sizes, and city 4242 as an authored scene shows it, behind
## a window (`window`) and as a stretch laid by hand with holes in it (`stretch`). One with `sizes` is made here and
## its city file written beside the answers; the others are the recorded city.
const EXTRAS: Array[Dictionary] = [
	{"seed": 4243, "day": 3, "sizes": {}},
	{"seed": 4244, "day": 7, "sizes": {"block": "10x10", "streets-up": "80,128", "streets-across": "72,96"}},
	{"seed": 991, "day": 10, "sizes": {"block": "11x12", "tile": "40x28", "streets-up": "96,176",
			"streets-across": "64,80"}},
	{"seed": 5, "day": 14, "sizes": {"streets-up": "96,162", "streets-across": "64,98"}},
	{"seed": 123456, "day": 1, "sizes": {}},
	{"seed": 4242, "day": 9, "window": Rect2i(20, 14, 40, 31)},
	{"seed": 4242, "day": 14, "stretch": Rect2i(18, 20, 33, 27)},
]
## How far past the map's edges the city's own answer is written down: past the bridge's and the tunnel's rows.
const BAND := 40
## The city as made, which `facts` recorded and the new game's test reads.
const CITIES := "res://game/crates/facts/tests/old_game/answers/city-%d.json"
## How far apart the places of the pictures lie in the second pass, past any picture's size.
const APART := 4096.0


## The composed sheet, answering each picture at a place of its own: at the sheet's corner, so that the part of a
## piece is its part of the picture to the bit, or, with `is_naming`, at a place that says which source and cell the
## picture is of.
class NamingSheet:
	extends GroundSheet

	var is_naming := false

	func _init(tile_set: TileSet) -> void:
		super(tile_set)

	## Overrides GroundSheet.picture.
	func picture(source_id: int, coords: Vector2i) -> Rect2:
		var real := super(source_id, coords)
		if not real.has_area():
			return real
		var at := Vector2(source_id * APART, coords.x * APART) if is_naming else Vector2.ZERO
		return Rect2(at, real.size)


## A walk that marks the curbs of every third diagonal, so that tinted and plain curbs lie beside each other.
class Marked:
	extends RouteSource

	## Overrides RouteSource.marks_the_kerb_at.
	func marks_the_kerb_at(tile: Vector2i) -> bool:
		return posmod(tile.x + tile.y, 3) == 0


func record(folder: String, is_large: bool) -> void:
	for seed_value in SEEDS:
		for day: int in DAYS if is_large else SMALL[seed_value]:
			_a_day({"seed": seed_value, "day": day}, folder, is_large)
	if is_large:
		for extra: Dictionary in EXTRAS:
			_a_day(extra, folder, is_large)


## The city of a case, as made: the one `facts` recorded, or one of its own sizes, whose file is written into `folder`.
func _made(case: Dictionary, folder: String) -> CityMap:
	var seed_value: int = case.seed
	if not case.has("sizes"):
		var recorded: CityMap = CityFile.new().made(seed_value)
		if CityFile.new().written(recorded, seed_value) != FileAccess.get_file_as_string(CITIES % seed_value):
			printerr("ground.gd: city %d is not the one `facts` recorded" % seed_value)
			OS.crash("another city than the recorded one")
		return CityFile.new().made(seed_value)
	var sizes := CitySizes.read(case.sizes)
	if sizes.refusal() != "":
		OS.crash("the sizes of city %d are refused: %s" % [seed_value, sizes.refusal()])
	var made: CityMap = CityGenerator.generate(seed_value, StreetLattice.new(sizes))
	CityFile.new().keep(made, seed_value, folder)
	return CityGenerator.generate(seed_value, StreetLattice.new(sizes))


## Makes a map answer as an authored scene shows it.
func _as_a_scene_shows_it(case: Dictionary, map: CityMap) -> void:
	if case.has("window"):
		map._recipe_exterior = true
		map._recipe_bounds = case.window
	if case.has("stretch"):
		map.begin_stretch()
		var part: Rect2i = case.stretch
		for y in range(part.position.y, part.end.y):
			for x in range(part.position.x, part.end.x):
				if (x + y) % 11 != 0:
					map._stretch[y * map.size_in_tiles().x + x] = 1
		map.show_stretch()


func _a_day(case: Dictionary, folder: String, is_large: bool) -> void:
	var seed_value: int = case.seed
	var day: int = case.day
	var as_made: CityMap = _made(case, folder)
	var map: CityMap = _made(case, folder)
	var state := CityState.new()
	for passed in range(1, day + 1):
		state.begin_day(map.plans_by_block(), passed)
	map.repaint(state)
	_as_a_scene_shows_it(case, map)

	var city := City.new()
	city._map = map
	city._day = day
	city._tinted_route = Marked.new()
	var authored: TileSet = load("res://assets/ground_tileset.tres")
	var composed := GroundLayers.build_tile_set(authored, GroundRecipe.new(), AtlasLibrary.new())
	var ground := SceneryGround.new()
	ground.configure(map, city.scenery_ground_source, composed)
	var sheet := NamingSheet.new(composed)
	ground._sheet = sheet
	ground.use_mode(SceneryGround.Mode.ALL)

	var shown := "-window" if case.has("window") else "-stretch" if case.has("stretch") else ""
	var name := "ground-%d-day-%d%s.bin" % [seed_value, day, shown]
	var file := FileAccess.open(folder.path_join(name), FileAccess.WRITE)
	_sizes(file, composed)
	_changed_tiles(file, as_made, map)
	_sources(file, map, day)
	_band(file, city)
	var keys := _every_key(map) if is_large else _some_keys(map, city)
	file.store_32(keys.size())
	for key in keys:
		_a_region(file, ground, sheet, map, key)
	file.close()
	ground.free()
	city.free()


## Every picture the sheet has: its source, its cell's column and its size.
func _sizes(file: FileAccess, composed: TileSet) -> void:
	var rows: Array[Vector2] = []
	var keys: Array[Vector2i] = []
	for index in composed.get_source_count():
		var source_id := composed.get_source_id(index)
		var source := composed.get_source(source_id) as TileSetAtlasSource
		for number in source.get_tiles_count():
			var coords := source.get_tile_id(number)
			keys.append(Vector2i(source_id, coords.x))
			rows.append(Vector2(source.get_tile_texture_region(coords).size))
	file.store_32(keys.size())
	for index in keys.size():
		file.store_16(keys[index].x)
		file.store_8(keys[index].y)
		file.store_float(rows[index].x)
		file.store_float(rows[index].y)


func _changed_tiles(file: FileAccess, as_made: CityMap, map: CityMap) -> void:
	var before := as_made.tile_types()
	var after := map.tile_types()
	var changed: Array[int] = []
	for index in after.size():
		if after[index] != before[index]:
			changed.append(index)
	file.store_32(changed.size())
	for index in changed:
		file.store_32(index)
		file.store_8(after[index])


## What the day's ground is for every tile of the map, row by row, `-1` as 255.
func _sources(file: FileAccess, map: CityMap, day: int) -> void:
	var size := map.size_in_tiles()
	var sources := PackedByteArray()
	for y in size.y:
		for x in size.x:
			sources.append(GroundTiles.source_for(map, Vector2i(x, y), day) & 0xff)
	_runs(file, sources)


## What the city paints every tile with, the map's and those round it: what it stops at, the main road going on, and the
## yellow of the marked curbs.
func _band(file: FileAccess, city: City) -> void:
	var size := city._map.size_in_tiles()
	var sources := PackedByteArray()
	for y in range(-BAND, size.y + BAND):
		for x in range(-BAND, size.x + BAND):
			sources.append(city.scenery_ground_source(Vector2i(x, y)) & 0xff)
	file.store_32(BAND)
	_runs(file, sources)


## The bytes as their runs: how many runs, then each one's length and byte.
func _runs(file: FileAccess, bytes: PackedByteArray) -> void:
	var lengths: Array[int] = []
	var values: Array[int] = []
	for value in bytes:
		if not values.is_empty() and values[-1] == value and lengths[-1] < 0xffff:
			lengths[-1] += 1
		else:
			lengths.append(1)
			values.append(value)
	file.store_32(lengths.size())
	for index in lengths.size():
		file.store_16(lengths[index])
		file.store_8(values[index])


## Every region of the map and of the band round it, where the city stops.
func _every_key(map: CityMap) -> Array[Vector2i]:
	var past := SceneryGround.key_for(map.size_in_tiles() - Vector2i.ONE)
	var keys: Array[Vector2i] = []
	for y in range(-3, past.y + 4):
		for x in range(-3, past.x + 4):
			keys.append(Vector2i(x, y))
	return keys


## A region of each kind of ground the city has: her door, the tunnel and the bridge, the edges, a park, a
## playground, an alley, a square and a cracked floor.
func _some_keys(map: CityMap, city: City) -> Array[Vector2i]:
	var size := map.size_in_tiles()
	var up := map.lattice().up()
	var spine := up.start_of(map.main_road_corridor()) + up.width() / 2
	var last := SceneryGround.key_for(size - Vector2i.ONE)
	var keys: Array[Vector2i] = []
	var home := SceneryGround.key_for(map.home_tile_rect().position)
	var tunnel := SceneryGround.key_for(Vector2i(spine, 0))
	var bridge := SceneryGround.key_for(Vector2i(spine, size.y - 1))
	for key: Vector2i in [home, tunnel, tunnel + Vector2i.UP, bridge + Vector2i.DOWN, Vector2i(-1, -1),
			Vector2i(-1, 3), Vector2i(last.x + 1, 3), Vector2i(2, last.y + 1)]:
		_keep(keys, key)
	for block: Vector2i in map.blocks_with_plans():
		var layout := map.layout_of(block)
		if layout != null and layout.has_open_ground() and \
				map.tile_at(layout.open_ground().position) == GameEnums.TileType.PARK:
			_keep(keys, SceneryGround.key_for(layout.open_ground().get_center()))
			break
	for block: Vector2i in map.blocks_with_plans():
		var layout := map.layout_of(block)
		if layout != null and layout.has_playground():
			_keep(keys, SceneryGround.key_for(layout.playground_rect().get_center()))
			break
	var sought: Array[Array] = [[GroundTiles.ALLEY], [GroundTiles.PLAZA, GroundTiles.QUIET_SQUARE],
			[GroundTiles.COURTYARD], [GroundTiles.PRECINCT],
			[GroundTiles.SIDEWALK_CRACKED_HAIRLINE_A, GroundTiles.ROAD_CRACKED_HAIRLINE_A],
			[GroundTiles.SIDEWALK_CRACKED_BROKEN_A, GroundTiles.ALLEY_CRACKED_BROKEN_A]]
	for wanted in sought:
		var found := _first_of(map, city, wanted)
		if found.x >= 0:
			_keep(keys, SceneryGround.key_for(found))
	return keys


func _keep(keys: Array[Vector2i], key: Vector2i) -> void:
	if not keys.has(key):
		keys.append(key)


func _first_of(map: CityMap, city: City, wanted: Array) -> Vector2i:
	var size := map.size_in_tiles()
	for y in size.y:
		for x in size.x:
			if wanted.has(city.scenery_ground_source(Vector2i(x, y))):
				return Vector2i(x, y)
	return -Vector2i.ONE


## One region: its pieces with the picture each is of, its water cells and the wall the splash stands over.
func _a_region(file: FileAccess, ground: SceneryGround, sheet: NamingSheet, map: CityMap,
		key: Vector2i) -> void:
	sheet.is_naming = true
	ground.prepare(key)
	var named: SceneryRegion = ground.chunks()[key]
	var names: Array[Rect2] = named._from.duplicate()
	var named_into: Array[Rect2] = named._into.duplicate()
	ground.release(key)
	sheet.is_naming = false
	ground.prepare(key)
	var plain: SceneryRegion = ground.chunks()[key]
	var into: Array[Rect2] = plain._into
	var from: Array[Rect2] = plain._from
	if into != named_into or into.size() != from.size() or from.size() != names.size():
		OS.crash("the two passes over a region differ")
	file.store_32(key.x)
	file.store_32(key.y)
	file.store_32(into.size())
	for index in into.size():
		var place := names[index].position
		file.store_16(floori(place.x / APART))
		file.store_8(floori(place.y / APART))
		_rect(file, from[index])
		_rect(file, into[index])
	var water: Array[Vector2i] = []
	var wall: Array[Vector2i] = []
	for child in plain.get_children():
		if child is SceneryWater:
			water.append_array((child as SceneryWater).cells)
		if child is SeaWallSplash:
			wall.append_array((child as SeaWallSplash).wall_cells())
	for cells: Array[Vector2i] in [water, wall]:
		file.store_32(cells.size())
		for tile in cells:
			_rect(file, map.grid().rect_of(Rect2i(tile, Vector2i.ONE)))
	ground.release(key)


func _rect(file: FileAccess, rect: Rect2) -> void:
	file.store_float(rect.position.x)
	file.store_float(rect.position.y)
	file.store_float(rect.size.x)
	file.store_float(rect.size.y)
