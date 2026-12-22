extends RefCounted
## `BuildingFire`, where every picture of a burning building stands: the fire of the clip the player said
## yes to on the same front, and on every front a city can have, wide or narrow, high or low, with room
## on its roof or without, partly covered by another building or whole.
##
## The fronts are `BuildingFacade`s made here, as a building answers them (`Building.facade()`, held to
## what a real building draws by `tests/test_city_buildings.gd`). What is drawn of it, and how often, are
## `tests/test_event_redraw.gd`'s and `tests/test_drawn_view.gd`'s.

const TILE := BuildingFacade.TILE

## The widths a front has in the city, in tiles, and the heights of its wall.
const WIDEST := 22
const HIGHEST := 8

## The least of a wall's head that lies under smoke at its full strength, in pixels: what is left
## between its two faded ends on a front of two tiles.
const LEAST_SMOKE := 22.0

## What is left of the smoke at an end of it at the most: nothing at the height of the wall's head, and a little at
## the picture's own foot, which is under it.
const FADED := 0.2

## How far the burning hole's foot reaches to each side of where it stands, off its pictures.
const HOLE_WEST := 23.0
const HOLE_EAST := 21.0

func run(t: TestRunner) -> void:
	_test_every_picture_is_on_the_page_and_a_loop_keeps_one_size(t)
	_test_the_front_of_the_clip_burns_as_in_the_clip(t)
	_test_every_front_burns_in_every_window(t)
	_test_every_wall_has_smoke_over_it(t)
	_test_every_part_of_the_smoke_fades_at_both_its_ends(t)
	_test_the_roof_burns_where_nothing_stands(t)
	_test_a_covered_column_parts_the_fire(t)
	_test_a_lower_roof_before_the_front_has_no_flame_over_it(t)
	_test_a_front_of_wide_bays_burns_where_its_windows_are(t)
	_test_a_tall_window_burns_beside_an_ordinary_one(t)
	_test_the_loops_run_round_and_out_of_step(t)

## A front `cols` wide and `wall` high under `roof` rows of roof, with a door in column `door` (none
## under 0) and as many shops as fit when `shops`, over every column or only over `open`.
static func _front(cols: int, wall: int, roof := 4, door := -1, shops := false, tall := false,
		open: Array[Vector2i] = [], units: Array[Vector2i] = []) -> BuildingFacade:
	var runs: Array[Vector2i] = open
	if runs.is_empty():
		runs = [Vector2i(0, cols)]
	var lifted := 2.0 if door >= 0 or shops else 0.0
	var windows: Dictionary[Vector2i, Rect2] = {}
	for run in runs:
		for col in range(run.x, run.y):
			for row in range(1 if wall > 1 else 0, wall):
				windows[Vector2i(col, row)] = _opening_at(Vector2(col * TILE,
						-(row + 1) * TILE - (lifted if row == 1 else 0.0)))
	var none: Array[Vector2i] = []
	var front := BuildingFacade.new(Vector2.ZERO, wall, roof, runs) \
			.with_windows(windows, windows.keys() if tall else none) \
			.with_roof_units(units)
	if door >= 0:
		front.with_an_entrance(Rect2(door * TILE, -TILE, TILE, TILE))
	if shops:
		var openings: Array[Rect2] = []
		for col in range(0, cols - 1, 2):
			openings.append(Rect2(col * TILE, -TILE, 2.0 * TILE, TILE))
		front.with_shops(openings)
	return front

## A window's opening as large as the loop that burns in it, so the loop's corner is the opening's.
static func _opening_at(corner: Vector2) -> Rect2:
	return Rect2(corner, Vector2(TILE, TILE))

static func _corners(windows: Dictionary[Vector2i, Rect2]) -> Dictionary:
	var found := {}
	for cell in windows:
		found[cell] = windows[cell].position
	return found

static func _pieces(fire: BuildingFire, named: String) -> Array[BuildingFire.Piece]:
	return fire.pieces().filter(func(piece: BuildingFire.Piece) -> bool:
			return String(piece.loop()).begins_with(named))

## Where `piece` is put: the corner of its window, the hole in the roof, the corner of a door.
static func _place(piece: BuildingFire.Piece) -> Vector2:
	return piece.rect().position + BuildingFire.LOOPS[piece.loop()]

