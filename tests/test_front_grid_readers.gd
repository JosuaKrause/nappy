extends RefCounted
## **What reads a building's front on a grid that is not one tile to a bay**: the windows, the door,
## the shops, the portico, the fire escapes, the way in, the neighbor's boarded window, the sheets and
## the tags on fronts whose bays and floors are two tiles and more, on fronts that do not come out even
## and on fronts partly covered by another building. So a later change of `FrontGrid`'s two numbers moves
## no reader but by them.
##
## **One suite across the readers, for one reason**: the guarantee is that no reader takes a tile for a
## bay or a floor, nor a bay for a tile, which spans `Building` (what it draws and what it answers),
## `CityFronts` (the neighbor's window), `PosterWalls` (the tile a sheet is torn from) and the last touch of
## day 8 (`Building.door_reach()`), and no one reader's own suite can say it of the others. The
## grid is a value, so it is built as it is; the fronts are real `Building`s stood by hand, read off the
## pictures they are drawn with (`tests/front_reads.gd`), and the street the sheets hang over is a
## `FakeStreetMap`. The fire over a front asks no grid, and is `tests/test_building_fire.gd`'s.

const UI := preload("res://tests/ui_screens.gd")
const FrontReads := preload("res://tests/front_reads.gd")
const SheetsInTheRecord := preload("res://tests/sheets_in_the_record.gd")

const TILE := Building.TILE
const AT := Vector2(500.0, 700.0)
const PURPOSES: Array[GameEnums.BlockPurpose] = [GameEnums.BlockPurpose.RESIDENTIAL,
		GameEnums.BlockPurpose.COMMERCIAL, GameEnums.BlockPurpose.CIVIC,
		GameEnums.BlockPurpose.INDUSTRIAL]

func run(t: TestRunner) -> void:
	await _test_a_front_of_any_width_stands_in_its_whole_bays(t)
	await _test_a_bay_partly_covered_is_blank_wall(t)
	await _test_a_shop_is_as_wide_as_its_bays(t)
	await _test_a_portico_stands_in_the_middle_of_the_bays(t)
	await _test_the_way_in_is_within_reach_of_the_sidewalk(t)
	await _test_a_sheet_hangs_over_the_tile_it_is_torn_from(t)
	await _test_a_tag_is_sprayed_on_its_tile(t)
	await _test_a_fire_escape_stands_in_a_bay_on_the_floor_lines(t)
	await _test_two_escapes_keep_their_gap_in_pixels(t)
	await _test_a_door_stands_beside_an_escape_that_hides_none_of_it(t)
	await _test_her_door_takes_the_window_of_the_bay_it_stands_in(t)
	await _test_the_neighbors_window_is_boarded_in_the_nearest_bay(t)

## A building `cols` tiles wide with `wall` tiles of wall under two of roof, divided by `grid`, its
## tiles in `covered` behind another building's roof, standing at `at` in the tree.
static func _stand(t: TestRunner, grid: FrontGrid, purpose: GameEnums.BlockPurpose, cols: int, wall: int,
		covered: Array[int] = [], at := AT) -> Building:
	var building := FrontReads.new_building(grid)
	building.position = at
	building.stand_on(Rect2i(), Vector2(cols, wall + 2) * TILE, 0, purpose, wall * TILE)
	if not covered.is_empty():
		var marks: Array[bool] = []
		for col in cols:
			marks.append(covered.has(col))
		building.mark_covered_ground_cols(marks)
	t.add_child(building)
	return building

static func _west_of(building: Building) -> float:
	return -building.columns() * TILE * 0.5

## Where each window is drawn, its picture's corner from the front's foot.
static func _windows_drawn(front: FrontReads) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for entry in front.painted():
		if FrontReads.window_pictures().has(entry.picture):
			found.append(entry.at - Vector2(_west_of(front.building), 0.0))
	found.sort()
	return found

