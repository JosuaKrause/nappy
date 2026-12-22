extends RefCounted
## `CityKit`, the table of the parts a house's front is put together from, against the pictures it names: what
## the step that builds a front from it rests on. Every part has its picture on the family's page and every
## picture is some part's, each lies where its ground point says, what fills a hole of the wall fits its bays
## and its floor, what runs along a wall is a bay wide, and a sheet goes only where the wall or the shop has
## room for it.
##
## It reads the folder, the region table and, for the bare wall beside a window or a door, the pixels of the
## pictures, and builds no game object.

const FOLDER := "res://art/illustrated/house-fronts"
const GROUP := &"house_fronts"
## The rows a sheet covers over the sidewalk, and half its width.
const SHEET_ROWS := Vector2i(25, 47)
const SHEET_HALF := 10.0
## The alpha from which a pixel is a thing and not the shade it throws on the wall.
const SOLID := 0.75

func run(t: TestRunner) -> void:
	var parts := _every_part()
	_test_parts_and_pictures_are_the_same_set(t, parts)
	_test_each_part_lies_on_its_ground_point(t, parts)
	_test_what_fills_the_wall_fits_the_grid(t, parts)
	_test_strips_and_bricks_meet_themselves(t)
	_test_a_sheet_hangs_where_there_is_room(t)
	_test_the_bare_wall_is_bare(t)

## Every part there is, by asking the table for each in turn.
func _every_part() -> Array[CityKit.Part]:
	var parts: Array[CityKit.Part] = _doors()
	parts.append_array([CityKit.portico(), CityKit.burnt_shop(), CityKit.bricks(), CityKit.her_steps(),
			CityKit.her_gardens_shadow()])
	for goods: CityKit.Goods in CityKit.Goods.values():
		for trade: CityKit.Trade in CityKit.Trade.values():
			parts.append(CityKit.shop(goods, trade))
	for look: CityKit.WindowLook in CityKit.WindowLook.values():
		parts.append(CityKit.window(look, false))
	parts.append_array(_ground_floor_windows())
	for which: CityKit.Escape in CityKit.Escape.values():
		parts.append(CityKit.escape(which))
	for burnt: bool in [false, true]:
		for on_the_ground: bool in [false, true]:
			parts.append(CityKit.pipe(on_the_ground, burnt))
			parts.append(CityKit.her_door(burnt, on_the_ground))
		parts.append(CityKit.her_garden(burnt))
		parts.append_array(_strips(burnt))
	for which: CityKit.Sheet in CityKit.Sheet.values():
		parts.append(CityKit.sheet(which))
		for tear in CityKit.TEARS:
			parts.append(CityKit.torn_sheet(which, tear))
	for pair in CityKit.PAIRS:
		parts.append(CityKit.small_sprout(pair))
		for which: GraffitiLook.Sign in GraffitiLook.Sign.values():
			for on: CityKit.Ground in CityKit.Ground.values():
				parts.append(CityKit.sprayed(which, pair, on))
	return parts

func _doors() -> Array[CityKit.Part]:
	var doors: Array[CityKit.Part] = []
	for which: CityKit.Door in CityKit.Door.values():
		doors.append(CityKit.door(which))
	return doors

func _ground_floor_windows() -> Array[CityKit.Part]:
	var windows: Array[CityKit.Part] = []
	for look: CityKit.WindowLook in CityKit.WindowLook.values():
		if CityKit.has_bars(look):
			windows.append(CityKit.window(look, true))
	return windows

func _strips(burnt: bool) -> Array[CityKit.Part]:
	var strips: Array[CityKit.Part] = []
	for which: CityKit.Strip in CityKit.Strip.values():
		for bay in 2:
			strips.append(CityKit.strip(which, burnt, bay))
	return strips

func _name_of(part: CityKit.Part) -> String:
	return String(part.picture()).get_file()

## Where a part's picture lies from its ground point.
func _drawn(part: CityKit.Part) -> Rect2:
	return Rect2(-part.ground_point(), Vector2(AtlasTable.baked().native_size(part.picture())))

func _test_parts_and_pictures_are_the_same_set(t: TestRunner, parts: Array[CityKit.Part]) -> void:
	var named: Dictionary[String, bool] = {}
	var unbaked: Array[String] = []
	for part in parts:
		named[_name_of(part)] = true
		if not AtlasTable.baked().has_region(part.picture()) \
				or AtlasTable.baked().group_of(part.picture()) != GROUP:
			unbaked.append(_name_of(part))
	t.check(unbaked.is_empty(), "every part's picture is baked on the family's page (%s)"
			% ", ".join(unbaked.slice(0, 5)))
	var nobodys: Array[String] = []
	for file in DirAccess.get_files_at(FOLDER):
		if not named.has(file.get_basename()):
			nobodys.append(file)
	t.check(nobodys.is_empty(), "every picture of the family is a part's (%s)" % ", ".join(nobodys.slice(0, 5)))

func _test_each_part_lies_on_its_ground_point(t: TestRunner, parts: Array[CityKit.Part]) -> void:
	var astray: Array[String] = []
	for part in parts:
		var bays := Rect2(0.0, -CityKit.FLOOR, maxi(part.bays(), 1) * CityKit.BAY, CityKit.FLOOR)
		if not _drawn(part).intersects(bays, true):
			astray.append(_name_of(part))
	t.check(astray.is_empty(), "every part is drawn in its own bays (%s)" % ", ".join(astray.slice(0, 5)))