func _test_every_picture_is_on_the_page_and_a_loop_keeps_one_size(t: TestRunner) -> void:
	var pieces: Array[BuildingFire.Piece] = []
	for tall: bool in [false, true]:
		pieces.append_array(BuildingFire.new(_front(8, 3, 5, 4, true, tall)).pieces())
	var met := {}
	var pictures := {}
	for piece in pieces:
		met[piece.loop()] = true
		for step in BuildingFire.FRAMES:
			var name := piece.picture_at(step)
			pictures[name] = true
			t.check(AtlasTable.baked().group_of(StringName(name)) == EventPictures.ATLAS_GROUP,
					"%s is on the page the events are drawn from" % name)
			t.check(EventPictures.native_size(name) == piece.rect().size, "%s is as large as its loop" % name)
	t.check(met.size() == BuildingFire.LOOPS.size() - 1, "every loop but the smoke's is met (%s)" % [met.keys()])
	t.check(pictures.size() == met.size() * BuildingFire.FRAMES, "each loop has its %d pictures"
			% BuildingFire.FRAMES)
	for part in BuildingFire.new(_front(8, 3)).smoke():
		for step in BuildingFire.FRAMES * 2:
			t.check(EventPictures.native_size(part.picture_at(step)) == part.rect().size,
					"%s is as large as its loop" % part.picture_at(step))

## The clip the player said yes to (`clip-2.webp`): eight columns, three floors, a door in the fifth. What
## burns in each of its windows is written out here from that clip's own script.
func _test_the_front_of_the_clip_burns_as_in_the_clip(t: TestRunner) -> void:
	var fire := BuildingFire.new(_front(8, 3, 5, 4))
	var shown := {}
	for piece in _pieces(fire, "window"):
		var corner := _place(piece)
		shown[Vector2i(roundi(corner.x / TILE), roundi(-corner.y / TILE) - 1)] = String(piece.loop())
	var floors := {
		2: ["c", "c", "alight", "c", "a", "alight", "c", "c"],
		1: ["alight", "c", "a", "c", "b", "c", "alight", "c"],
	}
	for row: int in floors:
		for col in 8:
			var wanted: String = "window_" + floors[row][col]
			var cell := Vector2i(col, row)
			t.check(shown.get(cell, "") == wanted, "the window %s burns as in the clip, %s (%s)"
					% [cell, wanted, shown.get(cell, "")])
	var roof := _pieces(fire, "roof")
	t.check(roof.size() == 1 and _place(roof[0]) == Vector2(122.0, -130.0),
			"the roof burns just west of its middle")
	var door := _pieces(fire, "door")
	t.check(door.size() == 1 and _place(door[0]) == Vector2(4 * TILE, -36.0), "the door burns")

## On every front there is, every window burns, in its own place and in the windows' own style; the
## upper floors are drawn first and each floor from the east; no big flame burns in the last column,
## where the wind would carry it past the wall; and no window that burns only inside has another
## beside it or over it.
func _test_every_front_burns_in_every_window(t: TestRunner) -> void:
	var wrong: Array[String] = []
	var quiet := 0
	for cols in range(1, WIDEST + 1):
		for wall in range(1, HIGHEST + 1):
			for tall: bool in [false, true]:
				var front := _front(cols, wall, 4, 0 if wall > 1 else -1, false, tall)
				var fire := BuildingFire.new(front)
				var style := "window_tall_" if tall else "window_"
				var places := {}
				var last := Vector2(INF, -INF)
				for piece in _pieces(fire, "window"):
					var corner := _place(piece)
					var cell := Vector2i(roundi(corner.x / TILE), roundi(-corner.y / TILE) - 1)
					var kind := String(piece.loop()).trim_prefix(style)
					places[cell] = corner
					if not kind in ["a", "b", "c", "alight"]:
						wrong.append("%s of %dx%d is %s" % [cell, cols, wall, piece.loop()])
					if cell.x == cols - 1 and kind in ["a", "b"]:
						wrong.append("%s of %dx%d leans past the wall" % [cell, cols, wall])
					if corner.y < last.y or corner.y == last.y and corner.x >= last.x:
						wrong.append("%s of %dx%d is drawn out of order" % [cell, cols, wall])
					last = corner
					if kind == "alight":
						quiet += 1
						if _burns_inside(fire, corner + Vector2(TILE, 0.0)) \
								or _burns_inside(fire, corner - Vector2(0.0, TILE)):
							wrong.append("%s of %dx%d has a quiet neighbor" % [cell, cols, wall])
				if places != _corners(front.windows()):
					wrong.append("%dx%d does not burn in every window" % [cols, wall])
				if not _pieces(fire, "window").any(func(piece: BuildingFire.Piece) -> bool:
						return not String(piece.loop()).ends_with("alight")):
					wrong.append("%dx%d has no flame" % [cols, wall])
	t.check(wrong.is_empty(), "every front burns as it should (%s)" % [wrong.slice(0, 4)])
	t.check(quiet > 100, "and some windows burn only inside (%d)" % quiet)

