extends RefCounted
## What `HouseFront` lays for the front it is handed: every part where its bay and its floor are, in the order
## the parts cover each other, cut at the wall's ends. Which parts a house has is `Building`'s, and what each part's
## picture is like is `tests/test_city_kit.gd`'s. The grid and the kit's parts are values and built as they are.

const BAY := CityKit.BAY
const FLOOR := CityKit.FLOOR

func run(t: TestRunner) -> void:
	_test_the_parts_are_laid_in_the_order_they_cover_each_other(t)
	_test_the_bricks_fill_the_wall_and_no_more(t)
	_test_each_part_stands_in_its_bay_on_its_floor(t)
	_test_a_floor_behind_another_roof_has_no_wall(t)
	_test_the_ledge_runs_along_its_stretches_alone(t)
	_test_a_pipe_ends_on_a_shops_roof(t)
	_test_no_band_runs_over_smooth_stone(t)

## A front of `width` px and `floors` floors.
static func _front(width: float, floors: int) -> HouseFront:
	return HouseFront.new(FrontGrid.new(), width, floors, Color.WHITE)

static func _names(front: HouseFront) -> Array[String]:
	var found: Array[String] = []
	for laid in front.laid():
		found.append(String(laid.part().picture()).get_file())
	return found

## The px of the wall a part's picture covers, from the front's foot.
static func _covered(laid: HouseFront.Laid) -> Rect2:
	var piece := laid.piece(Vector2(AtlasTable.baked().native_size(laid.part().picture())))
	return Rect2(laid.at() - laid.part().ground_point() + piece.position, piece.size)

## An ordinary window and the relief over a portico lie under the ledge's shade and a burnt one's soot over it; a door's lintel over the band
## and the windows; a sheet on the door's wall; and a fire escape before everything.
func _test_the_parts_are_laid_in_the_order_they_cover_each_other(t: TestRunner) -> void:
	var sheet := HouseFront.Laid.new(CityKit.sheet(CityKit.Sheet.values()[0] as CityKit.Sheet), Vector2(BAY, 0.0),
			Vector2(0.0, 3.0 * BAY))
	var escape: Array[CityKit.Part] = [CityKit.escape(CityKit.Escape.LOWEST), CityKit.escape(CityKit.Escape.TO_THE_ROOF)]
	var names := _names(_front(3.0 * BAY, 2).with_pipes([true])
			.with_windows({Vector2i(0, 1): CityKit.window(CityKit.WindowLook.DARK_BATHROOM_TOWELS, false),
					Vector2i(2, 1): CityKit.window(CityKit.WindowLook.BURNT_UNDER_THE_LEDGE, false)})
			.with_a_ground_floor({0: CityKit.door(CityKit.Door.BLUE)})
			.wearing(PublicFront.new(PublicFront.Look.OX, 1, FrontGrid.new(), 3.0 * BAY, 2, 0, [true, true, true]))
			.with_on_the_wall([sheet]).with_escapes({1: escape}))
	var last := -1
	for beginning: String in ["bricks", "plinth", "course", "pipe", "edge", "window_dark_bathroom_towels", "over_portico_ox", "cornice", "window_burnt",
			"door_blue", String(sheet.part().picture()).get_file(), "escape_landing", "escape_roof"]:
		var first := -1
		for i in names.size():
			if names[i].begins_with(beginning):
				first = i
				break
		t.check(first > last, "%s is laid after what it covers (%d, %d in %s)" % [beginning, first, last, names])
		last = maxi(last, first)

## The bricks cover the whole wall, to its last px and its head, on a house that ends inside a bay too, and lie
## nowhere past it.
func _test_the_bricks_fill_the_wall_and_no_more(t: TestRunner) -> void:
	for width: float in [BAY, 3.0 * BAY, 5.5 * BAY, 5.0 * BAY]:
		for floors: int in [1, 2, 3, 5]:
			var wall := Rect2(0.0, -floors * FLOOR, width, floors * FLOOR)
			var area := 0.0
			for laid in _front(width, floors).laid():
				if String(laid.part().picture()).ends_with("bricks"):
					var here := _covered(laid)
					area += here.get_area()
					t.check(wall.encloses(here), "bricks at %s are on a wall of %s" % [here, wall.size])
			t.close_to(area, wall.get_area(), "and they cover all of it", 0.01)

