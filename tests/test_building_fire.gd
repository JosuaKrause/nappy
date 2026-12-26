extends RefCounted
## `BuildingFire`, where every picture of a burning building stands: on every front a city can have, wide or
## narrow, high or low, with room on its roof or without, partly covered by another building or whole. Which
## loop a part burns with, and where it lies on the part, are `KitFire`'s and `tests/test_kit_fire.gd`'s.
##
## The fronts are `BuildingFacade`s made here, as a building answers them (`Building.facade()`, held to
## what a real building draws by `tests/test_city_buildings.gd`). What is drawn of it, and how often, are
## `tests/test_event_redraw.gd`'s and `tests/test_drawn_view.gd`'s.

const TILE := BuildingFacade.TILE

## A bay's width and a floor's height, and how many of each a front has in the city.
const BAY := 64.0
const WIDEST := 11
const HIGHEST := 6

## How far over the wall's head the top of its ledge is, and how far under the head of an opening the smoke's own
## ragged foot ends.
const LEDGE_TOP := 7.0
const UNDER_THE_HEAD := 12.0

## How far the burning hole's foot reaches to each side of where it stands, off its pictures.
const HOLE_WEST := 32.0
const HOLE_EAST := 31.0

func run(t: TestRunner) -> void:
	_test_every_picture_is_on_the_page_and_a_loop_keeps_one_size(t)
	_test_every_front_burns_in_every_window(t)
	_test_smoke_rises_from_each_opening_that_burns_under_the_ledge(t)
	_test_a_column_of_smoke_fades_at_both_its_sides(t)
	_test_the_roof_burns_where_nothing_stands(t)
	_test_a_covered_column_parts_the_fire(t)
	_test_a_lower_roof_before_the_front_has_no_flame_over_it(t)
	_test_each_window_burns_in_the_loops_of_its_kind(t)
	_test_no_tall_flame_runs_into_the_hole_in_the_roof(t)
	_test_a_window_left_out_does_not_burn(t)
	_test_each_way_in_burns_where_it_stands(t)
	_test_a_front_of_stone_burns_in_loops_of_its_own(t)
	_test_the_loops_run_round_and_out_of_step(t)
	_test_its_middle_is_that_of_what_burns(t)

## A front `bays` wide and `floors` high under `roof` rows of roof, with a window in every bay of every floor but
## where the door is, in the ground floor's bay `door` (none under 0), over every bay or only over the stretches of bays
## `open`, with roof units on `units`.
static func _front(bays: int, floors: int, roof := 4, door := -1, tall := false,
		open: Array[Vector2i] = [], units: Array[Vector2i] = []) -> BuildingFacade:
	var stretches: Array[Vector2i] = open
	if stretches.is_empty():
		stretches = [Vector2i(0, bays)]
	var windows: Dictionary[Vector2i, Vector2] = {}
	var tall_ones: Array[Vector2i] = []
	var columns: Array[Vector2i] = []
	for stretch in stretches:
		columns.append(stretch * 2)
		for bay in range(stretch.x, stretch.y):
			for level in floors:
				if level == 0 and bay == door:
					continue
				windows[Vector2i(bay, level)] = Vector2(bay * BAY, -level * BAY)
				if tall and level > 0:
					tall_ones.append(Vector2i(bay, level))
	var front := BuildingFacade.new(Vector2.ZERO, floors * 2, roof, columns) \
			.with_windows(windows, tall_ones, [] as Array[Vector2i]).with_roof_units(units)
	return front if door < 0 else front.with_an_entrance(Vector2(door * BAY, 0.0))

## The name of the loop `piece` shows, as its pictures are named.
static func _named(piece: BuildingFire.Piece) -> String:
	return piece.picture_at(0).get_file().rsplit("_", true, 1)[0]

static func _pieces(fire: BuildingFire, named: String) -> Array[BuildingFire.Piece]:
	return fire.pieces().filter(func(piece: BuildingFire.Piece) -> bool:
			return _named(piece).begins_with(named))

## The loop of `KitFire` that `named` is a name of.
static func _loop(named: String) -> KitFire.Loop:
	match named:
		"door":
			return KitFire.door()
		"shop":
			return KitFire.shop()
		"porch":
			return KitFire.porch()
		"roof":
			return KitFire.roof()
	for which: KitFire.Opening in KitFire.Opening.values():
		for flame: KitFire.Flame in KitFire.Flame.values():
			var loop := KitFire.window(which, flame)
			if String(loop.picture(0)).get_file() == named + "_0":
				return loop
	return null