static func _burns_inside(fire: BuildingFire, corner: Vector2) -> bool:
	return fire.pieces().any(func(piece: BuildingFire.Piece) -> bool:
			return String(piece.loop()).ends_with("alight") and _place(piece).is_equal_approx(corner))

## **No wall burns under a clean sky**: on every front two tiles wide or more, with its roof burning or
## without, dark smoke stands over the wall's head, and where there is no fire on the roof it stands
## over all of it but the ends.
func _test_every_wall_has_smoke_over_it(t: TestRunner) -> void:
	for cols in range(1, WIDEST + 1):
		for roof: int in [1, 4]:
			var fire := BuildingFire.new(_front(cols, 3, roof))
			t.check(not fire.smoke().is_empty(), "%d tiles under %d rows of roof smoke" % [cols, roof])
			var dark := _dark_over_the_wall(fire, -3 * TILE, cols)
			if cols > 1:
				t.check(dark >= LEAST_SMOKE, "%d tiles under %d rows of roof have dark smoke over %d px"
						% [cols, roof, roundi(dark)])
			var widest := cols * TILE + 16.0
			for part in fire.smoke():
				for corner in part.outline():
					t.check(corner.x >= 0.0 and corner.x <= widest,
							"the smoke of %d tiles stays over its wall (%s)" % [cols, corner])

## How many pixels of the wall's head lie under smoke that is not faded.
static func _dark_over_the_wall(fire: BuildingFire, head: float, cols: int) -> float:
	var dark := 0.0
	for x in range(0, roundi(cols * TILE)):
		for part in fire.smoke():
			var whole := true
			for share in part.shares():
				whole = whole and share >= 0.999
			if whole and Geometry2D.is_point_in_polygon(Vector2(x + 0.5, head), part.outline()):
				dark += 1.0
				break
	return dark

## **Every part of the smoke is drawn from one end of it to the other**: along its foot and along its top,
## its first corner and its last are where it has faded away. A part that begins or ends in full strength has
## lost its end, and shows as an upright cut where it meets the next; along the foot, since the smoke leans
## away from the cut as it rises. On every width, with the roof burning in its middle, beside equipment, or
## nowhere, so that a part is met at each place in the strip it can begin at.
func _test_every_part_of_the_smoke_fades_at_both_its_ends(t: TestRunner) -> void:
	var cut: Array[String] = []
	var most_parts := 0
	for cols in range(2, WIDEST + 1):
		var aside: Array[Vector2i] = []
		for col in range(floori(cols * 0.25), ceili(cols * 0.75)):
			aside.append(Vector2i(col, 1))
		for front: Array in [["no hole", _front(cols, 3, 1)], ["a hole", _front(cols, 3)],
				["a hole aside", _front(cols, 3, 4, -1, false, false, [], aside)]]:
			# The first and the last corner of each part along its foot and along its top, with what is left of
			# the smoke there. The parts of one front start at pictures of their own.
			var parts := {}
			var ends := {}
			for smoke in BuildingFire.new(front[1] as BuildingFacade).smoke():
				parts[smoke.picture_at(0)] = true
				for i in smoke.outline().size():
					var corner := smoke.outline()[i]
					if not is_equal_approx(corner.y, smoke.rect().position.y) \
							and not is_equal_approx(corner.y, smoke.rect().end.y):
						continue
					var edge: Array = ends.get_or_add([smoke.picture_at(0), roundi(corner.y)],
							[INF, 1.0, -INF, 1.0])
					if corner.x < edge[0]:
						edge[0] = corner.x
						edge[1] = smoke.shares()[i]
					if corner.x > edge[2]:
						edge[2] = corner.x
						edge[3] = smoke.shares()[i]
			most_parts = maxi(most_parts, parts.size())
			for edge: Array in ends.values():
				if edge[1] > FADED or edge[3] > FADED:
					cut.append("%d tiles with %s, from %d to %d (%.2f, %.2f)" % [cols, front[0], edge[0], edge[2], edge[1], edge[3]])
	t.check(cut.is_empty(), "no part of the smoke has lost an end (%d have, first %s)"
			% [cut.size(), cut.slice(0, 3)])
	t.check(most_parts == 5, "up to five parts stand over one wall (%d)" % most_parts)

