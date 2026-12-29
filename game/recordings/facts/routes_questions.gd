extends RefCounted
## What is asked of a day's routes, of the ground they grew on, of a lesson day's walk and of a region's wall, for
## `game/crates/facts/tests/old_game/routes`. Made by `routes.gd`, one of these a city.
##
## What is asked of every tile is written as one number for each row of the map, which every answer of the row and its
## place goes into (`_row()`).

const Asking := preload("../base/asking.gd")
const Inputs := Asking.Inputs
const Answers := Asking.Answers
const Writer := preload("routes_file.gd")
const NOWHERE := Vector2i(-1, -1)
## The days on which both walks are asked: their own two and one on which other areas are calm.
const ASKED_OF_THE_WALKS: Array[int] = [1, 2, 12]

var _asking: Asking
var _map: CityMap
var _writer: Writer
var _file: FileAccess
var _seed: int
var _day := 0
var _rows: EventCatalogue
var _walks: Array[TutorialRoute] = []


func _init(asking: Asking, map: CityMap, writer: Writer, file: FileAccess, seed_value: int) -> void:
	_asking = asking
	_map = map
	_writer = writer
	_file = file
	_seed = seed_value
	_rows = EventCatalogue.new(EventCatalogue.shipped_charger_timing(), map.lattice())


## The two lesson walks, laid on the map as the game lays them, before any day begins.
func ask_of_the_city() -> void:
	var laid := TutorialWalks.on(_map)
	for walk: DaySpec.TutorialWalk in [DaySpec.TutorialWalk.FIRST, DaySpec.TutorialWalk.SECOND]:
		var route := laid.route_for(walk)
		_walks.append(route)
		_file.store_line("{\"which\":%d,\"walk\":%s}" % [_walks.size(), "null" if route == null else _writer.walk(route)])
	_ask("a wall", _wall)
	_ask("a wall in an alley", _alley_wall)
	_once("the rows made to stand", _sealed_rows)


func ask_of_a_day(day: int) -> void:
	_day = day
	var tree: RouteTree
	var walk: TutorialRoute = null
	var begun := Time.get_ticks_usec()
	if day == RouteTree.REFERENCE_DAY:
		tree = RouteTree.for_the_run(_map)
	else:
		walk = _begin(day)
		begun = Time.get_ticks_usec()
		tree = RouteTree.for_day(_map, day, walk)
	var grown := Time.get_ticks_usec()
	tree.corridor().walked_sidewalks(_map)
	tree.marks_the_kerb_at(Vector2i.ZERO)
	var read := Time.get_ticks_usec()
	ReachabilityGrid.build(_map)
	print("city %d, day %d: %d us to grow the routes, %d to make what is read of them, %d for a grid"
			% [_seed, day, grown - begun, read - grown, Time.get_ticks_usec() - read])
	_file.store_line("{\"day\":%d,\"routes\":%s}" % [day, _writer.routes(tree)])
	_once("the grid of the routes", _whole_grid.bind(tree.reachability_grid()))
	_once("the grid she walks", _whole_grid.bind(ReachabilityGrid.build(_map)))
	_ask("a flood", _flood.bind(ReachabilityGrid.build(_map)), 4)
	_once("the tree", _tree.bind(tree))
	_once("every tile of the tree", _tree_by_rows.bind(tree))
	_ask("the way ahead", _ahead.bind(tree))
	_once("the corridor", _whole_corridor.bind(tree.corridor()))
	_ask("a view of ground", _view.bind(tree.corridor()))
	if day in ASKED_OF_THE_WALKS:
		_ask_of_the_walks()


func _ask_of_the_walks() -> void:
	for route in _walks:
		if route != null:
			var which := "first" if route == _walks[0] else "second"
			_once("the %s walk" % which, _whole_walk.bind(route))
			_ask("a step of the %s walk" % which, _walk.bind(route))


