extends RefCounted
## Every house of three made cities as the old game draws it on four days, what moves in its rooms, and the shade of all of
## them: `houses-<seed>.txt`, `rooms-<seed>.txt` and `shades-<seed>.txt`. Each line is a word for what it tells and then its
## values; a place is the bytes of its two 32-bit parts in hex, a longer number those of its 64 bits.
##
## A house draws through drawers that note what they are told in place of painting it (`Noted`), so what is written is what
## the old game lays, in its order.

## The city of the facts' recordings and two more: the last has streets and blocks of other sizes.
const SEEDS: Array[int] = [4242, 4245, 4247]
const DAYS: Array[int] = [1, 5, 9, 14]
## How much of the day is left on each of them, which the windows' lights go by.
const DAYLIGHT: Dictionary[int, float] = {1: 1.0, 5: 0.7, 9: 0.4, 14: 0.1}
## From day 5 on a fire has burnt the fronts of these two houses, by their place in the city's list.
const BURNT: Array[int] = [7, 23]
## From day 9 on the neighbor's window is boarded, and on day 14 her door is sealed.
const WINDOW_BOARDED := 9
const DOOR_SEALED := 14
## The rooms are watched for ten seconds in steps of a sixteenth, a number both games add up without rounding.
const STEPS := 160
const STEP := 0.0625
const VIEW := Vector2(960.0, 540.0)
const RUN_SEED := 2

const CityFile := preload("res://game/recordings/facts/city_file.gd")
const CITY_SCENE := preload("res://scenes/world/city.tscn")


## What a front is painted through: it writes down each picture with its place in the house's own space.
class Noted extends FrontDrawer:
	var lines: PackedStringArray = []

	static func at(of: Vector2) -> String:
		return PackedFloat32Array([of.x, of.y]).to_byte_array().hex_encode()

	static func rect(of: Rect2) -> String:
		return at(of.position) + at(of.size)

	static func color(of: Color) -> String:
		return PackedFloat32Array([of.r, of.g, of.b, of.a]).to_byte_array().hex_encode()

	func note(picture: StringName, part: String, on: Rect2, tint := Color.WHITE, mirrored := false) -> void:
		lines.append("%s %s %s %s %d" % [picture, part, rect(on), color(tint), int(mirrored)])

	func size_of(picture: StringName) -> Vector2:
		return _atlas.region(picture).get_size()

	func paint(_canvas: CanvasItem, picture: StringName, at_it: Vector2, colour := Color.WHITE) -> void:
		note(picture, "-", Rect2(at_it, size_of(picture)), colour)

	func paint_top(_canvas: CanvasItem, picture: StringName, at_it: Vector2, height: float,
			colour := Color.WHITE) -> void:
		var whole := size_of(picture)
		var size := Vector2(whole.x, minf(height, whole.y))
		note(picture, rect(Rect2(Vector2.ZERO, size)), Rect2(at_it, size), colour)

	func paint_across(_canvas: CanvasItem, picture: StringName, at_it: Vector2, across: Vector2,
			colour := Color.WHITE) -> void:
		var part := Rect2(across.x, 0.0, across.y - across.x, size_of(picture).y)
		note(picture, rect(part), Rect2(at_it + part.position, part.size), colour)

	func stand(_canvas: CanvasItem, picture: StringName, foot: Vector2, mirrored := false) -> void:
		note(picture, "-", Sprites.standing_rect(foot, size_of(picture)), Color.WHITE, mirrored)

	func lay(_canvas: CanvasItem, laid: HouseFront.Laid, foot: Vector2) -> void:
		var picture := laid.part().picture()
		var piece := laid.piece(size_of(picture))
		if piece.has_area():
			var corner := foot + laid.at() - laid.part().ground_point() + piece.position
			note(picture, rect(piece), Rect2(corner, piece.size), laid.color())


## What a roof's shade is filled through: it notes where among the pieces it lies.
class NotedShade extends ShadowDrawer:
	var drawer: Noted

	func shade(_canvas: CanvasItem, _area: ShadeArea) -> void:
		drawer.lines.append("shade")


var _folder: String
var _is_large: bool
var _lines: PackedStringArray = []
var _drawer: Noted
var _shade: NotedShade