## Where `piece` is put: the ground point of what burns, or the hole in the roof.
static func _place(piece: BuildingFire.Piece) -> Vector2:
	return piece.rect().position + _loop(_named(piece)).ground_point()

## The bay and the floor of the window `piece` burns in.
static func _cell(piece: BuildingFire.Piece) -> Vector2i:
	return Vector2i((_place(piece) / BAY * Vector2(1.0, -1.0)).round())

## The flame at the end of a window loop's name.
static func _flame(piece: BuildingFire.Piece) -> String:
	return _named(piece).get_slice("_", _named(piece).get_slice_count("_") - 1)

func _test_every_picture_is_on_the_page_and_a_loop_keeps_one_size(t: TestRunner) -> void:
	var pieces: Array[BuildingFire.Piece] = []
	for tall: bool in [false, true]:
		pieces.append_array(BuildingFire.new(_front(9, 4, 5, 4, tall).with_shops([Vector2.ZERO] as Array[Vector2])
				.with_a_portico(Vector2(128.0, 0.0))).pieces())
	var met := {}
	for piece in pieces:
		met[_named(piece)] = true
		for step in KitFire.FRAMES:
			var name := piece.picture_at(step)
			t.check(AtlasTable.baked().group_of(StringName(name)) == KitFire.ATLAS_GROUP, "%s is on the fire's page" % name)
			t.check(EventPictures.native_size(name) == piece.rect().size, "%s is as large as its loop" % name)
	# The windows of a front without stone round them: an upper floor's, a tall one and a barred one.
	t.check(met.size() == 3 * KitFire.Flame.size() + 4, "every loop is met (%s)" % [met.keys()])
	for part in BuildingFire.new(_front(4, 3)).smoke():
		for step in KitFire.FRAMES * 2:
			t.check(AtlasTable.baked().group_of(StringName(part.picture_at(step))) == EventPictures.ATLAS_GROUP
					and EventPictures.native_size(part.picture_at(step)) == part.rect().size,
					"%s is on the events' page and as large as its loop" % part.picture_at(step))
			t.check(AtlasTable.baked().region_rect(StringName(part.picture_at(step))).size == Vector2i(part.rect().size),
					"%s is on the page whole, since the smoke is drawn by coordinates on the page" % part.picture_at(step))

## On every front there is, every window burns, on its own ground point; the upper floors are drawn first and
## each floor from the east; no tall flame burns in the last bay, where the wind would carry it past the wall; and
## no window that burns only inside has another beside it or over it.
func _test_every_front_burns_in_every_window(t: TestRunner) -> void:
	var wrong: Array[String] = []
	var quiet := 0
	for bays in range(1, WIDEST + 1):
		for floors in range(1, HIGHEST + 1):
			var front := _front(bays, floors, 4, 0 if bays > 1 else -1)
			var said := "%dx%d" % [bays, floors]
			var burning: Array[Vector2i] = []
			var inside: Array[Vector2i] = []
			var last := Vector2(INF, -INF)
			for piece in _pieces(BuildingFire.new(front), "window"):
				var at := _place(piece)
				var cell := _cell(piece)
				burning.append(cell)
				if front.windows().get(cell, Vector2.INF) != at:
					wrong.append("%s of %s burns off its place" % [cell, said])
				if cell.x == bays - 1 and _flame(piece) in ["a", "b"]:
					wrong.append("%s of %s leans past the wall" % [cell, said])
				if at.y < last.y or at.y == last.y and at.x >= last.x:
					wrong.append("%s of %s is drawn out of order" % [cell, said])
				last = at
				if _flame(piece) == "alight":
					inside.append(cell)
			quiet += inside.size()
			for cell in inside:
				if cell + Vector2i.RIGHT in inside or cell + Vector2i.DOWN in inside:
					wrong.append("%s of %s has a quiet neighbor" % [cell, said])
			if burning.size() != front.windows().size():
				wrong.append("%s does not burn in every window" % said)
			if inside.size() == burning.size():
				wrong.append("%s has no flame" % said)
	t.check(wrong.is_empty(), "every front burns as it should (%s)" % [wrong.slice(0, 4)])
	t.check(quiet > 40, "and some windows burn only inside (%d)" % quiet)

