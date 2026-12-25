extends RefCounted
## How a building draws its roof past its lot, over the sidewalk behind it (`Building.
## reach_over_the_sidewalk()`): the columns that reach, how far, with which lips, and that nothing but the
## picture reaches. The building is set up by hand and paints through a recording drawer
## (`tests/front_reads.gd`). Which columns the city has reach, and how far, is
## `tests/test_city_buildings.gd`'s; the shade on a reach is `tests/test_roof_shadows.gd`'s.

const UI := preload("res://tests/ui_screens.gd")
const FrontReads := preload("res://tests/front_reads.gd")

const N := Building.ROOF_EDGE_BIT_N
const W := Building.ROOF_EDGE_BIT_W
const E := Building.ROOF_EDGE_BIT_E
const TILE := Building.TILE
const COLUMNS := 6
const ROWS := 5
## A reach of the suite's own, so that no check rests on the game's.
const FAR := 11.0

func run(t: TestRunner) -> void:
	await _test_the_roof_runs_on_over_the_columns_that_reach(t)
	await _test_a_reach_that_ends_is_closed_at_its_side(t)
	await _test_a_taller_column_steps_up_from_the_reach_beside_it(t)
	await _test_a_station_reaches_over_its_hall_alone(t)
	await _test_only_the_picture_reaches(t)

func _building(t: TestRunner, reach: Array[float], extension: Array[int] = []) -> Building:
	var building := FrontReads.new_building()
	building.stand_on(Rect2i(), Vector2(COLUMNS, ROWS) * TILE, 0, GameEnums.BlockPurpose.RESIDENTIAL,
			2.0 * TILE)
	building.extend_roof_over(extension)
	building.reach_over_the_sidewalk(reach)
	t.add_child(building)
	return building

func _test_the_roof_runs_on_over_the_columns_that_reach(t: TestRunner) -> void:
	var building := _building(t, [FAR, FAR, FAR, FAR, FAR, FAR])
	await UI.frames(t)
	var front := FrontReads.look(building)
	var top := building.roof_tiles() - 1
	for col in COLUMNS:
		t.check(front.roof_reach_at(col) == FAR and front.roof_rows_at(col) == building.roof_tiles(),
				"column %d's roof runs on past its top cell, and has no row more" % col)
		t.check(front.reach_edges_at(col) & N != 0 and front.roof_edges_at(col, top) & N == 0,
				"its north lip is at the end of the reach and no longer on the cell (column %d)" % col)
		t.check(front.reach_edges_at(col) & (W | E) == front.roof_edges_at(col, top) & (W | E),
				"and its sides are closed where the cell's are (column %d)" % col)
	building.free()
	building = _building(t, [])
	await UI.frames(t)
	front = FrontReads.look(building)
	t.check(front.roof_reach_at(2) == 0.0 and front.roof_edges_at(2, top) & N != 0,
			"a roof handed no reach ends with its lot, its lip on its top cell")
	building.free()

func _test_a_reach_that_ends_is_closed_at_its_side(t: TestRunner) -> void:
	var building := _building(t, [0.0, 0.0, FAR, FAR, 0.0, 0.0])
	await UI.frames(t)
	var front := FrontReads.look(building)
	var top := building.roof_tiles() - 1
	t.check(front.reach_edges_at(2) == N | W and front.reach_edges_at(3) == N | E,
			"a reach that ends beside a column with none has a lip there and none between its own columns")
	t.check(front.roof_reach_at(1) == 0.0 and front.roof_edges_at(1, top) == N,
			"and the column beside it ends with its lot")
	building.free()

## Columns 0 and 1 are drawn up over the front of a building behind; column 2 reaches over the sidewalk
## beside that building, so the first row of the step starts at the end of the reach.
func _test_a_taller_column_steps_up_from_the_reach_beside_it(t: TestRunner) -> void:
	var building := _building(t, [0.0, 0.0, FAR, FAR, FAR, FAR], [2, 2, 0, 0, 0, 0])
	await UI.frames(t)
	var front := FrontReads.look(building)
	var first := building.roof_tiles()
	t.check(front.reach_edges_at(2) == N, "a reach against a taller column has no lip between the two")
	t.check(front.lip_height_at(1, first, Building.ROOF_EDGE_E) == TILE - FAR
			and front.lip_height_at(1, first + 1, Building.ROOF_EDGE_E) == TILE,
			"the taller column's side is drawn from the end of the reach up")
	building.free()

func _test_a_station_reaches_over_its_hall_alone(t: TestRunner) -> void:
	var building := _building(t, [FAR, FAR, FAR, FAR, FAR, FAR])
	building.dress_as_power_station(0, Vector2i(4, 2))
	await UI.frames(t)
	var front := FrontReads.look(building)
	t.check(front.roof_reach_at(3) == FAR and front.reach_edges_at(3) & E != 0,
			"the hall's roof reaches, closed where the yard begins")
	t.check(front.roof_reach_at(4) == 0.0 and front.roof_reach_at(5) == 0.0,
			"and nothing reaches past the yard, which has no roof")
	building.free()

func _test_only_the_picture_reaches(t: TestRunner) -> void:
	var building := _building(t, [])
	var before := _body(building)
	building.reach_over_the_sidewalk([FAR, FAR, FAR, FAR, FAR, FAR])
	await UI.frames(t)
	t.check(before.has_area() and _body(building) == before and building.lot_rect() == Rect2i()
			and building.wall_tiles() + building.roof_tiles() == ROWS,
			"a reach moves neither the body she walks against nor the lot (%s)" % _body(building))
	building.free()

## The rectangle of the building's body, in its own space.
func _body(building: Building) -> Rect2:
	for child in building.get_children():
		if child is CollisionShape2D:
			var shape := (child as CollisionShape2D).shape.get_rect()
			return Rect2(shape.position + (child as CollisionShape2D).position, shape.size)
	return Rect2()
