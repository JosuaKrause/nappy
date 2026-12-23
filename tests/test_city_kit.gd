extends RefCounted
## `CityKit`, the table of the parts a house's front is put together from, against the pictures it names: what
## the step that builds a front from it rests on. Every part has its picture on the family's page and every
## picture is some part's, each lies where its ground point says, what fills a hole of the wall fits its bays
## and its floor, what runs along a wall is a bay wide, a sheet goes only where the wall or the shop has
## room for it, and what the parts settle about laying them holds in their pictures.
##
## **A ground point, a width and an opening are held twice**, so that neither a number nor a picture moves
## alone: to `places.json`, `places_stone.json` and `places_carved.json`, which the render writes from the
## models beside the pictures, and to the pixels.
##
## It reads the folder, the region table and the pictures, and builds no game object.

const FOLDER := "res://art/illustrated/house-fronts"
const GROUP := &"house_fronts"
## The rows a sheet covers over the sidewalk, and half its width.
const SHEET_ROWS := Vector2i(25, 47)
const SHEET_HALF := 10.0
## The alpha from which a pixel is a thing and not the shade it throws on the wall.
const SOLID := 0.75
## The same for how far a thing reaches, clear of the soot on a wall, which is darker than any shade.
const SURE := 230
## How many px over a floor's line the ledge at its head reaches: the most the soot under it may.
const OVER_THE_HEAD := 7.0
## The wall a house has beside its last whole bay where its width is odd: blank, the first half of the strips' pictures
## and of the bricks', and no part of its own.
const HALF_BAY := CityKit.BAY * 0.5

func run(t: TestRunner) -> void:
	var parts := _every_part()
	_test_parts_and_pictures_are_the_same_set(t, parts)
	_test_the_table_has_the_models_numbers(t, parts)
	_test_each_picture_stands_where_its_ground_point_says(t, parts)
	_test_what_fills_the_wall_fits_the_grid(t, parts)
	_test_strips_and_bricks_meet_themselves(t)
	_test_a_sheet_hangs_where_there_is_room(t)
	_test_the_shadow_of_her_gardens_leaves_her_steps_out(t)
	_test_the_bare_wall_is_bare(t)
	_test_soot_under_the_ledge_ends_on_it(t)
	_test_the_power_out_puts_out_every_light(t)
	_test_what_is_laid_over_the_ledge(t)
	_test_a_house_cuts_what_it_lays_at_its_ends(t)
	_test_carved_stone_leaves_room(t)
	_test_a_crouched_eagle_looks_outward(t)
	_test_the_notched_edge_goes_round_a_roof(t)
	_test_what_stands_behind_a_landing_leaves_it_free(t)
	_test_a_surround_covers_the_windows_own_stone(t)
	_test_an_entrance_reaches_the_window_over_it(t)
	_test_smooth_stone_joins_what_is_beside_it(t)
	_test_horns_stand_over_a_window_alone(t, parts)
	_test_a_small_relief_has_the_wall_it_stands_on(t)
	_test_a_window_leaves_the_wall_under_it_or_not(t)
	_test_a_cage_is_round_a_machine_alone(t)
	_test_a_cage_stays_within_its_window(t)
	_test_a_machine_in_the_wall_is_clear_of_the_windows(t)

## Every part there is, by asking the table for each in turn.
func _every_part() -> Array[CityKit.Part]:
	var parts: Array[CityKit.Part] = _doors() + _boarded_doors()
	parts.append_array([CityKit.portico(), CityKit.portico(true), CityKit.portico(true, true),
			CityKit.burnt_shop(), CityKit.bricks(), CityKit.edge(), CityKit.her_gardens_shadow()])
	for goods: CityKit.Goods in CityKit.Goods.values():
		for trade: CityKit.Trade in CityKit.Trade.values():
			parts.append(CityKit.shop(goods, trade))
			parts.append(CityKit.shop(goods, trade, true))
	for look: CityKit.WindowLook in CityKit.WindowLook.values():
		parts.append(CityKit.window(look, false))
	parts.append_array(_ground_floor_windows())
	for within_reach: bool in [false, true]:
		for burnt: bool in [false, true]:
			parts.append(CityKit.wall_machine(CityKit.WindowLook.DARK_BATHROOM_TOWELS, within_reach, burnt))
	for which: CityKit.Escape in CityKit.Escape.values():
		parts.append(CityKit.escape(which))
	for burnt: bool in [false, true]:
		for on_the_ground: bool in [false, true]:
			parts.append(CityKit.pipe(on_the_ground, burnt))
			parts.append(CityKit.her_door(burnt, on_the_ground))
			parts.append(CityKit.her_door(burnt, on_the_ground, true))
		parts.append(CityKit.her_garden(burnt))
		parts.append_array(_strips(burnt))
		parts.append_array(_stone(burnt))
		parts.append_array(_carved(burnt))
	for which: CityKit.Sheet in CityKit.Sheet.values():
		parts.append(CityKit.sheet(which))
		for tear in CityKit.TEARS:
			parts.append(CityKit.torn_sheet(which, tear))
	for pair in Palette.GRAFFITI_PAIRS.size():
		parts.append(CityKit.small_sprout(pair))
		for which: GraffitiLook.Sign in GraffitiLook.Sign.values():
			for on: CityKit.Ground in [CityKit.Ground.WALL, CityKit.Ground.SHUTTER, CityKit.Ground.BOARDS, CityKit.Ground.PAPER]:
				parts.append(CityKit.sprayed(which, pair, on))
	return parts

## The stone of a public building's front.
func _stone(burnt: bool) -> Array[CityKit.Part]:
	var stone: Array[CityKit.Part] = [CityKit.smooth_stone(burnt), CityKit.corner_stones(false, burnt),
			CityKit.corner_stones(true, burnt)]
	stone.append_array(_stone_strips(burnt))
	for which: CityKit.Entrance in CityKit.Entrance.values():
		stone.append(CityKit.entrance(which, burnt))
	for which: CityKit.Surround in CityKit.Surround.values():
		stone.append(CityKit.surround(which, burnt))
	for which: CityKit.BayRelief in CityKit.BayRelief.values():
		stone.append(CityKit.bay_relief(which, burnt))
		stone.append(CityKit.small_relief(which, burnt))
	return stone

func _stone_strips(burnt: bool) -> Array[CityKit.Part]:
	var strips: Array[CityKit.Part] = []
	for which: CityKit.StoneStrip in CityKit.StoneStrip.values():
		strips.append(CityKit.stone_strip(which, burnt))
	return strips

func _carved(burnt: bool) -> Array[CityKit.Part]:
	var carved: Array[CityKit.Part] = [CityKit.pier(true, burnt), CityKit.pier(false, burnt)]
	for which: CityKit.Relief in CityKit.Relief.values():
		carved.append(CityKit.over_the_portico(which, burnt))
	for which: CityKit.RoofEdge in CityKit.RoofEdge.values():
		carved.append(CityKit.round_the_roof(which, burnt))
	carved.append_array(_at_the_ledge(burnt))
	return carved

