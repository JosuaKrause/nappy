extends RefCounted
## `WayToRoute`: how far a tile is from the route's ground by walking, and the one screen step that
## brings her nearer, which the wrong-way bubble's arrow points. Alone, with no watcher.
##
## **The field is swept over the map's own tile grid** (`CityMap.walk_field_from()`), so the ground is
## a real `CityMap` of streets (`StreetMap.full()`), laid and shut through the map's own writers
## (`fill_rect()`, `close_streets()`, `seal_soft_tile()`); a stand-in that overrides `tile_at()` would
## not be swept. The route is a fake that extends `TutorialRoute` and answers the ground the case
## sets: the street across the screen from junction (2, 2) to (3, 2) and the box at (3, 2), so that the
## street east of that box, the one south of it and the box a street away are all off it.

## A route that answers the ground set on it.
class _Route extends TutorialRoute:
	var _ground := {}

	func _init(ground: Dictionary) -> void:
		super(null, StreetNetwork.Segment.new(Lattices.game(), Vector2i(0, 0), true), [] as Array[StreetNetwork.Segment],
				[] as Array[Vector2i], Vector2i.ZERO, Rect2i())
		_ground = ground

	## Overrides TutorialRoute.runs_over.
	func runs_over(tile: Vector2i) -> bool:
		return _ground.has(tile)

	## Overrides TutorialRoute.ground.
	func ground() -> Dictionary:
		return _ground

func run(t: TestRunner) -> void:
	var map := StreetMap.full()
	var route := _route(map)
	var way := WayToRoute.new(map)
	way.begin_walk(route)
	_test_on_the_route_there_is_no_way(t, way, route)
	_test_a_side_streets_every_lane_points_along_the_street_to_the_box(t, way)
	_test_round_a_corner_it_points_along_the_street_she_is_on(t, way)
	_test_a_box_off_the_route_points_into_the_street_that_leads_back(t, way)
	_test_open_ground_points_straight_and_a_tie_goes_against_her_heading(t, map)
	_test_a_soft_seal_on_her_lane_is_walked_round(t)
	_test_ground_behind_a_closed_street_has_no_way(t)
	_test_a_new_walk_forgets_the_last_field(t, map, way)
	_test_one_step_the_way_it_points_is_always_one_nearer(t)
	_test_a_street_is_shut_when_neither_sidewalk_can_be_walked_through(t)

func _box(junction: Vector2i) -> Rect2i:
	return Lattices.game().box_rect(junction)

## The street across the screen between junction `junction` and the one east of it.
func _east_street(junction: Vector2i) -> Rect2i:
	return Lattices.game().street_rect(junction, true)

## The street up the screen between junction `junction` and the one south of it.
func _south_street(junction: Vector2i) -> Rect2i:
	return Lattices.game().street_rect(junction, false)

func _route(map: CityMap) -> TutorialRoute:
	var ground := {}
	for rect: Rect2i in [_east_street(Vector2i(2, 2)), _box(Vector2i(3, 2))]:
		for tile in map.rect_tiles(rect):
			ground[tile] = true
	return _Route.new(ground)

func _test_on_the_route_there_is_no_way(t: TestRunner, way: WayToRoute, route: TutorialRoute) -> void:
	var on := _box(Vector2i(3, 2)).position + Vector2i(2, 3)
	t.check(route.runs_over(on) and way.steps_from(on) == 0 and way.toward(on, Vector2.RIGHT) == Vector2i.ZERO,
			"on the route's ground it is nought steps and there is no way to point")

## **Each lane of a side street**, the carriageway's included, points along the street to the box: k
## tiles out is k plus one steps, for a street across the screen and for one up it. Fails where a
## carriageway has no answer, which is what the straight walk gave.
func _test_a_side_streets_every_lane_points_along_the_street_to_the_box(t: TestRunner,
		way: WayToRoute) -> void:
	var east := _east_street(Vector2i(3, 2))
	var south := _south_street(Vector2i(3, 2))
	var asked := 0
	var all_true := true
	for k: int in [0, 3, 7]:
		for lane in east.size.y:
			var across := east.position + Vector2i(k, lane)
			all_true = all_true and way.steps_from(across) == k + 1 \
					and way.toward(across, Vector2.RIGHT) == Vector2i.LEFT
			asked += 1
		for lane in south.size.x:
			var up := south.position + Vector2i(lane, k)
			all_true = all_true and way.steps_from(up) == k + 1 and way.toward(up, Vector2.DOWN) == Vector2i.UP
			asked += 1
	t.check(asked == 3 * (Lattices.across().width() + Lattices.up().width()) and all_true,
			"every lane of the street east of the route's box points left to it and of the street south of it up, k tiles out being k + 1 steps (%d asked)" % asked)

