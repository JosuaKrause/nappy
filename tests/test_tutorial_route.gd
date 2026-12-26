extends RefCounted
## `TutorialRoute`'s questions about a route laid by hand on a map of nothing but streets
## (`StreetMap`), its park painted in by hand: which side streets open onto it past its first
## block, which ground the day's other branches may not use, where it ends at the park, and on a
## longer one the lessons' streets and the line she walks. What the seals make of a route is
## `tests/test_seals.gd`'s, on day 1's whole plan.
##
## **Every case is on a hand-laid map of streets**, the ground laid on a full street map by the
## generator's own seam (`CityMap.lay_tutorial()`); the generator's second opinion of a generated
## city's ground is `tests/test_generator.gd`'s.

## The route: the doorstep's street runs west from junction (2, 2), the first lesson street south
## to (2, 3), the second east to (3, 3); the park is the block south-east of the far junction, which
## is the park's near corner, and the park street goes on south along the park's west side.
const FIRST := Vector2i(2, 2)
const TURN := Vector2i(2, 3)
const FAR := Vector2i(3, 3)

## The park's ground: the block south-east of the far junction.
static func _park() -> Rect2i:
	return Lattices.game().block_rect(FAR)

func run(t: TestRunner) -> void:
	var map := _street_map()
	var route := _route(map)
	_test_the_side_streets_past_the_first_block(t, map, route)
	_test_the_kept_ground(t, map, route)
	_test_the_bend_is_past_the_crossing_street(t, map, route)
	_test_the_park_among_the_blocks_she_settled_in(t, route)
	_test_a_zone_block_of_the_park(t)
	_test_the_junctions_are_a_copy_of_the_chain(t, route)
	_test_the_route_ends_where_it_touches_the_park(t, map, route)
	_test_the_park_streets_units_are_apart_from_the_routes(t, map, route)
	_test_steps_along_never_falls_and_is_flat_across_a_street_and_in_a_box(t, map, route)
	_test_steps_along_is_below_zero_exactly_where_the_route_is_not(t, map, route)
	_test_way_on_leads_toward_the_park_along_the_route(t, map, route)
	_test_the_last_box_and_the_end_cell_step_toward_the_park(t, map, route)
	_test_a_step_across_needs_a_shared_edge(t)
	_test_an_end_cell_beside_the_last_box_is_stepped_out_to_across_it(t)
	_test_ground_is_what_the_route_runs_over(t, map, route)
	_test_her_front_step_is_ground_the_route_starts_on(t)
	_test_beside_the_park_is_the_park_and_a_street_round_it(t, map, route)
	_test_the_lessons_stand_on_the_streets_the_layout_names(t, map)
	_test_the_quiet_ground_is_lesson_three_s_street_and_the_box_at_each_end(t, map)
	_test_she_is_coming_to_lesson_threes_street_from_her_front_step_on_her_way_out(t, map)
	_test_she_has_turned_onto_lesson_threes_street_once_she_walks_down_it(t, map)
	_test_the_line_crosses_every_lesson_street_where_she_comes_onto_it(t, map)
	_test_the_way_toward_her_is_on_the_sidewalk_nearer_her(t, map)
	_test_the_ground_the_cars_come_in_on(t, map)
	_test_a_route_of_five_lesson_streets_takes_the_layout_by_index(t, map)
	_test_the_route_is_read_from_the_laid_ground(t)
	_test_the_second_walks_route_is_read_from_the_laid_ground(t)
	_test_the_second_walks_line_passes_the_first_park_on_the_far_side(t)
	_test_the_second_walks_line_changes_side_across_the_street_its_crew_shuts(t)
	_test_a_named_mouth_is_the_street_straight_on_at_its_junction(t)
	_test_the_second_walk_remembers_the_first_park_and_its_junction(t)
	_test_the_places_a_route_walked_again_counts(t)
	_test_the_line_turns_round_the_corners_its_sidewalks_meet_at(t)
	_test_a_map_without_the_ground_or_its_streets_has_no_route(t)

func _arm(map: CityMap, junction: Vector2i, toward: Vector2i) -> StreetNetwork.Segment:
	for segment in map.street_network().at_junction(junction):
		if segment.other_end(junction) == toward:
			return segment
	return null

## A full street map with the parks the cases use drawn in as calm ground, the one thing the street
## map has not: the first route's, and the block the longer route's park street runs along.
func _street_map() -> CityMap:
	var map := StreetMap.full()
	map.fill_rect(_park(), GameEnums.TileType.PARK)
	map.fill_rect(Lattices.game().block_rect(Vector2i(4, 4)), GameEnums.TileType.PARK)
	return map

func _route(map: CityMap) -> TutorialRoute:
	var streets: Array[StreetNetwork.Segment] = [_arm(map, FIRST, TURN), _arm(map, TURN, FAR)]
	var junctions: Array[Vector2i] = [FIRST, TURN, FAR]
	return TutorialRoute.new(map, _arm(map, FIRST, FIRST + Vector2i.LEFT), streets, junctions,
			FAR, _park(), _arm(map, FAR, FAR + Vector2i.DOWN))

## Every street meeting the route at a junction past the first, or the park street at its far
## junction, that is neither a lesson street nor the park street, once per end on the route, with the
## end that opens onto it; none at the first junction, where she may turn off.
func _test_the_side_streets_past_the_first_block(t: TestRunner, map: CityMap,
		route: TutorialRoute) -> void:
	var wanted := {
		_arm(map, TURN, TURN + Vector2i.LEFT).key(): TURN,
		_arm(map, TURN, TURN + Vector2i.DOWN).key(): TURN,
		_arm(map, FAR, FAR + Vector2i.UP).key(): FAR,
		_arm(map, FAR, FAR + Vector2i.RIGHT).key(): FAR,
		_arm(map, FAR + Vector2i.DOWN, FAR + Vector2i.DOWN + Vector2i.LEFT).key():
				FAR + Vector2i.DOWN,
		_arm(map, FAR + Vector2i.DOWN, FAR + Vector2i.DOWN + Vector2i.RIGHT).key():
				FAR + Vector2i.DOWN,
		_arm(map, FAR + Vector2i.DOWN, FAR + Vector2i.DOWN * 2).key(): FAR + Vector2i.DOWN,
	}
	var found := {}
	for mouth in route.side_street_mouths():
		var segment: StreetNetwork.Segment = mouth[0]
		var at_a: bool = mouth[1]
		found[segment.key()] = segment.a if at_a else segment.b
	t.check(found == wanted,
			"the side streets past the first block are %s, each at its end on the route (got %s)"
			% [wanted, found])

## The route comes down to its turn and goes right. The bend's corners are the two past the crossing street, the
## sidewalks ahead are the near ends of the street straight on, and the way on is true in the box and on the street taken.
func _test_the_bend_is_past_the_crossing_street(t: TestRunner, map: CityMap, route: TutorialRoute) -> void:
	var bend := route.bend()
	var lattice := map.lattice()
	t.check(bend != null and bend.came_by() == Vector2i.DOWN and bend.way_on() == Vector2i.RIGHT,
			"she comes down and the route goes right")
	var straight_on := _arm(map, TURN, TURN + Vector2i.DOWN)
	for side in 2:
		t.check(bend.corner_at(lattice.corner_rect(TURN, Vector2i(side, 1)).position) == side,
				"the far corner on side %d is the bend's" % side)
		t.check(bend.corner_at(lattice.corner_rect(TURN, Vector2i(side, 0)).position) == -1,
				"the corner before the crossing street on side %d is not" % side)
		var ahead := bend.sidewalks_ahead()[side]
		t.check(straight_on.tile_rect().encloses(ahead)
				and ahead.position == lattice.corner_rect(TURN, Vector2i(side, 1)).position + Vector2i(0, lattice.sidewalk()),
				"the sidewalk ahead on side %d begins at that corner" % side)
	t.check(bend.has_the_way_on_from(_arm(map, TURN, FAR).tile_rect().get_center())
			and not bend.has_the_way_on_from(straight_on.tile_rect().get_center()),
			"the way on is walked on the street taken and not on the one straight on")
	t.check(bend.is_past(_arm(map, TURN, FAR).tile_rect().get_center())
			and bend.is_past(lattice.box_rect(FAR).get_center()) and bend.is_past(_park().get_center()),
			"the street taken, the junction after it and the park are past the turn")
	t.check(not bend.is_past(lattice.box_rect(TURN).get_center())
			and not bend.is_past(straight_on.tile_rect().get_center())
			and not bend.is_past(_arm(map, FIRST, TURN).tile_rect().get_center()),
			"the junction of the turn, the street straight on and the street she comes by are not")
	var straight: Array[StreetNetwork.Segment] = [_arm(map, FIRST, TURN)]
	var ends: Array[Vector2i] = [FIRST, TURN]
	t.check(TutorialRoute.new(map, _arm(map, FIRST, FIRST + Vector2i.LEFT), straight, ends, FAR, _park()).bend() == null,
			"a route that never turns has no bend")