## What stands at a public building's ledge, the crouched eagle from both halves of a front.
func _at_the_ledge(burnt: bool) -> Array[CityKit.Part]:
	var standing: Array[CityKit.Part] = [CityKit.gargoyle(CityKit.BAY, 4.0 * CityKit.BAY, burnt),
			CityKit.gargoyle(3.0 * CityKit.BAY, 4.0 * CityKit.BAY, burnt)]
	for which: CityKit.Ornament in CityKit.Ornament.values():
		standing.append(CityKit.on_the_ledge(which, burnt))
	return standing

func _doors() -> Array[CityKit.Part]:
	var doors: Array[CityKit.Part] = []
	for which: CityKit.Door in CityKit.Door.values():
		doors.append(CityKit.door(which))
		doors.append(CityKit.door(which, true))
	return doors

func _boarded_doors() -> Array[CityKit.Part]:
	var doors: Array[CityKit.Part] = []
	for which: CityKit.Door in CityKit.Door.values():
		if which != CityKit.Door.BURNT:
			doors.append(CityKit.boarded_door(which))
	return doors

func _ground_floor_windows() -> Array[CityKit.Part]:
	var windows: Array[CityKit.Part] = []
	for look: CityKit.WindowLook in CityKit.WindowLook.values():
		if CityKit.has_a_machine(look):
			for cage: CityKit.Cage in CityKit.Cage.values():
				windows.append(CityKit.window(look, true, cage))
		elif CityKit.has_bars(look) or look == CityKit.WindowLook.BOARDED:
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
		if file.get_extension() == "png" and not named.has(file.get_basename()):
			nobodys.append(file)
	t.check(nobodys.is_empty(), "every picture of the family is a part's (%s)" % ", ".join(nobodys.slice(0, 5)))

## The numbers the render wrote from the models, by part: in px, its ground point on its picture, how many
## bays it is modelled in, and its openings from the ground point. (A window has its `room` there too, which
## `tests/test_window_rooms.gd` reads.)
func _models_places() -> Dictionary:
	var places := {}
	for file: String in ["places.json", "places_stone.json", "places_carved.json"]:
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(FOLDER.path_join(file))) != OK:
			return {}
		var written: Dictionary = json.data
		places.merge(written)
	return places

func _test_the_table_has_the_models_numbers(t: TestRunner, parts: Array[CityKit.Part]) -> void:
	var places := _models_places()
	var wrong: Array[String] = []
	var openings := 0
	var named: Dictionary[String, bool] = {}
	for part in parts:
		var name := _name_of(part)
		named[name] = true
		if not places.has(name):
			wrong.append("%s has no place" % name)
			continue
		var place: Dictionary = places[name]
		var foot: Array = place["ground_point"]
		if part.ground_point() != Vector2(float(foot[0]), float(foot[1])):
			wrong.append("%s stands at %s" % [name, foot])
		if place.has("bays") and part.bays() != int(place["bays"]):
			wrong.append("%s is %s bays wide" % [name, place["bays"]])
		var holes: Array = place.get("openings", [])
		if part.openings().size() != holes.size():
			wrong.append("%s has %d openings" % [name, holes.size()])
			continue
		for index in holes.size():
			var hole: Array = holes[index]
			var modelled := Rect2(float(hole[0]), float(hole[1]), float(hole[2]), float(hole[3]))
			openings += 1
			if not _is_that_to_a_pixel(part.openings()[index], modelled):
				wrong.append("%s opens at %s" % [name, modelled])
	for name: String in places:
		if not named.has(name):
			wrong.append("%s is no part" % name)
	t.check(openings > 0 and wrong.is_empty(),
			"the table has each part's ground point, width and openings as its model does (%d are not: %s)"
			% [wrong.size(), ", ".join(wrong.slice(0, 5))])

## Whether two rectangles are the same but for what is left of a pixel at each end.
func _is_that_to_a_pixel(a: Rect2, b: Rect2) -> bool:
	var start := (a.position - b.position).abs()
	var end := (a.end - b.end).abs()
	return maxf(maxf(start.x, start.y), maxf(end.x, end.y)) < 1.0

## The rectangle round the pixels of a part's picture that are `at_least` so opaque (of 255), from its ground
## point.
func _reach_of(part: CityKit.Part, at_least: int) -> Rect2:
	var image := Image.load_from_file("%s/%s.png" % [FOLDER, _name_of(part)])
	image.convert(Image.FORMAT_RGBA8)
	var bytes := image.get_data()
	var wide := image.get_width()
	var low := Vector2i(wide, image.get_height())
	var high := Vector2i.ZERO
	var shown := part.piece_on_a_house(image.get_size(), part.ground_point().x, INF)
	for row in range(int(shown.position.y), image.get_height()):
		for column in wide:
			if bytes[(row * wide + column) * 4 + 3] >= at_least:
				low = Vector2i(mini(low.x, column), mini(low.y, row))
				high = Vector2i(maxi(high.x, column + 1), maxi(high.y, row + 1))
	return Rect2(Vector2(low) - part.ground_point(), Vector2(high - low))

## **Where a thing's solid pixels stand from its ground point**, and that they reach no more than 2 px past
## that. A window's stone lies round its opening, a shop fills its bays and its floor, and every other kind
## has its rectangle here as its picture shows it. Nearly every picture that moves on its canvas by a pixel
## fails; less closely held are a sheet and a sign, which may move 1 to 2 px up or down, and a burnt pipe and a
## boarded up window, 1 px to a side.
func _test_each_picture_stands_where_its_ground_point_says(t: TestRunner, parts: Array[CityKit.Part]) -> void:
	var astray: Array[String] = []
	for part in parts:
		var name := _name_of(part)
		var reach := _reach_of(part, SURE)
		if name.begins_with("sign_") and not name.ends_with("_paper") or name.begins_with("sign_small"):
			# Paint of any shape: on the middle of its place, at a sheet's height.
			if reach.position.x != -reach.end.x or absf(reach.get_center().y + 38.0) > 2.0:
				astray.append("%s %s" % [name, reach])
			continue
		var body := _body_of(part)
		if not reach.encloses(body) or not body.grow(2.0).encloses(reach):
			astray.append("%s %s, not %s" % [name, reach, body])
	t.check(astray.is_empty(), "every picture stands where its ground point says (%d do not: %s)"
			% [astray.size(), ", ".join(astray.slice(0, 5))])

