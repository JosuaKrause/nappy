extends RefCounted
## **A fallen house front among the day's seals** (`SealPlanner.plan_day()`, handed `FallPlaces`): it lies where a wall of a house could
## fall and as that wall's heap, no house loses two walls in one day, and the same streets are shut as without the houses, by another
## picture where no wall can lie. On hand-laid streets with walls set down by hand, since which walls a generated city has is the
## houses' to say (`tests/test_city_buildings.gd`).

const DAY := 9
const DRAWS := 12

func run(t: TestRunner) -> void:
	_test_a_front_falls_only_off_a_house(t)
	_test_no_house_loses_two_walls(t)
	_test_a_street_no_wall_can_fall_into_is_shut_all_the_same(t)

func _map() -> CityMap:
	return SpanningStreets.map_of(Lattices.game())

func _plan(map: CityMap, draw: int, falls: FallPlaces) -> Array[EventPlan]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("fallen fronts:%d" % draw)
	var none: Array[EventPlan] = []
	return SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(DAY), FakeRouteTree.new(map), rng, {}, null, null, none, none, null,
			null, null, falls)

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
	var falls := _walls(map, false)
	var fell := 0
	for draw in DRAWS:
		for heap in _heaps(_plan(map, draw, falls)):
			fell += 1
			t.check(falls.whose_heap_is_at(heap.placed_at(), heap.row().body().loops_as()) != null,
					"draw %d: the heap %s at %s lies where that wall fell" % [draw, heap.row().body().loops_as(), heap.placed_at()])
	t.check(fell > DRAWS / 2, "fronts fell to ask about (%d)" % fell)

func _test_no_house_loses_two_walls(t: TestRunner) -> void:
	var map := _map()
	var falls := _walls(map, true)
	var most := 0
	var drawn_twice := 0
	for draw in DRAWS:
		most = maxi(most, _heaps(_plan(map, draw, falls)).size())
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