## Where each picture of `pictures` is drawn, from the front's foot: the corner of a painted one, the
## foot of a standing one.
static func _places_of(front: FrontReads, pictures: Array[StringName]) -> Array[Vector2]:
	var found: Array[Vector2] = []
	var foot := Vector2(_west_of(front.building), 0.0)
	for entry in front.painted():
		if pictures.has(entry.picture):
			found.append(entry.at - foot)
	for entry in front.stood():
		if pictures.has(entry.picture):
			found.append(entry.foot - foot)
	found.sort()
	return found

static func _shop_pictures() -> Array[StringName]:
	return FrontReads.ground_pictures().filter(
			func(picture: StringName) -> bool: return picture != Building.WALL_BASE)

## The whole bays, `bay_tiles` tiles wide, of a front of `cols` tiles that no tile in `covered` is in,
## from the west.
static func _whole_bays(bay_tiles: int, cols: int, covered: Array[int]) -> Array[int]:
	var found: Array[int] = []
	for bay in floori(float(cols) / bay_tiles):
		var parted := covered.any(func(col: int) -> bool: return floori(float(col) / bay_tiles) == bay)
		if not parted:
			found.append(bay)
	return found

## What is wrong with how `front` is drawn, divided by a bay of `bay_tiles` and a floor of `floor_tiles`:
## a window in every whole open bay of every upper floor and nowhere else, after the wall under it and in
## its bay's cell; a door, a shop and a portico on the wall and in whole open bays, and no door, shop or
## poster's place on a front of fewer than two floors; wall and plinth in every open tile; the facade it
## answers the same as what it draws, the style of its windows included.
static func _faults(front: FrontReads, bay_tiles: int, floor_tiles: int, covered: Array[int]) -> Array[String]:
	var building := front.building
	var cols := building.columns()
	var bays := _whole_bays(bay_tiles, cols, covered)
	var floors := floori(float(building.wall_tiles()) / floor_tiles)
	var faults: Array[String] = []
	var wanted: Array[Vector2] = []
	for level in range(1 if floors > 1 else 0, floors):
		for bay in bays:
			wanted.append(Vector2(bay * bay_tiles, -(level + 1) * floor_tiles) * TILE)
	wanted.sort()
	var windows := _windows_drawn(front)
	if windows != wanted:
		faults.append("windows at %s, not %s" % [windows, wanted])
	var facade := building.facade()
	var answered: Array[Vector2] = facade.windows().values()
	answered.sort()
	if answered != windows:
		faults.append("the facade answers windows at %s" % [answered])
	if not windows.is_empty() and facade.has_tall_windows() != (_tall_windows_drawn(front) == windows.size()):
		faults.append("the facade says %s windows, the pictures drawn are not" % (
				"tall" if facade.has_tall_windows() else "plain"))
	if _wall_over_a_window(front, Vector2(bay_tiles, floor_tiles) * TILE):
		faults.append("wall is painted over a window")
	faults.append_array(_wall_faults(front, covered))
	var doors := _places_of(front, FrontReads.door_pictures())
	var shops := _places_of(front, _shop_pictures())
	var porticos := _places_of(front, [Building.CIVIC_PORTICO])
	# A front of fewer than two floors keeps its windows alone: no door, no shop, no place for a poster.
	if floors < 2 and doors.size() + shops.size() + building.blank_ground_floor_cells().size() > 0:
		faults.append("a front of %d floors has a door, a shop or a poster's place" % floors)
	for door in doors:
		if not bays.has(floori(door.x / (bay_tiles * TILE))) \
				or not is_equal_approx(fposmod(door.x, bay_tiles * TILE), bay_tiles * TILE * 0.5):
			faults.append("a door at %s is in the middle of no whole bay" % door)
	if doors.size() > 1 or is_finite(facade.entrance()) != (doors.size() == 1) \
			or doors.size() == 1 and facade.entrance() != doors[0].x - TILE * 0.5:
		faults.append("the facade answers a door at %s, drawn at %s" % [facade.entrance(), doors])
	var wests: Array[float] = []
	for shop in shops:
		wests.append(shop.x)
		var first := roundi(shop.x / (bay_tiles * TILE))
		if first * bay_tiles * TILE != shop.x or not bays.has(first) or not bays.has(first + 1):
			faults.append("a shop at %s is not in two whole bays" % shop)
	if PackedFloat32Array(wests) != facade.shops():
		faults.append("the facade answers shops at %s, drawn at %s" % [facade.shops(), wests])
	# A house one bay wide whose only bay a fire escape stands in has no bay left for a door.
	var only_an_escape := bays.size() == 1 and not front.escape_cols().is_empty()
	if floors > 1 and not bays.is_empty() and not only_an_escape \
			and doors.size() + shops.size() + porticos.size() == 0:
		faults.append("no way in")
	if bays.is_empty() and doors.size() + shops.size() + porticos.size() > 0:
		faults.append("a way in and no bay")
	return faults

