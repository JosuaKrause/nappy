extends RefCounted
## **What reads a building's front on fronts of every width, height and kind**: the windows, the door, the shops,
## the portico, the fire escapes, the way in, the neighbor's boarded window, the sheets and the tags stand in the
## front's whole bays and on its floors, and what the front answers (`facade()`, `sheet_places()`,
## `way_in_local_point()`) is what it draws.
##
## **One suite across the readers, for one reason**: the guarantee is that no reader takes a tile for a bay or a
## floor, nor a bay for a tile, which spans `Building` (what it draws and what it answers) and `CityFronts` (the
## neighbor's window), and no one reader's own suite can say it of the others. The fronts are real `Building`s
## stood by hand and read off the parts they are drawn with (`tests/front_reads.gd`). Which part lies over which
## is `tests/test_house_front.gd`'s, and the fire over a front `tests/test_building_fire.gd`'s.

const UI := preload("res://tests/ui_screens.gd")
const FrontReads := preload("res://tests/front_reads.gd")

const TILE := Building.TILE
const BAY := CityKit.BAY
const AT := Vector2(500.0, 700.0)
const PURPOSES: Array[GameEnums.BlockPurpose] = [GameEnums.BlockPurpose.RESIDENTIAL,
		GameEnums.BlockPurpose.COMMERCIAL, GameEnums.BlockPurpose.CIVIC, GameEnums.BlockPurpose.INDUSTRIAL]

func run(t: TestRunner) -> void:
	await _test_a_front_of_any_size_stands_in_its_whole_bays(t)
	await _test_no_window_looks_like_the_one_beside_it_or_under_it(t)
	await _test_a_window_keeps_its_room_as_its_light_goes(t)
	await _test_a_house_has_one_cage_round_its_machines(t)
	await _test_a_front_without_power_shows_no_light(t)
	await _test_a_burnt_front_is_burnt_all_over(t)
	await _test_a_sheet_and_a_tag_hang_where_the_front_says(t)
	await _test_an_older_sheet_shows_only_where_it_covers_nothing(t)
	await _test_a_boarded_house_takes_sheets_on_its_boards(t)
	await _test_her_door_takes_the_window_of_the_bay_it_stands_in(t)
	await _test_the_neighbors_window_is_boarded_in_the_nearest_bay(t)

## A building `cols` tiles wide with `floors` floors under two rows of roof, at `at` in the tree.
static func _stand(t: TestRunner, purpose: GameEnums.BlockPurpose, cols: int, floors: int, at := AT,
		variant := 0) -> Building:
	var building := FrontReads.new_building()
	building.position = at
	var wall := floors * FrontGrid.FLOOR_TILES
	building.stand_on(Rect2i(Vector2i(at / TILE), Vector2i(cols, wall + 2)), Vector2(cols, wall + 2) * TILE, variant,
			purpose, wall * TILE)
	t.add_child(building)
	return building

## Fronts of every kind, one to three floors high and one to eleven tiles wide, `turns` of each.
static func _fronts_of_every_size(t: TestRunner, turns: int) -> Array[Building]:
	var found: Array[Building] = []
	for purpose in PURPOSES:
		for cols in range(1, 12):
			for floors in range(1, 4):
				for turn in turns:
					var building := _stand(t, purpose, cols, floors, AT + Vector2(found.size() * 416.0, 0.0), turn)
					# A portico alone, under each relief in turn.
					building.wear([PublicFront.Look.PORTICO_OX, PublicFront.Look.PORTICO_EAGLE,
							PublicFront.Look.PORTICO_LION][found.size() % 3] as PublicFront.Look)
					found.append(building)
	return found

## **No wall over a portico is bare** (inbox #2674): on a front of two floors or more a relief is carved right over it, on the
## first floor and over its two bays, and all three kinds are met; on one of one floor there is no wall for it, and on a
## front without a portico there is none.
func _faults_over_the_portico(front: FrontReads, floors: int, kinds: Dictionary) -> Array[String]:
	var wrong: Array[String] = []
	var over := front.parts_named(["over_portico_"])
	for part in over:
		kinds[part.name] = true
	var wanted := front.porticos().keys() if floors > 1 else []
	if over.map(func(part: Dictionary) -> int: return part.bay) != wanted \
			or not over.all(func(part: Dictionary) -> bool: return part.level == 1):
		wrong.append("%d floors: reliefs %s over porticos %s" % [floors, over, front.porticos()])
	return wrong