## Paints the day's ground, with some calm areas used up and sometimes one fenced, and gives the walk the day has.
func _begin(day: int) -> TutorialRoute:
	var state := CityState.new()
	state.begin_day(_map.plans_by_block(), day)
	var act := Tuning.act_for_day(day)
	var nobody: Array[Vector2i] = []
	_map.set_spent_calm(nobody)
	_map.set_fenced_park_state(NOWHERE, 0, act)
	_map.repaint(state)
	var i := Inputs.new("the dawn %d %d" % [_seed, day])
	var calm := _map.calm_blocks_now().duplicate()
	var used := i.whole(0, 2)
	var spent: Array[Vector2i] = []
	for block: Vector2i in calm:
		if i.whole(1, 3) <= used:
			spent.append(block)
	var fenced := NOWHERE
	if not calm.is_empty() and i.whole(0, 3) == 0:
		fenced = calm[i.whole(0, calm.size() - 1)]
	_map.set_spent_calm(spent)
	_map.set_fenced_park_state(fenced, act if fenced != NOWHERE else 0, act)
	_map.repaint(state)
	var kind := DaySpec.for_day(day).tutorial_walk()
	var route: TutorialRoute = null
	if kind == DaySpec.TutorialWalk.FIRST:
		route = _walks[0]
	elif kind == DaySpec.TutorialWalk.SECOND:
		route = _walks[1]
	return null if route == null or route.has_its_park_among(spent) else route


func _ask(name: String, question: Callable, rarer := 1) -> void:
	_asking.ask("%s %d %d" % [name, _seed, _day], question, rarer)


func _once(name: String, question: Callable) -> void:
	_asking.ask("%s %d %d" % [name, _seed, _day], question, 1 << 40, 1)


# ---------------------------------------------------------------- what is written ---

## Many answers as one number that each of them, and the order they come in, goes into.
func _sum(sum: int, answer: int) -> int:
	return sum * 1099511628211 + answer + 1


func _cell_sum(sum: int, cell: Vector2i) -> int:
	return _sum(_sum(sum, cell.x), cell.y)


func _cells(o: Answers, cells: Array) -> void:
	var sum := 0
	for cell: Vector2i in cells:
		sum = _cell_sum(sum, cell)
	o.whole(cells.size())
	o.whole(sum)


func _rect(o: Answers, rect: Rect2i) -> void:
	o.cell(rect.position)
	o.cell(rect.size)


func _rects(o: Answers, rects: Array) -> void:
	o.whole(rects.size())
	for rect: Rect2i in rects:
		_rect(o, rect)


func _key(o: Answers, key: Vector3i) -> void:
	o.cell(Vector2i(key.x, key.y))
	o.whole(key.z)


func _keys(o: Answers, keys: Array) -> void:
	o.whole(keys.size())
	for key: Vector3i in keys:
		_key(o, key)


## `answer` of each tile, a tile round the map's edge too, row by row.
func _by_rows(o: Answers, answer: Callable) -> void:
	var size := _map.size_in_tiles()
	for y in range(-1, size.y + 1):
		var sum := 0
		for x in range(-1, size.x + 1):
			sum = _sum(sum, int(answer.call(Vector2i(x, y))))
		o.whole(sum)


## The same as one number for the whole map.
func _in_all(o: Answers, answer: Callable) -> void:
	var size := _map.size_in_tiles()
	var sum := 0
	for y in range(-1, size.y + 1):
		for x in range(-1, size.x + 1):
			sum = _sum(sum, int(answer.call(Vector2i(x, y))))
	o.whole(sum)


func _tile(i: Inputs) -> Vector2i:
	var size := _map.size_in_tiles()
	var x := i.whole(-2, size.x + 1)
	return Vector2i(x, i.whole(-2, size.y + 1))


## A place somewhere on `tile`, parts of a pixel and all.
func _place_on(i: Inputs, tile: Vector2i) -> Vector2:
	var rect := _map.tile_rect_to_world(Rect2i(tile, Vector2i.ONE))
	var x := i.share()
	return rect.position + rect.size * Vector2(x * 0.999, i.share() * 0.999)


func _heading(i: Inputs) -> Vector2:
	var ways: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]
	var way := i.whole(0, 5)
	if way < 4:
		return ways[way]
	var x := i.between(-1.0, 1.0)
	return Vector2(x, i.between(-1.0, 1.0))


# ------------------------------------------------------------------------ the ground ---