func _test_each_part_stands_in_its_bay_on_its_floor(t: TestRunner) -> void:
	var window := CityKit.window(CityKit.WindowLook.LIT_LIVING_LAMP, false)
	var door := CityKit.door(CityKit.Door.GREEN)
	var flights: Array[CityKit.Part] = [CityKit.escape(CityKit.Escape.LOWEST), CityKit.escape(CityKit.Escape.FLIGHT),
			CityKit.escape(CityKit.Escape.TO_THE_ROOF)]
	var front := _front(6.0 * BAY, 3).with_windows({Vector2i(4, 2): window}).with_a_ground_floor({3: door}) \
			.with_escapes({1: flights})
	var at := {}
	for laid in front.laid():
		at[laid.part()] = laid.at()
	t.check(at[window] == Vector2(4.0 * BAY, -2.0 * FLOOR), "a window stands on its floor's line (%s)" % at[window])
	t.check(at[door] == Vector2(3.0 * BAY, 0.0), "a door on the ground (%s)" % at[door])
	t.check(at[flights[0]] == Vector2(BAY, -FLOOR) and at[flights[1]] == Vector2(BAY, -2.0 * FLOOR),
			"an escape's landings on the lines of the first floor and the second")
	t.check(at[flights[2]] == Vector2(BAY, -2.0 * FLOOR), "and its ladder goes up from the last of them")

func _test_a_floor_behind_another_roof_has_no_wall(t: TestRunner) -> void:
	for laid in _front(4.0 * BAY, 3).with_pipes([false, true]).seen_from_floor(1).laid():
		t.check(_covered(laid).position.y < -FLOOR, "%s shows over the first floor's line"
				% laid.part().picture())
	t.check(not _names(_front(4.0 * BAY, 3).seen_from_floor(1)).has("plinth"), "and the wall has no foot")

func _test_the_ledge_runs_along_its_stretches_alone(t: TestRunner) -> void:
	var stretches: Array[Vector2] = [Vector2(0.0, BAY * 0.5), Vector2(2.0 * BAY, 3.5 * BAY)]
	var run := 0.0
	for laid in _front(4.0 * BAY, 2).with_a_ledge_along(stretches).laid():
		if String(laid.part().picture()).get_file().begins_with("cornice"):
			var here := _covered(laid)
			run += here.size.x
			t.check(stretches.any(func(part: Vector2) -> bool: return here.position.x >= part.x and here.end.x <= part.y),
					"the ledge at %s is on a stretch" % here)
	t.check(is_equal_approx(run, 2.0 * BAY), "and it fills them (%d px)" % run)

func _test_a_pipe_ends_on_a_shops_roof(t: TestRunner) -> void:
	var shop := CityKit.shop(CityKit.Goods.values()[0] as CityKit.Goods,
			CityKit.Trade.BOARD)
	var names := _names(_front(4.0 * BAY, 2).with_pipes([false, true]).with_a_ground_floor({0: shop}))
	t.check(names.count("pipe") == 1 and names.count("pipe_on") == 2,
			"the pipe at the shop's end stops over it, the other goes to the ground (%s)" % [names])

## The bricks' foot and the bands at the floors' lines run where the wall is brick: over the smooth stone, and beside it in
## a bay at an alley, and nowhere on it.
func _test_no_band_runs_over_smooth_stone(t: TestRunner) -> void:
	var met := {}
	var open: Array[bool] = [true, true, true, true, false]
	for roll in 60:
		var stone := PublicFront.new(PublicFront.Look.VASE, roll, FrontGrid.new(), 5.0 * BAY, 3, 1, open)
		met[stone.stone_floors()] = true
		var found: Array[Vector2i] = []
		for laid in _front(5.0 * BAY, 3).wearing(stone).laid():
			var name := String(laid.part().picture()).get_file()
			if name.begins_with("plinth") or name.begins_with("course"):
				found.append(Vector2i(floori(laid.at().x / BAY), floori(-laid.at().y / FLOOR)))
		# The foot and the band over the ground floor are both on floor 0.
		for bay in 5:
			for level in 2:
				var wanted := 0 if open[bay] and level < stone.stone_floors() else 2 if level == 0 else 1
				t.check(found.count(Vector2i(bay, level)) == wanted, "%d floors of stone: %d strips of brick in bay %d of floor %d"
						% [stone.stone_floors(), found.count(Vector2i(bay, level)), bay, level])
	t.check(met.size() == 3, "there were fronts with no stone, on one floor and on two (%s)" % [met.keys()])
