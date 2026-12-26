extends "city_file.gd"
## A day's routes and a lesson day's walk as JSON, in the forms `ROUTES_FORM` and `LESSON_WALK_FORM` of
## `game/crates/facts/src/record/forms.rs`: what the new game's part `routes` will hand to `RouteTree::grown()` and
## `TutorialRoute::laid()`. A walk is written without the form's `slots`, which `walk()` leaves out.


func routes(tree: RouteTree) -> String:
	return "{%s}" % ",".join([
		_named("branches", _list(tree.branches(), _branch)),
		_named("parents", _pairs(tree._parent, _whole, _whole)),
		_named("branches_of_node", _pairs(tree._colours, _whole, _set_of_wholes)),
		_named("home_nodes", _list(tree._home.keys(), _whole)),
		_named("home_street", _street_or_none(tree.street_it_starts_in())),
		_named("streets", _list(tree.streets_on_the_walk(), _segment)),
		_named("adopted", _list(tree._adopted, _tiles)),
		_named("end_tiles", _list(tree.end_tiles().keys(), _cell)),
		_named("corridor", _corridor(tree.corridor())),
	])


func walk(route: TutorialRoute) -> String:
	return "{%s}" % ",".join([
		_named("doorstep_street", _segment(route.doorstep_street())),
		_named("junctions", _tiles(route.junctions())),
		_named("lesson_streets", _list(route.lesson_streets(), _segment)),
		_named("lessons", _pairs(route._layout._streets, _lesson, _whole)),
		_named("sides", _list(route._line(), _whole)),
		_named("left_open", _list(route.left_open_units(), _cells)),
		_named("also_open", _list(route._also_open, _segment)),
		_named("park_block", _cell(route.park_block())),
		_named("park_rect", _cells(route._park_rect)),
		_named("park_street", _street_or_none(route._park_street)),
		_named("remembered_park", _cells(route.remembered_park())),
		_named("units", _list(route._route_units(), _unit)),
		_named("bend", "null" if route.bend() == null else _bend(route.bend())),
		_named("side_street_mouths", _list(route.side_street_mouths(), _mouth)),
		_named("alley_mouths", _list(route.alley_mouths(), _alley_mouth)),
		_named("named_mouths", _pairs(route.named_mouths(), _four, _text)),
		_named("kept_ground", _tiles(route.kept_ground().keys())),
	])


func _tiles(of: Array) -> String:
	return _list(of, _cell)


func _set_of_wholes(of: Dictionary) -> String:
	return _list(of.keys(), _whole)


func _segment(of: StreetNetwork.Segment) -> String:
	return _street(of.key())


func _street_or_none(of: StreetNetwork.Segment) -> String:
	return "null" if of == null else _segment(of)


func _branch(of: RouteTree.Branch) -> String:
	return "{%s,%s}" % [_named("area", _cell(of.area)), _named("routes", _list(of.routes, _tiles))]


func _corridor(of: Corridor) -> String:
	return "{%s}" % ",".join([
		_named("node_depth", _text(of._node_depth.hex_encode())),
		_named("segment_depth", _pairs(of._segment_depth, _street, _whole)),
		_named("gaps", _list(of._gaps.keys(), _street)),
		_named("junctions", _tiles(of.route_junctions())),
		_named("home_street", _street_or_none(of.street_it_starts_in())),
	])


func _lesson(of: TutorialLessons.Lesson) -> String:
	return _text(str(TutorialLessons.Lesson.find_key(of)))


func _unit(of: TutorialRoute._Unit) -> String:
	return "{%s}" % ",".join([_named("rect", _cells(of._rect)), _named("step", _cell(of._step)),
		_named("starts_after", str(of._start)), _named("is_street", _yes(of._is_street))])


func _bend(of: TutorialRoute.Bend) -> String:
	return "{%s}" % ",".join([_named("came_by", _cell(of.came_by())), _named("way_on", _cell(of.way_on())),
		_named("corners", _list(of._corners, _cells)), _named("ahead", _list(of._ahead, _cells)),
		_named("ground", _list(of._ground, _cells)), _named("beyond", _list(of._beyond, _cells))])


func _mouth(of: Array) -> String:
	return "[%s,%s]" % [_segment(of[0]), _yes(of[1])]


func _alley_mouth(of: Array) -> String:
	return "[%s,%s]" % [_cells(of[0]), _yes(of[1])]