## The other branches keep off the lesson streets, every junction box past the first, the park street
## and its far box, the half of each side street nearest the route and the park; the first junction
## box and a side street's far half stay theirs.
func _test_the_kept_ground(t: TestRunner, map: CityMap, route: TutorialRoute) -> void:
	var kept := route.kept_ground()
	for segment: StreetNetwork.Segment in [_arm(map, FIRST, TURN), _arm(map, TURN, FAR)]:
		t.check(_all_in(map, segment.tile_rect(), kept),
				"a lesson street %s is kept" % segment.key())
	t.check(_all_in(map, _box(FAR), kept) and _all_in(map, _box(TURN), kept),
			"the junction boxes past the first are kept")
	t.check(_none_in(map, _box(FIRST), kept), "the first junction box is not kept")
	t.check(route.runs_over(_box(FIRST).position),
			"the route walks the first junction box all the same")
	t.check(_all_in(map, _park(), kept), "the park is kept")
	var park_street := _arm(map, FAR, FAR + Vector2i.DOWN)
	t.check(_all_in(map, park_street.tile_rect(), kept)
			and _all_in(map, _box(FAR + Vector2i.DOWN), kept),
			"the park street and its far box are kept, though they are no part of the route")
	for mouth in route.side_street_mouths():
		var segment: StreetNetwork.Segment = mouth[0]
		var at_a: bool = mouth[1]
		t.check(_all_in(map, segment.mouth_rect(at_a), kept),
				"side street %s is kept at its mouth on the route" % segment.key())
		t.check(_none_in(map, segment.mouth_rect(not at_a), kept),
				"side street %s is not kept at its far end" % segment.key())

## The units of the hand-laid route in the order she walks them, each with the step along it toward
## the park and whether it is a street (a step a tile) or a box: the doorstep's street, the first
## box, the first lesson street, the box at its far end, the second, and the last box.
func _units(map: CityMap) -> Array[Array]:
	var home := _arm(map, FIRST, FIRST + Vector2i.LEFT).tile_rect()
	return [[home, Vector2i.RIGHT, true], [_box(FIRST), Vector2i.DOWN, false],
			[_arm(map, FIRST, TURN).tile_rect(), Vector2i.DOWN, true], [_box(TURN), Vector2i.RIGHT, false],
			[_arm(map, TURN, FAR).tile_rect(), Vector2i.RIGHT, true], [_box(FAR), Vector2i.ZERO, false]]

## **The steps along never fall on the walk from the door to the park**: from the far end of the
## doorstep's street it starts at nought, rises by one a tile along a street, is one value across a
## street's whole width and inside a box, and a box is one step. Fails where a unit is out of order or
## counted the wrong way, which would tell the wrong-way bubble she walks the route backwards.
func _test_steps_along_never_falls_and_is_flat_across_a_street_and_in_a_box(t: TestRunner,
		map: CityMap, route: TutorialRoute) -> void:
	var expected := 0
	var flat := true
	var rising := true
	var asked := 0
	for unit in _units(map):
		var rect: Rect2i = unit[0]
		var step: Vector2i = unit[1]
		var is_street: bool = unit[2]
		var along := rect.size.x if step.x != 0 else rect.size.y
		if not is_street:
			along = 1
		for k in along:
			var seen := {}
			for tile in map.rect_tiles(rect):
				var offset := (tile.x - rect.position.x) if step.x != 0 else (tile.y - rect.position.y)
				if is_street and offset != k:
					continue
				if not is_street:
					offset = 0
				seen[route.steps_along(tile)] = true
				asked += 1
			flat = flat and seen.size() == 1
			rising = rising and seen.has(expected)
			expected += 1
	t.check(asked > 100, "there were tiles of the route to ask (%d)" % asked)
	t.check(flat, "every tile across a street's width, and every tile of a box, has one steps value")
	t.check(rising, "the steps value starts at nought and rises by one a tile along a street and one a box")
	var end_cell := _box(FAR).position + Vector2i(Lattices.up().road_end(), Lattices.across().width())
	t.check(route.steps_along(end_cell) == expected,
			"the end cell is no step behind the last box")

## **Below zero exactly where the route is not**, over every tile of the map, with a guard that both
## kinds of tile were asked.
func _test_steps_along_is_below_zero_exactly_where_the_route_is_not(t: TestRunner, map: CityMap,
		route: TutorialRoute) -> void:
	var on := 0
	var off := 0
	var agrees := true
	for tile in map.rect_tiles(Rect2i(Vector2i.ZERO, map.size_in_tiles())):
		var steps := route.steps_along(tile)
		agrees = agrees and (steps >= 0) == route.runs_over(tile)
		if steps >= 0:
			on += 1
		else:
			off += 1
	t.check(agrees and on > 0 and off > 0,
			"steps_along is at least nought exactly where runs_over is true (%d on, %d off the route)" % [on, off])

## **The way on leads along the route toward the park**: the first junction on the doorstep's street,
## the far junction on a lesson street, the route's next street in a box, none in the last box, the end
## cell or off the route; and one step on from any route tile with a step is a route tile that is no
## step behind.
func _test_way_on_leads_toward_the_park_along_the_route(t: TestRunner, map: CityMap,
		route: TutorialRoute) -> void:
	var as_laid := true
	for unit in _units(map):
		for tile in map.rect_tiles(unit[0]):
			as_laid = as_laid and route.way_on(tile) == unit[1]
	t.check(as_laid, "the way on is the step toward the park in every unit of the route")
	t.check(route.way_on(Vector2i(0, 0)) == Vector2i.ZERO
			and route.way_on(_box(FAR).position + Vector2i(4, 6)) == Vector2i.ZERO,
			"off the route and in the end cell there is none")
	var onward := true
	var asked := 0
	for tile: Vector2i in route.ground():
		var step := route.way_on(tile)
		if step == Vector2i.ZERO:
			continue
		asked += 1
		onward = onward and route.runs_over(tile + step) \
				and route.steps_along(tile + step) >= route.steps_along(tile)
	t.check(asked > 100 and onward, "one step on is a route tile and no step behind (%d asked)" % asked)

## **From every tile of the last box the steps followed lead into the park without leaving the route** (`way_to_park()`;
## `way_on()` has none there, which the route's line reads): the step out where her tile lies in the end cell's span
## along the box's edge, the step across toward that span where it does not (the box is one place, the one step for all
## its tiles is not the route's next step); the end cell's step goes into the park; everywhere else `way_to_park()` is
## `way_on()`, and off the route none.
func _test_the_last_box_and_the_end_cell_step_toward_the_park(t: TestRunner, map: CityMap,
		route: TutorialRoute) -> void:
	var box := _box(FAR)
	var arrive := true
	var left_the_route := 0
	var steps: Dictionary = {}
	for tile in map.rect_tiles(box):
		t.check(route.way_on(tile) == Vector2i.ZERO and route.way_to_park(tile) != Vector2i.ZERO,
				"the last box tile %s has no way on and a step toward the park" % [tile])
		steps[route.way_to_park(tile)] = true
		var at := tile
		var walked := 0
		while not route.has_in_its_park(at) and walked < 30:
			at += route.way_to_park(at)
			walked += 1
			if not route.runs_over(at) and not route.has_in_its_park(at):
				left_the_route += 1
				break
		arrive = arrive and route.has_in_its_park(at)
	t.check(arrive and left_the_route == 0,
			"followed from every tile of the last box, the steps arrive in the park without leaving the route (%d left it)" % left_the_route)
	t.check(steps.size() > 1, "the box does not give one step to all its tiles (%s)" % [steps.keys()])
	var out := Vector2i.ZERO
	var across := Vector2i.ZERO
	for tile in map.rect_tiles(box):
		var step := route.way_to_park(tile)
		if map.rect_tiles(box).has(tile + step):
			across = step
		else:
			out = step
	t.check(out != Vector2i.ZERO and across != Vector2i.ZERO and out.x * across.x + out.y * across.y == 0,
			"a tile level with the end cell steps out and the others step across, at right angles (out %s, across %s)" % [out, across])
	var end := Rect2i()
	for key: Variant in route.ground().keys():
		var tile: Vector2i = key
		if route.steps_along(tile) == route.steps_along(box.position) + 1:
			end = Rect2i(tile, Vector2i.ONE) if not end.has_area() else end.merge(Rect2i(tile, Vector2i.ONE))
	var into := route.way_to_park(end.position)
	var enters := false
	for tile in map.rect_tiles(end):
		enters = enters or _park().has_point(tile + into)
	t.check(end.has_area() and not box.intersects(end) and into != Vector2i.ZERO and enters
			and route.way_on(end.position) == Vector2i.ZERO,
			"the end cell's step goes into the park, where way_on() has none (%s)" % [into])
	var elsewhere := true
	for unit in _units(map):
		if unit[1] != Vector2i.ZERO:
			for tile in map.rect_tiles(unit[0]):
				elsewhere = elsewhere and route.way_to_park(tile) == route.way_on(tile)
	t.check(elsewhere and route.way_to_park(Vector2i(0, 0)) == Vector2i.ZERO,
			"everywhere else it is way_on(), and off the route none")

