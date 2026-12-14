extends RefCounted
## Where a shadow on a roof lies: on the roof, on a lower one, in the station's yard or on the street,
## moved down by the height it falls. The roofs are the suite's, and so is what stands on them: a
## stand-in for the silhouettes answers every thing the same slanted shadow, 60px to the west and 60
## to the south of its foot and 20 wide. Coordinates are the world's, 32px to a tile.

const ShadeReads := preload("res://tests/shade_reads.gd")

const TILE := RoofShadows.TILE
const REACHES := 60.0

## A light that throws one shadow, whatever stands in it.
class OneShape extends RoofSilhouettes:
	func _init() -> void:
		var none: Array[StringName] = []
		super(null, none)

	## Overrides RoofSilhouettes.shadow_of.
	func shadow_of(_picture: StringName, _scale: float, _duct_links := -1) -> ShadeArea:
		var area := ShadeArea.new()
		area.lay(PackedVector2Array([Vector2(-10, 0), Vector2(10, 0), Vector2(10 - REACHES, REACHES),
				Vector2(-10 - REACHES, REACHES)]))
		return area

## A roof the suite stands, which counts how often it is asked what stands on it.
class StandIn extends RefCounted:
	var lot: Rect2i
	var wall_rows: int
	var feet: Array[Vector2] = []
	var extension: Array[int] = []
	var hall: Vector2i
	var piece_of := -1
	var asked := 0

	func _init(on: Rect2i, rows: int, standing: Array[Vector2] = []) -> void:
		lot = on
		wall_rows = rows
		feet = standing
		hall = Vector2i(0, on.size.x)

	func things() -> Array[RoofShadows.Thing]:
		asked += 1
		var all: Array[RoofShadows.Thing] = []
		for foot in feet:
			all.append(RoofShadows.Thing.new(&"a thing", 1.0, -1, foot))
		return all

	func as_roof() -> RoofShadows.Roof:
		return RoofShadows.Roof.new(lot, wall_rows, extension, hall, piece_of, things)

const EVERYWHERE := Rect2i(0, 0, 60, 60)

func run(t: TestRunner) -> void:
	_test_a_shadow_in_the_middle_lies_whole_on_its_roof(t)
	_test_the_part_past_an_edge_falls_by_the_walls_height(t)
	_test_two_things_darken_a_roof_once(t)
	_test_a_lower_roof_catches_the_fall_at_its_own_height(t)
	_test_a_taller_building_stops_a_shadow(t)
	_test_a_shadow_runs_on_over_a_covered_front(t)
	_test_a_taller_building_shades_one_tile_of_a_lower_roof(t)
	_test_pieces_of_one_roof_have_no_step_between_them(t)
	_test_the_station_yard_catches_the_fall_inside_its_lot(t)
	_test_a_roof_is_worked_out_once_until_it_is_forgotten(t)

func _over(roofs: Array[StandIn]) -> RoofShadows:
	var shadows := RoofShadows.new(OneShape.new())
	for roof in roofs:
		shadows.add(roof.as_roof())
	return shadows

## The whole shadow's ground, in px².
const WHOLE := 20.0 * REACHES

func _test_a_shadow_in_the_middle_lies_whole_on_its_roof(t: TestRunner) -> void:
	var roof := StandIn.new(Rect2i(10, 10, 8, 10), 2, [Vector2(450, 400)])
	var shadows := _over([roof])
	var on := shadows.on_roof(roof.lot)
	t.check(absf(ShadeReads.drawn(on) - WHOLE) < 1.0
			and ShadeReads.times_shaded(on, Vector2(420.3, 430.1)) == 1,
			"a shadow that reaches no edge lies whole on its roof")
	t.check(shadows.on_street(EVERYWHERE).is_empty(), "and none of it on the street")

func _test_the_part_past_an_edge_falls_by_the_walls_height(t: TestRunner) -> void:
	for wall: int in [1, 3]:
		# The roof's west edge is x 320, its south edge the lot's less the wall.
		var edge := (20 - wall) * TILE
		var west := StandIn.new(Rect2i(10, 10, 8, 10), wall, [Vector2(350, 400)])
		var shadows := _over([west])
		var on := shadows.on_roof(west.lot)
		var fell := shadows.on_street(EVERYWHERE)
		t.check(absf(ShadeReads.drawn(on) + ShadeReads.drawn(fell) - WHOLE) < 1.0
				and is_equal_approx(on.bounds().position.x, 320.0)
				and is_equal_approx(fell.bounds().end.x, 320.0),
				"a shadow past the west edge is cut there, nothing lost (%s, %s)" % [on.bounds(), fell.bounds()])
		t.check(ShadeReads.times_shaded(fell, Vector2(300.3, 450.2 + wall * TILE)) == 1
				and ShadeReads.times_shaded(fell, Vector2(300.3, 450.2)) == 0,
				"and the part past it lies lower by the %d rows of wall" % wall)
		var south := StandIn.new(Rect2i(10, 10, 8, 10), wall, [Vector2(450, edge - 20.0)])
		shadows = _over([south])
		fell = shadows.on_street(EVERYWHERE)
		t.check(is_equal_approx(shadows.on_roof(south.lot).bounds().end.y, edge)
				and is_equal_approx(fell.bounds().position.y, 20 * TILE)
				and is_equal_approx(fell.bounds().end.y, 20 * TILE + REACHES - 20.0),
				"a shadow past the south edge passes the wall and starts at its foot (%s)" % fell.bounds())
	t.check(_answers_tile_by_tile(), "the street is answered for the tiles asked about alone")