## **The smoke comes out of what burns on the top floor and rises before the wall and its ledge** (inbox #2665 in
## silky-bison): over every such opening, from its head past the ledge, it is there at its full strength, on every
## front, one of a single floor with its door and shops among them, with a hole in the roof or without. Nothing under those
## heads has any, nor the wall between two of them, nor a window that does not burn; and it stays over its own wall.
func _test_smoke_rises_from_each_opening_that_burns_under_the_ledge(t: TestRunner) -> void:
	var wrong: Array[String] = []
	var openings := 0
	for bays in range(1, WIDEST + 1):
		for floors: int in [1, 2, 3]:
			for roof: int in [1, 4]:
				var front := _front(bays, floors, roof, 0 if bays > 2 else -1)
				var quiet := Vector2i(bays - 1, floors - 1)
				if bays > 1:
					front.with_windows(front.windows(), [] as Array[Vector2i], [quiet] as Array[Vector2i])
				var fire := BuildingFire.new(front)
				var said := "%dx%d under %d rows of roof" % [bays, floors, roof]
				for bay in bays:
					var opening := CityKit.door(CityKit.Door.BURNT).openings()[0] if floors == 1 and bay == 0 and bays > 2 \
							else CityKit.window(CityKit.WindowLook.BURNT, floors == 1).openings()[0]
					var over := Vector2(bay * BAY + opening.get_center().x, -(floors - 1) * BAY + opening.position.y)
					for y: float in [over.y - 1.0, front.head(), front.head() - LEDGE_TOP - 2.0]:
						var left := _smoke_at(fire, Vector2(over.x, y))
						if bays > 1 and bay == quiet.x:
							if left > 0.0:
								wrong.append("%s: smoke over a window that does not burn" % said)
						elif left < 0.999:
							wrong.append("%s: %.2f of the smoke over bay %d at %d" % [said, left, bay, y])
					if _smoke_at(fire, Vector2(bay * BAY, over.y)) > 0.0:
						wrong.append("%s: smoke at the foot of the bare wall west of bay %d" % [said, bay])
					openings += 1
				for part in fire.smoke():
					for corner in part.outline():
						if corner.x < 0.0 or corner.x > bays * BAY + 16.0:
							wrong.append("%s: smoke past the wall's end at %s" % [said, corner])
						if corner.y > -(floors - 1) * BAY + CityKit.window(CityKit.WindowLook.BURNT, false).openings()[0].position.y + UNDER_THE_HEAD:
							wrong.append("%s: smoke under a window's head at %s" % [said, corner])
	t.check(openings > 200, "there were openings to ask (%d)" % openings)
	t.check(wrong.is_empty(), "smoke rises from what burns alone (%d faults, first %s)" % [wrong.size(), wrong.slice(0, 3)])
	var shop := BuildingFire.new(_front(1, 1, 1, -1, false, [Vector2i(0, 3)] as Array[Vector2i])
			.with_shops([Vector2(BAY, 0.0)] as Array[Vector2]))
	for opening in CityKit.burnt_shop().openings():
		t.check(_smoke_at(shop, Vector2(BAY + opening.get_center().x, -BAY - LEDGE_TOP)) >= 0.999,
				"a shop on a house of one floor smokes over its door and its window")

## How much of the smoke is left at `at`, the most of any part there: 0 with none.
static func _smoke_at(fire: BuildingFire, at: Vector2) -> float:
	var most := 0.0
	for part in fire.smoke():
		if Geometry2D.is_point_in_polygon(at, part.outline()):
			var weights := 0.0
			var left := 0.0
			for i in part.outline().size():
				var weight := 1.0 / maxf(part.outline()[i].distance_to(at), 0.01)
				weights += weight
				left += weight * part.shares()[i]
			most = maxf(most, left / weights)
	return most