## **An end cell that lies left or right of the last box** (the cases above lay it below): the parks round the far junction
## are tried, and each whose end cell lies beside the box steps its tiles level with the cell out to it, the others across the
## box toward it (right where the cell lies to the right, left where it lies to the left), and the steps followed from every tile of the
## box arrive in the park over the route's own ground. Both sides are held to occur, so the case cannot pass on neither.
func _test_an_end_cell_beside_the_last_box_is_stepped_out_to_across_it(t: TestRunner) -> void:
	var sides := {}
	for going: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT]:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]:
			_check_an_end_cell_beside_the_box(t, going, corner, sides)
	t.check(sides.has(true) and sides.has(false), "the parks tried lay the end cell on both sides of the box (%s)" % [sides.keys()])

func _check_an_end_cell_beside_the_box(t: TestRunner, going: Vector2i, corner: Vector2i, sides: Dictionary) -> void:
	var far := TURN + going
	var map := StreetMap.full()
	var park := Lattices.game().block_rect(far + corner)
	map.fill_rect(park, GameEnums.TileType.PARK)
	var streets: Array[StreetNetwork.Segment] = [_arm(map, FIRST, TURN), _arm(map, TURN, far)]
	var junctions: Array[Vector2i] = [FIRST, TURN, far]
	var route := TutorialRoute.new(map, _arm(map, FIRST, FIRST - going), streets, junctions,
			far + corner, park, null)
	var box := _box(far)
	var end := Rect2i()
	for key: Variant in route.ground().keys():
		var tile: Vector2i = key
		if route.steps_along(tile) == route.steps_along(box.position) + 1:
			end = Rect2i(tile, Vector2i.ONE) if not end.has_area() else end.merge(Rect2i(tile, Vector2i.ONE))
	var beside := end.has_area() and (end.position.x == box.end.x or end.end.x == box.position.x)
	if not beside:
		return
	var right := end.position.x == box.end.x
	sides[right] = true
	var want := Vector2i.RIGHT if right else Vector2i.LEFT
	var arrive := true
	var level_out := true
	var across_ok := true
	for tile in map.rect_tiles(box):
		var step := route.way_to_park(tile)
		var level := tile.y >= end.position.y and tile.y < end.end.y
		if level:
			level_out = level_out and step == want
		else:
			across_ok = across_ok and step == (Vector2i.DOWN if tile.y < end.position.y else Vector2i.UP)
		var at := tile
		var walked := 0
		while not route.has_in_its_park(at) and walked < 30:
			at += route.way_to_park(at)
			walked += 1
			if not route.runs_over(at) and not route.has_in_its_park(at):
				break
		arrive = arrive and route.has_in_its_park(at)
	t.check(level_out, "an end cell on the %s of the box: the tiles level with it step %s out to it" % ["right" if right else "left", want])
	t.check(across_ok, "and the others step up or down across the box toward it")
	t.check(arrive, "the steps followed from every tile of the box arrive in the park (end cell on the %s)" % ["right" if right else "left"])

## **A step out of one rect into another is one only where they share an edge**: the touching sides' spans overlap. Rects
## that meet at a corner only, or leave a gap, have none, so a way in that lies across a street gives no step.
func _test_a_step_across_needs_a_shared_edge(t: TestRunner) -> void:
	var from := Rect2i(10, 10, 6, 6)
	t.check(TutorialRoute._step_across(Rect2i(12, 16, 2, 2), from) == Vector2i.DOWN, "a cell against the south edge is down")
	t.check(TutorialRoute._step_across(Rect2i(12, 8, 2, 2), from) == Vector2i.UP, "against the north edge, up")
	t.check(TutorialRoute._step_across(Rect2i(16, 12, 2, 2), from) == Vector2i.RIGHT, "against the east edge, right")
	t.check(TutorialRoute._step_across(Rect2i(8, 12, 2, 2), from) == Vector2i.LEFT, "against the west edge, left")
	t.check(TutorialRoute._step_across(Rect2i(16, 16, 2, 2), from) == Vector2i.ZERO, "meeting at a corner only: none")
	t.check(TutorialRoute._step_across(Rect2i(12, 17, 2, 2), from) == Vector2i.ZERO, "with a gap between: none")
	t.check(TutorialRoute._step_across(Rect2i(16, 12, 2, 2), Rect2i(10, 10, 6, 1)) == Vector2i.ZERO,
			"touching a side whose span does not reach it: none")

## **Her front step is where the route starts** (the notch between the doorstep and her door,
## `CityMap.home_tile_rect()`): on the route, at the count of the doorstep street's first tile so it
## is neither behind nor ahead, with the step down onto the street as its way on, and one tile
## further from the street is not. Standing on it asks nothing of the wrong-way bubble.
func _test_her_front_step_is_ground_the_route_starts_on(t: TestRunner) -> void:
	var map := _street_map()
	var street := _arm(map, FIRST, FIRST + Vector2i.LEFT).tile_rect()
	var step := Rect2i(street.position + Vector2i(4, -2), Vector2i(2, 2))
	map.lay_home(step)
	var route := _route(map)
	var on := true
	var steps := true
	var way := true
	for tile in map.rect_tiles(step):
		on = on and route.runs_over(tile) and route.ground().has(tile)
		steps = steps and route.steps_along(tile) == 0
		way = way and route.way_on(tile) == Vector2i.DOWN
	t.check(on and steps and way, "her front step is on the route at step nought, its way on down onto the street")
	t.check(not route.runs_over(step.position + Vector2i.UP), "the tile behind it is not")
	t.check(route.steps_along(street.position) == 0, "the street's own first tile counts the same")
	t.check(not _street_map_route_runs_over_the_step(), "a map with no front step has none to count")

func _street_map_route_runs_over_the_step() -> bool:
	var map := _street_map()
	var street := _arm(map, FIRST, FIRST + Vector2i.LEFT).tile_rect()
	return _route(map).runs_over(street.position + Vector2i(4, -1))

## **The ground is exactly what the route runs over**, over every tile of the map.
func _test_ground_is_what_the_route_runs_over(t: TestRunner, map: CityMap, route: TutorialRoute) -> void:
	var ground := route.ground()
	var agrees := true
	var counted := 0
	for tile in map.rect_tiles(Rect2i(Vector2i.ZERO, map.size_in_tiles())):
		agrees = agrees and ground.has(tile) == route.runs_over(tile)
		counted += 1 if route.runs_over(tile) else 0
	t.check(agrees and counted > 0 and ground.size() == counted,
			"ground() holds every tile runs_over() answers and no other (%d)" % counted)

## **Beside the park** is the park's ground, the four streets round it and their four junction boxes,
## and ground that touches it; a tile a street's width further is not.
func _test_beside_the_park_is_the_park_and_a_street_round_it(t: TestRunner, map: CityMap,
		route: TutorialRoute) -> void:
	var park := _park()
	var street := Lattices.game().box_size()
	var ring := true
	for corner: Vector2i in [park.position - street, Vector2i(park.end.x, park.position.y - street.y),
			Vector2i(park.position.x - street.x, park.end.y), park.end]:
		ring = ring and route.is_beside_its_park(corner) \
				and route.is_beside_its_park(corner + street - Vector2i.ONE)
	t.check(route.is_beside_its_park(park.get_center()) and ring,
			"the park and every junction box at its corners are beside it")
	t.check(route.is_beside_its_park(park.position + Vector2i(3, -street.y))
			and route.is_beside_its_park(park.position + Vector2i(-street.x, 3))
			and route.is_beside_its_park(Vector2i(park.end.x + street.x - 1, park.position.y + 3)),
			"so is a tile of each street round it, out to its far sidewalk")
	t.check(not route.is_beside_its_park(park.position + Vector2i(3, -street.y - 1))
			and not route.is_beside_its_park(park.position + Vector2i(-street.x - 1, 3)),
			"and a tile past a street's width of the park is not")
	t.check(not route.is_beside_its_park(_box(FIRST).position),
			"nor is the first junction box, two blocks from it")

func _box(junction: Vector2i) -> Rect2i:
	return Lattices.game().box_rect(junction)

func _all_in(map: CityMap, rect: Rect2i, tiles: Dictionary) -> bool:
	for tile in map.rect_tiles(rect):
		if not tiles.has(tile):
			return false
	return true

func _none_in(map: CityMap, rect: Rect2i, tiles: Dictionary) -> bool:
	for tile in map.rect_tiles(rect):
		if tiles.has(tile):
			return false
	return true

## The park she settled in is found among the blocks she settled in, by any block of it; blocks
## elsewhere are not the park.
func _test_the_park_among_the_blocks_she_settled_in(t: TestRunner, route: TutorialRoute) -> void:
	var with_the_park: Array[Vector2i] = [TURN, FAR]
	t.check(route.has_its_park_among(with_the_park), "a settled block in the park is the park")
	var elsewhere: Array[Vector2i] = [FIRST, TURN]
	t.check(not route.has_its_park_among(elsewhere), "settled blocks elsewhere are not the park")
	var nowhere: Array[Vector2i] = []
	t.check(not route.has_its_park_among(nowhere), "and no settled block is not the park")