func _body_of(part: CityKit.Part) -> Rect2:
	var name := _name_of(part)
	if name.begins_with("window_"):  # its stone: a jamb of 3 px, a head of 6, a sill of 7
		return part.openings()[0].grow_individual(3.0, 6.0, 3.0, 7.0)
	if name.begins_with("shop_"):  # its sill lies 2 px out on the sidewalk
		return Rect2(0.0, -CityKit.FLOOR, part.bays() * CityKit.BAY, CityKit.FLOOR + 2.0)
	if name.begins_with("door_steel"):
		return Rect2(9.0, -60.0, 52.0, 63.0)
	if name.begins_with("door_") or name.begins_with("her_door_"):  # with its bells and its lamp
		return Rect2(1.0, -64.0, 60.0, 68.0)
	if name.begins_with("poster_") or name.begins_with("sign_"):  # a sheet, or paint cut to one
		return Rect2(-SHEET_HALF, -46.0, SHEET_HALF * 2.0, 20.0)
	var bodies: Dictionary[String, Rect2] = {
		"wall_cooler": Rect2(21.0, -12.0, 22.0, 11.0), "wall_cooler_caged": Rect2(21.0, -12.0, 22.0, 11.0),
		"wall_cooler_burnt": Rect2(21.0, -12.0, 22.0, 11.0), "wall_cooler_caged_burnt": Rect2(21.0, -12.0, 22.0, 11.0),
		"portico": Rect2(19.0, -79.0, 89.0, 81.0), "portico_burnt": Rect2(19.0, -79.0, 89.0, 81.0),
		"portico_burnt_top": Rect2(19.0, -79.0, 89.0, 81.0),
		# The balcony is 92 px long, before the middle of its two bays; the lowest has its ladder west of it.
		"escape_a": Rect2(18.0, -39.0, 92.0, 96.0), "escape_b": Rect2(18.0, -39.0, 92.0, 96.0),
		"escape_landing_a": Rect2(6.0, -60.0, 104.0, 63.0), "escape_landing_b": Rect2(6.0, -60.0, 104.0, 63.0),
		"escape_roof": Rect2(47.0, -90.0, 16.0, 80.0),
		"bricks": Rect2(0.0, -192.0, 256.0, 192.0),
		"plinth": Rect2(0.0, -9.0, 64.0, 10.0),
		"course": Rect2(0.0, -63.0, 64.0, 4.0),  # right under the line of the floor over it
		"cornice": Rect2(0.0, -6.0, 64.0, 9.0),  # over the wall's head, and 3 px down it
		# A relief leaves 9 px or more of its two bays free on each side; what stands on a line has it in its middle.
		"over_portico_ox": Rect2(9.0, -53.0, 110.0, 39.0), "over_portico_eagle": Rect2(13.0, -48.0, 102.0, 42.0),
		"over_portico_wreaths": Rect2(11.0, -51.0, 106.0, 39.0),
		"notched_side_west": Rect2(0.0, -32.0, 7.0, 32.0), "notched_side_east": Rect2(25.0, -32.0, 7.0, 32.0),
		"notched_back": Rect2(0.0, -7.0, 32.0, 18.0),
		"notched_corner_west": Rect2(0.0, -7.0, 32.0, 31.0), "notched_corner_east": Rect2(0.0, -7.0, 32.0, 31.0),
		"notched": Rect2(0.0, -13.0, 64.0, 16.0),
		"head_visor": Rect2(-10.0, -18.0, 20.0, 33.0), "head_ribbed": Rect2(-10.0, -18.0, 20.0, 33.0),
		"lion": Rect2(-9.0, -3.0, 18.0, 13.0),
		"gargoyle_west": Rect2(-13.0, -31.0, 27.0, 37.0), "gargoyle_east": Rect2(-14.0, -31.0, 27.0, 37.0),
		"pier": Rect2(-9.0, -64.0, 18.0, 64.0), "pier_foot": Rect2(-10.0, -64.0, 19.0, 60.0),
		"pipe": Rect2(5.0, -64.0, 6.0, 68.0), "pipe_on": Rect2(5.0, -64.0, 6.0, 64.0),
		"edge": Rect2(0.0, -64.0, 1.0, 64.0),
		"stone_wall": Rect2(0.0, -64.0, 256.0, 64.0), "base": Rect2(0.0, -8.0, 64.0, 9.0),
		"stone_ledge": Rect2(0.0, -67.0, 64.0, 10.0), "balustrade": Rect2(0.0, -75.0, 64.0, 19.0),
		"quoins_west": Rect2(0.0, -64.0, 15.0, 64.0), "quoins_east": Rect2(1.0, -64.0, 15.0, 64.0),
		"entrance_vase": Rect2(23.0, -89.0, 82.0, 91.0), "entrance_framed": Rect2(20.0, -128.0, 88.0, 130.0),
		"entrance_face": Rect2(28.0, -84.0, 72.0, 86.0),
		"surround_round": Rect2(4.0, -64.0, 56.0, 52.0), "surround_pointed": Rect2(5.0, -64.0, 54.0, 52.0),
		"surround_garland": Rect2(9.0, -68.0, 46.0, 56.0),
		"relief_horns": Rect2(8.0, -53.0, 48.0, 35.0), "relief_roundel": Rect2(11.0, -56.0, 42.0, 43.0),
		"relief_horns_small": Rect2(-11.0, -43.0, 22.0, 13.0), "relief_roundel_small": Rect2(-11.0, -47.0, 22.0, 22.0),
		"her_garden_west": Rect2(0.0, -99.0, 128.0, 99.0), "her_garden_east": Rect2(0.0, -75.0, 128.0, 75.0),
		"her_gardens_shadow": Rect2(-11.0, -43.0, 331.0, 74.0),
	}
	var whole := name.trim_suffix("_a").trim_suffix("_b").trim_suffix("_burnt")
	return bodies[name] if bodies.has(name) else bodies[whole]

func _test_what_fills_the_wall_fits_the_grid(t: TestRunner, parts: Array[CityKit.Part]) -> void:
	var grid := FrontGrid.new(2, 2)
	t.check(grid.bay_width() == CityKit.BAY and grid.floor_height() == CityKit.FLOOR,
			"the kit is modelled for a bay and a floor of two tiles")
	var outside: Array[String] = []
	var open := 0
	for part in parts:
		for hole in part.openings():
			open += 1
			var cell := Rect2(0.0, -CityKit.FLOOR, grid.width_of(part.bays()), CityKit.FLOOR)
			if not cell.encloses(hole) or not _drawn(part).encloses(hole):
				outside.append(_name_of(part))
	t.check(open > 0 and outside.is_empty(),
			"every opening is in its part's bays, floor and picture (%s)" % ", ".join(outside.slice(0, 5)))
	for goods: CityKit.Goods in CityKit.Goods.values():
		t.check(CityKit.shop(goods, CityKit.Trade.AWNING).bays() == grid.shop_bays(),
				"a shop takes the bays the grid gives a shop")