func record(folder: String, is_large: bool, root: Node) -> void:
	_folder = folder
	_is_large = is_large
	for seed_value in SEEDS:
		_a_city(seed_value, root)


func _a_city(seed_value: int, root: Node) -> void:
	var map: CityMap = CityFile.new().made(seed_value)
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
	_lines.clear()
	for line in buildings.size():
		_all_resident(buildings)
		_what_stays(buildings, line, city._roof_shadows)
	for day in DAYS:
		_dawn(city, run, map, day)
		_the_day(str(day), buildings, city, map)
	_hang_everywhere(buildings)
	_the_day("hung", buildings, city, map)
	city.fronts().switch_power(false)
	_the_day("dark", buildings, city, map)
	_store("houses-%d.txt" % seed_value)
	city.fronts().switch_power(true)
	if _is_large or seed_value == SEEDS[0]:
		_the_rooms(city, map, seed_value)
		_store("rooms-%d.txt" % seed_value)
	_the_shades(city, map)
	_store("shades-%d.txt" % seed_value)
	city.free()


func _store(file_name: String) -> void:
	var file := FileAccess.open(_folder.path_join(file_name), FileAccess.WRITE)
	file.store_string("\n".join(_lines) + "\n")
	file.close()
	_lines.clear()


## A house far from the view holds no windows and no roof things; every one is asked here.
static func _all_resident(buildings: Array[Building]) -> void:
	for building in buildings:
		building.residence().set_resident(true)


static func _cell(of: Vector2i) -> String:
	return "%d,%d" % [of.x, of.y]


static func _cells(of: Rect2i) -> String:
	return _cell(of.position) + "," + _cell(of.size)


static func _long(of: float) -> String:
	return PackedFloat64Array([of]).to_byte_array().hex_encode()


static func _longs(of: Array[float]) -> String:
	var found := ""
	for one in of:
		found += _long(one)
	return found if not found.is_empty() else "-"


static func _listed(of: PackedStringArray) -> String:
	return ";".join(of) if not of.is_empty() else "-"


## A long list by its length and hash, and in the large set in full after it.
func _summed(word: String, of: PackedStringArray) -> void:
	_lines.append("%s %d %d" % [word, of.size(), "\n".join(of).hash()])
	if _is_large:
		for one in of:
			_lines.append("  " + one)


## What no day changes of a house: its lot and body, what was dealt to its windows, and what stands on its roof.
func _what_stays(buildings: Array[Building], line: int, shades: RoofShadows) -> void:
	var building := buildings[line]
	_lines.append("house %d %s %s %d %d %s %s" % [line, _cells(building.lot_rect()), Noted.at(building.position),
			building.look_variant(), building.district(), Noted.at(building.position + building._collision.position),
			Noted.at(building._shape.rect_half_extents())])
	var places := building._places_of_the_windows()
	var deal: WindowDeal = building._deal
	var windows: PackedStringArray = []
	for cell in places:
		windows.append("%s,%d,%d,%d,%d,%s" % [_cell(cell), places[cell], deal.look_at(cell, false),
				deal.look_at(cell, true), int(deal.is_tall(cell)), _cell(deal.lights_with(cell))])
	var moving: PackedStringArray = []
	for cell in deal.moving_windows():
		moving.append("%s,%d" % [_cell(cell), deal.mover_at(cell).kind()])
	var beside: PackedStringArray = []
	if building._west_neighbor != null:
		var there := building._west_neighbor.moving_at_its_east_end()
		for level in there:
			beside.append("%d,%d" % [level, there[level]])
	_lines.append("windows %d %d %d %s %s %s" % [building.bays(), building._floors(), deal.cage(), _listed(windows),
			_listed(moving), _listed(beside)])
	_lines.append("ways %s %s %s %s" % [_longs(building.ways_in()), _longs(building.windows_to_hang_from()),
			_long(building.house_door()) if building.has_a_house_door() else "-", _near_ways(building)])
	var roof: RoofShadows.Roof = shades._roofs.get(building.lot_rect())
	if roof == null:
		_lines.append("roof -")
		return
	var things: PackedStringArray = []
	for thing in roof.things():
		things.append("%s,%s,%d,%s" % [thing._picture, _long(thing._scale), thing._links, Noted.at(thing._foot)])
	var goes_on: PackedStringArray = []
	for rows in roof._extension:
		goes_on.append(str(rows))
	_lines.append("roof %d %s %s %s %d %s" % [roof.wall_rows(), _listed(goes_on), _longs(roof._reach),
			_cell(roof._hall), roof._piece_of, _listed(things)])