## How many of the windows `front` draws are the tall ones.
static func _tall_windows_drawn(front: FrontReads) -> int:
	var tall: Array[StringName] = [Building.WINDOW_TALL_DARK, Building.WINDOW_TALL_LIT, Building.WINDOW_TALL_BURNT]
	var found := 0
	for entry in front.painted():
		found += int(tall.has(entry.picture))
	return found

## Whether `front` paints a tile of wall over the cell, `cell` large, of a window it painted before.
static func _wall_over_a_window(front: FrontReads, cell: Vector2) -> bool:
	var cells: Array[Rect2] = []
	for entry in front.painted():
		if FrontReads.window_pictures().has(entry.picture):
			cells.append(Rect2(entry.at, cell))
		elif entry.picture == Building.WALL:
			for window in cells:
				if window.intersects(Rect2(entry.at, Vector2(TILE, TILE))):
					return true
	return false

## What is wrong with the wall `front` draws: every open tile of it is wall with its plinth or a shop, a
## covered one nothing, and the facade's stretches are those tiles.
static func _wall_faults(front: FrontReads, covered: Array[int]) -> Array[String]:
	var faults: Array[String] = []
	var building := front.building
	var walls := {}
	var plinths := {}
	for entry in front.painted():
		if entry.picture == Building.WALL:
			walls[Vector2i(entry.col, entry.row)] = true
		elif entry.picture == Building.WALL_BASE:
			plinths[entry.col] = entry.at.y
	var shops := _places_of(front, _shop_pictures())
	var in_the_open: Array[int] = []
	for stretch in building.facade().open_wall():
		in_the_open.append_array(range(roundi(stretch.x / TILE), roundi(stretch.y / TILE)))
	for col in building.columns():
		var open := not covered.has(col)
		if in_the_open.has(col) != open:
			faults.append("the facade's wall is wrong in column %d" % col)
		for row in building.wall_tiles():
			if walls.has(Vector2i(col, row)) != open:
				faults.append("no wall in (%d, %d)" % [col, row] if open else "wall in the covered (%d, %d)" % [col, row])
		if plinths.has(col) and (not open or plinths[col] != -TILE):
			faults.append("a plinth in column %d at %s" % [col, plinths[col]])
		if open and not plinths.has(col) and shops.is_empty():
			faults.append("column %d has no plinth" % col)
	return faults

## **Nothing stands in part of a bay**: on every width from one tile to nine, of every kind of front, on
## bays of two and three tiles and floors of two and three, the windows, the door, the shops and the
## portico are in the front's whole bays and inside its wall, and what is left of it is blank wall with
## its plinth. A front narrower than a bay is blank wall alone.
func _test_a_front_of_any_width_stands_in_its_whole_bays(t: TestRunner) -> void:
	var fronts: Array[Array] = []
	for size: Vector2i in [Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 3)]:
		for purpose in PURPOSES:
			for cols in range(1, 10):
				for wall: int in [2, 5, 6]:
					fronts.append([_stand(t, FrontGrid.new(size.x, size.y), purpose, cols, wall, [],
							AT + Vector2(fronts.size() * 37.0, 0.0)), size])
	await UI.frames(t, 2)
	var wrong: Array[String] = []
	for made in fronts:
		var building: Building = made[0]
		var size: Vector2i = made[1]
		for fault in _faults(FrontReads.look(building), size.x, size.y, []):
			wrong.append("%s tiles, district %d, bay and floor %s: %s" % [
					Vector2i(building.columns(), building.wall_tiles()), building.district(), size, fault])
		building.free()
	t.check(wrong.is_empty(), "every front stands in its whole bays (%d faults, first %s)"
			% [wrong.size(), wrong.slice(0, 3)])