## **Round a corner**: the box south of the route's box is off it, the street east of that box leads
## away, and its every lane, the tile nearest the corner included, points along it toward the corner,
## never across it toward the route's bearing.
func _test_round_a_corner_it_points_along_the_street_she_is_on(t: TestRunner, way: WayToRoute) -> void:
	var street := _east_street(Vector2i(3, 3))
	var all_true := true
	var asked := 0
	for k: int in [0, 1, 5]:
		for lane in street.size.y:
			var tile := street.position + Vector2i(k, lane)
			var next := tile + Vector2i.LEFT
			all_true = all_true and way.toward(tile, Vector2.UP) == Vector2i.LEFT \
					and way.steps_from(next) == way.steps_from(tile) - 1
			asked += 1
	t.check(asked == 3 * Lattices.across().width() and all_true,
			"every lane of the street round the corner points along it toward the corner (%d asked)" % asked)

## **A box off the route points into the street that leads back**, from every tile of it: the box at
## the far end of the route's street, the box east of the route's box and the box a street south of it.
func _test_a_box_off_the_route_points_into_the_street_that_leads_back(t: TestRunner, way: WayToRoute) -> void:
	var cases := {Vector2i(2, 2): Vector2i.RIGHT, Vector2i(4, 2): Vector2i.LEFT, Vector2i(3, 3): Vector2i.UP}
	for junction: Vector2i in cases:
		var map := StreetMap.full()
		var asked := 0
		var all_true := true
		for tile in map.rect_tiles(_box(junction)):
			all_true = all_true and way.toward(tile, Vector2.ZERO) == cases[junction] \
					and way.steps_from(tile) > 0
			asked += 1
		t.check(asked == _box(junction).get_area() and all_true,
				"every tile of the box at junction %s points %s, into the street that leads back" % [junction, cases[junction]])

## **Open ground beside the route points straight at it**, and of two ways equally short she takes the
## one more against her heading: she is walking away from the route, so the way back is the likelier.
func _test_open_ground_points_straight_and_a_tie_goes_against_her_heading(t: TestRunner,
		map: CityMap) -> void:
	var plaza := StreetMap.full()
	var near := Rect2i(_box(Vector2i(2, 2)).position + Vector2i(8, -3), Vector2i(3, 3))
	var corner := Rect2i(_east_street(Vector2i(3, 2)).position + Vector2i(0, -4), Vector2i(4, 4))
	plaza.fill_rect(near, GameEnums.TileType.PARK)
	plaza.fill_rect(corner, GameEnums.TileType.PARK)
	var way := WayToRoute.new(plaza)
	way.begin_walk(_route(plaza))
	t.check(map.is_walkable(near.position) == false and plaza.is_walkable(near.position),
			"the plaza is ground laid where the street map has a block")
	var beside := near.position + Vector2i(1, 0)
	t.check(way.steps_from(beside) == 3 and way.toward(beside, Vector2.UP) == Vector2i.DOWN,
			"open ground beside the route's street points straight at it")
	var tie := corner.position + Vector2i(1, 2)
	t.check(way.toward(tie, Vector2.UP) == Vector2i.DOWN and way.toward(tie, Vector2.RIGHT) == Vector2i.LEFT
			and way.toward(tie, Vector2.DOWN) == Vector2i.LEFT,
			"of two equal walks from open ground she takes the one more against her heading")

## **A seal on her lane is walked round**: two tiles behind it she walks on along the street, next to
## it the step to the road, and never the step into it; on the seal's own tile, one more than its best
## neighbor and the step to it.
func _test_a_soft_seal_on_her_lane_is_walked_round(t: TestRunner) -> void:
	var map := StreetMap.full()
	var street := _east_street(Vector2i(3, 2))
	var seal := street.position + Vector2i(5, 0)
	map.seal_soft_tile(seal)
	var way := WayToRoute.new(map)
	way.begin_walk(_route(map))
	var behind := seal + Vector2i(2, 0)
	var beside := seal + Vector2i(1, 0)
	t.check(way.toward(behind, Vector2.RIGHT) == Vector2i.LEFT,
			"two tiles behind the seal she walks on along the street")
	t.check(way.toward(beside, Vector2.RIGHT) == Vector2i.DOWN,
			"next to the seal the step is to the road, never into it")
	t.check(way.steps_from(seal) == way.steps_from(seal + Vector2i.LEFT) + 1
			and way.toward(seal, Vector2.RIGHT) == Vector2i.LEFT,
			"on the seal's own tile it is one more than the best neighbor, toward it")
	t.check(way.steps_from(beside) == way.steps_from(beside + Vector2i.DOWN) + 1,
			"the seal is shut in the sweep, so the walk goes round it")

## **Ground reached only through closed streets has no way**, and no arrow: the box east of the route's
## box with all four of its streets closed.
func _test_ground_behind_a_closed_street_has_no_way(t: TestRunner) -> void:
	var map := StreetMap.full()
	var street := _east_street(Vector2i(3, 2))
	var closures: Array[RoadClosure] = []
	for rect: Rect2i in [street, _east_street(Vector2i(4, 2)), _south_street(Vector2i(4, 1)),
			_south_street(Vector2i(4, 2))]:
		closures.append(FakeClosure.new(map.rect_tiles(rect)))
	map.close_streets(closures)
	t.check(map.is_closed(street.position), "the streets are closed")
	var way := WayToRoute.new(map)
	way.begin_walk(_route(map))
	var far := _box(Vector2i(4, 2)).position + Vector2i(2, 2)
	t.check(way.steps_from(far) < 0 and way.toward(far, Vector2.RIGHT) == Vector2i.ZERO,
			"past the closed street she cannot walk back: no steps, no arrow")