## The way in nearest the house's middle and two places beside it.
static func _near_ways(building: Building) -> String:
	var found := ""
	for near: float in [-70.5, 0.0, 70.5]:
		found += Noted.at(building.position + building.way_in_local_point(near))
	return found


func _dawn(city: City, run: RunState, map: CityMap, day: int) -> void:
	var arcs := run.attempt_spend().block_arcs()
	arcs.begin_day(map.plans_by_block(), day)
	if day == DAYS[1]:
		for line in BURNT:
			run.add_scar(EventCatalogue.BURNT_SHELL_ID, city.buildings()[line].position + Vector2(4.0, 10.0))
	if day == DOOR_SEALED:
		run.add_scar(City.SEALED_DOOR_SCAR, map.home_world_position())
	if day == WINDOW_BOARDED:
		city.fronts().board_neighbor_window()
	city.start_day(arcs, day, run.calendar().day_rng(day, "closures"))
	city.set_daylight(DAYLIGHT[day])


## Something of all that a front can have pasted and sprayed on it, at every place of every house.
static func _hang_everywhere(buildings: Array[Building]) -> void:
	var kinds := PosterArt.Kind.size()
	for line in buildings.size():
		var cells := {}
		var over := {}
		var under := {}
		var places := buildings[line].sheet_places()
		for i in places.size():
			var turn := line + i
			var col := places[i].column()
			if turn % 5 != 4:
				cells[col] = {
					"kind": turn % kinds,
					"tear": PosterState.INTACT if turn % 3 != 0 else turn % 2,
					"under": (turn + 1) % kinds if turn % 2 == 0 else PosterState.NONE,
					"under_tear": PosterState.INTACT,
					"side": 1 if turn % 4 < 2 else -1,
				}
			var sign_there := (turn + line) % 3 as GraffitiLook.Sign
			if turn % 3 == 0:
				over[col] = GraffitiLook.of(sign_there, turn % 2, float(turn % 7) * 3.1 - 9.0)
			elif turn % 3 == 1:
				under[col] = GraffitiLook.of(sign_there, turn % 2, float(turn % 5) * 4.3 - 8.0)
		buildings[line].hand_over_posters(cells, line % 2 == 0)
		buildings[line].hand_over_graffiti(over, under)


func _the_day(name: String, buildings: Array[Building], city: City, map: CityMap) -> void:
	_all_resident(buildings)
	_lines.append("day %s" % name)
	for line in buildings.size():
		var building := buildings[line]
		_lines.append("now %d %d %s" % [line, building.condition(), _hung(building)])
		_summed("pieces", _pieces(building))
		_summed("parts", _parts(building.facade()))
		var places: PackedStringArray = []
		for place in building.sheet_places():
			var tile := CityFronts.front_tile(map, building, place)
			places.append("%d %s %d %d %d %s %d" % [place.column(), Noted.at(place.at()), place.ground(),
					int(place.takes_a_sign()), int(place.ground() == CityKit.Ground.GLASS), _cell(tile), int(CityFronts.is_a_front(map, tile))])
		_summed("places", places)
	var door := city.home_door()
	var doors: PackedStringArray = []
	# A scene that does not show the steps below her door shows no door.
	var home := map.world_to_tile(map.home_world_position())
	var is_shown := not map.has_recipe_exterior() or map.recipe_window().has_point(home)
	if map.has_stretch():
		is_shown = map.in_stretch(home)
	if door != null and is_shown:
		doors.append("%s,%s" % [door._shown(), Noted.at(door.position + door.offset)])
		door.swing_open()
		doors.append("%s,%s" % [door._shown(), Noted.at(door.position + door.offset)])
		doors.append(Noted.rect(door.doorway()))
		door.swing_shut()
	_lines.append("door %s" % _listed(doors))
	var ground: PackedStringArray = []
	for rect in city.fronts().sheet_ground():
		ground.append(Noted.rect(rect))
	_summed("sheet_ground", ground)