## Every whole bay of the ground floor holds one thing, a window, a door, or a part of a shop or a portico, none is bare
## brick, and every one over it a window, but the two over a portico; nothing stands in part of a bay; a front
## with a whole bay has a way in; a fire escape hangs in two whole bays; and the facade answers the windows, the
## shops and the door that are drawn.
func _test_a_front_of_any_size_stands_in_its_whole_bays(t: TestRunner) -> void:
	var fronts := _fronts_of_every_size(t, 2)
	await UI.frames(t, 2)
	var wrong: Array[String] = []
	var escapes := 0
	var reliefs := {}
	for building in fronts:
		var front := FrontReads.look(building)
		var bays := building.columns() / FrontGrid.BAY_TILES
		var floors := building.wall_tiles() / FrontGrid.FLOOR_TILES
		var taken: Array[int] = []
		taken.append_array(front.doors().keys())
		for first: int in front.shops().keys() + front.porticos().keys():
			taken.append_array([first, first + 1])
		var windows := front.windows()
		for cell in windows:
			if cell.y == 0:
				taken.append(cell.x)
		taken.sort()
		var said := "%d tiles, %d floors, district %d" % [building.columns(), floors, building.district()]
		for bay in bays:
			if taken.count(bay) != 1:
				wrong.append("%s: the ground floor's bays hold %s" % [said, taken])
		for level in range(1, floors):
			for bay in bays:
				var over_a_portico := level == 1 and front.porticos().keys().any(
						func(first: int) -> bool: return bay == first or bay == first + 1)
				if windows.has(Vector2i(bay, level)) == over_a_portico:
					wrong.append("%s: bay %d of floor %d" % [said, bay, level])
		if bays > 0 and front.doors().size() + front.shops().size() + front.porticos().size() == 0:
			wrong.append("%s: no way in" % said)
		for first in front.escapes():
			escapes += 1
			if first < 0 or first + 2 > bays or front.escapes()[first].size() != floors - 1:
				wrong.append("%s: an escape in bay %d of %s" % [said, first, front.escapes()[first]])
		wrong.append_array(_faults_over_the_portico(front, floors, reliefs))
		var facade := building.facade()
		var drawn: Array[Vector2i] = windows.keys()
		var told: Array[Vector2i] = facade.windows().keys()
		drawn.sort()
		told.sort()
		if drawn != told or facade.shops().size() != front.shops().size() \
				or (facade.entrance() == Vector2.INF) != front.doors().is_empty():
			wrong.append("%s: the facade answers another front" % said)
		building.free()
	t.check(escapes > 0, "some of the fronts carry an escape (%d)" % escapes)
	t.check(reliefs.size() == CityKit.Relief.size(), "every relief is met (%s)" % [reliefs.keys()])
	t.check(wrong.is_empty(), "every front stands in its whole bays (%d faults, first %s)"
			% [wrong.size(), wrong.slice(0, 3)])

## The windows of one house vary: none shows what the one west of it does, nor the one under it unless it is a
## cooling machine, which likely hangs in the same column on every floor, neither by day nor with most of them lit;
## and one front has at least four kinds where it has a dozen windows.
func _test_no_window_looks_like_the_one_beside_it_or_under_it(t: TestRunner) -> void:
	for light: float in [1.0, 0.0]:
		var alike: Array[String] = []
		var fewest := 99
		var stacked := 0
		var fronts := _fronts_of_every_size(t, 2)
		for building in fronts:
			building.show_daylight(light)
		await UI.frames(t, 2)
		for building in fronts:
			var windows := FrontReads.look(building).windows()
			var kinds := {}
			for cell in windows:
				kinds[windows[cell]] = true
				for other: Vector2i in [cell + Vector2i.LEFT, cell + Vector2i.UP]:
					var over_a_cooler := other.y < cell.y and windows[cell].contains("cooler")
					if windows.get(other, "") == windows[cell]:
						if over_a_cooler:
							stacked += 1
							continue
						alike.append("%s beside %s" % [windows[cell], other])
			if windows.size() >= 12:
				fewest = mini(fewest, kinds.size())
			building.free()
		t.check(alike.is_empty(), "no two neighbors are alike in light %.0f (%s)" % [light, alike.slice(0, 3)])
		t.check(fewest >= 4 and fewest < 99, "and a dozen windows are of four kinds or more (%d)" % fewest)
		t.check(stacked > 0, "and cooling machines hang over each other (%d)" % stacked)