## **A column of smoke fades away on both its sides**, along its foot, where it opens over the ledge and along its top:
## a side that keeps its strength shows as a hard cut. On every width up to where two columns show the same
## picture, so that a column is met at each place in the strip it can begin at and cut where the strip begins again.
func _test_a_column_of_smoke_fades_at_both_its_sides(t: TestRunner) -> void:
	var cut: Array[String] = []
	var columns := 0
	for bays in range(1, KitFire.FRAMES + 1):
		# The first and the last corner of each column at each height it has corners at, with what is left of the
		# smoke there. The columns of one front start at pictures of their own.
		var ends := {}
		for smoke in BuildingFire.new(_front(bays, 3)).smoke():
			for i in smoke.outline().size():
				var corner := smoke.outline()[i]
				var edge: Array = ends.get_or_add([smoke.picture_at(0), roundi(corner.y)], [INF, 1.0, -INF, 1.0])
				if corner.x < edge[0]:
					edge[0] = corner.x
					edge[1] = smoke.shares()[i]
				if corner.x > edge[2]:
					edge[2] = corner.x
					edge[3] = smoke.shares()[i]
		# A height with one corner alone is where the strip begins again on a line inside the column.
		for at: Array in ends.keys():
			if ends[at][0] == ends[at][2]:
				ends.erase(at)
		columns += ends.size() / 3
		for edge: Array in ends.values():
			if edge[1] > 0.01 or edge[3] > 0.01:
				cut.append("%d bays, from %d to %d (%.2f, %.2f)" % [bays, edge[0], edge[2], edge[1], edge[3]])
	t.check(columns == KitFire.FRAMES * (KitFire.FRAMES + 1) / 2, "one column over each window (%d)" % columns)
	t.check(cut.is_empty(), "no column of smoke has lost a side (%d have, first %s)" % [cut.size(), cut.slice(0, 3)])

## The hole in the roof stands just west of the middle and never on equipment: it moves aside, and with no room
## left nothing burns on the roof. A roof of one row and a front of one bay have none.
func _test_the_roof_burns_where_nothing_stands(t: TestRunner) -> void:
	var plain := _pieces(BuildingFire.new(_front(4, 3)), "roof")
	t.check(plain.size() == 1 and _place(plain[0]) == Vector2(122.0, -3 * BAY - KitFire.HOLE_OVER_THE_HEAD),
			"the roof burns just west of its middle")
	var middle: Array[Vector2i] = [Vector2i(3, 1), Vector2i(4, 1)]
	var moved := _pieces(BuildingFire.new(_front(4, 3, 4, -1, false, [], middle)), "roof")
	t.check(moved.size() == 1, "a roof with a unit in its middle burns")
	if moved.size() == 1:
		var at := _place(moved[0]).x
		t.check(at + HOLE_EAST <= 3 * TILE or at - HOLE_WEST >= 5 * TILE, "beside the unit (%d)" % at)
	var full: Array[Vector2i] = []
	for col in range(0, 8):
		full.append(Vector2i(col, 1))
	for roof_case: Array in [["full", _front(4, 3, 4, -1, false, [], full)], ["shallow", _front(4, 3, 1)],
			["narrow", _front(1, 3)]]:
		t.check(_pieces(BuildingFire.new(roof_case[1] as BuildingFacade), "roof").is_empty(),
				"a roof that is %s does not burn" % roof_case[0])
	var behind: Array[Vector2i] = [Vector2i(3, 2)]
	t.check(_place(_pieces(BuildingFire.new(_front(4, 3, 4, -1, false, [], behind)), "roof")[0]).x
			== 122.0, "a unit farther back leaves the hole where it was")

## Where another building's roof covers part of a front, the fire is in what is left of it: no window, no
## hole and no foot of the smoke on a covered bay.
func _test_a_covered_column_parts_the_fire(t: TestRunner) -> void:
	var open: Array[Vector2i] = [Vector2i(0, 2), Vector2i(4, 9)]
	var fire := BuildingFire.new(_front(9, 3, 4, 1, false, open))
	for piece in fire.pieces():
		var at := _place(piece).x
		t.check(at < 2 * BAY or at >= 4 * BAY, "%s burns where the front is drawn" % _named(piece))
	var roof := _pieces(fire, "roof")
	t.check(roof.size() == 1 and _place(roof[0]).x > 4 * BAY, "the roof burns over the wider part")
	var over := [false, false]
	for part in fire.smoke():
		var foot := INF
		for corner in part.outline():
			if corner.y > -3 * BAY:
				foot = minf(foot, corner.x)
		t.check(not is_finite(foot) or foot < 2 * BAY or foot >= 4 * BAY - 4.0,
				"the smoke has its foot where the front is drawn (%d)" % foot)
		if is_finite(foot):
			over[0 if foot < 2 * BAY else 1] = true
	t.check(over[0] and over[1], "and both parts of the front smoke")
	for piece in _pieces(fire, "window"):
		if _cell(piece).x == 1:
			t.check(_flame(piece) in ["c", "alight"], "the last window before the covered bays has no tall flame")
	# Equipment on every column but the stretch's first leaves the hole no room inside it, and it does not
	# reach over the covered columns for some.
	var full: Array[Vector2i] = []
	for col in range(9, 18):
		full.append(Vector2i(col, 1))
	t.check(_pieces(BuildingFire.new(_front(9, 3, 4, 1, false, open, full)), "roof").is_empty(),
			"no hole reaches over the covered columns")