## The hole in the roof never stands on equipment: it moves aside, and with no room left nothing burns
## on the roof. A roof of one row and a front of two tiles have none.
func _test_the_roof_burns_where_nothing_stands(t: TestRunner) -> void:
	var middle: Array[Vector2i] = [Vector2i(3, 1), Vector2i(4, 1)]
	var moved := _pieces(BuildingFire.new(_front(8, 3, 4, -1, false, false, [], middle)), "roof")
	t.check(moved.size() == 1, "a roof with a unit in its middle burns")
	if moved.size() == 1:
		var at := _place(moved[0]).x
		t.check(at + HOLE_EAST <= 3 * TILE or at - HOLE_WEST >= 5 * TILE,
				"beside the unit (%d)" % at)
	var full: Array[Vector2i] = []
	for col in range(0, 8):
		full.append(Vector2i(col, 1))
	for roof_case: Array in [["full", _front(8, 3, 4, -1, false, false, [], full)], ["shallow", _front(8, 3, 1)],
			["narrow", _front(2, 3)]]:
		t.check(_pieces(BuildingFire.new(roof_case[1] as BuildingFacade), "roof").is_empty(),
				"a roof that is %s does not burn" % roof_case[0])
	var behind: Array[Vector2i] = [Vector2i(3, 2)]
	t.check(_place(_pieces(BuildingFire.new(_front(8, 3, 4, -1, false, false, [], behind)), "roof")[0]).x
			== 122.0, "a unit farther back leaves the hole where it was")

## Where another building's roof covers part of a front, the fire is in what is left of it: no window, no
## hole and no foot of the smoke on a covered column.
func _test_a_covered_column_parts_the_fire(t: TestRunner) -> void:
	var open: Array[Vector2i] = [Vector2i(0, 3), Vector2i(6, 14)]
	var fire := BuildingFire.new(_front(14, 3, 4, 1, false, false, open))
	for piece in fire.pieces():
		var at := _place(piece).x
		t.check(at < 3 * TILE or at >= 6 * TILE, "%s burns where the front is drawn" % piece.loop())
	var roof := _pieces(fire, "roof")
	t.check(roof.size() == 1 and _place(roof[0]).x > 6 * TILE, "the roof burns over the wider part")
	var over := [false, false]
	for part in fire.smoke():
		var foot := INF
		for corner in part.outline():
			if corner.y > -3 * TILE:
				foot = minf(foot, corner.x)
		t.check(not is_finite(foot) or foot < 3 * TILE or foot >= 6 * TILE - 4.0,
				"the smoke has its foot where the front is drawn (%d)" % foot)
		if is_finite(foot):
			over[0 if foot < 3 * TILE else 1] = true
	t.check(over[0] and over[1], "and both parts of the front smoke")
	for piece in _pieces(fire, "window"):
		if _place(piece).x == 2 * TILE:
			t.check(String(piece.loop()) in ["window_c", "window_alight"],
					"the last window before the covered columns has no big flame")
	# Equipment on every column but the stretch's first leaves the hole no room inside it, and it does not
	# reach over the covered columns for some.
	var full: Array[Vector2i] = []
	for col in range(7, 14):
		full.append(Vector2i(col, 1))
	t.check(_pieces(BuildingFire.new(_front(14, 3, 4, 1, false, false, open, full)), "roof").is_empty(),
			"no hole reaches over the covered columns")

