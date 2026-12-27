extends "res://game/recordings/houses/houses.gd"
## Where a wall can fall into a street in the old game, and every house that can lose one drawn without each such wall:
## `falls-<seed>.txt`, in the form `houses.gd` writes. Asked by day, on the first day, and by night on the last one the
## houses are asked of, when two fronts are burnt and something hangs at every place.
##
## A house is asked without the first wall it can lose on each of its four sides, in the order of the streets, and in the
## large set without the last one too, which lies at its other end. What is left of a wall is drawn by a node of its own
## (`FallenWall`) that paints itself and takes no drawer, so its pictures are written here from what it was made with, in
## the order its `_draw()` lays them and at the place it has among the house's children.

## Two cities beside those of `houses.gd`, one of them on streets of other sizes, and in the large set those of the facts'
## large set. The city of one of these is written beside its answers, since `facts` has no file of it.
const MORE: Array[int] = [4243, 4250]
const FACTS_LARGE := 24


func record(folder: String, is_large: bool, root: Node) -> void:
	_folder = folder
	_is_large = is_large
	var seeds := SEEDS.duplicate()
	if is_large:
		seeds.append_array(MORE)
		for seed_value: int in range(1, FACTS_LARGE + 1):
			seeds.append(seed_value)
	for seed_value: int in seeds:
		_the_falls_of_a_city(seed_value, root)


func _the_falls_of_a_city(seed_value: int, root: Node) -> void:
	var map: CityMap = CityFile.new().made(seed_value)
	if not seed_value in SEEDS:
		CityFile.new().keep(map, seed_value, _folder)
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
	for building: Building in buildings:
		building.equip(library, RoofDrawer.new(library), _drawer)
		if not building.is_a_front_yard():
			building.stand_in_the_light(city._roof_shadows, _shade)
	_lines.clear()
	# Of the cities of `houses.gd` this is in their own file.
	if not seed_value in SEEDS:
		for line: int in buildings.size():
			_all_resident(buildings)
			_what_stays(buildings, line, city._roof_shadows)
	_dawn(city, run, map, DAYS[0])
	_a_state("day", buildings, city, map)
	for day: int in DAYS.slice(1):
		_dawn(city, run, map, day)
	_hang_everywhere(buildings)
	_a_state("night", buildings, city, map)
	_store("falls-%d.txt" % seed_value)
	city.free()


## The walls that can fall today, street by street, and then each house without its walls.
func _a_state(state: String, buildings: Array[Building], city: City, map: CityMap) -> void:
	_all_resident(buildings)
	_lines.append("state %s" % state)
	var lines_by_lot: Dictionary[Rect2i, int] = {}
	for line: int in buildings.size():
		lines_by_lot[buildings[line].lot_rect()] = line
		_lines.append("now %d %d %s" % [line, buildings[line].condition(), _hung(buildings[line])])
	var falls := city.fronts().falls()
	# By house and side, the first wall found and the last.
	var chosen: Dictionary[Vector2i, Array] = {}
	for segment in map.street_network().segments():
		if not map.has_street(segment.key()):
			continue
		var told: PackedStringArray = []
		for wall: WallFall in falls.on(segment.key(), 0):
			told.append(_wall(wall))
			var which := Vector2i(lines_by_lot[wall.lot_of_the_house()], wall.side())
			if not chosen.has(which):
				chosen[which] = [wall, wall]
			chosen[which][1] = wall
		var key: Vector3i = segment.key()
		_summed("street %d,%d,%d" % [key.x, key.y, key.z], told)
	for line: int in buildings.size():
		for side: int in 4:
			var walls: Array = chosen.get(Vector2i(line, side), [])
			if walls.is_empty():
				continue
			var first: WallFall = walls[0]
			var last: WallFall = walls[1]
			_without(buildings[line], line, first, city, map)
			if _is_large and _wall(last) != _wall(first):
				_without(buildings[line], line, last, city, map)
	city.fronts().show_the_fallen([] as Array[WallFall])


func _without(building: Building, line: int, wall: WallFall, city: City, map: CityMap) -> void:
	city.fronts().show_the_fallen([wall] as Array[WallFall])
	_lines.append("without %d %s" % [line, _wall(wall)])
	_summed("pieces", _pieces(building))
	_summed("parts", _parts(building.facade()))
	var places: PackedStringArray = []
	for place: Building.SheetPlace in building.sheet_places():
		var tile := CityFronts.front_tile(map, building, place)
		places.append("%d %s %d %d %d %s %d" % [place.column(), Noted.at(place.at()), place.ground(),
				int(place.takes_a_sign()), int(place.ground() == CityKit.Ground.GLASS), _cell(tile),
				int(CityFronts.is_a_front(map, tile))])
	_summed("places", places)


static func _wall(of: WallFall) -> String:
	return "%s %d %s %d %d" % [_cells(of.lot_of_the_house()), of.side(), Noted.at(of.middle()), of.floors(),
			of.bricks()]


## The house's pictures with what is left of its wall among them: right over the house's own canvas where that node is the
## first child to be drawn, and over its roof things where it is the last.
func _pieces(building: Building) -> PackedStringArray:
	var found := super(building)
	var wall := building._fallen_wall
	if wall == null:
		return found
	_drawer.lines.clear()
	building._draw()
	var canvas := _drawer.lines.size()
	_drawer.lines.clear()
	for n: int in wall._pictures.size():
		var picture: StringName = wall._pictures[n]
		var tint: Color = wall._color if n == 0 else Color.WHITE
		_drawer.note(picture, "-", Rect2(wall._at, _drawer.size_of(picture)), tint)
	for n: int in wall._empty.size():
		var picture := StringName(FallenWall._FOLDER + "window_%s" % "abc"[n % 3])
		_drawer.note(picture, "-", Rect2(wall._empty[n], _drawer.size_of(picture)))
	var is_under := building._roof_objects.all(
			func(unit: Building.RoofObject) -> bool: return wall.get_index() < unit.get_index())
	var at := canvas if is_under else found.size()
	for n: int in _drawer.lines.size():
		found.insert(at + n, _drawer.lines[n])
	return found