func _test_strips_and_bricks_meet_themselves(t: TestRunner) -> void:
	var strips := _strips(false) + _strips(true) + _stone_strips(false) + _stone_strips(true)
	for part: CityKit.Part in strips:
		var drawn := _drawn(part)
		t.check(drawn.position.x == 0.0 and drawn.size.x == CityKit.BAY,
				"%s is a bay wide, from the bay's west end" % _name_of(part))
	t.check(HALF_BAY == Tuning.TILE_SIZE,
			"the half bay covers the one tile a front of odd width has over")
	var bricks := _drawn(CityKit.bricks())
	t.check(bricks.end.y == 0.0 and fposmod(bricks.size.x, CityKit.BAY) == 0.0
			and fposmod(bricks.size.y, CityKit.FLOOR) == 0.0,
			"the bricks are whole bays by whole floors, standing on the line")

func _test_a_sheet_hangs_where_there_is_room(t: TestRunner) -> void:
	var window := CityKit.window(CityKit.WindowLook.DARK_BATHROOM_TOWELS, true)
	t.check(window.bare_east() + window.bare_west() >= CityKit.WALL_FOR_A_SHEET, "a sheet hangs between two windows")
	t.check(CityKit.WALL_FOR_A_SHEET >= SHEET_HALF * 2.0 and CityKit.SHEETS_APART >= SHEET_HALF * 2.0,
			"a sheet has the wall it covers, and two beside each other do not touch")
	for door in _doors():
		t.check(door.sheet_places().is_empty(), "no sheet hangs on %s" % _name_of(door))
	for goods: CityKit.Goods in CityKit.Goods.values():
		for trade: CityKit.Trade in CityKit.Trade.values():
			var shop := CityKit.shop(goods, trade)
			var places := shop.sheet_places()
			for i in places.size():
				t.check(places[i].x >= SHEET_HALF and places[i].x <= shop.bays() * CityKit.BAY - SHEET_HALF
						and (i == 0 or places[i].x - places[i - 1].x >= SHEET_HALF * 2.0),
						"sheet %d is whole on %s and beside the others" % [i, _name_of(shop)])
			t.check(places.has(shop.sign_place()), "a sign goes on %s where a sheet may hang" % _name_of(shop))
			var open := CityKit.shop(goods, CityKit.Trade.AWNING)
			t.check(floori(shop.sign_place().x / Tuning.TILE_SIZE) == floori(open.sign_place().x / Tuning.TILE_SIZE),
					"and over the same tile of sidewalk on %s as on the open shop" % _name_of(shop))
	var boards := 0
	for window_part in _ground_floor_windows():
		if window_part.sheet_places().is_empty():
			continue
		boards += 1
		var hung := window_part.sheet_places()[0]
		var covered := Rect2(hung.x - SHEET_HALF, hung.y - SHEET_ROWS.y, SHEET_HALF * 2.0, SHEET_ROWS.y - SHEET_ROWS.x).grow(3.0)
		var bare := _px_that_are_no_board(window_part, covered)
		t.check(bare == 0, "a sheet on %s has boards behind it and round it (%d px of iron, glass or wall)"
				% [_name_of(window_part), bare])
	t.check(boards == 1, "a sheet hangs on the boarded window alone (%d)" % boards)
	var doorway := CityKit.door(CityKit.Door.GREEN).openings()[0]
	for boarded in _boarded_doors():
		t.check(boarded.openings().is_empty() and boarded.sheet_places().size() == 1, "a sheet hangs on %s" % _name_of(boarded))
		var at := boarded.sheet_places()[0]
		var sheet := Rect2(at.x - SHEET_HALF, at.y - SHEET_ROWS.y, SHEET_HALF * 2.0, SHEET_ROWS.y - SHEET_ROWS.x)
		t.check(doorway.encloses(sheet) and at.y == 0.0, "in the doorway, as high as on the wall (%s)" % sheet)

## How many px of `part`'s picture in `within`, from its ground point, are not wood or the dark between two planks: iron
## and glass have more blue than red, and wall has nothing drawn on it.
func _px_that_are_no_board(part: CityKit.Part, within: Rect2) -> int:
	var image := Image.load_from_file("%s/%s.png" % [FOLDER, _name_of(part)])
	var found := 0
	var from := Vector2i(within.position + part.ground_point())
	for y in range(from.y, from.y + int(within.size.y)):
		for x in range(from.x, from.x + int(within.size.x)):
			var px := image.get_pixel(x, y)
			found += int(px.a8 < SURE or px.b8 > px.r8)
	return found

## Her steps are the ground's and lie under the shadow of her two gardens, which leaves them out.
func _test_the_shadow_of_her_gardens_leaves_her_steps_out(t: TestRunner) -> void:
	var part := CityKit.her_gardens_shadow()
	var shadow := Image.load_from_file("%s/%s.png" % [FOLDER, _name_of(part)])
	var steps := Image.load_from_file("res://art/%sher_steps.png" % GroundKit.FOLDER)
	var from := Vector2i(Vector2(CityKit.BAY * 2.0, -steps.get_height()) + part.ground_point())
	var shaded := 0
	for y in range(maxi(0, -from.y), steps.get_height()):
		for x in steps.get_width():
			shaded += int(steps.get_pixel(x, y).a8 == 255 and shadow.get_pixel(from.x + x, from.y + y).a8 > 0)
	t.check(shaded == 0 and shadow.get_pixel(from.x - 1, from.y + steps.get_height()).a8 > 0,
			"no shadow of the gardens on her steps (%d px), and some beside them" % shaded)

## What the table calls bare wall holds nothing of the part at a sheet's height but the shade it throws.
func _test_the_bare_wall_is_bare(t: TestRunner) -> void:
	var parts: Array[CityKit.Part] = _doors() + _boarded_doors() + _ground_floor_windows()
	parts.append_array([CityKit.portico(), CityKit.portico(true), CityKit.portico(true, true),
			CityKit.her_door(false, false)])
	for part in _stone(false) + _stone(true):
		if part.bare_west() > 0.0:
			parts.append(part)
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

## The soot over a burnt window ends on the ledge where the window is one for the floor right under it, and
## would stand on the roof behind it where it is another floor's: what the two kinds are for.
func _test_soot_under_the_ledge_ends_on_it(t: TestRunner) -> void:
	var under: Array[CityKit.Part] = [CityKit.window(CityKit.WindowLook.BURNT_UNDER_THE_LEDGE, false),
			CityKit.window(CityKit.WindowLook.BURNT_UNDER_THE_LEDGE, true),
			CityKit.window(CityKit.WindowLook.TALL_BURNT_UNDER_THE_LEDGE, false),
			CityKit.door(CityKit.Door.BURNT, false, true), CityKit.burnt_shop(true)]
	var over: Array[CityKit.Part] = [CityKit.window(CityKit.WindowLook.BURNT, false),
			CityKit.door(CityKit.Door.BURNT), CityKit.burnt_shop(),
			CityKit.window(CityKit.WindowLook.BURNT, true), CityKit.window(CityKit.WindowLook.TALL_BURNT, false)]
	var ledge := _reach_of(CityKit.strip(CityKit.Strip.LEDGE), 1)
	t.check(ledge.position.y == -OVER_THE_HEAD, "the ledge reaches so far over the wall's head")
	for part in under:
		t.check(_reach_of(part, 1).position.y >= -CityKit.FLOOR - OVER_THE_HEAD,
				"the soot of %s ends on the ledge" % _name_of(part))
	for part in over:
		t.check(_reach_of(part, 1).position.y < -CityKit.FLOOR - OVER_THE_HEAD,
				"%s is for a floor with another over it" % _name_of(part))
	var bare := _reach_of(CityKit.portico(), 1).position.y
	t.check(_reach_of(CityKit.portico(true, true), 1).position.y == bare,
			"nothing but its stone stands over the ledge of a burnt portico on a house of one floor")
	t.check(_reach_of(CityKit.portico(true), 1).position.y < bare, "and its soot is for a floor over it")