## **A bay with a covered tile is blank wall where it is still seen**: the tiles of it that are open are
## wall with their plinth, with no window, door, shop or portico; what is drawn and what the facade
## answers agree, so no window burns that is not there. Every run of covered tiles of an eight-tile front.
func _test_a_bay_partly_covered_is_blank_wall(t: TestRunner) -> void:
	var fronts: Array[Array] = []
	for purpose in PURPOSES:
		for first in 8:
			for last in range(first, 8):
				var covered: Array[int] = []
				covered.assign(range(first, last + 1))
				fronts.append([_stand(t, FrontGrid.new(2, 2), purpose, 8, 4, covered,
						AT + Vector2(fronts.size() * 41.0, 0.0)), covered])
	await UI.frames(t, 2)
	var wrong: Array[String] = []
	var parted := 0
	for made in fronts:
		var building: Building = made[0]
		var covered: Array[int] = made[1]
		parted += int(covered[0] % 2 == 1 or covered[-1] % 2 == 0)
		for fault in _faults(FrontReads.look(building), 2, 2, covered):
			wrong.append("columns %s covered, district %d: %s" % [covered, building.district(), fault])
		building.free()
	t.check(parted > 50, "the sweep parts a bay (%d)" % parted)
	t.check(wrong.is_empty(), "a bay partly covered is blank wall (%d faults, first %s)"
			% [wrong.size(), wrong.slice(0, 3)])

## A commercial front's shops are two bays wide: eight tiles hold two, one at each end of the front, and the
## way in leads to the nearer one's middle.
func _test_a_shop_is_as_wide_as_its_bays(t: TestRunner) -> void:
	var building := _stand(t, FrontGrid.new(2, 2), GameEnums.BlockPurpose.COMMERCIAL, 8, 4)
	await UI.frames(t, 2)
	var shops := _places_of(FrontReads.look(building), _shop_pictures())
	t.check(shops.size() == 2 and shops[0].x == 0.0 and shops[1].x == 128.0,
			"two shops, 128 px apart (%s)" % [shops])
	var west := _west_of(building)
	t.check(building.way_in_local_point(west + 10.0).x == west + 64.0
			and building.way_in_local_point(west + 250.0).x == west + 192.0,
			"the way in is the middle of the nearer shop")
	t.check(building.blank_ground_floor_cells().is_empty(), "no tile of a shop is a poster's place")
	building.free()

## The portico stands in the middle of the front's whole bays, which is the middle of one or the line
## between two, with the way in on it and no sheet in a bay it reaches into.
func _test_a_portico_stands_in_the_middle_of_the_bays(t: TestRunner) -> void:
	for front: Array in [[8, 128.0, [0, 1, 6, 7]], [6, 96.0, [0, 1, 4, 5]], [7, 96.0, [0, 1, 4, 5, 6]]]:
		var building := _stand(t, FrontGrid.new(2, 2), GameEnums.BlockPurpose.CIVIC, front[0], 4)
		await UI.frames(t, 2)
		var porticos := _places_of(FrontReads.look(building), [Building.CIVIC_PORTICO])
		t.check(porticos == ([Vector2(front[1], 0.0)] as Array[Vector2]),
				"the portico of %d tiles stands %d px along (%s)" % [front[0], front[1], porticos])
		t.check(is_equal_approx(building.way_in_local_point(0.0).x, _west_of(building) + front[1]),
				"and is its way in")
		t.check(building.facade().standing_out().size() == 1
				and building.facade().standing_out()[0].foot() == Vector2(front[1], 0.0),
				"and stands out from the facade there")
		var blank := building.blank_ground_floor_cells().map(building.column_of_cell)
		t.check(blank == front[2], "the blank tiles of %d are %s (%s)" % [front[0], front[2], blank])
		building.free()