## **A calm zone's other block is the park too**: she may settle in a block of a two-block park that
## is not its anchor, and `has_its_park_among()` names the park by the block's anchor
## (`CityMap.anchor_of()`). The zone is recorded on its own map the way the generator records one
## (`CityMap.record_zone_member()`); on a map with no zone, the same block is not the park.
func _test_a_zone_block_of_the_park(t: TestRunner) -> void:
	var beside := FAR + Vector2i.RIGHT
	var settled: Array[Vector2i] = [beside]
	t.check(not _route(StreetMap.full()).has_its_park_among(settled),
			"with no zone, the block beside the park is not the park")
	var zoned := StreetMap.full()
	zoned.record_zone_member(FAR, FAR)
	zoned.record_zone_member(beside, FAR)
	t.check(_route(zoned).has_its_park_among(settled),
			"in a two-block park, a settled block that is not its anchor is the park")

# ------------------------------------------------------------------- lessons ---

## **The ground no row drawn after the lessons may be loud on** is the street lesson (3) is met on and
## the junction box at each of its two ends, as the lattice draws them: her box onto it and the
## box she leaves it by. A route whose layout has no lesson (3) answers none, whether it is day 2's table or
## day 1's with the lesson on a street the route does not have.
func _test_the_quiet_ground_is_lesson_three_s_street_and_the_box_at_each_end(t: TestRunner,
		map: CityMap) -> void:
	var route := _lesson_route(map)
	var street := route.lesson_streets()[1]
	t.check(route.is_on_lesson(TutorialLessons.Lesson.NOISE_WITH_LESS_ROOM,
			street.tile_rect().get_center()),
			"the guard that the street the cases name is the one lesson (3) stands on")
	var wanted: Array[Rect2i] = [street.tile_rect(),
			Lattices.game().box_rect(Vector2i(2, 3)), Lattices.game().box_rect(Vector2i(3, 3))]
	t.check(route.quiet_ground() == wanted,
			"the quiet ground is lesson (3)'s street and the box at each end of it (got %s)"
			% [route.quiet_ground()])
	var second := _lesson_route(map, false,
			TutorialLessons.layout_for(DaySpec.TutorialWalk.SECOND))
	t.check(second.quiet_ground().is_empty(),
			"day 2's table has no lesson (3), so it keeps no ground quiet")
	var absent := _lesson_route(map, false, TutorialLessons.Layout.new(
			{TutorialLessons.Lesson.NOISE_WITH_LESS_ROOM: 9}))
	t.check(absent.quiet_ground().is_empty(),
			"a route with lesson (3) on a street it does not have keeps none quiet")

## A route of four lesson streets with day 1's lessons (`TutorialLessons.layout_for()`): south from
## (2, 2), east twice, south, ending at (4, 4), the park's north-west corner, the park street going on
## south along its west side; `first` puts one more lesson street before them, south from (2, 1).
static func _lesson_route(map: CityMap, first := false,
		layout := TutorialLessons.layout_for(DaySpec.TutorialWalk.FIRST)) -> TutorialRoute:
	var junctions: Array[Vector2i] = [Vector2i(2, 2), Vector2i(2, 3), Vector2i(3, 3),
			Vector2i(4, 3), Vector2i(4, 4)]
	if first:
		junctions.push_front(Vector2i(2, 1))
	var streets: Array[StreetNetwork.Segment] = []
	for i in range(1, junctions.size()):
		streets.append(_arm_of(map, junctions[i - 1], junctions[i]))
	return TutorialRoute.new(map, _arm_of(map, junctions[0], junctions[0] + Vector2i.LEFT),
			streets, junctions, Vector2i(4, 4), Lattices.game().block_rect(Vector2i(4, 4)),
			_arm_of(map, Vector2i(4, 4), Vector2i(4, 5)), [] as Array[StreetNetwork.Segment],
			Rect2i(), layout)

static func _arm_of(map: CityMap, junction: Vector2i, toward: Vector2i) -> StreetNetwork.Segment:
	for segment in map.street_network().at_junction(junction):
		if segment.other_end(junction) == toward:
			return segment
	return null

## Which side of `segment`'s rect `band` is: 0 for its first, 1 for its second.
static func _side(segment: StreetNetwork.Segment, band: Rect2i) -> int:
	return 0 if band.position == segment.tile_rect().position else 1

## The route's junctions are the chain from the doorstep's street to the last lesson street's far
## end, and changing the answer leaves the route's own chain alone.
## **The route ends where it touches the park**: at the junction on the park's near
## corner, whose box touches no ground of the park, and on the one sidewalk cell of the park street
## beside that box, the end cell. Nothing else of the park street is route, though either lane of
## its park-side sidewalk, and of the sidewalk along the park's other street, is ground that touches
## the park, and a lesson street never is.
func _test_the_route_ends_where_it_touches_the_park(t: TestRunner, map: CityMap,
		route: TutorialRoute) -> void:
	var box := _box(FAR)
	var end := box.position + Vector2i(Lattices.up().road_end(), Lattices.across().width())
	var next := end + Vector2i(0, 2)
	for offset: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var tile: Vector2i = end + offset
		t.check(route.runs_over(tile) and route.line_ground().has(tile)
				and route.touches_its_park(tile),
				"the end cell's tile %s is route, in the line and touches the park" % [tile])
		var beyond: Vector2i = next + offset
		t.check(not route.runs_over(beyond) and not route.line_ground().has(beyond),
				"the park street's next cell, %s, is not route and not in the line" % [beyond])
		t.check(route.touches_its_park(beyond),
				"but it touches the park: the sidewalk along it is open ground, not a way back")
	t.check(not route.touches_its_park(box.position + Vector2i(2, 5)),
			"the junction box at the park's corner touches none of the park")
	t.check(not route.touches_its_park(box.position + Vector2i(0, 8))
			and not route.touches_its_park(box.position + Vector2i(2, 8)),
			"the far sidewalk of the park street and its carriageway do not touch the park")
	t.check(route.touches_its_park(_park().position + Vector2i(2, -1))
			and not route.runs_over(_park().position + Vector2i(2, -1)),
			"the park's other street's sidewalk touches the park and is no route")
	for segment in route.lesson_streets():
		var touching := false
		for tile in map.rect_tiles(segment.tile_rect()):
			touching = touching or route.touches_its_park(tile)
		t.check(not touching, "the lesson street %s touches no ground of the park" % segment.key())

## The units of the park street and its far box are the route's others: no part of the route past the
## first block, so no lesson stands on them and the day's tree does not carry them.
func _test_the_park_streets_units_are_apart_from_the_routes(t: TestRunner, map: CityMap,
		route: TutorialRoute) -> void:
	var park_street := _arm(map, FAR, FAR + Vector2i.DOWN)
	var units := route.left_open_units()
	t.check(units == [park_street.tile_rect(), _box(FAR + Vector2i.DOWN)],
			"the park street's units are the street and its far box (got %s)" % [units])
	t.check(route.leaves_open(park_street),
			"the street along the park is the park's street, for the seals to leave open")
	for lesson in route.lesson_streets():
		t.check(not route.leaves_open(lesson),
				"the lesson street %s is not the park's street" % lesson.key())
	var route_units := route.units_past_the_first_block()
	t.check(route_units.size() == 5 and not route_units.has(units[0])
			and not route_units.has(units[1]),
			"the route's units are its two streets and three boxes, and none of the park street's")
	t.check(not route.runs_over(_box(FAR + Vector2i.DOWN).position),
			"the park street's far box is not on the route")

func _test_the_junctions_are_a_copy_of_the_chain(t: TestRunner, route: TutorialRoute) -> void:
	var junctions := route.junctions()
	t.check(junctions == [FIRST, TURN, FAR],
			"the junctions run from the turn off the doorstep's street to the far end (%s)" % [junctions])
	junctions.clear()
	t.check(route.junctions().size() == 3, "the junctions answered are a copy")