## **A new walk forgets the field**: the next route's answers, and none with no route.
func _test_a_new_walk_forgets_the_last_field(t: TestRunner, map: CityMap, way: WayToRoute) -> void:
	var street := _east_street(Vector2i(3, 2))
	var tile := Vector2i(street.end.x - 3, street.position.y + 2)
	var before := way.steps_from(tile)
	var ground := {}
	for tile_on in map.rect_tiles(_box(Vector2i(4, 2))):
		ground[tile_on] = true
	way.begin_walk(_Route.new(ground))
	t.check(before > 3 and way.steps_from(tile) == 3 and way.toward(tile, Vector2.ZERO) == Vector2i.RIGHT,
			"with the box east of it as the route, the same tile is three steps from that and points right")
	way.begin_walk(null)
	t.check(way.steps_from(tile) < 0 and way.toward(tile, Vector2.ZERO) == Vector2i.ZERO,
			"with no route there is no way")

## **The invariant**: from every walkable tile round the route with a way, one step the way it points
## lands on a tile exactly one nearer, never on a sealed tile, so an arrow followed tile by tile
## reaches the route in as many steps as the field says.
func _test_one_step_the_way_it_points_is_always_one_nearer(t: TestRunner) -> void:
	var map := StreetMap.full()
	var closed := _east_street(Vector2i(4, 3))
	map.close_streets([FakeClosure.new(map.rect_tiles(closed))] as Array[RoadClosure])
	var sealed := {}
	for offset: Vector2i in [Vector2i(5, 0), Vector2i(9, 5), Vector2i(2, 2)]:
		sealed[_east_street(Vector2i(3, 2)).position + offset] = true
		sealed[_south_street(Vector2i(3, 2)).position + offset] = true
	for tile: Vector2i in sealed:
		map.seal_soft_tile(tile)
	var way := WayToRoute.new(map)
	way.begin_walk(_route(map))
	var asked := 0
	var nearer := true
	var ways_exist := true
	for tile in map.rect_tiles(Rect2i(_box(Vector2i(1, 1)).position, _box(Vector2i(5, 4)).position)):
		if not map.is_walkable(tile) or sealed.has(tile) or map.is_closed(tile):
			continue
		var distance := way.steps_from(tile)
		if distance <= 0:
			continue
		var step := way.toward(tile, Vector2.RIGHT)
		ways_exist = ways_exist and step != Vector2i.ZERO
		nearer = nearer and way.steps_from(tile + step) == distance - 1 \
				and not sealed.has(tile + step) and not map.is_closed(tile + step)
		asked += 1
	t.check(asked > 1000 and ways_exist and nearer,
			"one step the way the arrow points lands exactly one nearer, on no shut tile (%d tiles asked)" % asked)

## **A shut street**: open with nothing on it and with one sidewalk sealed, the road being no way through;
## shut with both sidewalks sealed, anywhere along them, or closed; and nothing off a street is shut, a
## junction box beside sealed streets included.
func _test_a_street_is_shut_when_neither_sidewalk_can_be_walked_through(t: TestRunner) -> void:
	var map := StreetMap.full()
	var way := WayToRoute.new(map)
	var street := _east_street(Vector2i(3, 2))
	var bands := map.lattice().sidewalk_bands(street, true)
	var on_it: Array[Vector2i] = [street.position, street.position + street.size / 2, street.end - Vector2i.ONE]
	var asked := 0
	for tile in on_it:
		t.check(not way.is_on_a_shut_street(tile), "an open street is not shut at %s" % tile)
		asked += 1
	for y in range(bands[0].position.y, bands[0].end.y):
		map.seal_soft_tile(Vector2i(street.position.x + 3, y))
	t.check(not way.is_on_a_shut_street(on_it[1]), "with one sidewalk sealed the other goes through")
	for y in range(bands[1].position.y, bands[1].end.y):
		map.seal_soft_tile(Vector2i(street.end.x - 4, y))
	for tile in on_it:
		t.check(way.is_on_a_shut_street(tile),
				"with each sidewalk sealed somewhere along it the street is shut at %s, the road open" % tile)
		asked += 1
	t.check(not way.is_on_a_shut_street(_box(Vector2i(4, 2)).position), "a junction box beside it is no shut street")
	t.check(not way.is_on_a_shut_street(_south_street(Vector2i(3, 2)).position), "and the street round the corner is open")
	var closed := _east_street(Vector2i(4, 3))
	map.close_streets([FakeClosure.new(map.rect_tiles(closed))] as Array[RoadClosure])
	t.check(way.is_on_a_shut_street(closed.position), "a closed street is shut")
	t.check(asked == 2 * on_it.size(), "the tiles were asked (%d)" % asked)