## Every window has the same room behind it as its light goes: what it shows by night has its dark picture once the power
## is out, and two windows of one room are lit together.
func _test_a_window_keeps_its_room_as_its_light_goes(t: TestRunner) -> void:
	var dark_of: Dictionary[CityKit.WindowLook, CityKit.WindowLook] = {}
	var beside_it: Dictionary[CityKit.WindowLook, CityKit.WindowLook] = {}
	var rooms := WindowRooms.tall_rooms()
	for kind: WindowRooms.Kind in WindowRooms.Kind.values():
		rooms.append_array(WindowRooms.rooms(kind, false) + WindowRooms.rooms(kind, true))
	for room in rooms:
		for look in room.looks():
			dark_of[look.lit()] = look.dark()
		if room.looks().size() > 1:
			beside_it[room.looks()[0].lit()] = room.looks()[1].lit()
			beside_it[room.looks()[0].dark()] = room.looks()[1].dark()
	var fronts := _fronts_of_every_size(t, 1)
	for building in fronts:
		building.show_daylight(0.5)
	await UI.frames(t, 2)
	var by_night: Array[Dictionary] = []
	for building in fronts:
		by_night.append(FrontReads.look(building).windows())
		building.switch_power(false)
	await UI.frames(t, 2)
	var wrong: Array[String] = []
	var went_out := 0
	for i in fronts.size():
		var dark := FrontReads.look(fronts[i]).windows()
		for cell: Vector2i in dark:
			var was := FrontReads.look_of(by_night[i][cell] as String)
			went_out += int(dark_of.has(was))
			if dark_of.get(was, was) != FrontReads.look_of(dark[cell]):
				wrong.append("%s became %s" % [by_night[i][cell], dark[cell]])
			var other: String = by_night[i].get(cell + Vector2i.RIGHT, "")
			if beside_it.has(was) and (other == "" or beside_it[was] != FrontReads.look_of(other)):
				wrong.append("%s beside %s" % [by_night[i][cell], other])
		fronts[i].free()
	t.check(went_out > 100, "lights went out (%d)" % went_out)
	t.check(wrong.is_empty(), "and each window kept its room (%d faults, first %s)" % [wrong.size(), wrong.slice(0, 3)])

## A cooling machine on a ground floor stands behind its house's cage, one kind to a house, and every kind is some
## house's (`CoolingMachines`).
func _test_a_house_has_one_cage_round_its_machines(t: TestRunner) -> void:
	var fronts := _fronts_of_every_size(t, 4)
	await UI.frames(t, 2)
	var met := {}
	var mixed: Array[String] = []
	for building in fronts:
		var cages := FrontReads.look(building).cages()
		for cage: String in cages.values():
			met[cage] = true
			if cage != cages.values()[0]:
				mixed.append("%s" % [cages])
		building.free()
	t.check(met.size() == CityKit.Cage.size(), "every cage is on some house (%s)" % [met.keys()])
	t.check(mixed.is_empty(), "and one kind on each (%s)" % [mixed.slice(0, 3)])

## With the power out no window, door or shop shows a lit picture, and a boarded house's door never does.
func _test_a_front_without_power_shows_no_light(t: TestRunner) -> void:
	for boarded: bool in [false, true]:
		var fronts := _fronts_of_every_size(t, 1)
		for building in fronts:
			if boarded:
				building.show_condition(Building.Condition.BOARDED)
			else:
				building.switch_power(false)
		await UI.frames(t, 2)
		var lit: Array[String] = []
		for building in fronts:
			var front := FrontReads.look(building)
			for part in front.parts_named(["window_lit", "window_tall_lit"]):
				lit.append(part.name)
			for name: String in front.doors().values() + front.shops().values():
				if not name.ends_with("_dark") and not name.contains("boarded"):
					lit.append(name)
			building.free()
		t.check(lit.is_empty(), "nothing is lit on a front %s (%s)"
				% ["boarded up" if boarded else "without power", lit.slice(0, 3)])

func _test_a_burnt_front_is_burnt_all_over(t: TestRunner) -> void:
	var fronts := _fronts_of_every_size(t, 1)
	for building in fronts:
		building.show_condition(Building.Condition.BURNT)
	await UI.frames(t, 2)
	var whole: Array[String] = []
	for building in fronts:
		for part in FrontReads.look(building).parts_named(["window_", "door_", "shop_", "portico", "over_portico", "pipe", "cornice"]):
			if not String(part.name).contains("burnt"):
				whole.append(part.name)
		building.free()
	t.check(whole.is_empty(), "no part of a burnt front is whole (%s)" % [whole.slice(0, 3)])