## **The lessons stand on the streets the route's layout names**, day 1's: the first van's on the first,
## the dog walker's on the second, the crossing with cars at the start of the third and the yeller
## on the fourth, the last, which ends at the park's corner. The park street carries none and is no
## lesson street.
func _test_the_lessons_stand_on_the_streets_the_layout_names(t: TestRunner, map: CityMap) -> void:
	var route := _lesson_route(map)
	var streets := route.lesson_streets()
	var middle := func(street: StreetNetwork.Segment) -> Vector2i: return street.tile_rect().get_center()
	t.check(route.is_on_lesson(TutorialLessons.Lesson.A_SHUT_SIDEWALK, middle.call(streets[0]))
			and route.is_on_lesson(TutorialLessons.Lesson.NOISE_WITH_LESS_ROOM, middle.call(streets[1]))
			and route.is_on_lesson(TutorialLessons.Lesson.CROSSING_WITH_CARS, middle.call(streets[2]))
			and route.is_on_lesson(TutorialLessons.Lesson.TIMING_THE_YELLER, middle.call(streets[3])),
			"the lessons stand on the four lesson streets, in order, the yeller on the last")
	t.check(streets.size() == 4, "the route's lesson streets are the four before the park street")
	t.check(not route.is_on_lesson(TutorialLessons.Lesson.CROSSING_WITH_NO_VAN, middle.call(streets[2])),
			"the crossing with no van to send her is a junction, not a street")
	t.check(route.street_crossed_with_cars() == streets[2], "the street she crosses with cars about is the third")
	t.check(route.is_on_lesson(TutorialLessons.Lesson.NOISE_WITH_LESS_ROOM,
			streets[1].tile_rect().get_center())
			and not route.is_on_lesson(TutorialLessons.Lesson.NOISE_WITH_LESS_ROOM,
			streets[0].tile_rect().get_center()),
			"she is on lesson (3)'s street on its tiles alone")
	var bare := _route(map)
	var on_a_street := bare.lesson_streets()[0].tile_rect().get_center()
	t.check(not bare.is_on_lesson(TutorialLessons.Lesson.A_SHUT_SIDEWALK, on_a_street)
			and not bare.is_on_lesson(TutorialLessons.Lesson.TIMING_THE_YELLER, on_a_street)
			and bare.ground_where_the_cars_come_in().is_empty()
			and bare.ground_where_a_car_waits_for_her().is_empty()
			and bare.ground_before_the_crossing_with_cars().is_empty()
			and bare.ground_over_the_crossing_with_cars().is_empty()
			and bare.street_crossed_with_cars() == null
			and bare.lesson_slots().is_empty(),
			"a route handed no layout teaches nothing: no street for any lesson, no slot")

## **Going to the park she is coming to lesson (3)'s street from the start of the route**, so that its
## dog walker may set off before she comes to the junction box before the street (the doorstep's
## street, each box and street before it, that box and the street itself), and no later ground; on her
## walk home she is coming to it only from the street before it on that way (past it toward the park),
## that street's box and the street.
func _test_she_is_coming_to_lesson_threes_street_from_her_front_step_on_her_way_out(
		t: TestRunner, map: CityMap) -> void:
	var route := _lesson_route(map)
	var lesson := TutorialLessons.Lesson.NOISE_WITH_LESS_ROOM
	var streets := route.lesson_streets()
	var junctions := route.junctions()
	var out := func(tile: Vector2i) -> bool: return route.is_coming_to_lesson(lesson, tile)
	var home := func(tile: Vector2i) -> bool: return route.is_coming_to_lesson(lesson, tile, true)
	var doorstep := route.doorstep_street().tile_rect().get_center()
	t.check(out.call(doorstep) and out.call(_box(junctions[0]).get_center())
			and out.call(streets[0].tile_rect().get_center())
			and out.call(_box(junctions[1]).get_center())
			and out.call(streets[1].tile_rect().get_center()),
			"going to the park she is coming to lesson (3)'s street on the doorstep's street, the first box and street, the box before it and the street itself")
	t.check(not out.call(_box(junctions[2]).get_center())
			and not out.call(streets[2].tile_rect().get_center()),
			"but not past it: the box she leaves the street by and the street after it are not")
	t.check(home.call(streets[1].tile_rect().get_center()) and home.call(_box(junctions[2]).get_center())
			and home.call(streets[2].tile_rect().get_center()),
			"walking home she is coming to it from the street past it, that street's box and the street itself")
	t.check(not home.call(doorstep) and not home.call(streets[0].tile_rect().get_center())
			and not home.call(_box(junctions[1]).get_center()),
			"and not from the ground nearer the doorstep, which she has walked past")

## **She has turned onto lesson (3)'s street once she stands on it, or in the junction box before it walking down it**:
## walking straight on over the street there, or on the street before, she has taken neither of its sidewalks, and its dog
## walker is not sent (inbox #2688, "they will cross the street and not immediately turn upwards").
func _test_she_has_turned_onto_lesson_threes_street_once_she_walks_down_it(t: TestRunner, map: CityMap) -> void:
	var route := _lesson_route(map)
	var lesson := TutorialLessons.Lesson.NOISE_WITH_LESS_ROOM
	var streets := route.lesson_streets()
	var junctions := route.junctions()
	var box := _box(junctions[1]).get_center()
	var down := Vector2(junctions[2] - junctions[1])
	var on := Vector2(junctions[1] - junctions[0])
	t.check(down.dot(on) == 0.0, "fixture: the route turns into the street")
	t.check(not route.has_turned_onto_lesson(lesson, box, on), "walking straight on over the street she has not turned")
	t.check(route.has_turned_onto_lesson(lesson, box, down), "walking down it in the box before it, she has")
	t.check(route.has_turned_onto_lesson(lesson, streets[1].tile_rect().get_center(), on),
			"and on the street, whichever way she faces")
	t.check(not route.has_turned_onto_lesson(lesson, streets[0].tile_rect().get_center(), down),
			"on the street before it she has not")
	var bare := _route(map)
	t.check(not bare.has_turned_onto_lesson(lesson, bare.lesson_streets()[1].tile_rect().get_center(), down),
			"nor on a route that teaches no lesson")

## **The line changes side across every lesson street of day 1 where she comes onto it** (inbox #2578), her own front
## door's sidewalk first: the sidewalk she comes by is the far one, where each lesson's obstacle stands. The line's ground
## holds the line's sidewalks and not the far ones.
func _test_the_line_crosses_every_lesson_street_where_she_comes_onto_it(t: TestRunner,
		map: CityMap) -> void:
	var route := _lesson_route(map)
	var streets := route.lesson_streets()
	var corner := route.corners_of_the_line()
	for i in streets.size():
		var box := _box(route.arrives_at(streets[i]))
		var before := route.doorstep_street().tile_rect() if i == 0 else streets[i - 1].tile_rect()
		var came_by: Rect2i = route.line_sidewalk(streets[i - 1]) if i > 0 else Rect2i()
		if i > 0 and streets[i].horizontal != streets[i - 1].horizontal:
			var near := route.far_sidewalk(streets[i]).get_center()
			var across := route.line_sidewalk(streets[i]).get_center()
			var from := before.get_center()
			t.check((absi(near.x - from.x) < absi(across.x - from.x)) if not streets[i].horizontal
					else (absi(near.y - from.y) < absi(across.y - from.y)),
					"round the corner onto street %d the far sidewalk is the near side of it" % i)
		elif i > 0:
			t.check(_side(streets[i], route.far_sidewalk(streets[i])) == _side(streets[i - 1], came_by),
					"straight on onto street %d the far sidewalk goes on from the one she came by" % i)
		t.check(not corner.is_empty() and box.has_area(), "fixture: the line has corners in the box")
	var ground := route.line_ground()
	var line_held := true
	var far_left := true
	for segment in streets:
		for tile in map.rect_tiles(route.line_sidewalk(segment)):
			line_held = line_held and ground.has(tile)
		for tile in map.rect_tiles(route.far_sidewalk(segment)):
			far_left = far_left and not ground.has(tile)
	t.check(line_held and far_left, "the line's ground is the line's sidewalks, not the far ones")

## **One car waits from the box she comes onto the dog walker's street by, cars come by while she is before the crossing** (the third of
## that street nearer it, and in the box the side the van stands on, the curb she steps off), **and the others come in past the van's
## street**: none on the first van's street, whose crossing has no cars, and not all of them on the second's.
func _test_the_ground_the_cars_come_in_on(t: TestRunner, map: CityMap) -> void:
	var route := _lesson_route(map)
	var streets := route.lesson_streets()
	var junctions := route.junctions()
	var come_in := route.ground_where_the_cars_come_in()
	var waits := route.ground_where_a_car_waits_for_her()
	var before_it := route.ground_before_the_crossing_with_cars()
	var over_it := route.ground_over_the_crossing_with_cars()
	var before := streets[1]
	var near := 0
	var far := 0
	var third := (before.tile_rect().size.x if before.horizontal else before.tile_rect().size.y) / 3
	var towards := _box(junctions[2])
	for tile in map.rect_tiles(before.tile_rect()):
		var off := maxi(maxi(towards.position.x - tile.x, tile.x - towards.end.x + 1),
				maxi(towards.position.y - tile.y, tile.y - towards.end.y + 1))
		near += int(off <= third and not _in_any(before_it, tile))
		far += int(off > third and _in_any(before_it, tile))
	t.check(near == 0 and far == 0,
			"cars come by on the third of the dog walker's street that is nearer the crossing (%d tiles of it out, %d others in)"
			% [near, far])
	var van := route.far_sidewalk(streets[2])
	var line := route.line_sidewalk(streets[2])
	var wrong := 0
	for tile in map.rect_tiles(towards):
		var beside := func(sidewalk: Rect2i) -> bool:
			return (tile.y >= sidewalk.position.y and tile.y < sidewalk.end.y) if streets[2].horizontal \
					else (tile.x >= sidewalk.position.x and tile.x < sidewalk.end.x)
		if beside.call(van):
			wrong += int(not _in_any(before_it, tile))
		elif beside.call(line):
			wrong += int(_in_any(before_it, tile))
		wrong += int(not _in_any(over_it, tile))
	t.check(wrong == 0, "and at the curb on the van's side of the box, never on the side she crosses to (%d tiles wrong)" % wrong)
	t.check(_in_any(over_it, streets[2].tile_rect().get_center()) and not _in_any(before_it, streets[2].tile_rect().get_center()),
			"on the van's street she is over it")
	t.check(not _in_any(come_in, streets[2].tile_rect().get_center()) and not _in_any(come_in, towards.position)
			and _in_any(come_in, _box(junctions[3]).position) and _in_any(come_in, streets[3].tile_rect().get_center())
			and _in_any(come_in, _box(junctions[4]).position),
			"the others come in from the box at the far end of the van's street on, not on that street")
	t.check(_in_any(waits, _box(junctions[1]).position) and _in_any(waits, before.tile_rect().position),
			"one waits from the box before the dog walker's street on")
	t.check(not _in_any(waits, streets[0].tile_rect().get_center()) and not _in_any(waits, _box(junctions[0]).position),
			"and none on the first van's street")