func _whole_grid(_i: Inputs, o: Answers, grid: ReachabilityGrid) -> void:
	o.whole(grid.node_count())
	_by_rows(o, grid.node_at)
	var cells := 0
	var tiles := 0
	var edges := 0
	for node in grid.node_count():
		cells = _cell_sum(cells, grid.cell_of(node))
		tiles = _cell_sum(tiles, grid.any_tile_of(node))
		for edge: Array in grid.neighbours(node):
			edges = _cell_sum(_cell_sum(_sum(edges, edge[0]), edge[1]), edge[2])
	o.whole(cells)
	o.whole(tiles)
	o.whole(edges)


## Everything reached from up to three tiles round discs and lines of blocked ones, and in how many steps.
func _flood(i: Inputs, o: Answers, grid: ReachabilityGrid) -> void:
	var sources: Array[Vector2i] = [_map.world_to_tile(_map.doorstep_world_position())]
	for _one in i.whole(0, 2):
		sources.append(_tile(i))
	if i.whole(0, 3) == 0:
		sources.pop_front()
	var blocked := {}
	for _one in i.whole(0, 60):
		var at := _tile(i)
		var reach := i.cell(1, 7)
		for y in reach.y:
			for x in reach.x:
				blocked[at + Vector2i(x, y)] = true
	var flood := grid.begin_flood(sources, blocked)
	var steps := 0
	while not flood.is_done():
		flood.advance()
		steps += 1
	o.whole(steps)
	var reached := flood.reached()
	_in_all(o, func(tile: Vector2i) -> bool: return grid.reaches(tile, blocked, reached))
	var whole := grid.flood(sources, blocked)
	_in_all(o, func(tile: Vector2i) -> bool: return grid.reaches(tile, blocked, whole))


# ------------------------------------------------------------------------ the routes ---

func _tree(_i: Inputs, o: Answers, tree: RouteTree) -> void:
	_cells(o, tree.cells())
	for segment in _map.street_network().segments():
		o.yes(tree.is_on_the_tree(segment.key()))
		o.yes(tree.walks_the_street(segment))
	for alley in _map.alley_lots():
		o.yes(tree.reaches_the_alley(_map, alley))
	_cells(o, tree.end_tiles().keys())
	# Which nodes of the tree are run through and not only ended at, and how many of its cells hold two of them.
	var cells := {}
	for node: int in tree._colours:
		o.yes(tree._through.has(node))
		cells[tree.reachability_grid().cell_of(node)] = true
	o.whole(tree._colours.size() - cells.size())
	o.place(tree.start())
	_cells(o, tree.junctions())
	_keys(o, tree.rim())
	var depths := 0
	var by_node := tree.node_depths()
	for node: int in by_node:
		depths = _sum(_sum(depths, node), by_node[node])
	o.whole(depths)
	var by_street := tree.segment_depths()
	_keys(o, by_street.keys())
	for key: Vector3i in by_street:
		o.whole(by_street[key])
	_keys(o, tree.gaps())


func _tree_by_rows(_i: Inputs, o: Answers, tree: RouteTree) -> void:
	_by_rows(o, tree.carries_a_route)
	_by_rows(o, tree.marks_the_kerb_at)
	_by_rows(o, func(tile: Vector2i) -> int:
		var sum := 0
		for branch in tree.branches_on(tile):
			sum = _sum(sum, branch)
		return sum)


## What lies ahead of her on the tree, from a place on a route's cell or, one time in eight, from anywhere.
func _ahead(i: Inputs, o: Answers, tree: RouteTree) -> void:
	var branches := tree.branches()
	var at := _place_on(i, _tile(i))
	if not branches.is_empty() and i.whole(0, 7) > 0:
		var branch := branches[i.whole(0, branches.size() - 1)]
		var route: Array = branch.routes[i.whole(0, branch.routes.size() - 1)]
		var rect := _map.route_cells().rect_of(route[i.whole(0, route.size() - 1)])
		at = _place_on(i, rect.position + Vector2i(i.whole(0, rect.size.x - 1), 0))
	var heading := _heading(i)
	var limit := i.between(0.0, 2500.0) if i.whole(0, 3) > 0 else INF
	var ahead := tree.cells_ahead(at, heading, limit)
	o.whole(ahead.size())
	for cell: Vector2i in ahead:
		o.cell(cell)
		o.number(ahead[cell])
	for _one in 4:
		var there := _place_on(i, _map.world_to_tile(at) + i.cell(-12, 12))
		o.yes(tree.is_ahead(at, heading, there))
		o.place(tree.cell_centre(_map.route_cells().cell_of(_map.world_to_tile(there))))


