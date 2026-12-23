extends RefCounted
## **How many windows with something moving are in view on the streets with houses**, printed (busy-goose): she stands on
## both sidewalks of every street of a few cities, a third and two thirds along it, and each place with houses on the
## screen (`HOUSES_FROM` windows of fronts in view, so no park and no square) counts the windows and the rooms that move
## there by day, and the streets where three kinds are in view. Beside it what the houses' windows show, by kind of room.
## Not a suite: it prints rather than asserts.
##
##     tools/test.sh probes/busy_goose_moving_rooms_in_view.gd

const MapCache := preload("res://tests/city_map_cache.gd")
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEEDS: Array[int] = [4242, 7, 99, 4, 11, 23]
## The world's rectangle on the screen, and how many windows make a street with houses.
const VIEW := Vector2(640.0, 360.0)
const HOUSES_FROM := 8

class Seen extends RefCounted:
	var at: Vector2
	var room: RoomMover
	var kind: RoomMoves.Kind

func run(t: TestRunner) -> void:
	for how: Array in [[false, 9.0, .5], [false, 0.2, 0.5], [true, 9.0, .5], [true, 0.15, .5], [true, 0.2, .5], [true, 0.25, .5]]:
		RoomMoves.GROUND = how[0]
		RoomMoves.SHARE = how[1]
		RoomMoves.START = how[2]
		print("IN_VIEW ==== ground, lean, share ", how)
		_run(t)

func _run(t: TestRunner) -> void:
	var by_windows: Dictionary[int, int] = {}
	var by_rooms: Dictionary[int, int] = {}
	var kinds: Dictionary[RoomMoves.Kind, int] = {}
	var shown: Dictionary[String, int] = {}
	var places := 0
	var full := 0
	var by_rooms_full: Dictionary[int, int] = {}
	var fronts_in_view: Dictionary[int, int] = {}
	var best: Array[String] = []
	for seed_value in SEEDS:
		var map: CityMap = MapCache.of(seed_value)
		var city := RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, RunCity.started_run(seed_value), map)
		var windows: Array[Vector2] = []
		var moving: Array[Seen] = []
		for house in city.buildings():
			_read(house, windows, moving, kinds, shown)
		for street in map.street_segments():
			var tiles := map.lattice().street_rect(street.a, street.horizontal)
			for along: float in [1.0 / 3.0, 2.0 / 3.0]:
				for side: float in [0.1, 0.9]:
					var part := Vector2(along, side) if street.horizontal else Vector2(side, along)
					var tile := tiles.position + Vector2i(Vector2(tiles.size) * part)
					var her := map.tile_to_world(tile)
					var view := Rect2(her - VIEW / 2.0, VIEW)
					var fronts := windows.filter(func(at: Vector2) -> bool: return view.has_point(at)).size()
					if fronts < HOUSES_FROM:
						continue
					places += 1
					fronts_in_view[fronts / 4 * 4] = fronts_in_view.get(fronts / 4 * 4, 0) + 1
					var rooms: Dictionary[RoomMover, bool] = {}
					var of_kinds: Dictionary[RoomMoves.Kind, bool] = {}
					var seen := 0
					for one in moving:
						if view.has_point(one.at) and one.kind != RoomMoves.Kind.LIGHT:
							seen += 1
							rooms[one.room] = true
							of_kinds[one.kind] = true
					by_windows[seen] = by_windows.get(seen, 0) + 1
					by_rooms[rooms.size()] = by_rooms.get(rooms.size(), 0) + 1
					if fronts >= 12:
						full += 1
						by_rooms_full[rooms.size()] = by_rooms_full.get(rooms.size(), 0) + 1
					if of_kinds.size() >= 4:
						best.append("seed %d tile %s kinds %s" % [seed_value, tile, of_kinds.keys()])
		city.free()
	fronts_in_view.sort()
	print("IN_VIEW windows of houses in view: ", fronts_in_view)
	_print("windows that move in view", by_windows, places)
	_print("rooms that move in view", by_rooms, places)
	_print("rooms that move in view of 12 windows or more", by_rooms_full, full)
	print("IN_VIEW movers by kind %s" % _named(kinds))
	shown.sort()
	print("IN_VIEW windows by what they show %s" % shown)
	for line: String in best.slice(0, 12):
		print("IN_VIEW ", line)
	t.check(places > 0, "printed")

func _read(house: Building, windows: Array[Vector2], moving: Array[Seen], kinds: Dictionary[RoomMoves.Kind, int],
		shown: Dictionary[String, int]) -> void:
	house.residence().set_resident(true)
	var foot := house.global_position
	for bay in house.bays():
		for level in house.wall_tiles() / FrontGrid.FLOOR_TILES:
			if house.has_window_at(level, bay):
				var why := "ground" if level == 0 else "tall" if house._deal.is_tall(Vector2i(bay, level)) else "landing" if house._is_behind_an_escape(bay, level) else "end bay" if bay == 0 or bay == house.bays() - 1 else "free"
				shown["_" + why] = shown.get("_" + why, 0) + 1
				windows.append(Vector2(house.bay_centre_x(bay), foot.y - (level + 0.5) * FrontGrid.FLOOR_TILES * Building.TILE))
				var look: String = CityKit.WindowLook.find_key(house._deal.look_at(Vector2i(bay, level), true))
				look = look.replace("TALL_", "").replace("LIT_", "").replace("_MIRRORED", "")
				shown[look] = shown.get(look, 0) + 1
	var where := house.windows_that_may_move()
	var counted: Dictionary[RoomMover, bool] = {}
	for cell in where:
		var one := Seen.new()
		one.room = house._deal.mover_at(cell)
		one.kind = one.room.kind()
		if counted.is_empty() and moving.size() < 2:
			print("IN_VIEW AT ", foot + where[cell] + Vector2(32.0, 32.0), house.bay_centre_x(cell.x))
		one.at = foot + where[cell] + Vector2(32.0, 32.0)
		moving.append(one)
		if not counted.has(one.room):
			counted[one.room] = true
			kinds[one.kind] = kinds.get(one.kind, 0) + 1

func _named(kinds: Dictionary[RoomMoves.Kind, int]) -> String:
	var parts: Array[String] = []
	for kind in kinds:
		parts.append("%s %d" % [RoomMoves.Kind.find_key(kind), kinds[kind]])
	return ", ".join(parts)

func _print(what: String, by: Dictionary[int, int], places: int) -> void:
	by.sort()
	var parts: Array[String] = []
	for count in by:
		parts.append("%d: %d (%d%%)" % [count, by[count], roundi(100.0 * by[count] / places)])
	print("IN_VIEW %s, of %d places on streets with houses: %s" % [what, places, ", ".join(parts)])