## How bright a part's picture is where one sees into the house, the mean over each of its openings by itself: a
## shop whose door is dark and whose window is lit is no dark shop.
func _brightness_inside(part: CityKit.Part) -> Array[float]:
	var image := Image.load_from_file("%s/%s.png" % [FOLDER, _name_of(part)])
	var found: Array[float] = []
	for opening in part.openings():
		var seen := Rect2i(Rect2(opening.position + part.ground_point(), opening.size))
		var sum := 0.0
		for y in range(seen.position.y, seen.end.y):
			for x in range(seen.position.x, seen.end.x):
				sum += image.get_pixel(x, y).get_luminance()
		found.append(sum / seen.get_area())
	return found

## With the power out each part that has a lamp is darker inside, stands where it stood and leaves the same
## openings, and a part with none stays the picture it is.
func _test_the_power_out_puts_out_every_light(t: TestRunner) -> void:
	var lit: Array[CityKit.Part] = []
	var dark: Array[CityKit.Part] = []
	for which: CityKit.Door in CityKit.Door.values():
		if which == CityKit.Door.BURNT:
			t.check(CityKit.door(which, true).picture() == CityKit.door(which).picture(), "a burnt door has no light")
			continue
		lit.append(CityKit.door(which))
		dark.append(CityKit.door(which, true))
	for goods: CityKit.Goods in CityKit.Goods.values():
		for trade: CityKit.Trade in [CityKit.Trade.AWNING, CityKit.Trade.BOARD]:
			lit.append(CityKit.shop(goods, trade))
			dark.append(CityKit.shop(goods, trade, true))
		for trade: CityKit.Trade in [CityKit.Trade.SHUT, CityKit.Trade.BOARDED]:
			t.check(CityKit.shop(goods, trade, true).picture() == CityKit.shop(goods, trade).picture(),
					"%s has no light" % _name_of(CityKit.shop(goods, trade)))
	for open: bool in [false, true]:
		for sealed: bool in [false, true]:
			lit.append(CityKit.her_door(open, sealed))
			dark.append(CityKit.her_door(open, sealed, true))
	for index in lit.size():
		var name := _name_of(dark[index])
		var without := _brightness_inside(dark[index])
		var with := _brightness_inside(lit[index])
		for opening in with.size():
			t.check(without[opening] < with[opening], "%s has its lamps off in opening %d (%.3f, %.3f)"
					% [name, opening, without[opening], with[opening]])
		t.check(_drawn(dark[index]) == _drawn(lit[index]) and dark[index].openings() == lit[index].openings()
				and dark[index].sheet_places() == lit[index].sheet_places(),
				"%s stands where the lit one does" % name)

func _test_what_is_laid_over_the_ledge(t: TestRunner) -> void:
	for look: CityKit.WindowLook in CityKit.WindowLook.values():
		var window := CityKit.window(look, false)
		var sooty := _reach_of(window, 1).position.y < -CityKit.FLOOR
		t.check(window.goes_over_the_ledge() == sooty,
				"%s goes over the ledge if its soot does, and else into its shade" % _name_of(window))
	for part: CityKit.Part in _strips(false) + _strips(true) + [CityKit.pipe(true), CityKit.pipe(false),
			CityKit.edge(), CityKit.bricks()]:
		t.check(not part.goes_over_the_ledge(), "the ledge covers %s" % _name_of(part))
	for part: CityKit.Part in _doors() + [CityKit.portico(), CityKit.burnt_shop(),
			CityKit.escape(CityKit.Escape.TO_THE_ROOF)]:
		t.check(part.goes_over_the_ledge(), "%s stands out over the ledge" % _name_of(part))

## What shows on a house so wide of a part with its ground point `west` px from the house's west end: its solid
## pixels, from that end.
func _on_a_house(part: CityKit.Part, west: float, house_width: float) -> Rect2:
	var piece := part.piece_on_a_house(_drawn(part).size, west, house_width)
	return Rect2(west - part.ground_point().x + piece.position.x, 0.0, piece.size.x, 1.0)

func _test_a_house_cuts_what_it_lays_at_its_ends(t: TestRunner) -> void:
	var wide := 2.0 * CityKit.BAY + HALF_BAY
	var shop := CityKit.shop(CityKit.Goods.CAFE, CityKit.Trade.AWNING)
	var laid := _on_a_house(shop, 0.0, wide)
	t.check(_drawn(shop).position.x < 0.0 and laid.position.x == 0.0,
			"the line at a shop's foot is cut at the house's west end")
	t.check(laid.end.x == _drawn(shop).end.x and laid.end.x > shop.bays() * CityKit.BAY,
			"and runs on over the wall beside the shop")
	laid = _on_a_house(shop, 0.0, shop.bays() * CityKit.BAY)
	t.check(laid.end.x == shop.bays() * CityKit.BAY, "and is cut at the east end")
	laid = _on_a_house(CityKit.strip(CityKit.Strip.BAND), 2.0 * CityKit.BAY, wide)
	t.check(laid.end.x == wide and laid.size.x == HALF_BAY, "the half bay is half a strip")
	for burnt: bool in [false, true]:
		for part: CityKit.Part in [CityKit.pipe(true, burnt), CityKit.pipe(false, burnt)]:
			var iron := _reach_of(part, SURE)
			var from_the_west := part.at_the_end(false, wide) + iron.position.x
			var from_the_east := wide - part.at_the_end(true, wide) - iron.end.x
			t.check(from_the_west >= 0.0 and from_the_east >= 0.0 and from_the_west < HALF_BAY * 0.5
					and from_the_east < HALF_BAY * 0.5,
					"%s stands at either end of a house and inside it" % _name_of(part))
	var edge := CityKit.edge()
	t.check(edge.at_the_end(false, wide) == 0.0
			and edge.at_the_end(true, wide) + _reach_of(edge, SURE).size.x == wide,
			"the edge is the first and the last pixel of a house")