static func _in_any(rects: Array[Rect2i], tile: Vector2i) -> bool:
	for rect in rects:
		if rect.has_point(tile):
			return true
	return false

## **A route of five lesson streets takes day 1's layout by index**: the lessons stand on the streets
## the layout names, counted from the first, so a street the layout does not name is left empty.
func _test_a_route_of_five_lesson_streets_takes_the_layout_by_index(t: TestRunner,
		map: CityMap) -> void:
	var route := _lesson_route(map, true)
	var streets := route.lesson_streets()
	t.check(route.is_on_lesson(TutorialLessons.Lesson.A_SHUT_SIDEWALK, streets[0].tile_rect().get_center())
			and route.is_on_lesson(TutorialLessons.Lesson.TIMING_THE_YELLER,
			streets[3].tile_rect().get_center()) and streets.size() == 5
			and not route.is_on_lesson(TutorialLessons.Lesson.TIMING_THE_YELLER,
			streets[4].tile_rect().get_center()),
			"the shut sidewalk stands on the first lesson street of five and the yeller on the fourth, "
			+ "the fifth left without a lesson")


# ----------------------------------------------------------------- the laid one ---

## **The route is the ground's**: `on()` reads the ground's junctions, its four lesson streets, its
## park street and its park off a map the ground is laid on (`CityMap.lay_tutorial()`), with the doorstep's street
## leading to the first junction, for each of the four shapes the ground takes. That a second calm
## area stays reachable with the route's ground out is the generator's second opinion, held on
## generated cities by `tests/test_generator.gd`.
func _test_the_route_is_read_from_the_laid_ground(t: TestRunner) -> void:
	for east: bool in [true, false]:
		for south: bool in [true, false]:
			var label := "east %s, south %s" % [east, south]
			var map := _laid_map(east, south)
			var ground := map.tutorial_ground().walks()[0]
			var route := TutorialRoute.on(map, ground)
			t.check(route != null, "%s: the map has a tutorial route" % label)
			if route == null:
				continue
			var keys: Array[Vector3i] = []
			for segment in route.lesson_streets():
				keys.append(segment.key())
			t.check(route.junctions() == ground.junctions()
					and keys == ground.lesson_street_keys() and keys.size() == 4,
					"%s: the route is the ground's four lesson streets between its five junctions"
					% label)
			_check_the_route_ends_at_the_parks_corner(t, map, route, ground, label)
			var settled: Array[Vector2i] = [ground.park_block()]
			t.check(route.park_block() == ground.park_block() and route.has_its_park_among(settled),
					"%s: the route ends in the ground's park" % label)
			var doorstep := route.doorstep_street()
			t.check(route.junctions()[0] in [doorstep.a, doorstep.b],
					"%s: the doorstep's street meets the first junction" % label)
			t.check(route.facing_from(map.doorstep_world_position())
					== (Vector2.RIGHT if east else Vector2.LEFT),
					"%s: from her doorstep she faces along her street toward the route" % label)

## The laid route's end: its last junction is a corner of the park, no lesson street touches the
## park, and its one end cell is a 2 by 2 cell of the park street beside the last box.
func _check_the_route_ends_at_the_parks_corner(t: TestRunner, map: CityMap, route: TutorialRoute,
		ground: TutorialGround.Walk, label: String) -> void:
	var park := ground.park_block()
	var corners: Array[Vector2i] = [park, park + Vector2i.RIGHT, park + Vector2i.DOWN,
			park + Vector2i.ONE]
	var last := route.junctions()[route.junctions().size() - 1]
	t.check(corners.has(last), "%s: the route's last junction %s is a corner of the park" % [label, last])
	var touching := false
	for segment in route.lesson_streets():
		for tile in map.rect_tiles(segment.tile_rect()):
			touching = touching or route.touches_its_park(tile)
	t.check(not touching, "%s: no lesson street touches the park" % label)
	var park_street := route.left_open_units()[0]
	var end: Array[Vector2i] = []
	for tile in map.rect_tiles(park_street):
		if route.line_ground().has(tile):
			end.append(tile)
	var box := _box(last)
	var beside := true
	for tile in end:
		beside = beside and route.touches_its_park(tile) and route.runs_over(tile) \
				and Rect2i(box.position - Vector2i.ONE * 2, box.size + Vector2i.ONE * 4).has_point(tile)
	t.check(end.size() == 4 and beside,
			"%s: the end cell is four tiles of the park street, beside the last box, touching the park (%s)"
			% [label, end])

## A full street map with the ground of one shape laid on it (`CityMap.lay_tutorial()`, the
## generator's seam), the home on the middle block, both walks' parks, and, unless `corner` is false, a
## park in the corner block the city lists before the ground's parks, so that reading a walk's park
## among the calm areas can fail.
func _laid_map(east: bool, south: bool, corner := true) -> CityMap:
	var map := StreetMap.full()
	var home := (Tuning.CITY_BLOCKS - Vector2i.ONE) / 2
	map.record_home_block(home)
	var lot := Lattices.game().block_rect(home)
	map.lay_home(Rect2i(lot.position.x + lot.size.x / 2 - 1, lot.end.y - 2, 2, 2))
	var ground := TutorialGround.new(east, south, home, Lattices.game())
	map.lay_tutorial(ground)
	var parks := ground.park_blocks()
	if corner:
		parks.push_front(Vector2i.ZERO)
	for block in parks:
		map.plan_block(block, BlockPlan.of(GameEnums.BlockPurpose.PARK))
		map.fill_rect(Lattices.game().block_rect(block), GameEnums.TileType.PARK)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), 1)
	map.recompute_calm(state)
	return map

## **No walk has no route, nor has a walk whose ground does not stand**: no walk handed (a scene
## recipe's map, which lays no ground), a lesson street gone (a stretch of the city, the escape's
## cut), and the second park's street gone, which takes the second walk's route and leaves the
## first's.
func _test_a_map_without_the_ground_or_its_streets_has_no_route(t: TestRunner) -> void:
	t.check(TutorialRoute.on(_laid_map(true, true), null) == null, "no walk has no route")
	var cut := _laid_map(true, true)
	var first := cut.tutorial_ground().walks()[0]
	var second := cut.tutorial_ground().walks()[1]
	t.check(TutorialRoute.on(cut, first) != null and TutorialRoute.on(cut, second) != null,
			"the map they are cut from has both walks' routes")
	cut.mark_street_absent(second.park_street_key())
	t.check(TutorialRoute.on(cut, second) == null and TutorialRoute.on(cut, first) != null,
			"with the second park's street gone the second walk has no route and the first has")
	cut.mark_street_absent(first.lesson_street_keys()[2])
	t.check(TutorialRoute.on(cut, first) == null, "a map with a lesson street gone has no route")

## **The corners of the line** (`corners_of_the_line()`), for each of the four shapes and both walks: wherever
## the line's sidewalk of a lesson street runs into a box, the corner it runs into is one of them; the first
## box's corner on her own door's side of the doorstep's street is; and a box has at most two.
func _test_the_line_turns_round_the_corners_its_sidewalks_meet_at(t: TestRunner) -> void:
	for east: bool in [true, false]:
		for south: bool in [true, false]:
			var map := _laid_map(east, south)
			for walk in map.tutorial_ground().walks():
				var label := "east %s, south %s, %d streets" % [east, south, walk.lesson_street_keys().size()]
				var route := TutorialRoute.on(map, walk)
				var corners := route.corners_of_the_line()
				var missed := 0
				for street in route.lesson_streets():
					var band := route.line_sidewalk(street)
					var longer := band.grow_individual(1, 0, 1, 0) if street.horizontal \
							else band.grow_individual(0, 1, 0, 1)
					for tile in map.rect_tiles(longer):
						if not band.has_point(tile) and not corners.has(tile):
							missed += 1
				t.check(missed == 0, "%s: her sidewalk of each street ends at a corner of the line (%d tiles do not)"
						% [label, missed])
				var door := map.home_tile_rect()
				var box := map.lattice().box_rect(walk.junctions()[0])
				var beside_the_door := Vector2i(box.position.x if box.position.x > door.position.x else box.end.x - 1,
						door.end.y)
				t.check(corners.has(beside_the_door), "%s: her own sidewalk ends at one (%s)"
						% [label, beside_the_door])
				for junction in walk.junctions():
					var squares := 0
					for tile in map.rect_tiles(map.lattice().box_rect(junction)):
						squares += 1 if corners.has(tile) else 0
					t.check(squares > 0 and squares <= 2 * map.lattice().sidewalk() * map.lattice().sidewalk(),
							"%s: the box %s has one or two (%d tiles)" % [label, junction, squares])