## Where a lower house's roof covers the lower floors of part of the front, the last window of each floor
## that shows beside it has no big flame, which the wind would carry over that roof, and the floors over it burn
## to the wall's end.
func _test_a_lower_roof_before_the_front_has_no_flame_over_it(t: TestRunner) -> void:
	const COLS := 12
	const ALL := 6
	var over_it := {}
	var beside := {}
	for from in range(1, COLS):
		var windows: Dictionary[Vector2i, Rect2] = {}
		for level in range(1, ALL):
			for col in (COLS if level >= 3 else from):
				windows[Vector2i(col, level)] = _opening_at(Vector2(col, -(level + 1)) * TILE)
		var open: Array[Vector2i] = [Vector2i(0, COLS)]
		var fire := BuildingFire.new(BuildingFacade.new(Vector2.ZERO, ALL, 4, open).with_windows(windows, [] as Array[Vector2i]))
		for piece in _pieces(fire, "window"):
			var corner := _place(piece)
			var cell := Vector2i(roundi(corner.x / TILE), roundi(-corner.y / TILE) - 1)
			if cell.x == from - 1:
				(beside if cell.y < 3 else over_it)[String(piece.loop())] = true
	t.check(not beside.is_empty() and beside.keys().all(func(loop: String) -> bool:
			return loop in ["window_c", "window_alight"]), "no big flame beside a lower roof (%s)" % [beside.keys()])
	t.check(over_it.has("window_a") and over_it.has("window_b"),
			"the same bay burns big on the floors that go on over it (%s)" % [over_it.keys()])

## **The fire asks the front where its pictures are and how far its wall goes, never how it is divided**: on
## a front of seven tiles whose three windows a floor stand 64 px apart with a blank tile of wall after the
## last, each burns where it stands and none in the last bay leans past the wall; the hole in the roof and
## the smoke are those of any wall seven tiles wide and four high, the blank tile's included; and a front of
## two such bays, four tiles, is wide enough for the hole.
func _test_a_front_of_wide_bays_burns_where_its_windows_are(t: TestRunner) -> void:
	for front: Array in [[7, 3], [4, 2]]:
		var cols: int = front[0]
		var bays: int = front[1]
		var windows: Dictionary[Vector2i, Rect2] = {}
		for bay in bays:
			windows[Vector2i(bay, 1)] = _opening_at(Vector2(bay * 64.0, -128.0))
		var open: Array[Vector2i] = [Vector2i(0, cols)]
		var fire := BuildingFire.new(BuildingFacade.new(Vector2.ZERO, 4, 4, open).with_windows(windows, [] as Array[Vector2i])
				.with_an_entrance(Rect2(80.0, -TILE, TILE, TILE)))
		var places: Array[Vector2] = []
		for piece in _pieces(fire, "window"):
			places.append(_place(piece))
			if _place(piece).x == (bays - 1) * 64.0:
				t.check(piece.loop() in [&"window_c", &"window_alight"], "the last bay of %d has no big flame" % bays)
		places.sort()
		var wanted: Array[Vector2] = []
		wanted.assign(_corners(windows).values())
		wanted.sort()
		t.check(places == wanted, "every window of %d bays burns where it stands (%s)" % [bays, places])
		var door := _pieces(fire, "door")
		t.check(door.size() == 1 and _place(door[0]) == Vector2(80.0, -36.0), "the door burns where it is drawn")
		var narrow := BuildingFire.new(_front(cols, 4))
		t.check(_pieces(fire, "roof").size() == 1
				and _place(_pieces(fire, "roof")[0]) == _place(_pieces(narrow, "roof")[0]),
				"the roof burns as over any wall of %d tiles" % cols)
		t.check(fire.smoke().map(func(part: BuildingFire.Smoke) -> Rect2: return part.rect())
				== narrow.smoke().map(func(part: BuildingFire.Smoke) -> Rect2: return part.rect()),
				"and so does the smoke over it")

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

## A front may have a tall window beside an ordinary one, and each burns in the loops of its own kind.
func _test_a_tall_window_burns_beside_an_ordinary_one(t: TestRunner) -> void:
	var windows: Dictionary[Vector2i, Rect2] = {Vector2i(0, 1): _opening_at(Vector2(0.0, -64.0)),
			Vector2i(1, 1): _opening_at(Vector2(TILE, -64.0))}
	var fire := BuildingFire.new(BuildingFacade.new(Vector2.ZERO, 4, 4, [Vector2i(0, 4)] as Array[Vector2i])
			.with_windows(windows, [Vector2i(1, 1)] as Array[Vector2i]))
	for piece in _pieces(fire, "window"):
		t.check(String(piece.loop()).begins_with("window_tall") == (_place(piece).x == TILE),
				"%s burns in its own kind of window" % piece.loop())
	t.check(_pieces(fire, "window").size() == 2, "and both burn")