## Where a lower house's roof covers the lower floors of part of the front, the last window of each floor
## that shows beside it has no tall flame, which the wind would carry over that roof, and the floors over it burn
## to the wall's end.
func _test_a_lower_roof_before_the_front_has_no_flame_over_it(t: TestRunner) -> void:
	const BAYS := 11
	const ALL := 6
	var over_it := {}
	var beside := {}
	for from in range(1, BAYS):
		var windows: Dictionary[Vector2i, Vector2] = {}
		for level in ALL:
			for bay in (BAYS if level >= 3 else from):
				windows[Vector2i(bay, level)] = Vector2(bay, -level) * BAY
		var open: Array[Vector2i] = [Vector2i(0, BAYS * 2)]
		var none: Array[Vector2i] = []
		# One row of roof, so no hole in it calms the top floor.
		var fire := BuildingFire.new(BuildingFacade.new(Vector2.ZERO, ALL * 2, 1, open).with_windows(windows, none, none))
		for piece in _pieces(fire, "window"):
			if _cell(piece).x == from - 1:
				(beside if _cell(piece).y < 3 else over_it)[_flame(piece)] = true
	t.check(not beside.is_empty() and beside.keys().all(func(flame: String) -> bool:
			return flame in ["c", "alight"]), "no tall flame beside a lower roof (%s)" % [beside.keys()])
	t.check(over_it.has("a") and over_it.has("b"),
			"the same bay burns tall on the floors that go on over it (%s)" % [over_it.keys()])

## A ground floor's window burns behind its bars, a tall one in the loops of a tall one, any other in the plain ones.
func _test_each_window_burns_in_the_loops_of_its_kind(t: TestRunner) -> void:
	for tall: bool in [false, true]:
		var above := "window_tall_" if tall else "window_"
		for piece in _pieces(BuildingFire.new(_front(5, 3, 4, -1, tall)), "window"):
			var wanted := ("window_barred_" if _cell(piece).y == 0 else above) + _flame(piece)
			t.check(_named(piece) == wanted, "%s burns as %s (%s)" % [_cell(piece), wanted, _named(piece)])

## On the top floor, on a house of one floor too, no tall flame stands where it would run into the fire on the roof,
## and the same windows with no hole over them have one.
func _test_no_tall_flame_runs_into_the_hole_in_the_roof(t: TestRunner) -> void:
	var calmed := 0
	for floors: int in [1, 2, 3]:
		for bays in range(2, WIDEST + 1):
			var fire := BuildingFire.new(_front(bays, floors))
			var hole := _place(_pieces(fire, "roof")[0]).x
			var bare := {}
			for piece in _pieces(BuildingFire.new(_front(bays, floors, 1)), "window"):
				bare[_cell(piece)] = _flame(piece)
			for piece in _pieces(fire, "window"):
				var tall := _flame(piece) in ["a", "b"]
				var meets := _cell(piece).y == floors - 1 \
						and KitFire.beside_the_hole(KitFire.Flame.TALL, hole - _place(piece).x) == KitFire.Flame.SMALL
				if meets and bare[_cell(piece)] in ["a", "b"]:
					calmed += 1
				t.check(not (tall and meets), "%s of %dx%d stays out of the roof's fire" % [_cell(piece), bays, floors])
	t.check(calmed > 5, "and some of them burn tall under a roof that does not (%d)" % calmed)

## A window the front leaves out of a fire has none, and those beside it burn on.
func _test_a_window_left_out_does_not_burn(t: TestRunner) -> void:
	var left_out: Array[Vector2i] = [Vector2i(1, 0), Vector2i(2, 1)]
	var front := _front(4, 2)
	front.with_windows(front.windows(), [] as Array[Vector2i], left_out)
	var burning := _pieces(BuildingFire.new(front), "window").map(_cell)
	t.check(burning.size() == 6 and not burning.any(func(cell: Vector2i) -> bool: return cell in left_out),
			"all but the two left out burn (%s)" % [burning])