func _whole_corridor(_i: Inputs, o: Answers, corridor: Corridor) -> void:
	_by_rows(o, corridor.depth)
	_by_rows(o, corridor.carries_a_route)
	_by_rows(o, corridor.is_in_a_gap)
	_cells(o, corridor.route_junctions())
	for segment in _map.street_network().segments():
		o.whole(corridor.view_of(segment))
	for walked: Array in corridor.walked_sidewalks(_map):
		var segment: StreetNetwork.Segment = walked[0]
		_key(o, segment.key())
		_rect(o, walked[1])
		o.rect(walked[2])


func _view(i: Inputs, o: Answers, corridor: Corridor) -> void:
	var at := _tile(i)
	o.whole(corridor.view_of_ground(Rect2i(at, i.cell(0, 9))))


# ----------------------------------------------------------------------- the lesson walk ---

func _whole_walk(_i: Inputs, o: Answers, route: TutorialRoute) -> void:
	o.cell(route.park_block())
	_key(o, route.doorstep_street().key())
	_cells(o, route.junctions())
	_cells(o, route.ground().keys())
	_cells(o, route.kept_ground().keys())
	_cells(o, route.line_ground().keys())
	_cells(o, route.corners_of_the_line().keys())
	_cells(o, route.remembered_park_junction())
	_rects(o, route.units_past_the_first_block())
	_rects(o, route.left_open_units())
	_rects(o, route.ground_where_the_cars_come_in())
	_rects(o, route.ground_where_a_car_waits_for_her())
	_rects(o, route.ground_before_the_crossing_with_cars())
	_rects(o, route.ground_over_the_crossing_with_cars())
	var crossed := route.street_crossed_with_cars()
	o.yes(crossed != null)
	if crossed != null:
		_key(o, crossed.key())
	_rects(o, route.quiet_ground())
	_rect(o, route.remembered_park())
	o.yes(route.is_walked_again())
	o.yes(route.reaches_a_second_area())
	for y in range(-1, 12):
		for x in range(-1, 12):
			o.yes(route.has_its_park_among([Vector2i(x, y)] as Array[Vector2i]))
	for segment in _map.street_network().segments():
		o.cell(route.arrives_at(segment))
		_rect(o, route.line_sidewalk(segment))
		_rect(o, route.far_sidewalk(segment))
		o.yes(route.leaves_open(segment))
	_by_rows(o, route.steps_along)
	_by_rows(o, route.runs_over)
	_by_rows(o, func(tile: Vector2i) -> int: return _cell_sum(0, route.way_on(tile)))
	_by_rows(o, func(tile: Vector2i) -> int: return _cell_sum(0, route.way_to_park(tile)))
	_by_rows(o, route.is_beside_its_park)
	_by_rows(o, route.touches_its_park)
	_by_rows(o, route.has_in_its_park)
	_by_rows(o, route.place_at)
	for lesson: TutorialLessons.Lesson in TutorialLessons.Lesson.values():
		_in_all(o, func(tile: Vector2i) -> bool: return route.is_on_lesson(lesson, tile))
		_in_all(o, func(tile: Vector2i) -> bool: return route.is_coming_to_lesson(lesson, tile))
		_in_all(o, func(tile: Vector2i) -> bool: return route.is_coming_to_lesson(lesson, tile, true))
		_in_all(o, func(tile: Vector2i) -> bool: return route.lies_toward_the_park(lesson, tile))
	var bend := route.bend()
	o.yes(bend != null)
	if bend != null:
		o.cell(bend.came_by())
		o.cell(bend.way_on())
		_rects(o, bend.sidewalks_ahead())
		_by_rows(o, bend.is_past)
		_by_rows(o, bend.corner_at)
		_by_rows(o, bend.has_the_way_on_from)