## **Day 2's route is the second walk's**, for each of the four shapes: the first walk's four lesson
## streets and the leg; its last junction a corner of the second park; none of its lesson streets a
## street of either park; its end cell on the second park's street beside the last box; the streets
## it leaves open exactly the second park's street and the first walk's, apart from its own units;
## its side-street mouths every other street at its junctions past the first and at both far
## junctions; its kept ground holding the second park and not the first; and, with the first park
## taken as closed, a calm area other than its own reached only where a third park stands, while the
## first walk's route reaches the second park there.
func _test_the_second_walks_route_is_read_from_the_laid_ground(t: TestRunner) -> void:
	for east: bool in [true, false]:
		for south: bool in [true, false]:
			var label := "east %s, south %s" % [east, south]
			var map := _laid_map(east, south)
			var first_walk := map.tutorial_ground().walks()[0]
			var walk := map.tutorial_ground().walks()[1]
			var first := TutorialRoute.on(map, first_walk)
			var route := TutorialRoute.on(map, walk)
			t.check(route != null and first != null, "%s: the map has both walks' routes" % label)
			if route == null or first == null:
				continue
			var keys: Array[Vector3i] = []
			for segment in route.lesson_streets():
				keys.append(segment.key())
			t.check(keys == walk.lesson_street_keys() and keys.size() == 5
					and keys.slice(0, 4) == first_walk.lesson_street_keys()
					and route.junctions() == walk.junctions(),
					"%s: the first walk's four lesson streets, then the leg" % label)
			_check_the_route_ends_at_the_parks_corner(t, map, route, walk, label)
			var parks: Array[CalmEdge] = [CalmEdge.of(map, Lattices.game().block_rect(first_walk.park_block())),
					CalmEdge.of(map, Lattices.game().block_rect(walk.park_block()))]
			var touching := false
			for segment in route.lesson_streets():
				for tile in map.rect_tiles(segment.tile_rect()):
					touching = touching or parks[0].touches(tile) or parks[1].touches(tile)
			t.check(not touching, "%s: no lesson street is a street of either park" % label)
			_check_what_the_second_route_leaves_open(t, map, route, first_walk, walk, label)
			var kept := route.kept_ground()
			t.check(kept.has(Lattices.game().block_rect(walk.park_block()).get_center())
					and not kept.has(Lattices.game().block_rect(first_walk.park_block()).get_center()),
					"%s: the kept ground holds the second park and not the first" % label)
			t.check(route.reaches_a_second_area(),
					"%s: with a third park standing a calm area other than its own is reached" % label)
			var two := _laid_map(east, south, false)
			t.check(not TutorialRoute.on(two, two.tutorial_ground().walks()[1]).reaches_a_second_area(),
					"%s: with only the first park left to reach, and it closed, none is reached" % label)
			t.check(TutorialRoute.on(two, two.tutorial_ground().walks()[0]).reaches_a_second_area(),
					"%s: the first walk's route reaches the second park there" % label)

## **Day 2's line keeps to the far side of the first park's corner** (`TutorialRoute.NEAR_SIDE_COST`,
## the design's pick that she walks past the park she remembers on the sidewalk away from it): on
## each of the four shapes the first walk's last street arrives at the junction beside the first park,
## and the second walk's line, which remembers that park, walks it on the sidewalk away from the park.
## A route that dropped the cost walks wherever the fewest carriageways are crossed, which is the
## sidewalk nearest the park on some shapes. The first walk's own line, which remembers no park and
## is never asked for the far side, is held by `_test_the_line_crosses_every_lesson_street_where_she_comes_onto_it`
## and by day 1's run log.
func _test_the_second_walks_line_passes_the_first_park_on_the_far_side(t: TestRunner) -> void:
	for east: bool in [true, false]:
		for south: bool in [true, false]:
			var label := "east %s, south %s" % [east, south]
			var map := _laid_map(east, south)
			var first_walk := map.tutorial_ground().walks()[0]
			var first := TutorialRoute.on(map, first_walk,
					TutorialLessons.layout_for(DaySpec.TutorialWalk.FIRST))
			var second := TutorialRoute.on(map, map.tutorial_ground().walks()[1],
					TutorialLessons.layout_for(DaySpec.TutorialWalk.SECOND))
			var park := Vector2(Lattices.game().block_rect(first_walk.park_block()).get_center())
			var last := first.lesson_streets().size() - 1
			t.check(second.lesson_streets()[last].key() == first.lesson_streets()[last].key(),
					"%s: the second walk's street %d is the first walk's, arriving beside the first park"
					% [label, last])
			t.check(not _nearer_the(park, second, second.lesson_streets()[last]),
					"%s: the second walk walks the same street on the side away from the park" % label)

## **Day 2's line changes side across lesson (8)'s street at its start**, as day 1's does across lesson
## (4)'s: the sidewalk she arrives toward, the one the crew's van shuts just past the box, is on the side
## the line walked on the street before, and the line walks the other. On each of the four shapes the
## street before it and the street itself run the same way (the long run), so a side is the same
## index on both. A line with no such rule walks wherever the fewest carriageways are crossed, which
## is the sidewalk she arrives toward.
func _test_the_second_walks_line_changes_side_across_the_street_its_crew_shuts(t: TestRunner) -> void:
	for east: bool in [true, false]:
		for south: bool in [true, false]:
			var label := "east %s, south %s" % [east, south]
			var map := _laid_map(east, south)
			var route := TutorialRoute.on(map, map.tutorial_ground().walks()[1],
					TutorialLessons.layout_for(DaySpec.TutorialWalk.SECOND))
			var streets := route.lesson_streets()
			var crew := -1
			for i in streets.size():
				if route.is_on_lesson(TutorialLessons.Lesson.CROSSING_IN_TRAFFIC,
						streets[i].tile_rect().get_center()):
					crew = i
			t.check(crew > 0, "%s: the route has a street for lesson (8), after the first" % label)
			if crew <= 0:
				continue
			var before := streets[crew - 1]
			t.check(before.horizontal == streets[crew].horizontal,
					"%s: the street before lesson (8)'s runs the same way" % label)
			t.check(_side(streets[crew], route.far_sidewalk(streets[crew]))
					== _side(before, route.line_sidewalk(before)),
					"%s: the sidewalk she arrives toward on lesson (8)'s street, where its row stands, "
					% label + "is the side the line walked before")
			t.check(_side(streets[crew], route.line_sidewalk(streets[crew]))
					!= _side(before, route.line_sidewalk(before)),
					"%s: the line changes side across lesson (8)'s street at its start" % label)

## **A named mouth is the street straight on at its junction**, whichever way the route turns there:
## the layout names a junction of the route past the first and a picture, and the route answers that
## street's end on the route with the picture, one of its side-street mouths. At a junction the route
## goes straight on through, the street straight on is the route's own and no mouth is named; the
## first junction and one past the route's end name none; a route handed no layout names none.
func _test_a_named_mouth_is_the_street_straight_on_at_its_junction(t: TestRunner) -> void:
	for east: bool in [true, false]:
		for south: bool in [true, false]:
			var label := "east %s, south %s" % [east, south]
			var map := _laid_map(east, south)
			var walk := map.tutorial_ground().walks()[1]
			var junctions := walk.junctions()
			var bend := _named_at(map, walk, 1)
			t.check(bend.size() == 1, "%s: the bend names one mouth (%d)" % [label, bend.size()])
			for key: Vector4i in bend:
				var segment := map.street_network().by_key(Vector3i(key.x, key.y, key.z))
				var junction := segment.a if key.w == 1 else segment.b
				t.check(junction == junctions[1]
						and segment.other_end(junction) - junction == junctions[1] - junctions[0],
						"%s: the named mouth is the street straight on at the bend, on the route's end of it"
						% label)
				t.check(str(bend[key]) == "a_picture", "%s: it is named with the layout's picture" % label)
				var is_a_mouth := false
				for mouth in _named_route(map, walk, 1).side_street_mouths():
					var arm: StreetNetwork.Segment = mouth[0]
					is_a_mouth = is_a_mouth or (arm.key() == segment.key()
							and TutorialRoute.mouth_key(arm, bool(mouth[1])) == key)
				t.check(is_a_mouth, "%s: and it is one of the route's side-street mouths" % label)
			t.check(_named_at(map, walk, 2).is_empty(),
					"%s: where the route goes straight on the street straight on is its own: none named"
					% label)
			t.check(_named_at(map, walk, 0).is_empty() and _named_at(map, walk, junctions.size()).is_empty(),
					"%s: the first junction and one past the end name none" % label)
			t.check(TutorialRoute.on(map, walk).named_mouths().is_empty(),
					"%s: a route handed no layout names none" % label)