## **Day 8's door is touched from the whole tile of sidewalk below it** (`Building.door_reach()`),
## however high a floor is and however deep that tile is: the way in's point is as near the sidewalk on every
## front, and the reach goes to the tile's far corners, 32 px down on the game's streets and 36 on a street across
## of the widths the player chose, where √(16² + 52²) is 54.4 px.
func _test_the_way_in_is_within_reach_of_the_sidewalk(t: TestRunner) -> void:
	for size: Vector2i in [Vector2i(1, 1), Vector2i(2, 2), Vector2i(3, 3)]:
		for purpose in PURPOSES:
			var building := _stand(t, FrontGrid.new(size.x, size.y), purpose, 6, 6)
			await UI.frames(t, 1)
			var door := building.way_in_local_point(0.0)
			for pair: Array in [[Lattices.game(), 32.0], [Lattices.the_players_streets(), 36.0]]:
				for aside: float in [-TILE * 0.5, TILE * 0.5]:
					var corner := Vector2(door.x + aside, float(pair[1]))
					t.check(door.distance_to(corner) <= Building.door_reach(pair[0]) + 0.01,
							"district %d, bay and floor %s: the door's point %s reaches %s" % [purpose, size, door, corner])
			t.check(door.y < 0.0 and door.y >= -36.0, "and is on the door's picture (%s)" % door)
			building.free()
	t.close_to(Building.door_reach(Lattices.the_players_streets()), 54.406, "and no further than that", 0.01)
	t.close_to(Building.door_over_frontage(Lattices.the_players_streets()), 34.0,
			"a door's point is 34 px over the middle of a tile 36 px deep")

## A street with one real front on its north side, `cols` tiles wide, and the real `PosterWalls` over it:
## the building and the walls, for a case to paste and spray on. The walls are the case's to free.
static func _front_on_a_street(t: TestRunner, purpose: GameEnums.BlockPurpose, cols: int, run: RunState) -> Array:
	var map := FakeStreetMap.new()
	map.lay_a_street(Lattices.game().box_origin(Vector2i(1, 1)), Lattices.up().period() * 3, false)
	var first := Lattices.game().street_rect(Vector2i(1, 1), true).position
	var west := map.tile_rect_to_world(Rect2i(first, Vector2i.ONE)).position
	var building := _stand(t, FrontGrid.new(2, 2), purpose, cols, 4, [],
			west + Vector2(cols * TILE * 0.5, 0.0))
	var walls := PosterWalls.new()
	walls.equip(RunTrace.new(), SheetsInTheRecord.new(), AtlasLibrary.new())
	walls.setup([building] as Array[Building], map, run, DayStreets.new())
	return [building, walls, map]

## **A sheet hangs over the tile of sidewalk she tears it from**: for every tile `PosterWalls` offers of a
## front of eight and of seven tiles, the sheet pasted there is drawn straight above that tile, the tile
## beside a bay's middle and the blank half bay at the end included; and every open tile with no door,
## shop, portico or escape in its bay is offered.
func _test_a_sheet_hangs_over_the_tile_it_is_torn_from(t: TestRunner) -> void:
	for front: Array in [[GameEnums.BlockPurpose.INDUSTRIAL, 8, 6], [GameEnums.BlockPurpose.INDUSTRIAL, 7, 5],
			[GameEnums.BlockPurpose.COMMERCIAL, 7, 3], [GameEnums.BlockPurpose.CIVIC, 7, 5]]:
		var run := RunCity.started_run(1)
		var made := _front_on_a_street(t, front[0], front[1], run)
		var building: Building = made[0]
		var walls: PosterWalls = made[1]
		var map: CityMap = made[2]
		var tiles: Array = walls.fronts().keys()
		t.check(tiles.size() == front[2], "district %d: %d of %d tiles are blank (%s)"
				% [front[0], front[2], front[1], tiles])
		var astray: Array[String] = []
		var pasted: Array[Vector2] = []
		for tile: Vector2i in tiles:
			run.posters().paste(tile, PosterArt.Kind.RULES, false, 1)
			walls.refresh()
			await UI.frames(t, 2)
			pasted.append(map.tile_rect_to_world(Rect2i(tile, Vector2i.ONE)).position - Vector2(0.0, TILE))
			var drawn: Array[Vector2] = []
			for entry in SheetsInTheRecord.drawn(building):
				if entry.picture == SheetsInTheRecord.SHEET:
					drawn.append(building.position + entry.at)
			drawn.sort()
			pasted.sort()
			if drawn != pasted:
				astray.append("%s: %s, not %s" % [tile, drawn, pasted])
		t.check(astray.is_empty(), "district %d of %d tiles: each sheet hangs over its tile (%s)"
				% [front[0], front[1], astray.slice(0, 2)])
		building.free()
		walls.free()