## A sheet and a tag handed for a place's column are drawn at that place, on every place of every front.
func _test_a_sheet_and_a_tag_hang_where_the_front_says(t: TestRunner) -> void:
	var fronts := _fronts_of_every_size(t, 1)
	var places := 0
	var sprayed := 0
	for building in fronts:
		var sheets := {}
		var tags := {}
		for place in building.sheet_places():
			sheets[place.column()] = {"kind": PosterArt.Kind.RULES, "tear": 0,
					"under": PosterState.NONE, "under_tear": 0, "side": 1}
			tags[place.column()] = GraffitiLook.of(GraffitiLook.Sign.SPROUT, 0, 2.0)
		building.hand_over_posters(sheets, false)
		building.hand_over_graffiti(tags, {})
	await UI.frames(t, 2)
	var wrong: Array[String] = []
	for building in fronts:
		var front := FrontReads.look(building)
		var wanted: Array[Vector2] = []
		for place in building.sheet_places():
			wanted.append(place.at())
		places += wanted.size()
		var hung: Array[Vector2] = []
		for part in front.parts_named(["poster_"]):
			hung.append(part.at)
		if hung != wanted:
			wrong.append("sheets at %s, not %s" % [hung, wanted])
		for part in front.parts_named(["sign_"]):
			sprayed += 1
			var most := 0.0 if String(part.name).begins_with("sign_small") else 2.0
			var at: Vector2 = part.at
			if not wanted.any(func(place: Vector2) -> bool: return at.x >= place.x and at.x - place.x <= most):
				wrong.append("a tag at %s" % part.at)
		building.free()
	t.check(places > 50 and sprayed >= places, "the fronts have places, and each its tag (%d, %d)" % [places, sprayed])
	t.check(wrong.is_empty(), "each sheet and tag hangs at its place (%s)" % [wrong.slice(0, 2)])

## **One gap holds one sheet, and no sheet lies half behind a part of the front** (inbox #2651 in crisp-panda), with an older sheet under
## every one: the older one's edge shows only where the two lie clear of every window, door and other sheet, or on a
## shop's shut front inside its row of places. On a boarded window or door there is one sheet with boards round it, and
## **none lies on a window or a door that shows no boards**, on iron bars, a cage or glass, on whatever floor it is.
func _test_an_older_sheet_shows_only_where_it_covers_nothing(t: TestRunner) -> void:
	var fronts := _fronts_of_every_size(t, 2)
	for i in fronts.size():
		# Half of them as they are lived in late in the run, half boarded up.
		fronts[i].show_day(Tuning.RUN_LENGTH_DAYS - 1)
		if i % 2 == 1:
			fronts[i].show_condition(Building.Condition.BOARDED)
		var sheets := {}
		for place in fronts[i].sheet_places():
			sheets[place.column()] = {"kind": PosterArt.Kind.RULES, "tear": PosterState.INTACT, "under": PosterArt.Kind.LEADER,
					"under_tear": PosterState.INTACT, "side": 1 if place.column() % 3 == 0 else -1}
		fronts[i].hand_over_posters(sheets, false)
	await UI.frames(t, 2)
	var wrong: Array[String] = []
	var pairs := 0
	var sheets_hung := 0
	var on_boards := 0
	for building in fronts:
		var front := FrontReads.look(building)
		var taken: Array[Rect2] = []
		var boarded: Array[bool] = []
		for part in front.parts_named(["window_", "door_", "portico"]):
			if part.level == 0:
				taken.append(_solid(part))
				boarded.append(String(part.name).ends_with("_boarded"))
		var hung := front.parts_named(["poster_"])
		sheets_hung += hung.size()
		for i in hung.size():
			var here := _solid(hung[i])
			for k in taken.size():
				if not here.intersects(taken[k]):
					continue
				on_boards += int(boarded[k])
				if not (boarded[k] and taken[k].grow(-2.0).encloses(here)):
					wrong.append("a sheet at %s on a part at %s" % [here, taken[k]])
			for j in i:
				if here.intersects(_solid(hung[j])):
					if hung[j].name == hung[i].name or j != i - 1:
						wrong.append("a sheet at %s on the next one's" % here)
					pairs += 1
		building.free()
	t.check(sheets_hung > 200 and pairs > 0 and on_boards > 0,
			"there are sheets, some on an older one and some on boards (%d, %d, %d)" % [sheets_hung, pairs, on_boards])
	t.check(wrong.is_empty(), "each sheet lies clear or on boards (%d faults, first %s)" % [wrong.size(), wrong.slice(0, 3)])