## The solid px of a public building's carved stone keep off what is beside them: a relief off a pier at either
## side of it and off the ledge, a pier and what stands at the ledge off the windows of the two bays, and all of
## it off a sheet on the ground floor, on a house of one floor too, where the ledge is over that floor.
func _test_carved_stone_leaves_room(t: TestRunner) -> void:
	var window := CityKit.window(CityKit.WindowLook.DARK_BATHROOM_TOWELS, false)
	for burnt: bool in [false, true]:
		var pier := _reach_of(CityKit.pier(true, burnt), SURE)
		t.check(-pier.position.x <= window.bare_east() and pier.end.x <= window.bare_west(),
				"a pier stands between two windows")
		t.check(pier.end.y <= 0.0, "and ends over the ground floor")
		var shaft := _reach_of(CityKit.pier(false, burnt), SURE)
		for which: CityKit.Relief in CityKit.Relief.values():
			var relief := CityKit.over_the_portico(which, burnt)
			var reach := _reach_of(relief, SURE)
			t.check(reach.position.x >= shaft.end.x
					and reach.end.x <= relief.bays() * CityKit.BAY + shaft.position.x,
					"%s lies between two piers" % _name_of(relief))
			t.check(reach.position.y > -CityKit.FLOOR and reach.end.y <= 0.0, "and on its own floor")
			t.check(not relief.goes_over_the_ledge(), "in the ledge's shade")
		for ornament in _at_the_ledge(burnt):
			t.check(ornament.goes_over_the_ledge(), "%s stands out over the ledge" % _name_of(ornament))
			t.check(_reach_of(ornament, SURE).end.y <= CityKit.FLOOR - SHEET_ROWS.y,
					"and ends over a sheet on a house of one floor")

## The side a crouched eagle looks to, as its picture shows it: -1.0 to the west, 1.0 to the east. Its beak is what
## reaches farthest from its middle in the rows of its head, the uppermost third of it.
func _way_it_looks(eagle: CityKit.Part) -> float:
	var image := Image.load_from_file("%s/%s.png" % [FOLDER, _name_of(eagle)])
	var top := roundi(_reach_of(eagle, SURE).position.y + eagle.ground_point().y)
	var west := image.get_width()
	var east := 0
	for row in range(top, top + 12):
		for column in image.get_width():
			if image.get_pixel(column, row).a8 >= SURE:
				west = mini(west, column)
				east = maxi(east, column + 1)
	return signf(west + east - 2.0 * eagle.ground_point().x)

## **On every front the crouched eagles look away from the building's middle**, whole and burnt, on fronts of whole
## bays and with half a bay over. The one place with no outward, the very middle, has the western one.
func _test_a_crouched_eagle_looks_outward(t: TestRunner) -> void:
	for burnt: bool in [false, true]:
		var inward: Array[String] = []
		var asked := 0
		for tiles in range(4, 15):
			var wide := tiles * HALF_BAY
			for line in range(1, ceili(wide / CityKit.BAY)):
				var along := line * CityKit.BAY
				var outward := -1.0 if along <= wide - along else 1.0
				asked += 1
				if _way_it_looks(CityKit.gargoyle(along, wide, burnt)) != outward:
					inward.append("%d of %d px" % [along, wide])
		t.check(asked > 0 and inward.is_empty(), "a crouched eagle looks outward (%s)" % ", ".join(inward.slice(0, 5)))

## The notched edge closes round a roof: its pieces are a tile, each repeats without a seam, and a corner is a side
## and the back in one. **Nothing of the back stands farther over what is behind the house than the roof is shortened
## by**, down to the faintest pixel, and between two teeth one sees that ground.
func _test_the_notched_edge_goes_round_a_roof(t: TestRunner) -> void:
	for burnt: bool in [false, true]:
		for which: CityKit.RoofEdge in [CityKit.RoofEdge.WEST, CityKit.RoofEdge.EAST]:
			var side := _reach_of(CityKit.round_the_roof(which, burnt), SURE)
			t.check(side.position.y == -Tuning.TILE_SIZE and side.end.y == 0.0, "a side fills its tile's height")
		var west := _reach_of(CityKit.round_the_roof(CityKit.RoofEdge.WEST, burnt), SURE)
		var east := _reach_of(CityKit.round_the_roof(CityKit.RoofEdge.EAST, burnt), SURE)
		t.check(west.position.x == 0.0 and east.end.x == Tuning.TILE_SIZE, "each on the house's own edge")
		var back := _reach_of(CityKit.round_the_roof(CityKit.RoofEdge.BACK, burnt), SURE)
		for which: CityKit.RoofEdge in [CityKit.RoofEdge.BACK, CityKit.RoofEdge.CORNER_WEST,
				CityKit.RoofEdge.CORNER_EAST]:
			var piece := CityKit.round_the_roof(which, burnt)
			var stone := _reach_of(piece, SURE)
			t.check(stone.position.x == 0.0 and stone.size.x == Tuning.TILE_SIZE, "%s fills its tile" % _name_of(piece))
			t.check(stone.position.y < 0.0 and _reach_of(piece, 1).position.y >= -CityKit.NOTCHES_OVER_THE_ROOF,
					"and ends where a roof with no notches does")
			if which != CityKit.RoofEdge.BACK:
				t.check(stone.end.y > back.end.y and int(stone.end.y + CityKit.NOTCHES_OVER_THE_ROOF) == Tuning.TILE_SIZE,
						"and goes down to where the side's own tiles end")

func _test_what_stands_behind_a_landing_leaves_it_free(t: TestRunner) -> void:
	var plain := _reach_of(CityKit.window(CityKit.WindowLook.DARK_BATHROOM_TOWELS, false), SURE).end.y
	var some := 0
	for look: CityKit.WindowLook in CityKit.WindowLook.values():
		if CityKit.stands_behind_an_escape(look):
			some += 1
			t.check(_reach_of(CityKit.window(look, false), SURE).end.y <= plain,
					"the sill of %s is over the landing" % _name_of(CityKit.window(look, false)))
	t.check(some > 0, "some windows stand behind a fire escape")
	for look: CityKit.WindowLook in [CityKit.WindowLook.DARK_COOLER, CityKit.WindowLook.LIT_COOLER,
			CityKit.WindowLook.DARK_FLOWERS, CityKit.WindowLook.LIT_KITCHEN_REFRIGERATOR]:
		t.check(not CityKit.stands_behind_an_escape(look), "nothing on a sill stands in the way out to the landing")