func _walk(i: Inputs, o: Answers, route: TutorialRoute) -> void:
	var ground := route.ground().keys()
	var tile: Vector2i = ground[i.whole(0, ground.size() - 1)]
	var at := _place_on(i, tile)
	o.place(route.facing_from(at))
	var heading := _heading(i)
	for lesson: TutorialLessons.Lesson in TutorialLessons.Lesson.values():
		o.yes(route.has_turned_onto_lesson(lesson, tile, heading))
		o.places(route.way_toward_her_along(lesson, at, i.yes()))


# ----------------------------------------------------------------------- a region's wall ---

func _plan(o: Answers, plan: EventPlan) -> void:
	var row := plan.row()
	o.text(row.id())
	o.whole(row.sidewalk_lane())
	o.whole(row.look().guard_sides().size())
	o.place(plan.placed_at())
	o.place(plan.faces())
	o.number(plan.obstructs_within())
	for disc in plan.body_ground().as_discs():
		o.number(disc.x)
		o.number(disc.y)
		o.number(disc.z)
	o.rect(plan.body_ground().box())
	o.rect(plan.shut_ground().box())


## A wall at each end of a street, by the row of a region's wall and by one other, with doors of houses here and there.
func _wall(i: Inputs, o: Answers) -> void:
	var rows: Array[EventDef] = []
	for row in _rows.all():
		if row.body().obstructs_within() > 0.0 and not row.ends_the_day() and not row.detains_her():
			rows.append(row)
	var streets := _map.street_segments()
	var segment := streets[i.whole(0, streets.size() - 1)]
	_key(o, segment.key())
	var doors: FrontPlaces = FrontPlaces.new() if i.whole(0, 3) > 0 else null
	var street := _map.tile_rect_to_world(segment.tile_rect())
	for _one in i.whole(0, 9):
		var x := i.between(street.position.x, street.end.x)
		if doors != null:
			doors.add(Vector2(x, street.position.y))
	var other := rows[i.whole(0, rows.size() - 1)].id()
	for id: String in ["roadblock", other]:
		for at_a: bool in [true, false]:
			var wall := SealPlanner.place_hard_on(_rows, _map, segment, id, at_a, doors)
			o.whole(wall.size())
			for body in wall:
				_plan(o, body)
			o.places(PackedVector2Array(SealPlanner.lights_in_a_wall(_map, segment, wall)))


## A wall in each mouth of an alley: a round one, and one of a row that fills what it stands in, beside up to three bodies
## of any row, which stand in its way or do not.
func _alley_wall(i: Inputs, o: Answers) -> void:
	var all := _rows.all()
	var filling := all.filter(func(row: EventDef) -> bool: return row.body().fills_as() != &"")
	var alleys := _map.alley_lots()
	var alley := alleys[i.whole(0, alleys.size() - 1)]
	var vertical := alley.size.x < alley.size.y
	var reach := SealPlanner.alley_mouth_body_reach(_map.lattice(), vertical)
	o.number(reach)
	var draft := SealPlanner.sealed_draft(_rows.by_id("roadblock"), true)
	draft.body(_rows.by_id("roadblock").body().reshaped(GroundShape.point(reach)))
	var doors: Array[EventPlan] = []
	var middle := _map.tile_rect_to_world(alley).get_center()
	for _one in i.whole(0, 3):
		var row := all[i.whole(0, all.size() - 1)]
		var along := i.between(-200.0, 200.0)
		var across := i.between(-60.0, 60.0)
		doors.append(EventPlan.new(row, middle + (Vector2(across, along) if vertical else Vector2(along, across))))
	for row: EventDef in [draft.build(), filling[i.whole(0, filling.size() - 1)]]:
		for at_start: bool in [true, false]:
			_plan(o, SealPlanner.alley_mouth_wall(_map, alley, vertical, at_start, row, doors))


func _sealed_rows(_i: Inputs, o: Answers) -> void:
	for row in _rows.all():
		for at_the_curb: bool in [true, false]:
			var sealed := SealPlanner.sealed_variant(row, at_the_curb)
			o.text(sealed.id())
			o.whole(sealed.sidewalk_lane())
			o.text(sealed.leaves_behind() + sealed.scar_id() + sealed.calls_in())
			o.number(sealed.body().obstructs_within())