## The px of a part's picture that are the thing and no shade, at the height sheets hang at, from the front's foot.
static func _solid(part: Dictionary) -> Rect2:
	var name := String(part.name)
	var at: Vector2 = part.at
	if name.begins_with("poster_"):
		return Rect2(at.x - 10.0, -46.0, 20.0, 22.0)
	if name.begins_with("window_"):
		return Rect2(at.x + 15.0, -59.0, 33.0, 46.0)
	if name.begins_with("door_"):
		return Rect2(at.x + 10.0, -64.0, 51.0, 64.0)
	return Rect2(at.x + 19.0, -64.0, 89.0, 64.0)

## A boarded up house keeps the places it has lived in and has one more on its boarded door and on each window of its
## ground floor that is boarded, but where the wall beside it has the
## sheet of the same tile; a window with broken glass has none.
func _test_a_boarded_house_takes_sheets_on_its_boards(t: TestRunner) -> void:
	var fronts := _fronts_of_every_size(t, 1)
	var before: Array[Array] = []
	for building in fronts:
		before.append(building.sheet_places().map(func(place: Building.SheetPlace) -> int: return place.column()))
		building.show_condition(Building.Condition.BOARDED)
	await UI.frames(t, 2)
	var wrong: Array[String] = []
	var on_doors := 0
	var on_windows := 0
	for i in fronts.size():
		var front := FrontReads.look(fronts[i])
		var places: Dictionary[int, Building.SheetPlace] = {}
		for place in fronts[i].sheet_places():
			places[place.column()] = place
		for column: int in before[i]:
			if not places.has(column):
				wrong.append("the place of column %d is gone" % column)
		var windows := front.windows()
		for cell in windows:
			if cell.y > 0:
				continue
			var middle := floori((cell.x + 0.5) * BAY / TILE)
			var on_the_boards := places.has(middle) and places[middle].ground() == CityKit.Ground.BOARDS
			if windows[cell] == "boarded" and not places.has(middle) or windows[cell] != "boarded" and on_the_boards:
				wrong.append("the %s window over column %d" % [windows[cell], middle])
			on_windows += int(on_the_boards)
		var doors := front.doors()
		for bay in doors:
			var middle := floori((bay + 0.5) * BAY / TILE)
			if not doors[bay].ends_with("_boarded") or not places.has(middle):
				wrong.append("%s has no sheet" % doors[bay])
			on_doors += 1
		fronts[i].free()
	t.check(on_doors > 20 and on_windows > 50, "there are doors and windows to paste (%d, %d)" % [on_doors, on_windows])
	t.check(wrong.is_empty(), "a boarded house is pasted on its boards (%d faults, first %s)"
			% [wrong.size(), wrong.slice(0, 3)])

func _test_her_door_takes_the_window_of_the_bay_it_stands_in(t: TestRunner) -> void:
	var building := _stand(t, GameEnums.BlockPurpose.RESIDENTIAL, 10, 3)
	building.stand_on_home_block(true)
	var middle := building.position.x
	building.mark_as_her_building(true, Vector2(middle - 16.0, middle + 16.0))
	await UI.frames(t, 2)
	var front := FrontReads.look(building)
	var below: Array[int] = []
	for cell in front.windows():
		if cell.y == 0:
			below.append(cell.x)
	below.sort()
	t.check(below == ([0, 1, 3, 4] as Array[int]), "every bay beside her door has a window (%s)" % [below])
	t.check(front.doors().is_empty() and front.escapes().is_empty(), "and the wall has no other door and no escape")
	building.free()

## The neighbor's window is boarded on the top floor in the bay beside her door, and drawn so.
func _test_the_neighbors_window_is_boarded_in_the_nearest_bay(t: TestRunner) -> void:
	var building := _stand(t, GameEnums.BlockPurpose.RESIDENTIAL, 10, 3)
	building.stand_on_home_block(true)
	var door := Vector2(building.position.x - 16.0, building.position.x + 16.0)
	building.mark_as_her_building(true, door)
	await UI.frames(t, 2)
	var fronts := CityFronts.over([building] as Array[Building], null, door, null, null, RunTrace.new())
	fronts.board_neighbor_window()
	await UI.frames(t, 2)
	var boards := FrontReads.look(building).parts_named(["window_sealed"])
	t.check(boards.size() == 1 and boards[0].level == 2 and boards[0].bay == building.neighbor_window_bay(),
			"one sealed window is drawn on the top floor (%s)" % [boards])
	building.free()