## **A surround covers a window's own lintel and sill and nothing else of it**: of a plain window no solid pixel
## beside the opening is left in sight, and a look that may stand in one is beside its opening the plain window to the
## pixel. One that may not has something there that the stone would cut: flowers, a machine, planks.
func _test_a_surround_covers_the_windows_own_stone(t: TestRunner) -> void:
	for on_the_ground: bool in [false, true]:
		for burnt: bool in [false, true]:
			var plain := CityKit.window(CityKit.WindowLook.BURNT if burnt else CityKit.WindowLook.DARK_BATHROOM_TOWELS, on_the_ground)
			for which: CityKit.Surround in CityKit.Surround.values():
				t.check(_left_in_sight(plain, CityKit.surround(which, burnt)) == 0,
						"%s covers the stone of %s" % [_name_of(CityKit.surround(which, burnt)), _name_of(plain)])
				t.check(CityKit.surround(which, burnt).goes_over_the_ledge() == plain.goes_over_the_ledge(),
						"and is laid where its window is, before the ledge or after it")
		for look: CityKit.WindowLook in CityKit.WindowLook.values():
			if look >= CityKit.WindowLook.BURNT:
				continue
			var beside := _differs_beside(CityKit.window(look, on_the_ground),
					CityKit.window(CityKit.WindowLook.DARK_BATHROOM_TOWELS, on_the_ground))
			if CityKit.stands_in_a_surround(look):
				t.check(beside == 0, "%s has nothing a surround would cut" % _name_of(CityKit.window(look, on_the_ground)))
			elif not on_the_ground:
				t.check(beside > 0, "%s has" % _name_of(CityKit.window(look, false)))
	for look: CityKit.WindowLook in [CityKit.WindowLook.SEALED, CityKit.WindowLook.TALL_DARK_BEDROOM_BED,
			CityKit.WindowLook.TALL_LIT_BEDROOM_BED, CityKit.WindowLook.TALL_BURNT, CityKit.WindowLook.TALL_BURNT_UNDER_THE_LEDGE]:
		t.check(not CityKit.stands_in_a_surround(look), "no tall window and not the neighbor's in a surround")

## The places of a window's picture beside its opening, from its ground point, where it has its stone at all. The 2 px
## right round the opening are the joint, where a shutter's hinges are.
func _beside_the_opening(window: CityKit.Part) -> Array[Vector2]:
	var places: Array[Vector2] = []
	var hole := window.openings()[0].grow(2.0)
	for row in range(roundi(hole.position.y) - 7, roundi(hole.end.y) + 8):
		for column in roundi(CityKit.BAY):
			if not hole.has_point(Vector2(column, row)):
				places.append(Vector2(column, row))
	return places

## How many solid px of a window beside its opening the stone over it leaves in sight. Soot is no stone.
func _left_in_sight(window: CityKit.Part, stone: CityKit.Part) -> int:
	var under := Image.load_from_file("%s/%s.png" % [FOLDER, _name_of(window)])
	var over := Image.load_from_file("%s/%s.png" % [FOLDER, _name_of(stone)])
	var left := 0
	for place in _beside_the_opening(window):
		var pixel := under.get_pixelv(Vector2i(place + window.ground_point()))
		if pixel.a8 >= SURE and pixel.v > 0.2 and over.get_pixelv(Vector2i(place + stone.ground_point())).a8 < SURE:
			left += 1
	return left

## How many px of a window beside its opening are another color than the plain window's.
func _differs_beside(window: CityKit.Part, plain: CityKit.Part) -> int:
	var one := Image.load_from_file("%s/%s.png" % [FOLDER, _name_of(window)])
	var other := Image.load_from_file("%s/%s.png" % [FOLDER, _name_of(plain)])
	var differ := 0
	for place in _beside_the_opening(window):
		var a := one.get_pixelv(Vector2i(place + window.ground_point()))
		var b := other.get_pixelv(Vector2i(place + plain.ground_point()))
		if a.a8 >= SURE and maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b))) > 0.12:
			differ += 1
	return differ

## **No wall is bare between a way in and the window that belongs to it**: the window is on the middle of its two bays,
## on the floor over it, and the stone goes up to the window's sill at least. The door is as wide as a house's.
func _test_an_entrance_reaches_the_window_over_it(t: TestRunner) -> void:
	var sill := CityKit.window(CityKit.WindowLook.DARK_BATHROOM_TOWELS, false).openings()[0].end.y
	for burnt: bool in [false, true]:
		for which: CityKit.Entrance in CityKit.Entrance.values():
			var entrance := CityKit.entrance(which, burnt)
			var middle := entrance.bays() * CityKit.BAY * 0.5
			t.check(entrance.window_place().x + CityKit.BAY * 0.5 == middle
					and entrance.openings()[0].get_center().x == middle, "%s and its window share a middle" % _name_of(entrance))
			t.check(_reach_of(entrance, SURE).position.y <= entrance.window_place().y + sill, "with no wall between them")
			t.check(entrance.openings()[0].size.x >= CityKit.door(CityKit.Door.GREEN).openings()[0].size.x,
					"and its door is no narrower than a house's")
	t.check(CityKit.portico().window_place() == Vector2.INF, "a portico has no window of its own")

## The corner's stones leave a plain window's own stone free and are where nothing wider stands, and a line where the
## brick begins ends under the sill of the windows over it.
func _test_smooth_stone_joins_what_is_beside_it(t: TestRunner) -> void:
	var window := CityKit.window(CityKit.WindowLook.DARK_BATHROOM_TOWELS, false)
	var wide := 5.0 * CityKit.BAY
	for burnt: bool in [false, true]:
		var west := _on_a_house(CityKit.corner_stones(false, burnt), CityKit.corner_stones(false, burnt).at_the_end(false, wide), wide)
		var east := _on_a_house(CityKit.corner_stones(true, burnt), CityKit.corner_stones(true, burnt).at_the_end(true, wide), wide)
		t.check(west.position.x == 0.0 and east.end.x == wide and west.size.x == east.size.x,
				"the corner's stones stand on a house's two ends")
		t.check(_reach_of(CityKit.corner_stones(false, burnt), SURE).end.x <= window.bare_west()
				and CityKit.stands_beside_corner_stones(window), "and leave a window its place")
		for which: CityKit.Surround in CityKit.Surround.values():
			t.check(not CityKit.stands_beside_corner_stones(CityKit.surround(which, burnt)), "but no surround")
		for which: CityKit.StoneStrip in [CityKit.StoneStrip.CORNICE, CityKit.StoneStrip.BALUSTRADE]:
			t.check(_reach_of(CityKit.stone_strip(which, burnt), SURE).position.y + CityKit.FLOOR
					>= _reach_of(window, SURE).end.y - 1.0, "the line where the brick begins ends under the windows")

## **The horns of plenty stand over a window and over no way in**: no portico, entrance, door or shop has a place for
## them, nor has anything else that is no window.
func _test_horns_stand_over_a_window_alone(t: TestRunner, parts: Array[CityKit.Part]) -> void:
	var windows := 0
	for part in parts:
		var is_a_window := _name_of(part).begins_with("window_")
		windows += int(is_a_window)
		t.check((part.horns_place() != Vector2.INF) == is_a_window,
				"%s has %s place for the horns over it" % [_name_of(part), "a" if is_a_window else "no"])
	t.check(windows > 0, "some windows were asked")

