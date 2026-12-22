extends RefCounted
## `HerWay` and `RouteLine`: the sidewalk she walks for the next ten tiles. A way straight on is
## read off a street laid on a stand-in map; the route's line off a stand-in route that answers the
## ground, steps and ways set on it, so no city is built.

## A route that runs over the tiles set on it, each with the steps count and the way it goes on.
class _Route extends TutorialRoute:
	var _laid := {}
	var _counted := {}
	var _going := {}

	func _init() -> void:
		super(null, StreetNetwork.Segment.new(Lattices.game(), Vector2i(0, 0), true),
				[] as Array[StreetNetwork.Segment], [] as Array[Vector2i], Vector2i.ZERO, Rect2i(), null,
				[] as Array[StreetNetwork.Segment], Rect2i())

	## Lays the tiles of `rect` as the route's line at steps from `first` on, counted down the rect
	## when `step` runs along it, all at `first` where it does not (a box), going on `way`.
	func lay(rect: Rect2i, first: int, way: Vector2i, along: bool) -> void:
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				var tile := Vector2i(x, y)
				_laid[tile] = true
				_going[tile] = way
				_counted[tile] = first + ((x - rect.position.x if way.x != 0 else y - rect.position.y)
						if along else 0)

	## Overrides TutorialRoute.line_ground.
	func line_ground() -> Dictionary:
		return _laid

	## Overrides TutorialRoute.steps_along.
	func steps_along(tile: Vector2i) -> int:
		return _counted.get(tile, -1)

	## Overrides TutorialRoute.way_on.
	func way_on(tile: Vector2i) -> Vector2i:
		return _going.get(tile, Vector2i.ZERO)

func run(t: TestRunner) -> void:
	_test_straight_on_runs_down_the_middle_of_her_sidewalk_for_ten_tiles(t)
	_test_straight_on_stops_where_the_street_is_shut_or_ends(t)
	_test_straight_on_goes_through_a_junction_box_on_her_own_line(t)
	_test_the_way_answers_where_a_point_is_along_it(t)
	_test_a_way_covers_what_it_has_not_run_short_of(t)
	_test_the_routes_line_is_a_centre_per_step_and_a_corner_at_a_turn(t)
	_test_the_route_line_from_her_runs_ahead_and_not_from_off_the_route(t)
	_test_a_box_is_told_from_a_street_step_by_the_lattice(t)
	_test_she_is_on_the_route_within_the_widest_street_of_its_line(t)
	_test_her_way_is_cut_where_the_routes_line_turns_off_it(t)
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
	t.check(not way.is_the_routes(), "and it is not the route's line")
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

func _test_straight_on_goes_through_a_junction_box_on_her_own_line(t: TestRunner) -> void:
	var corner := Lattices.game().box_origin(Vector2i.ONE)
	var map := _street(corner)
	map.lay_a_street(Vector2i(corner.x, 2 * corner.y), 14, true)
	var in_the_box := map.tile_to_world(Vector2i(corner.x + 1, 2 * corner.y + 2))
	var way := HerWay.straight_on(map, in_the_box, Vector2.DOWN)
	_close(t, way.start().x, in_the_box.x, 0.01, "in a junction box, where no sidewalk is hers, her line is where she stands")
	_close(t, way.length(), float(HerWay.LOOK_TILES * Tuning.TILE_SIZE), 0.01, "and runs on its ten tiles")

func _test_the_way_answers_where_a_point_is_along_it(t: TestRunner) -> void:
	var way := HerWay.new(PackedVector2Array([Vector2(0.0, 0.0), Vector2(100.0, 0.0), Vector2(100.0, 100.0)]), true)
	t.check(way.is_the_routes(), "a way made as the route's says so")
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

func _route_with_a_turn() -> _Route:
	var route := _Route.new()
	route.lay(Rect2i(10, 0, 2, 10), 0, Vector2i.DOWN, true)
	route.lay(Rect2i(8, 10, 6, 6), 10, Vector2i.RIGHT, false)
	route.lay(Rect2i(14, 12, 10, 2), 11, Vector2i.RIGHT, true)
	return route

func _test_the_routes_line_is_a_centre_per_step_and_a_corner_at_a_turn(t: TestRunner) -> void:
	var line := RouteLine.new(_route_with_a_turn(), Lattices.game())
	t.check(not line.is_empty(), "a route with ground has a line")
	var from_the_top := line.from(Lattices.px_at(Vector2(11.0, 0.5)), 100000.0)
	t.check(from_the_top.size() > 10, "it runs from the first street")
	t.check(from_the_top[0].is_equal_approx(Lattices.px_at(Vector2(11.0, 0.5))),
			"down the middle of the street's two lanes")
	var corner := Lattices.px_at(Vector2(11.0, 13.0))
	t.check(from_the_top.has(corner), "with the corner the line turns at in the box, on the first street's line and level with the second's")
	t.check(from_the_top[from_the_top.size() - 1].is_equal_approx(Lattices.px_at(Vector2(23.5, 13.0))),
			"and on to the second street's end")
	t.check(not RouteLine.new(_Route.new(), Lattices.game()).is_empty() == false, "a route with no ground has no line")

func _test_the_route_line_from_her_runs_ahead_and_not_from_off_the_route(t: TestRunner) -> void:
	var line := RouteLine.new(_route_with_a_turn(), Lattices.game())
	var s := float(Tuning.TILE_SIZE)
	var ahead := line.from(Lattices.px_at(Vector2(11.0, 5.0)) + Vector2(20.0, 0.0), 3.0 * s)
	t.check(ahead.size() >= 2 and ahead[0].is_equal_approx(Lattices.px_at(Vector2(11.0, 5.0))),
			"from the point of the line nearest her")
	var length := 0.0
	for i in range(1, ahead.size()):
		length += ahead[i - 1].distance_to(ahead[i])
	_close(t, length, 3.0 * s, 0.01, "for the length asked")
	t.check(line.from(Vector2(40.0 * s, 40.0 * s), 3.0 * s).is_empty(), "and nothing from far off the route")