## The mouths `_named_route()` names for a layout that names junction `at`'s with "a_picture".
func _named_at(map: CityMap, walk: TutorialGround.Walk, at: int) -> Dictionary:
	return _named_route(map, walk, at).named_mouths()

func _named_route(map: CityMap, walk: TutorialGround.Walk, at: int) -> TutorialRoute:
	var named: Array[TutorialLessons.NamedMouth] = [TutorialLessons.NamedMouth.new(at, "a_picture")]
	return TutorialRoute.on(map, walk, TutorialLessons.Layout.new({}, [], named))

## **Day 2's route remembers day 1's park and the junction it passes at that park's corner**
## (`TutorialRoute.remembered_park()`, `remembered_park_junction()`, what `DawnContext.seen_from()`
## hands the spoilers), for each of the four shapes: the second walk's route answers the first park's
## ground and the tiles of the box where the first walk ends, which is a junction the second walk
## goes on across; the first walk's route, which walks no walk before it, answers none.
func _test_the_second_walk_remembers_the_first_park_and_its_junction(t: TestRunner) -> void:
	for east: bool in [true, false]:
		for south: bool in [true, false]:
			var label := "east %s, south %s" % [east, south]
			var map := _laid_map(east, south)
			var first_walk := map.tutorial_ground().walks()[0]
			var first := TutorialRoute.on(map, first_walk)
			var second := TutorialRoute.on(map, map.tutorial_ground().walks()[1])
			var park: Vector2i = first_walk.junctions().back()
			t.check(second.remembered_park() == Lattices.game().block_rect(first_walk.park_block()),
					"%s: day 2's route remembers day 1's park" % label)
			t.check(second.remembered_park_junction() == map.rect_tiles(_box(park)),
					"%s: its park junction is the box where day 1's route ends" % label)
			t.check(second.junctions().has(park) and second.junctions().back() != park,
					"%s: day 2's route goes on past that junction" % label)
			t.check(not first.remembered_park().has_area() and first.remembered_park_junction().is_empty(),
					"%s: day 1's route remembers no park" % label)

## **The places of a route** (`TutorialRoute.place_at()`), for each of the four shapes: the second walk's route
## names its own park's ground, the first park's ground, the box of the junction where the first walk
## arrived at its park and the box at the far end of that park's street, and nothing else (a lesson
## street, the second park's corner, the home); the first walk's route, which remembers no park, names
## its own park's ground alone, and the first park's ground is no place of the second walk's park.
func _test_the_places_a_route_walked_again_counts(t: TestRunner) -> void:
	for east: bool in [true, false]:
		for south: bool in [true, false]:
			var label := "east %s, south %s" % [east, south]
			var map := _laid_map(east, south)
			var first_walk := map.tutorial_ground().walks()[0]
			var walk := map.tutorial_ground().walks()[1]
			var first := TutorialRoute.on(map, first_walk)
			var second := TutorialRoute.on(map, walk)
			var first_park := Lattices.game().block_rect(first_walk.park_block()).get_center()
			var second_park := Lattices.game().block_rect(walk.park_block()).get_center()
			var junction := _box(first_walk.junctions().back()).position
			var dead_end := _box(first_walk.park_street_far_junction()).position
			var corner := _box(walk.junctions().back()).position
			var lesson := second.lesson_streets()[0].tile_rect().position
			t.check(second.place_at(junction) == TutorialRoute.Place.REMEMBERED_PARK_JUNCTION,
					"%s: the box where the first walk arrived at its park is a place" % label)
			t.check(second.place_at(first_park) == TutorialRoute.Place.REMEMBERED_PARK,
					"%s: the first park's ground is a place" % label)
			t.check(second.place_at(dead_end) == TutorialRoute.Place.DEAD_END,
					"%s: the box at the end of the first park's street is the dead end" % label)
			t.check(second.place_at(second_park) == TutorialRoute.Place.PARK,
					"%s: the second park's ground is the route's own park" % label)
			t.check(second.place_at(corner) == TutorialRoute.Place.NONE
					and second.place_at(lesson) == TutorialRoute.Place.NONE,
					"%s: the second park's corner and a lesson street are no place" % label)
			t.check(first.place_at(first_park) == TutorialRoute.Place.PARK
					and first.place_at(junction) == TutorialRoute.Place.NONE
					and first.place_at(dead_end) == TutorialRoute.Place.NONE
					and first.place_at(second_park) == TutorialRoute.Place.NONE,
					"%s: the first walk's route names its own park and nothing it does not remember"
					% label)

## Whether `route`'s line on `segment` walks the sidewalk nearer `park` than the one across the street.
func _nearer_the(park: Vector2, route: TutorialRoute, segment: StreetNetwork.Segment) -> bool:
	return Vector2(route.line_sidewalk(segment).get_center()).distance_to(park) \
			< Vector2(route.far_sidewalk(segment).get_center()).distance_to(park)

## The second walk's route leaves open the second park's street and the first walk's park street and
## no other street, each with its far box, none of them among its own units, and its mouths are every
## other street at its junctions past the first and at both far junctions.
func _check_what_the_second_route_leaves_open(t: TestRunner, map: CityMap, route: TutorialRoute,
		first_walk: TutorialGround.Walk, walk: TutorialGround.Walk, label: String) -> void:
	var open := {walk.park_street_key(): true, first_walk.park_street_key(): true}
	var wrong: Array[Vector3i] = []
	for segment in map.street_network().segments():
		if route.leaves_open(segment) != open.has(segment.key()):
			wrong.append(segment.key())
	t.check(wrong.is_empty(), "%s: it leaves open exactly the two park streets (%s)" % [label, wrong])
	var own := map.street_network().by_key(walk.park_street_key())
	var spur := map.street_network().by_key(first_walk.park_street_key())
	var units := route.left_open_units()
	t.check(units == [own.tile_rect(), _box(walk.park_street_far_junction()), spur.tile_rect(),
			_box(first_walk.park_street_far_junction())],
			"%s: each street left open with its far box (%s)" % [label, units])
	var route_units := route.units_past_the_first_block()
	t.check(units.all(func(unit: Rect2i) -> bool: return not route_units.has(unit)),
			"%s: none of them is one of the route's units" % label)
	var meeting: Array[Vector2i] = walk.junctions().slice(1)
	meeting.append(walk.park_street_far_junction())
	meeting.append(first_walk.park_street_far_junction())
	var wanted := {}
	for junction in meeting:
		for arm in map.street_network().at_junction(junction):
			if not walk.lesson_street_keys().has(arm.key()) and not open.has(arm.key()):
				wanted["%s at %s" % [arm.key(), junction]] = true
	var found := {}
	for mouth in route.side_street_mouths():
		var arm: StreetNetwork.Segment = mouth[0]
		found["%s at %s" % [arm.key(), arm.a if bool(mouth[1]) else arm.b]] = true
	t.check(found.size() == wanted.size() and found.keys().all(func(k: String) -> bool:
			return wanted.has(k)), "%s: the mouths are every other street at its junctions past the "
			% label + "first and at both far junctions (%s against %s)" % [found.keys(), wanted.keys()])

## **The way toward her along lesson (3)'s street is on her side of it**, read from where she stands: the sidewalk nearer
## her, from its far end to the end she comes onto it at, and the other way round walking home.
func _test_the_way_toward_her_is_on_the_sidewalk_nearer_her(t: TestRunner, map: CityMap) -> void:
	var route := _lesson_route(map)
	var lesson := TutorialLessons.Lesson.NOISE_WITH_LESS_ROOM
	var street := route.lesson_streets()[1]
	for band: Rect2i in [route.line_sidewalk(street), route.far_sidewalk(street)]:
		var her := map.tile_rect_to_world(band).get_center()
		var way := route.way_toward_her_along(lesson, her)
		t.check(way.size() == 2 and band.has_point(map.world_to_tile(way[0])) and band.has_point(map.world_to_tile(way[1])),
				"it runs along the sidewalk she is nearer (%s)" % [band])
		var box := map.tile_rect_to_world(_box(route.arrives_at(street))).get_center()
		t.check(way[1].distance_to(box) < way[0].distance_to(box), "toward the end she comes onto the street at")
		var home := route.way_toward_her_along(lesson, her, true)
		t.check(home.size() == 2 and home[0] == way[1] and home[1] == way[0], "and the other way walking home")
	t.check(_route(map).way_toward_her_along(lesson, Vector2.ZERO).is_empty(), "a route with no lesson (3) has none")
