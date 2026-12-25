extends RefCounted
## `HerWay`: the sidewalk she walks for the next ten tiles. A way straight on is
## read off a street laid on a stand-in map, and where it ends on a route off a stand-in route, so no city is built.

func run(t: TestRunner) -> void:
	_test_straight_on_runs_down_the_middle_of_her_sidewalk_for_ten_tiles(t)
	_test_straight_on_stops_where_the_street_is_shut_or_ends(t)
	_test_straight_on_from_a_junction_box_lies_on_the_sidewalk_past_it(t)
	_test_her_way_ends_where_the_route_turns_off_it(t)
	_test_the_way_answers_where_a_point_is_along_it(t)
	_test_a_way_covers_what_it_has_not_run_short_of(t)
	_test_a_way_says_which_axis_its_street_runs_along(t)

func _close(t: TestRunner, actual: float, expected: float, epsilon: float, message: String) -> void:
	t.close_to(actual, expected, message, epsilon)

func _street(corner: Vector2i) -> FakeStreetMap:
	var map := FakeStreetMap.new()
	map.lay_a_street(corner + Vector2i(0, 6), 16, true)
	return map

func _test_straight_on_runs_down_the_middle_of_her_sidewalk_for_ten_tiles(t: TestRunner) -> void:
	var corner := Lattices.game().box_origin(Vector2i.ONE)
	var map := _street(corner)
	var her := map.tile_to_world(Vector2i(corner.x, corner.y + 10))
	var way := HerWay.straight_on(map, her, Vector2.DOWN)
	var middle := Lattices.up().start_px(1) + Lattices.up().sidewalk_middle_px(0)
	_close(t, way.start().x, middle, 0.01, "it runs down the middle of her two lanes, not along her tile")
	_close(t, way.start().y, her.y, 0.01, "and starts level with her")
	_close(t, way.length(), float(HerWay.LOOK_TILES * Tuning.TILE_SIZE), 0.01, "ten tiles long")
	var other_lane := HerWay.straight_on(map, map.tile_to_world(Vector2i(corner.x + 1, corner.y + 10)), Vector2.UP)
	_close(t, other_lane.start().x, middle, 0.01, "from her other lane the same line, whichever way she faces")
	_close(t, other_lane.direction_at(other_lane.start()).y, -1.0, 0.01, "running the way she faces")

func _test_straight_on_stops_where_the_street_is_shut_or_ends(t: TestRunner) -> void:
	var corner := Lattices.game().box_origin(Vector2i.ONE)
	var map := _street(corner)
	var her := map.tile_to_world(Vector2i(corner.x, corner.y + 10))
	map.close(Vector2i(corner.x, corner.y + 15))
	map.close(Vector2i(corner.x + 1, corner.y + 15))
	_close(t, HerWay.straight_on(map, her, Vector2.DOWN).length(), 4.5 * Tuning.TILE_SIZE, 16.0,
			"a closed tile ahead ends the way short of it")
	# A street of one block's side, so its last tiles are 32 px like the block's.
	var one_block := FakeStreetMap.new()
	one_block.lay_a_street(corner + Vector2i(0, 6), Lattices.game().block_size().y, true)
	var near_the_end := map.tile_to_world(Vector2i(corner.x, corner.y + Lattices.across().period() - 3))
	_close(t, HerWay.straight_on(one_block, near_the_end, Vector2.DOWN).length(),
			2.5 * Tuning.TILE_SIZE, 16.0, "so does the end of the street")

## **In a junction box her line is that of the sidewalk past it**, where she stands on the box's corner square and where she
## stands a lane off: the way that starts there lies where the sidewalk she walks onto does.
func _test_straight_on_from_a_junction_box_lies_on_the_sidewalk_past_it(t: TestRunner) -> void:
	var corner := Lattices.game().box_origin(Vector2i.ONE)
	var map := _street(corner)
	map.lay_a_street(Vector2i(corner.x, 2 * corner.y), 14, true)
	var middle := HerWay.straight_on(map, map.tile_to_world(Vector2i(corner.x, corner.y + 10)), Vector2.DOWN).start().x
	for lane: int in [0, 1]:
		var in_the_box := map.tile_to_world(Vector2i(corner.x + lane, 2 * corner.y + 2))
		var way := HerWay.straight_on(map, in_the_box, Vector2.DOWN)
		_close(t, way.start().x, middle, 0.01, "from lane %d of the box it runs down the middle of the sidewalk past it" % lane)
		_close(t, way.length(), float(HerWay.LOOK_TILES * Tuning.TILE_SIZE), 0.01, "and runs on its ten tiles")
	var first := HerWay.straight_on(map, map.tile_to_world(Vector2i(corner.x, 2 * corner.y + 2)), Vector2.DOWN).first_sidewalk(map)
	t.check(map.junction_box_at(map.world_to_tile(first)) == SeenThings.NO_BOX, "the first sidewalk along it is past the box")