## The door, each shop and the portico burn on their own ground points, out of step with each other.
func _test_each_way_in_burns_where_it_stands(t: TestRunner) -> void:
	var shops: Array[Vector2] = [Vector2(64.0, 0.0), Vector2(192.0, 0.0)]
	var fire := BuildingFire.new(_front(7, 1, 1, 0).with_shops(shops).with_a_portico(Vector2(320.0, 0.0)))
	for wanted: Array in [["door", [Vector2.ZERO]], ["shop", shops], ["porch", [Vector2(320.0, 0.0)]]]:
		var places := _pieces(fire, wanted[0] as String).map(_place)
		t.check(places == wanted[1], "the %s burns where it stands (%s)" % [wanted[0], places])
	var two := _pieces(fire, "shop")
	t.check(two[0].picture_at(0) != two[1].picture_at(0), "two shops burn out of step")

## A window in heavy stone burns in the loops with no frame, behind bars on the ground floor, and those beside it in the
## plain ones; and in a public building's entrance burns its own hall, on its ground point, and no porch.
func _test_a_front_of_stone_burns_in_loops_of_its_own(t: TestRunner) -> void:
	var in_stone: Array[Vector2i] = [Vector2i(1, 0), Vector2i(2, 1)]
	for which: CityKit.Entrance in CityKit.Entrance.values():
		var at := Vector2(192.0, 0.0)
		var fire := BuildingFire.new(_front(6, 2).with_windows_in_stone(in_stone).with_a_stone_entrance(which, at))
		for piece in _pieces(fire, "window"):
			var cell := _cell(piece)
			var ground := cell.y == 0
			var opening := (KitFire.Opening.BARRED_IN_STONE if ground else KitFire.Opening.IN_STONE) if cell in in_stone \
					else KitFire.Opening.BARRED if ground else KitFire.Opening.PLAIN
			var loops := KitFire.Flame.values().map(func(flame: KitFire.Flame) -> String:
				return _name_of(KitFire.window(opening, flame)))
			t.check(_named(piece) in loops, "%s burns in one of %s (%s)" % [cell, loops, _named(piece)])
		var hall := KitFire.entrance(which)
		var halls := _pieces(fire, _name_of(hall))
		t.check(halls.size() == 1 and halls[0].rect().position + hall.ground_point() == at,
				"entrance %d burns once, where it stands (%d)" % [which, halls.size()])
		t.check(_pieces(fire, "porch").is_empty(), "and no portico's porch does")

static func _name_of(loop: KitFire.Loop) -> String:
	return String(loop.picture(0)).get_file().rsplit("_", true, 1)[0]

## A loop goes on from its last picture into its first, the fire shows a new one ten times a second, no
## two windows beside each other show the same one, and the smoke rolls at half the pace.
func _test_the_loops_run_round_and_out_of_step(t: TestRunner) -> void:
	t.check(BuildingFire.step_at(0.0) == 0 and BuildingFire.step_at(0.95) == 9, "ten pictures a second")
	var fire := BuildingFire.new(_front(WIDEST, 3))
	var first := fire.pieces()[0]
	t.check(first.picture_at(8) == first.picture_at(0) and first.picture_at(15) == first.picture_at(7)
			and first.picture_at(1) != first.picture_at(0), "round the loop")
	var windows := _pieces(fire, "window")
	for i in windows.size() - 1:
		if windows[i].rect().position.y != windows[i + 1].rect().position.y:
			continue
		t.check(windows[i].picture_at(0).right(1) != windows[i + 1].picture_at(0).right(1),
				"two windows beside each other burn out of step")
	var part := fire.smoke()[0]
	t.check(part.picture_at(0) == part.picture_at(1) and part.picture_at(1) != part.picture_at(2),
			"a picture of the smoke lasts two of the flames'")

## The middle of a fire is that of the openings it burns in: the wall's own on a front that burns from end to end, and the
## middle of the part that shows where another building covers the rest; a front with nothing to burn has none.
func _test_its_middle_is_that_of_what_burns(t: TestRunner) -> void:
	for bays: int in [1, 2, 5]:
		var middle := BuildingFire.new(_front(bays, 3)).middle()
		t.check(absf(middle - bays * BAY * 0.5) <= 2.0, "%d bays burn about their middle (%.0f)" % [bays, middle])
	var covered := BuildingFire.new(_front(5, 3, 4, -1, false, [Vector2i(3, 5)] as Array[Vector2i])).middle()
	t.check(absf(covered - 4.0 * BAY) <= 2.0, "partly covered it burns about the middle of what shows (%.0f)" % covered)
	t.check(BuildingFire.new(_front(0, 1)).middle() == INF, "and with nothing on fire it has no middle")