## Whether the street's shade asked for tile by tile is the street's shade asked for whole.
func _answers_tile_by_tile() -> bool:
	var roof := StandIn.new(Rect2i(10, 10, 8, 10), 2, [Vector2(350, 400)])
	var shadows := _over([roof])
	var all := 0.0
	for x in range(6, 12):
		for y in range(10, 20):
			var here := shadows.on_street(Rect2i(x, y, 1, 1))
			if not here.is_empty() and not Rect2(x * TILE, y * TILE, TILE, TILE).grow(0.1).encloses(here.bounds()):
				return false
			all += ShadeReads.drawn(here)
	return absf(all - ShadeReads.drawn(shadows.on_street(EVERYWHERE))) < 2.0

func _test_two_things_darken_a_roof_once(t: TestRunner) -> void:
	var roof := StandIn.new(Rect2i(10, 10, 8, 10), 2, [Vector2(450, 400), Vector2(440, 410),
			Vector2(340, 400), Vector2(335, 405)])
	var shadows := _over([roof])
	t.check(ShadeReads.times_shaded(shadows.on_roof(roof.lot), Vector2(415.3, 435.2)) == 1,
			"a spot of the roof under two things' shadows is shaded once")
	t.check(ShadeReads.times_shaded(shadows.on_street(EVERYWHERE), Vector2(300.3, 442.2 + 64.0)) == 1,
			"and so is a spot of the street")

func _test_a_lower_roof_catches_the_fall_at_its_own_height(t: TestRunner) -> void:
	# The low roof stands against the tall one's west side, its roof from y 384 to 608.
	var tall := StandIn.new(Rect2i(10, 10, 8, 10), 4, [Vector2(350, 400)])
	var low := StandIn.new(Rect2i(4, 12, 6, 8), 1)
	var shadows := _over([tall, low])
	var caught := shadows.on_roof(low.lot)
	t.check(ShadeReads.times_shaded(caught, Vector2(285.3, 455.2 + 3 * TILE)) == 1,
			"a lower roof beside the edge catches the part past it, lower by the three rows between them")
	t.check(shadows.on_street(EVERYWHERE).is_empty(), "and nothing of it reaches the street")
	var level := StandIn.new(low.lot, 4)
	shadows = _over([tall, level])
	t.check(ShadeReads.times_shaded(shadows.on_roof(level.lot), Vector2(285.3, 455.2)) == 1,
			"a roof as high as this one catches it where it is")

func _test_a_taller_building_stops_a_shadow(t: TestRunner) -> void:
	var low := StandIn.new(Rect2i(10, 10, 8, 10), 1, [Vector2(350, 400)])
	var tall := StandIn.new(Rect2i(4, 10, 6, 10), 3)
	var shadows := _over([low, tall])
	t.check(not shadows.on_roof(low.lot).is_empty() and shadows.on_roof(tall.lot).is_empty()
			and shadows.on_street(EVERYWHERE).is_empty(),
			"a taller building beside the edge stops the shadow: none on its roof and none on the street")

## The next building south is drawn up over this one's front (its roof's extension), so no wall
## shows between the two roofs.
func _test_a_shadow_runs_on_over_a_covered_front(t: TestRunner) -> void:
	# Asked past the first row, which a taller building to the north shades anyway.
	for rows: int in [2, 1]:
		var north := StandIn.new(Rect2i(10, 10, 8, 10), 2, [Vector2(450, 18 * TILE - 20.0)])
		var south := StandIn.new(Rect2i(10, 20, 8, 10), rows)
		south.extension.assign([2, 2, 2, 2, 2, 2, 2, 2])
		var shadows := _over([north, south])
		t.check(ShadeReads.times_shaded(shadows.on_roof(south.lot), Vector2(395.3, 18 * TILE + 35.2)) == 1
				and shadows.on_street(EVERYWHERE).is_empty(),
				"where the next roof south covers the front, the shadow runs on across it")
		t.check(is_equal_approx(shadows.on_roof(north.lot).bounds().end.y, 18 * TILE),
				"and this roof keeps its own part")
	var below := StandIn.new(Rect2i(10, 10, 8, 10), 2, [Vector2(450, 18 * TILE - 20.0)])
	var higher := StandIn.new(Rect2i(10, 20, 8, 10), 3)
	higher.extension.assign([2, 2, 2, 2, 2, 2, 2, 2])
	var stopped := _over([below, higher])
	t.check(stopped.on_roof(higher.lot).is_empty() and stopped.on_street(EVERYWHERE).is_empty(),
			"and a higher roof there stops it")

