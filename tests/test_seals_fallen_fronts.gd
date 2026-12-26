extends RefCounted
## **A fallen house front among the day's seals** (`SealPlanner.plan_day()`, handed `FallPlaces`): it lies where a wall of a house could
## fall and as that wall's heap, no house loses two walls in one day, a wall whose heap would lie where none may (over a tree's pit, on
## the ground of her walk, before a house's door, across an alley's mouth) is passed over for the next, and the same streets are shut as
## without the houses, by another picture where no wall can lie. On hand-laid streets with walls set down by hand, since which walls a generated city has is the
## houses' to say (`tests/test_city_buildings.gd`).

const DAY := 9
const DRAWS := 12
## How far along its street each of the two walls of `_two_walls()` lies, in px: far enough apart that a heap at one leaves the other free.
const NEAR := 90.0
const FAR := 230.0

## The hand-laid streets with what `standing` stands on them.
class _Planted extends CityMap:
	var _standing := CityFixtures.none()

	func plant(standing: Array[Fixture]) -> void:
		_standing = CityFixtures.new(standing, grid())

	## Overrides WorldMap.fixtures.
	func fixtures() -> CityFixtures:
		return _standing

func run(t: TestRunner) -> void:
	_test_a_front_falls_only_off_a_house(t)
	_test_no_house_loses_two_walls(t)
	_test_a_street_no_wall_can_fall_into_is_shut_all_the_same(t)
	_test_a_heap_may_lie_at_either_of_two_walls(t)
	_test_no_heap_lies_over_a_trees_pit(t)
	_test_no_heap_lies_on_her_walk(t)
	_test_no_heap_lies_before_a_door(t)
	_test_no_heap_lies_across_an_alleys_mouth(t)

## The streets of the game's whole lattice with nothing else on them.
func _map() -> _Planted:
	var lattice := Lattices.game()
	var map := _Planted.new(lattice, lattice.box_rect(Tuning.CITY_BLOCKS).end)
	map.index_posts()
	StreetLayout.lay(map)
	return map

func _plan(map: CityMap, draw: int, falls: FallPlaces, walk: RouteSource = null, doors: FrontPlaces = null) -> Array[EventPlan]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("fallen fronts:%d" % draw)
	var none: Array[EventPlan] = []
	return SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(DAY), walk if walk != null else FakeRouteTree.new(map), rng, {},
			null, null, none, none, null, doors, null, falls)

func _heaps(plans: Array[EventPlan]) -> Array[EventPlan]:
	return plans.filter(func(plan: EventPlan) -> bool: return plan.row().look().picture() == EventDef.Look.COLLAPSED_FRONTAGE)

## A wall over the middle of every street of `map`, off a house of its own, or all of them off one.
func _walls(map: CityMap, off_one_house: bool) -> FallPlaces:
	var falls := FallPlaces.new()
	var houses := 0
	for segment in map.street_network().segments():
		if map.has_street(segment.key()):
			houses += 0 if off_one_house else 1
			falls.add(segment.key(), WallFall.new(Rect2i(houses * 10, 0, 8, 9), WallFall.Wall.SOUTH if segment.horizontal else WallFall.Wall.EAST,
					map.tile_rect_to_world(segment.tile_rect()).get_center(), 2, houses % 6))
	return falls

func _streets_shut(map: CityMap, plans: Array[EventPlan]) -> Dictionary[Vector3i, bool]:
	var shut: Dictionary[Vector3i, bool] = {}
	for plan in plans:
		for segment in map.street_network().segments():
			if segment.tile_rect().has_point(map.world_to_tile(plan.placed_at())):
				shut[segment.key()] = true
	return shut

func _test_a_front_falls_only_off_a_house(t: TestRunner) -> void:
	var map := _map()
	var fell := 0
	for draw in DRAWS:
		var falls := _walls(map, false)
		var heaps := _heaps(_plan(map, draw, falls))
		t.check(heaps.size() == falls.fallen().size(), "draw %d: a wall fell for each heap (%d, %d)" % [draw, falls.fallen().size(), heaps.size()])
		for heap in heaps:
			fell += 1
			t.check(falls.fallen().any(func(fall: WallFall) -> bool:
						return fall.middle() == heap.placed_at() and fall.heap() == heap.row().body().loops_as()),
					"draw %d: the heap %s at %s lies where that wall fell" % [draw, heap.row().body().loops_as(), heap.placed_at()])
	t.check(fell > DRAWS / 2, "fronts fell to ask about (%d)" % fell)

func _test_no_house_loses_two_walls(t: TestRunner) -> void:
	var map := _map()
	var most := 0
	var drawn_twice := 0
	for draw in DRAWS:
		most = maxi(most, _heaps(_plan(map, draw, _walls(map, true))).size())
		drawn_twice += int(_heaps(_plan(map, draw, null)).size() > 1)
	t.check(drawn_twice > 0, "days came that drew two fronts (%d)" % drawn_twice)
	t.check(most == 1, "and one house lost at most one wall on each (%d)" % most)

func _test_a_street_no_wall_can_fall_into_is_shut_all_the_same(t: TestRunner) -> void:
	var map := _map()
	var drawn := 0
	for draw in DRAWS:
		var without_houses := _plan(map, draw, null)
		var with_none := _plan(map, draw, FallPlaces.new())
		drawn += _heaps(without_houses).size()
		t.check(_heaps(with_none).is_empty(), "draw %d: no front falls where no house can lose one" % draw)
		t.check(_streets_shut(map, with_none).keys() == _streets_shut(map, without_houses).keys(), "draw %d: the same streets are shut" % draw)
	t.check(drawn > 0, "fronts were drawn for streets (%d)" % drawn)