## **Her way is cut at the corner where the route's line turns off it**: the first piece of the line whose direction has a
## cosine under the one asked against her way's own ends it there, and a line that only changes side and goes on along
## the street, or keeps straight, leaves it whole.
func _test_her_way_is_cut_where_the_routes_line_turns_off_it(t: TestRunner) -> void:
	var corner := Lattices.game().box_origin(Vector2i.ONE)
	var map := _street(corner)
	var her := map.tile_to_world(Vector2i(corner.x, corner.y + 6))
	var straight := HerWay.straight_on(map, her, Vector2.DOWN)
	var turning := HerWay.new(PackedVector2Array([straight.start(), straight.start() + Vector2.DOWN * 96.0,
			straight.start() + Vector2.DOWN * 96.0 + Vector2.RIGHT * 160.0]), true)
	_close(t, straight.until_it_turns_off(turning, 0.7).length(), 96.0, 0.01,
			"a line that turns onto a crossing street ends her way at the corner")
	var changing_side := HerWay.new(PackedVector2Array([straight.start(),
			straight.start() + Vector2(128.0, 224.0)]), true)
	_close(t, straight.until_it_turns_off(changing_side, 0.7).length(), straight.length(), 0.01,
			"one that only changes side and goes on along the street leaves it whole")
	_close(t, straight.until_it_turns_off(changing_side, 0.9).length(), 0.0, 0.01,
			"unless the cosine asked is above the one it keeps")
	var keeping_on := HerWay.new(PackedVector2Array([straight.start(), straight.start() + Vector2.DOWN * 320.0]), true)
	_close(t, straight.until_it_turns_off(keeping_on, 0.7).length(), straight.length(), 0.01,
			"and a line that keeps straight on leaves it whole")

## **Which axis the street runs along is read off the way's direction in one place**: down the screen or across it by the
## larger component, and the unit step along it.
func _test_a_way_says_which_axis_its_street_runs_along(t: TestRunner) -> void:
	var down := HerWay.new(PackedVector2Array([Vector2(0.0, 0.0), Vector2(10.0, 100.0)]))
	t.check(down.step_along() == Vector2i(0, 1) and down.street_runs() == Vector2i.DOWN, "a way mostly down the screen runs down it")
	var up := HerWay.new(PackedVector2Array([Vector2(0.0, 100.0), Vector2(10.0, 0.0)]))
	t.check(up.step_along() == Vector2i(0, -1) and up.street_runs() == Vector2i.DOWN, "up the screen is the same street, the other step")
	var left := HerWay.new(PackedVector2Array([Vector2(100.0, 0.0), Vector2(0.0, 10.0)]))
	t.check(left.step_along() == Vector2i(-1, 0) and left.street_runs() == Vector2i.RIGHT, "a way mostly across the screen runs across it")
	var none := HerWay.new(PackedVector2Array([Vector2(5.0, 5.0), Vector2(5.0, 5.0)]))
	t.check(none.step_along() == Vector2i(0, 1) and none.street_runs() == Vector2i.DOWN, "a way with no direction runs down the screen, as its direction does")

## **She is on the route while she stands within the widest street's width of its line**: 288 px on the game's widths,
## where a street of six tiles of 32 is 192.
func _test_she_is_on_the_route_within_the_widest_street_of_its_line(t: TestRunner) -> void:
	var route := _Route.new()
	route.lay(Rect2i(0, 0, 2, 10), 0, Vector2i.DOWN, true)
	for pair: Array in [[Lattices.square_tiles(), 192.0], [Lattices.game(), 288.0]]:
		var lattice: StreetLattice = pair[0]
		var line := RouteLine.new(route, lattice)
		var off := lattice.up().sidewalk_middle_px(0) + float(pair[1])
		t.check(not line.from(Vector2(off - 1.0, 100.0), 64.0).is_empty() and line.from(Vector2(off + 1.0, 100.0), 64.0).is_empty(),
				"%.0f px from the line she is on the route and a px further she is not" % float(pair[1]))

## **A step is a junction box where it holds a whole box's tiles, as many as the lattice gives it**: on
## streets seven wide up the screen and six across it, with sidewalks of two, the line turns at a corner in
## the box; and on sidewalks nine tiles wide, whose steps hold more tiles than the game's end cell twice over,
## a street's step is still a step of the line.
func _test_a_box_is_told_from_a_street_step_by_the_lattice(t: TestRunner) -> void:
	var s := float(Tuning.TILE_SIZE)
	for lattice: StreetLattice in [Lattices.seven_up_six_across(8, 2), Lattices.of(12, 9, 2, 3)]:
		var walk := lattice.sidewalk()
		var box := lattice.box_size()
		var route := _Route.new()
		route.lay(Rect2i(0, 0, walk, 10), 0, Vector2i.DOWN, true)
		route.lay(Rect2i(Vector2i(0, 10), box), 10, Vector2i.RIGHT, false)
		route.lay(Rect2i(box.x, 10, 10, walk), 11, Vector2i.RIGHT, true)
		var line := RouteLine.new(route, lattice).from(Vector2(walk * 0.5, 0.5) * s, 100000.0)
		var corner := Vector2(walk * 0.5, 10.0 + walk * 0.5) * s
		t.check(line.has(corner), "sidewalks of %d: the line turns at its corner in the box: %s" % [walk, line])
		t.check(line.size() == 21, "sidewalks of %d: ten steps, the corner and ten steps (%d)"
				% [walk, line.size()])