func _test_what_fills_the_wall_fits_the_grid(t: TestRunner, parts: Array[CityKit.Part]) -> void:
	var grid := FrontGrid.new(2, 2)
	t.check(grid.bay_width() == CityKit.BAY and grid.floor_height() == CityKit.FLOOR,
			"the kit is modelled for a bay and a floor of two tiles")
	var portico := _name_of(CityKit.portico())
	var outside: Array[String] = []
	var open := 0
	for part in parts:
		for hole in part.openings():
			open += 1
			var cell := Rect2(0.0, -CityKit.FLOOR, grid.width_of(part.bays()), CityKit.FLOOR)
			if _name_of(part) == portico:  # the one part that rises over its floor
				cell = cell.grow_side(SIDE_TOP, CityKit.FLOOR)
			if not cell.encloses(hole) or not _drawn(part).encloses(hole):
				outside.append(_name_of(part))
	t.check(open > 0 and outside.is_empty(),
			"every opening is in its part's bays, floor and picture (%s)" % ", ".join(outside.slice(0, 5)))
	for goods: CityKit.Goods in CityKit.Goods.values():
		t.check(CityKit.shop(goods, CityKit.Trade.AWNING).bays() == grid.shop_bays(),
				"a shop takes the bays the grid gives a shop")

func _test_strips_and_bricks_meet_themselves(t: TestRunner) -> void:
	var strips := _strips(false) + _strips(true)
	for part: CityKit.Part in strips:
		var drawn := _drawn(part)
		t.check(drawn.position.x == 0.0 and drawn.size.x == CityKit.BAY,
				"%s is a bay wide, from the bay's west end" % _name_of(part))
	t.check(CityKit.BAY - CityKit.HALF_BAY == Tuning.TILE_SIZE and CityKit.HALF_BAY == Tuning.TILE_SIZE,
			"the half bay covers the one tile a front of odd width has over")
	var bricks := _drawn(CityKit.bricks())
	t.check(bricks.end.y == 0.0 and fposmod(bricks.size.x, CityKit.BAY) == 0.0
			and fposmod(bricks.size.y, CityKit.FLOOR) == 0.0,
			"the bricks are whole bays by whole floors, standing on the line")

func _test_a_sheet_hangs_where_there_is_room(t: TestRunner) -> void:
	var window := CityKit.window(CityKit.WindowLook.DARK_PLANT, true)
	t.check(CityKit.a_sheet_fits_between(window, window), "a sheet hangs between two windows")
	t.check(CityKit.a_sheet_fits_between(window, CityKit.portico()), "and between a window and a portico")
	for door in _doors():
		t.check(not CityKit.a_sheet_fits_between(door, window) and not CityKit.a_sheet_fits_between(window, door),
				"none hangs beside %s" % _name_of(door))
		t.check(door.sheet_places().is_empty(), "nor on it")
	for goods: CityKit.Goods in CityKit.Goods.values():
		for trade: CityKit.Trade in CityKit.Trade.values():
			var shop := CityKit.shop(goods, trade)
			t.check(not CityKit.a_sheet_fits_between(shop, window), "nor beside %s" % _name_of(shop))
			var places := shop.sheet_places()
			t.check(places.size() == 2 and places[1].x - places[0].x >= SHEET_HALF * 2.0,
					"two sheets hang on %s side by side" % _name_of(shop))
			for place in places:
				t.check(place.x >= SHEET_HALF and place.x <= shop.bays() * CityKit.BAY - SHEET_HALF,
						"a whole sheet is on %s" % _name_of(shop))
			var closed := trade in [CityKit.Trade.SHUT, CityKit.Trade.BOARDED]
			t.check((shop.sign_place() != Vector2.INF) == closed,
					"%s takes a sign on its bare face only where it is closed" % _name_of(shop))
	for window_part in _ground_floor_windows():
		t.check(window_part.sheet_places().is_empty(), "no sheet hangs on %s" % _name_of(window_part))

## What the table calls bare wall holds nothing of the part at a sheet's height but the shade it throws.
func _test_the_bare_wall_is_bare(t: TestRunner) -> void:
	var parts: Array[CityKit.Part] = _doors() + _ground_floor_windows()
	parts.append_array([CityKit.portico(), CityKit.her_door(false, false)])
	for part: CityKit.Part in parts:
		var image := Image.load_from_file("%s/%s.png" % [FOLDER, _name_of(part)])
		var wide := roundi(part.bays() * CityKit.BAY)
		var met := 0
		for column in wide:
			if column >= part.bare_west() and column < wide - part.bare_east():
				continue
			for row in range(SHEET_ROWS.x, SHEET_ROWS.y):
				var at := Vector2i(part.ground_point()) + Vector2i(column, -row - 1)
				if Rect2i(Vector2i.ZERO, image.get_size()).has_point(at) and image.get_pixelv(at).a > SOLID:
					met += 1
		t.check(met == 0, "the wall beside %s is bare where the table says so (%d px are not)"
				% [_name_of(part), met])