static func _hung(building: Building) -> String:
	var posters: PackedStringArray = []
	for col: int in building._posters:
		var cell: Dictionary = building._posters[col]
		posters.append("%d,%d,%d,%d,%d,%d" % [col, cell["kind"], cell["tear"], cell["under"], cell["under_tear"],
				cell["side"]])
	return "%s %s %s %d" % [_listed(posters), _tags(building._graffiti_over), _tags(building._graffiti_under),
			int(building._neighbor_taken)]


static func _tags(of: Dictionary) -> String:
	var tags: PackedStringArray = []
	for col: int in of:
		var tag: GraffitiLook = of[col]
		tags.append("%d,%d,%d,%s" % [col, tag.which_sign(), tag.pair(), _long(tag.shift())])
	return _listed(tags)


## The house's pictures in the order they are drawn: its yard on the layer under all, then itself, then what stands on its
## roof, which is laid as the scripts of `RoofObject` and `StationStack` draw it.
func _pieces(building: Building) -> PackedStringArray:
	_drawer.lines.clear()
	if building.is_power_station():
		building._draw_station_yard(building.hall_cols())
	building._draw()
	for object in building._roof_objects:
		_a_unit(object)
	for foot in building.stack_feet():
		_drawer.stand(building, Building.POWER_STATION_STACK, foot)
	return _drawer.lines.duplicate()


func _a_unit(object: Building.RoofObject) -> void:
	var picture := object.texture_key
	var scale := Building._roof_equipment_scale(picture)
	if object.duct_links < 0:
		var on := Sprites.standing_rect(Vector2.ZERO, _drawer.size_of(picture))
		_drawer.note(picture, "-", Rect2(object.position + on.position * scale, on.size * scale))
		if object.rotor != null:
			var size := AtlasTable.baked().native_size(picture)
			var corner := -Vector2(size.x * 0.5, size.y) + Building.VENT_ROTOR_RECT.position
			_drawer.note(Building.VENT_ROTOR, "-",
					Rect2(object.position + corner * scale, Building.VENT_ROTOR_RECT.size * scale))
		return
	var links := object.duct_links
	if links & 12:
		var top := -40.0 if links & 8 else -24.0
		_section(object, Rect2(-5, top, 10, -8.0 - top), Rect2(53, 26, 10, 16))
	if links & 3:
		var left := -16.0 if links & 1 else -5.0
		var right := 16.0 if links & 2 else 5.0
		_section(object, Rect2(left, -20, right - left, 20), Rect2(18, 44, 24, 20))
	else:
		_section(object, Rect2(-6, -9, 12, 9), Rect2(52, 55, 12, 9))


func _section(object: Building.RoofObject, on: Rect2, part: Rect2) -> void:
	_drawer.note(object.texture_key, Noted.rect(part), Rect2(object.position + on.position, on.size))


## What a fire and whatever else lies on a front is told of it, one thing a line.
func _parts(facade: BuildingFacade) -> PackedStringArray:
	var told: PackedStringArray = []
	if facade == null:
		return told
	told.append("foot %s %s %d" % [Noted.at(facade.foot()), _long(facade.head()), facade.roof_rows()])
	for stretch in facade.open_wall():
		told.append("open %s" % Noted.at(stretch))
	var windows := facade.windows()
	for cell in windows:
		told.append("window %s %s %d %d %d" % [_cell(cell), Noted.at(windows[cell]), int(facade.has_a_tall_window(cell)),
				int(facade.leaves_out_of_a_fire(cell)), int(facade.has_a_window_in_stone(cell))])
	for shop in facade.shops():
		told.append("shop %s" % Noted.at(shop))
	if facade.entrance() != Vector2.INF:
		told.append("entrance %s" % Noted.at(facade.entrance()))
	if facade.portico() != Vector2.INF:
		told.append("portico %s" % Noted.at(facade.portico()))
	if facade.stone_entrance() != Vector2.INF:
		told.append("stone_entrance %d %s" % [facade.which_entrance(), Noted.at(facade.stone_entrance())])
	for laid in facade.standing_out():
		var picture := laid.part().picture()
		var corner := laid.at() - laid.part().ground_point()
		told.append("out %s %s" % [picture, Noted.rect(Rect2(corner, _drawer.size_of(picture)))])
	for unit in facade._roof_units:
		told.append("unit %d %s" % [unit.y, _long(facade._west_of(unit.x))])
	return told