# ------------------------------------------------------------ where a heap may lie ---

## The place `along` px down the middle of `segment`.
func _place_on(map: CityMap, segment: StreetNetwork.Segment, along: float) -> Vector2:
	var street := map.tile_rect_to_world(segment.tile_rect())
	return Vector2(street.position.x + along, street.get_center().y) if segment.horizontal \
			else Vector2(street.get_center().x, street.position.y + along)

func _streets(map: CityMap) -> Array[StreetNetwork.Segment]:
	return map.street_network().segments().filter(func(segment: StreetNetwork.Segment) -> bool: return map.has_street(segment.key()))

## Two walls on every street of `map`, at `NEAR` and at `FAR`, off a house of its own.
func _two_walls(map: CityMap) -> FallPlaces:
	var falls := FallPlaces.new()
	var houses := 0
	for segment in _streets(map):
		houses += 1
		for along: float in [NEAR, FAR]:
			falls.add(segment.key(), WallFall.new(Rect2i(houses * 10, 0, 8, 9), WallFall.Wall.SOUTH if segment.horizontal else WallFall.Wall.EAST,
					_place_on(map, segment, along), 2, 1))
	return falls

## How many heaps lie at the near wall of their street and how many at the far one, over the draws, of a street running across alone
## where `across_alone`.
func _lying(map: CityMap, walk: RouteSource, doors: FrontPlaces, across_alone := false) -> Vector2i:
	var lying := Vector2i.ZERO
	for draw in DRAWS:
		var falls := _two_walls(map)
		_plan(map, draw, falls, walk, doors)
		for fall in falls.fallen():
			if across_alone and fall.side() != WallFall.Wall.SOUTH:
				continue
			var at_the_near_one := _streets(map).any(func(segment: StreetNetwork.Segment) -> bool: return fall.middle() == _place_on(map, segment, NEAR))
			lying += Vector2i(1, 0) if at_the_near_one else Vector2i(0, 1)
	return lying

func _check_the_far_wall_alone(t: TestRunner, lying: Vector2i, what: String) -> void:
	t.check(lying.x == 0 and lying.y > 0, "%s every near wall is passed over for the far one (%d, %d)" % [what, lying.x, lying.y])

func _test_a_heap_may_lie_at_either_of_two_walls(t: TestRunner) -> void:
	var lying := _lying(_map(), null, null)
	t.check(lying.x > 0 and lying.y > 0, "with nothing in the way heaps lie at both walls of a street (%d, %d)" % [lying.x, lying.y])

func _test_no_heap_lies_over_a_trees_pit(t: TestRunner) -> void:
	var map := _map()
	var trees: Array[Fixture] = []
	for segment in _streets(map):
		var at := _place_on(map, segment, NEAR)
		# At the curb of the near sidewalk.
		var out := segment.section().width_px() * 0.5 - 48.0
		at -= Vector2(0.0, out) if segment.horizontal else Vector2(out, 0.0)
		trees.append(Fixture.new(Fixture.Kind.STREET_TREE, at, map.world_to_tile(at), segment.key(), Vector2.ZERO))
	map.plant(trees)
	_check_the_far_wall_alone(t, _lying(map, null, null), "with a tree's pit under it")

func _test_no_heap_lies_on_her_walk(t: TestRunner) -> void:
	var map := _map()
	var carried: Array[Vector2i] = []
	for segment in _streets(map):
		carried.append(map.world_to_tile(_place_on(map, segment, NEAR)))
	_check_the_far_wall_alone(t, _lying(map, FakeRouteTree.new(map).set_carried_tiles(carried), null), "with her walk under it")

func _test_no_heap_lies_before_a_door(t: TestRunner) -> void:
	var map := _map()
	var doors := FrontPlaces.new()
	for segment in _streets(map):
		if segment.horizontal:
			doors.add(Vector2(_place_on(map, segment, NEAR).x, map.tile_rect_to_world(segment.tile_rect()).position.y))
	_check_the_far_wall_alone(t, _lying(map, null, doors, true), "with a house's door behind it")

func _test_no_heap_lies_across_an_alleys_mouth(t: TestRunner) -> void:
	var map := _map()
	for segment in _streets(map):
		var rect := segment.tile_rect()
		# The two tiles of a house's side about the near place, which the heap covers whole.
		var first := map.world_to_tile(_place_on(map, segment, NEAR) - (Vector2(16.0, 0.0) if segment.horizontal else Vector2(0.0, 16.0)))
		var along := Vector2i.RIGHT if segment.horizontal else Vector2i.DOWN
		# On both sides of the street, since a street at the map's edge has a house on one alone.
		for beside: int in ([rect.position.y - 1, rect.end.y] if segment.horizontal else [rect.position.x - 1, rect.end.x]):
			var of_the_house := Vector2i(first.x, beside) if segment.horizontal else Vector2i(beside, first.y)
			for tile: Vector2i in [of_the_house, of_the_house + along]:
				map.set_tile(tile, GameEnums.TileType.ALLEY)
	_check_the_far_wall_alone(t, _lying(map, null, null), "with an alley's mouth behind it")