## A tag of the resistance is sprayed on the wall tile it was handed, as a sheet is pasted on it.
func _test_a_tag_is_sprayed_on_its_tile(t: TestRunner) -> void:
	var building := _stand(t, FrontGrid.new(2, 2), GameEnums.BlockPurpose.INDUSTRIAL, 8, 4)
	var layers: Array[StringName] = []
	layers.assign(Building.GRAFFITI_LAYERS[GraffitiLook.Sign.SPROUT])
	for col: int in [3, 6]:
		building.hand_over_graffiti({col: GraffitiLook.of(GraffitiLook.Sign.SPROUT, 0, 4.0)}, {})
		await UI.frames(t, 2)
		var tags := _places_of(FrontReads.look(building), layers)
		var at := Vector2(col * TILE + 4.0, -TILE) + Building.GRAFFITI_ON_WALL
		t.check(tags == ([at, at] as Array[Vector2]), "the tag of column %d is sprayed at %s (%s)" % [col, at, tags])
	building.free()

## Fronts of `cols` tiles at `count` places, as many rolls of where their escapes stand.
static func _a_row_of_houses(t: TestRunner, grid: FrontGrid, cols: int, wall: int, count: int) -> Array[Building]:
	var houses: Array[Building] = []
	for i in count:
		houses.append(_stand(t, grid, GameEnums.BlockPurpose.RESIDENTIAL, cols, wall, [],
				Vector2(i * 71.0, i * 97.0)))
	return houses

## Where along the front each fire escape stands, its pictures' feet in one column counted once.
static func _escapes_of(front: FrontReads) -> Array[float]:
	var found: Array[float] = []
	for foot in _places_of(front, FrontReads.escape_pictures()):
		if not found.has(foot.x):
			found.append(foot.x)
	return found

## A fire escape stands in the middle of a bay with a balcony on each floor line above the ground
## floor's: on a front three floors high, two balconies to an escape, whose pictures stand on the
## sidewalk and on the first floor's line.
func _test_a_fire_escape_stands_in_a_bay_on_the_floor_lines(t: TestRunner) -> void:
	var carrying := 0
	var houses := _a_row_of_houses(t, FrontGrid.new(2, 2), 8, 6, 24)
	await UI.frames(t, 2)
	for building in houses:
		var front := FrontReads.look(building)
		for x in _escapes_of(front):
			carrying += 1
			t.check(x == 96.0 or x == 160.0, "an escape stands in the middle of an inner bay (%d)" % x)
			var feet: Array[Vector2] = _places_of(front, FrontReads.escape_pictures()).filter(
					func(foot: Vector2) -> bool: return foot.x == x)
			t.check(feet == ([Vector2(x, -64.0), Vector2(x, 0.0)] as Array[Vector2]),
					"its balconies are on the floor lines (%s)" % [feet])
			t.check(not building.blank_ground_floor_cells().map(building.column_of_cell).has(floori(x / TILE)),
					"and no sheet hangs under it")
		building.free()
	t.check(carrying > 0, "some of the fronts carry an escape (%d)" % carrying)
	var low := _a_row_of_houses(t, FrontGrid.new(2, 2), 8, 5, 24)
	await UI.frames(t, 2)
	for building in low:
		t.check(_escapes_of(FrontReads.look(building)).is_empty(), "two floors and a part of one carry none")
		building.free()