## Which rooms run while the view goes over the city, and what is seen in them: three walks of ten seconds, round her home,
## round the house with the most that moves, and over the city's middle. Half way through each it gets darker. The small set
## has the first two of one city.
func _the_rooms(city: City, map: CityMap, seed_value: int) -> void:
	var buildings := city.buildings()
	_all_resident(buildings)
	var most := buildings[0]
	for building in buildings:
		if building.windows_that_may_move().size() > most.windows_that_may_move().size():
			most = building
	var starts: Array[Vector2] = [map.home_world_position(), most.position, map.tile_to_world(map.size_in_tiles() / 2)]
	for walk in starts.size() if _is_large else 2:
		var now := {"view": Rect2()}
		var runner := RoomRunner.new(buildings, func() -> Rect2: return now["view"], _drawer,
				RoomRunner.begins_in(seed_value))
		_lines.append("walk %d" % walk)
		for step in range(1, STEPS + 1):
			var left := 0.7 if step <= STEPS / 2 else 0.1
			city.set_daylight(left)
			var middle := starts[walk] + Vector2(step * 3.0 - 240.0, step * 0.5 - 40.0)
			var view := Rect2(middle - VIEW * 0.5, VIEW)
			now["view"] = view
			runner._process(STEP)
			_a_step(runner, buildings, left, view)
		for window in runner._in_view + runner._spare:
			window.free()
		runner._in_view.clear()
		runner._spare.clear()
		runner.free()


func _a_step(runner: RoomRunner, buildings: Array[Building], left: float, view: Rect2) -> void:
	var seen: PackedStringArray = []
	for window in runner._in_view:
		var building := window._building
		var cell := window._cell
		var lit := building._lit(building._index_of(cell))
		var piece := building._deal.mover_at(cell).piece(cell, lit, runner._seconds)
		seen.append("%d,%s,%d,%s,%s,%d" % [buildings.find(building), _cell(cell), int(lit), _piece(piece),
				Noted.at(building.position + window.position), int(window._piece != null)])
	_lines.append("step %s %s %s %s" % [_long(runner._seconds), _long(left), Noted.rect(view), _listed(seen)])


static func _piece(of: RoomMoves.Piece) -> String:
	if of == null:
		return "-,-,-"
	return "%s,%s,%s" % [of.picture(), Noted.rect(of.part()), Noted.at(of.corner())]


## The shade on every roof, and on every square of ground: first the tiles a house shades, then what falls from the roofs.
func _the_shades(city: City, map: CityMap) -> void:
	var lots: PackedStringArray = []
	for lot in city._building_shadows._rects:
		lots.append(_cells(lot))
	_lines.append("lots %s" % _listed(lots))
	for lot: Rect2i in city._roof_shadows._roofs:
		_summed("on_roof %s" % _cells(lot), _outlines(city._roof_shadows.on_roof(lot)._pieces))
	var last := BuildingShadows._chunk_of(map.size_in_tiles())
	for y in range(-1, last.y + 1):
		for x in range(-1, last.x + 1):
			var tiles := city._building_shadows._tiles_for_chunk(Vector2i(x, y))
			var dark: Array[PackedVector2Array] = []
			for tile in tiles.full:
				dark.append(ShadeArea.full_tile(tile, map.grid()))
			for tile in tiles.triangles:
				dark.append(ShadeArea.corner_of_tile(tile, map.grid()))
			var under := _outlines(dark)
			under.sort()
			_summed("tiles %d,%d" % [x, y], under)
			_summed("fallen %d,%d" % [x, y], _outlines(tiles.fallen._pieces))


static func _outlines(of: Array[PackedVector2Array]) -> PackedStringArray:
	var found: PackedStringArray = []
	for outline in of:
		found.append(outline.to_byte_array().hex_encode())
	return found