## **A small relief touches no stone of what is beside it**: with its shade it keeps to the wall a sign needs, as much as there is
## between two windows, and over a window lies between that one's lintel, or the band
## over it, and the sill of a surround over it. The big one of the same thing is the larger by far.
func _test_a_small_relief_has_the_wall_it_stands_on(t: TestRunner) -> void:
	for burnt: bool in [false, true]:
		for which: CityKit.BayRelief in CityKit.BayRelief.values():
			var small := CityKit.small_relief(which, burnt)
			var reach := _reach_of(small, 1)
			t.check(maxf(-reach.position.x, reach.end.x) <= CityKit.WALL_FOR_A_SIGN * 0.5,
					"%s has room where a sign has" % _name_of(small))
			t.check(_reach_of(CityKit.bay_relief(which, burnt), SURE).get_area() > _reach_of(small, SURE).get_area() * 2.0,
					"and is no big one")
		var horns := _reach_of(CityKit.small_relief(CityKit.BayRelief.HORNS_OF_PLENTY, burnt), SURE)
		horns.position += CityKit.window(CityKit.WindowLook.DARK_BATHROOM_TOWELS, false).horns_place()
		for look: CityKit.WindowLook in CityKit.WindowLook.values():
			for cage: CityKit.Cage in CityKit.Cage.values() if CityKit.has_a_machine(look) else [CityKit.Cage.BOX]:
				var under := CityKit.window(look, CityKit.has_bars(look), cage)
				t.check(horns.end.y <= _reach_of(under, SURE).position.y,
						"the horns stand over the lintel of %s" % _name_of(under))
		for bay in 2:
			t.check(horns.end.y <= _reach_of(CityKit.strip(CityKit.Strip.BAND, burnt, bay), SURE).position.y,
					"and over the band")
		for which: CityKit.Surround in CityKit.Surround.values():
			var surround := CityKit.surround(which, burnt)
			t.check(horns.position.y >= _reach_of(surround, SURE).end.y - CityKit.FLOOR,
					"and under the sill of %s" % _name_of(surround))

## **What stands on the wall between two floors has its room under every window the table says leaves it, and under no
## other**: the small horns, and the two lines where the brick begins, of which the cornice has it under all.
func _test_a_window_leaves_the_wall_under_it_or_not(t: TestRunner) -> void:
	var free := 0
	var taken := 0
	for burnt: bool in [false, true]:
		var horns := _reach_of(CityKit.small_relief(CityKit.BayRelief.HORNS_OF_PLENTY, burnt), SURE).position.y \
				+ CityKit.window(CityKit.WindowLook.DARK_BATHROOM_TOWELS, false).horns_place().y
		var rail := _reach_of(CityKit.stone_strip(CityKit.StoneStrip.BALUSTRADE, burnt), SURE).position.y
		var cornice := _reach_of(CityKit.stone_strip(CityKit.StoneStrip.CORNICE, burnt), SURE).position.y
		for look: CityKit.WindowLook in CityKit.WindowLook.values():
			var over := CityKit.window(look, false)
			var sill := _reach_of(over, SURE).end.y - CityKit.FLOOR
			var leaves := CityKit.leaves_the_wall_under_it(look)
			free += int(leaves)
			taken += int(not leaves)
			t.check((horns >= sill) == leaves, "the horns have%s room under %s" % ["" if leaves else " no", _name_of(over)])
			t.check((rail >= sill) == leaves, "nor has the balustrade" if not leaves else "so has the balustrade")
			t.check(cornice >= sill, "the cornice has it")
	t.check(free > 0 and taken > 0, "some windows leave the wall free and some do not")

## A house hands its cage to every window of its ground floor, so a cage changes a window with a machine, on that
## floor, and no other.
func _test_a_cage_is_round_a_machine_alone(t: TestRunner) -> void:
	var caged := 0
	for look: CityKit.WindowLook in CityKit.WindowLook.values():
		for on_the_ground: bool in [false, true]:
			if on_the_ground and not CityKit.has_bars(look):
				continue
			var shown: Dictionary[StringName, bool] = {}
			for cage: CityKit.Cage in CityKit.Cage.values():
				shown[CityKit.window(look, on_the_ground, cage).picture()] = true
			var due := CityKit.Cage.size() if on_the_ground and CityKit.has_a_machine(look) else 1
			caged += int(due > 1)
			t.check(shown.size() == due, "%s has %d looks by the cage" % [CityKit.WindowLook.find_key(look), due])
	t.check(caged > 0, "some windows are caged")

## **A cage shows nothing beside its window's opening**, on neither side, but its shade: what is solid there is so on the
## same window with no cage, whose stone and its soft edge it is. How low a cage hangs before the wall is free, since it
## stands out toward the street *(inbox #2658 in silky-bison: "the cage sticks out to the side")*.
func _test_a_cage_stays_within_its_window(t: TestRunner) -> void:
	for look: CityKit.WindowLook in [CityKit.WindowLook.DARK_COOLER, CityKit.WindowLook.LIT_COOLER]:
		var bare := CityKit.window(look, false)
		var plain := Image.load_from_file("%s/%s.png" % [FOLDER, _name_of(bare)])
		var hole := bare.openings()[0]
		for cage: CityKit.Cage in CityKit.Cage.values():
			var window := CityKit.window(look, true, cage)
			var image := Image.load_from_file("%s/%s.png" % [FOLDER, _name_of(window)])
			var beside := 0
			for row in image.get_height():
				for column in image.get_width():
					var at := Vector2(column, row) - window.ground_point()
					if at.x >= hole.position.x and at.x < hole.end.x:
						continue
					beside += int(image.get_pixel(column, row).a > SOLID and plain.get_pixel(column, row).a < 0.5)
			t.check(beside == 0, "%s has %d px of iron beside its opening" % [_name_of(window), beside])

## The machine through the wall lies between the sill of the window over it and the band at its floor's line, with a
## row of wall free of both. So none stands under a window whose sill comes down into its place, and one stands under
## every other.
func _test_a_machine_in_the_wall_is_clear_of_the_windows(t: TestRunner) -> void:
	var usual := CityKit.WindowLook.DARK_BATHROOM_TOWELS
	var some := 0
	var none := 0
	for within_reach: bool in [false, true]:
		for burnt: bool in [false, true]:
			var place := _reach_of(CityKit.wall_machine(usual, within_reach, burnt), SURE)
			for look: CityKit.WindowLook in CityKit.WindowLook.values():
				var sill := _reach_of(CityKit.window(look, false), SURE).end.y
				var part := CityKit.wall_machine(look, within_reach, burnt)
				if part == null:
					none += 1
					t.check(sill >= place.position.y,
							"the sill of %s leaves room for no machine" % CityKit.WindowLook.find_key(look))
					continue
				some += 1
				var machine := _reach_of(part, SURE)
				t.check(machine.position.y > sill and machine.end.y < 0.0, "%s is under the sill of %s and over the band (%s)"
						% [_name_of(part), CityKit.WindowLook.find_key(look), machine])
				t.check(machine.get_center().x == HALF_BAY, "and under the window's middle")
	t.check(some > 0 and none > 0, "a machine stands under some windows and not under others")