## Two escapes of one front stand 120 px apart at least, which is two bays of two tiles: a front of five
## such bays carries a second one, as a front of seven bays of one tile does, and one of four never.
func _test_two_escapes_keep_their_gap_in_pixels(t: TestRunner) -> void:
	for width: Array in [[10, true], [9, false], [8, false]]:
		var pairs := 0
		var houses := _a_row_of_houses(t, FrontGrid.new(2, 2), width[0], 6, 160)
		await UI.frames(t, 2)
		for building in houses:
			var escapes := _escapes_of(FrontReads.look(building))
			if escapes.size() > 1:
				pairs += 1
				t.check(escapes.size() == 2 and absf(escapes[1] - escapes[0]) >= 120.0,
						"two escapes keep 72 px of wall between their pictures (%s)" % [escapes])
			building.free()
		t.check((pairs > 0) == width[1], "a front of %d tiles carries two escapes: %s (%d of 160 do)"
				% [width[0], width[1], pairs])

## A door keeps 40 px from a fire escape, half of each picture, which the next bay of two tiles is far
## enough for: beside an escape in one of a front's two inner bays, the door stands in the other.
func _test_a_door_stands_beside_an_escape_that_hides_none_of_it(t: TestRunner) -> void:
	var met := 0
	var houses := _a_row_of_houses(t, FrontGrid.new(2, 2), 8, 6, 24)
	await UI.frames(t, 2)
	for building in houses:
		var front := FrontReads.look(building)
		var escapes := _escapes_of(front)
		if not escapes.is_empty():
			met += 1
			var doors := _places_of(front, FrontReads.door_pictures())
			t.check(doors.size() == 1 and doors[0].x == 256.0 - escapes[0],
					"the door is in the other inner bay (%s, %s)" % [doors, escapes])
		building.free()
	t.check(met > 0, "some of the fronts carry an escape (%d)" % met)

## Her building draws a ground-floor window in every bay but the one her street door stands in, though the
## door stands on that bay's second tile alone.
func _test_her_door_takes_the_window_of_the_bay_it_stands_in(t: TestRunner) -> void:
	var building := _stand(t, FrontGrid.new(2, 2), GameEnums.BlockPurpose.RESIDENTIAL, 8, 4)
	var west := building.position.x + _west_of(building)
	building.mark_as_her_building(true, Vector2(west + 163.0, west + 189.0))
	await UI.frames(t, 2)
	var below: Array[float] = []
	for corner in _windows_drawn(FrontReads.look(building)):
		if corner.y == -64.0:
			below.append(corner.x)
	t.check(below == ([0.0, 64.0, 192.0] as Array[float]), "bay 2 has no window at the sidewalk (%s)" % [below])
	building.free()

## The neighbor's window is boarded on the third floor in the bay whose middle is nearest her door, and
## drawn so: with the door's middle 184 px along a front, that is bay 2, whose middle is at 160 px, and
## not bay 3, whose first tile's middle is nearer than bay 2's.
func _test_the_neighbors_window_is_boarded_in_the_nearest_bay(t: TestRunner) -> void:
	var building := _stand(t, FrontGrid.new(2, 2), GameEnums.BlockPurpose.RESIDENTIAL, 8, 8)
	var west := building.position.x + _west_of(building)
	var door := Vector2(west + 171.0, west + 197.0)
	building.mark_as_her_building(true, door)
	await UI.frames(t, 2)
	var fronts := CityFronts.over([building] as Array[Building], null, door, null, null, RunTrace.new())
	fronts.board_neighbor_window()
	await UI.frames(t, 2)
	var boards := _places_of(FrontReads.look(building), [Building.NEIGHBOR_WINDOW_SEALED])
	t.check(boards == ([Vector2(128.0, -256.0)] as Array[Vector2]),
			"one boarded window is drawn, in the cell of bay 2 on floor 3 (%s)" % [boards])
	building.free()