## **On a route her way ends where the route's ground does**, and off the route it is whole.
func _test_her_way_ends_where_the_route_turns_off_it(t: TestRunner) -> void:
	var corner := Lattices.game().box_origin(Vector2i.ONE)
	var map := _street(corner)
	var her := map.tile_to_world(Vector2i(corner.x, corner.y + 6))
	var straight := HerWay.straight_on(map, her, Vector2.DOWN)
	var route := FakeLineRoute.new()
	route.lay(Rect2i(corner.x, corner.y + 4, 2, 6), 0, Vector2i.DOWN, true)
	_close(t, straight.as_far_as_on(route, map).length(), 3.5 * Tuning.TILE_SIZE, HerWay.STEP_PX,
			"it ends at the last tile of the route's ground")
	var elsewhere := FakeLineRoute.new()
	elsewhere.lay(Rect2i(corner.x + 20, corner.y, 2, 6), 0, Vector2i.DOWN, true)
	_close(t, straight.as_far_as_on(elsewhere, map).length(), straight.length(), 0.01, "off the route it is whole")

func _test_the_way_answers_where_a_point_is_along_it(t: TestRunner) -> void:
	var way := HerWay.new(PackedVector2Array([Vector2(0.0, 0.0), Vector2(100.0, 0.0), Vector2(100.0, 100.0)]))
	_close(t, way.length(), 200.0, 0.001, "the line's length is its pieces'")
	t.check(way.nearest_to(Vector2(40.0, 30.0)).is_equal_approx(Vector2(40.0, 0.0)), "the nearest point on the first piece")
	_close(t, way.distance_to(Vector2(40.0, 30.0)), 30.0, 0.001, "and how far off it is")
	t.check(way.direction_at(Vector2(40.0, 30.0)).is_equal_approx(Vector2.RIGHT), "its direction on the first piece")
	t.check(way.direction_at(Vector2(130.0, 60.0)).is_equal_approx(Vector2.DOWN), "and past the bend")

func _test_a_way_covers_what_it_has_not_run_short_of(t: TestRunner) -> void:
	var way := HerWay.new(PackedVector2Array([Vector2.ZERO, Vector2(100.0, 0.0)]))
	t.check(way.covers(Vector2(50.0, 20.0)), "a point beside the way is covered")
	t.check(way.covers(Vector2(110.0, 0.0)), "and one within a tile of its end")
	t.check(not way.covers(Vector2(300.0, 0.0)), "a point farther on than the way runs is not yet decided")

## **Which axis the street runs along is read off the way's direction in one place**: down the screen or across it by the
## larger component.
func _test_a_way_says_which_axis_its_street_runs_along(t: TestRunner) -> void:
	var down := HerWay.new(PackedVector2Array([Vector2(0.0, 0.0), Vector2(10.0, 100.0)]))
	t.check(down.street_runs() == Vector2i.DOWN, "a way mostly down the screen runs down it")
	var up := HerWay.new(PackedVector2Array([Vector2(0.0, 100.0), Vector2(10.0, 0.0)]))
	t.check(up.street_runs() == Vector2i.DOWN, "up the screen is the same street, the other step")
	var left := HerWay.new(PackedVector2Array([Vector2(100.0, 0.0), Vector2(0.0, 10.0)]))
	t.check(left.street_runs() == Vector2i.RIGHT, "a way mostly across the screen runs across it")
	var none := HerWay.new(PackedVector2Array([Vector2(5.0, 5.0), Vector2(5.0, 5.0)]))
	t.check(none.street_runs() == Vector2i.DOWN, "a way with no direction runs down the screen, as its direction does")
