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
	await _test_a_window_keeps_its_kind_as_its_light_goes(t)
	await _test_a_front_without_power_shows_no_light(t)
	await _test_a_burnt_front_is_burnt_all_over(t)
	await _test_a_sheet_and_a_tag_hang_where_the_front_says(t)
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
					found.append(_stand(t, purpose, cols, floors, AT + Vector2(found.size() * 416.0, 0.0), turn))
	return found

## Every whole bay of the ground floor holds one thing, a window, a door, or a part of a shop or a portico, or is bare
## brick, no two beside each other and never all of them, and every one over it a window, but the two over a portico; nothing stands in part of a bay; a front
## with a whole bay has a way in, and one of one floor at most one bay of bare brick; a fire escape hangs in two whole bays; and the facade answers the windows, the
## shops and the door that are drawn.
func _test_a_front_of_any_size_stands_in_its_whole_bays(t: TestRunner) -> void:
	var fronts := _fronts_of_every_size(t, 2)
	await UI.frames(t, 2)
	var wrong: Array[String] = []
	var escapes := 0
	var bare := 0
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
			if taken.count(bay) > 1 or not taken.has(bay) and bay > 0 and not taken.has(bay - 1):
				wrong.append("%s: the ground floor's bays hold %s" % [said, taken])
		if bays > 0 and taken.is_empty():
			wrong.append("%s: the ground floor has no opening" % said)
		bare += bays - taken.size()
		if floors == 1 and bays - taken.size() > 1:
			wrong.append("%s: %d bays of bare brick" % [said, bays - taken.size()])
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
			if first < 0 or first + 2 > bays or front.escapes()[first].size() != floors:
				wrong.append("%s: an escape in bay %d of %s" % [said, first, front.escapes()[first]])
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
	t.check(bare > 0, "and some bays are bare brick (%d)" % bare)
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
					var over_a_cooler := other.y < cell.y and windows[cell] == "dark_cooler"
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

## A shuttered window, one with flowers and a tall one are so lit and dark, and a cooling machine hangs in its
## window at any hour.
func _test_a_window_keeps_its_kind_as_its_light_goes(t: TestRunner) -> void:
	var fronts := _fronts_of_every_size(t, 1)
	for building in fronts:
		building.show_daylight(0.0)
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
			var was: String = by_night[i][cell]
			went_out += int(was != dark[cell])
			for kind: String in ["shutters", "flowers", "cooler", "tall"]:
				if was.contains(kind) != dark[cell].contains(kind):
					wrong.append("%s became %s" % [was, dark[cell]])
		fronts[i].free()
	t.check(went_out > 100, "lights went out (%d)" % went_out)
	t.check(wrong.is_empty(), "and each window kept its kind (%s)" % [wrong.slice(0, 3)])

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
		for part in FrontReads.look(building).parts_named(["window_", "door_", "shop_", "portico", "pipe", "cornice"]):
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
		building.hand_over_posters(sheets, false, {})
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
			var shift := 0.0 if String(part.name).begins_with("sign_small") else 2.0
			if not wanted.has((part.at as Vector2) - Vector2(shift, 0.0)):
				wrong.append("a tag at %s" % part.at)
		building.free()
	t.check(places > 50 and sprayed >= places, "the fronts have places, and each its tag (%d, %d)" % [places, sprayed])
	t.check(wrong.is_empty(), "each sheet and tag hangs at its place (%s)" % [wrong.slice(0, 2)])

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