func _test_a_taller_building_shades_one_tile_of_a_lower_roof(t: TestRunner) -> void:
	# The low roof spans tiles 10 to 17 across and 10 to 18 down; the tall one stands against its
	# east side from row 12 on.
	var low := StandIn.new(Rect2i(10, 10, 8, 10), 1)
	var east := StandIn.new(Rect2i(18, 12, 6, 12), 4)
	var shade := _over([low, east]).on_roof(low.lot)
	t.check(shade.bounds() == Rect2(17 * TILE, 13 * TILE, TILE, 6 * TILE),
			"a taller building to the east shades the one column beside it, from a row below its corner (%s)"
			% shade.bounds())
	# Against the north edge, over columns 10 to 13, where the low roof is drawn up over its front.
	var north := StandIn.new(Rect2i(10, 4, 4, 6), 4)
	low.extension.assign([1, 1, 1, 1, 0, 0, 0, 0])
	shade = _over([low, north]).on_roof(low.lot)
	t.check(is_equal_approx(ShadeReads.drawn(shade), 3.5 * TILE * TILE)
			and ShadeReads.times_shaded(shade, Vector2(13 * TILE + 5.3, 9 * TILE + 5.1)) == 1
			and ShadeReads.times_shaded(shade, Vector2(14 * TILE - 5.3, 10 * TILE - 5.1)) == 0,
			"one to the north shades the row below it, its last tile cut on the diagonal")
	var level := StandIn.new(east.lot, 1)
	t.check(_over([low, level]).on_roof(low.lot).is_empty(),
			"and a building no taller shades nothing")

func _test_pieces_of_one_roof_have_no_step_between_them(t: TestRunner) -> void:
	var west := StandIn.new(Rect2i(4, 10, 6, 10), 1)
	var east := StandIn.new(Rect2i(10, 10, 8, 10), 3, [Vector2(350, 400)])
	west.piece_of = 5
	east.piece_of = 5
	var shadows := _over([west, east])
	var on := shadows.on_roof(west.lot)
	t.check(is_equal_approx(on.bounds().end.x, 320.0) and is_equal_approx(on.bounds().end.y, 460.0)
			and ShadeReads.times_shaded(on, Vector2(305.3, 415.2)) == 0,
			"a shadow crosses from one piece of a roof to the next where it is, and no step shades it (%s)"
			% on.bounds())

func _test_the_station_yard_catches_the_fall_inside_its_lot(t: TestRunner) -> void:
	# The hall is the lot's east half; its yard lies to the west, in the lot.
	var station := StandIn.new(Rect2i(10, 10, 12, 10), 3, [Vector2(16 * TILE + 30.0, 400)])
	station.hall = Vector2i(6, 12)
	var shadows := _over([station])
	var yard := shadows.on_yard(station.lot)
	t.check(ShadeReads.times_shaded(yard, Vector2(16 * TILE - 20.3, 450.2 + 3 * TILE)) == 1
			and Rect2(10 * TILE, 10 * TILE, 6 * TILE, 10 * TILE).encloses(yard.bounds()),
			"what passes the hall's edge lies in the yard, lower by the hall's wall (%s)" % yard.bounds())
	t.check(shadows.on_street(EVERYWHERE).is_empty(), "and the street has none of it")

func _test_a_roof_is_worked_out_once_until_it_is_forgotten(t: TestRunner) -> void:
	var roof := StandIn.new(Rect2i(10, 10, 8, 10), 2, [Vector2(350, 400)])
	var shadows := _over([roof])
	t.check(roof.asked == 0, "a roof nobody asked about is not worked out")
	for i in 3:
		shadows.on_roof(roof.lot)
		shadows.on_street(EVERYWHERE)
	t.check(roof.asked == 1, "a roof asked about six times is worked out once (%d)" % roof.asked)
	roof.feet.clear()
	shadows.forget()
	t.check(shadows.on_roof(roof.lot).is_empty() and shadows.on_street(EVERYWHERE).is_empty(),
			"a thing taken off its roof takes its shadow with it, on the roof and on the street")
