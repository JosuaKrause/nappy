extends RefCounted
## `Corridor`, the ground today's routes run through, here only for the view a whole street is in
## (`view_of()`, inbox #1185 in gentle-owl): on the route, route-adjacent (beside the routes, where day 13's
## dawn stands its roadblocks and the task's swap takes a section), or off the route. `carries_a_route()`
## says which cells a route runs along. Checked on a
## corridor made of a tree whose routes are set by hand (`tests/fake_route_tree.gd`): a route east
## along the street from junction (2, 2) to (4, 2), which crosses the junctions (2, 2), (3, 2) and
## (4, 2).

func run(t: TestRunner) -> void:
	_test_each_street_is_in_one_of_the_three_views(t)
	_test_ground_beyond_the_streets_is_told_its_view(t)
	_test_only_the_cells_a_route_runs_along_carry_it(t)

func _corridor() -> Corridor:
	var tree := FakeRouteTree.new(CityMap.new(Lattices.game())).set_routes(
			[Vector3i(2, 2, 0), Vector3i(3, 2, 0)] as Array[Vector3i],
			[Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2)] as Array[Vector2i])
	return Corridor.of(tree)

static func _street(key: Vector3i) -> StreetNetwork.Segment:
	return StreetNetwork.Segment.new(Lattices.game(), Vector2i(key.x, key.y), key.z == 0)

func _test_each_street_is_in_one_of_the_three_views(t: TestRunner) -> void:
	var corridor := _corridor()
	t.check(corridor.view_of(_street(Vector3i(2, 2, 0))) == PlacementView.View.ON_THE_ROUTE,
			"a street a route runs along is on the route, both its sidewalks")
	t.check(corridor.view_of(_street(Vector3i(3, 2, 1))) == PlacementView.View.ROUTE_ADJACENT
			and corridor.view_of(_street(Vector3i(3, 1, 1))) == PlacementView.View.ROUTE_ADJACENT
			and corridor.view_of(_street(Vector3i(4, 2, 0))) == PlacementView.View.ROUTE_ADJACENT,
			"a street running south or north from a junction the route crosses, or on east past its "
			+ "end, is route-adjacent")
	t.check(corridor.view_of(_street(Vector3i(6, 6, 0))) == PlacementView.View.OFF_THE_ROUTE
			and corridor.view_of(_street(Vector3i(2, 3, 1))) == PlacementView.View.OFF_THE_ROUTE,
			"and a street none of whose junctions a route crosses, even one a block away, is off the route")
	t.check(Corridor.of(null).view_of(_street(Vector3i(2, 2, 0))) == PlacementView.View.OFF_THE_ROUTE,
			"a corridor with no tree has every street off the route")

## Ground beyond the streets (`view_of_ground()`) is in the view of the nearest of its tiles to the
## routes: a rect reaching over a route street's tiles is on the route, one reaching only a street
## beside the routes route-adjacent, one inside a block off the route.
func _test_ground_beyond_the_streets_is_told_its_view(t: TestRunner) -> void:
	var corridor := _corridor()
	var route_tile := _street(Vector3i(2, 2, 0)).tile_rect().get_center()
	var beside_tile := _street(Vector3i(3, 2, 1)).tile_rect().get_center()
	var block := Rect2i(Lattices.game().box_origin(Vector2i(6, 6)) + Vector2i.ONE * Lattices.up().width(),
			Vector2i(2, 2))
	t.check(corridor.view_of_ground(Rect2i(route_tile, Vector2i(2, 2)))
			== PlacementView.View.ON_THE_ROUTE, "ground reaching a route street is on the route")
	t.check(corridor.view_of_ground(Rect2i(beside_tile, Vector2i(2, 2)))
			== PlacementView.View.ROUTE_ADJACENT, "ground reaching only a street beside it is route-adjacent")
	t.check(corridor.view_of_ground(block) == PlacementView.View.OFF_THE_ROUTE,
			"and ground inside a block far off is off the route")

## `carries_a_route()` is the cell grain: a cell the tree runs along (zero steps off it) carries one, and
## a cell one step beside it, two steps off it or off the grid altogether does not. Cells are drawn on a
## strip of sidewalk, with the steps off the tree set by hand.
func _test_only_the_cells_a_route_runs_along_carry_it(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game())
	map.fill_rect(Rect2i(0, 0, 12, Lattices.across().width()), GameEnums.TileType.SIDEWALK)
	var on := Vector2i(0, 0)
	var beside := Vector2i(2, 0)
	var further := Vector2i(4, 0)
	var tree := FakeRouteTree.new(map).set_depths_of_cells({on: 0, beside: 1, further: 2})
	var corridor := Corridor.of(tree)
	t.check(corridor.carries_a_route(on), "a cell on the tree carries a route")
	t.check(not corridor.carries_a_route(beside), "a cell one step beside the tree carries none")
	t.check(not corridor.carries_a_route(further), "a cell two steps off the tree carries none")
	t.check(not corridor.carries_a_route(Vector2i(40, 40)), "ground off the strip carries none")
