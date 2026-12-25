extends RefCounted
## `NeededWay`: the streets from one place of the city to another. The map is the whole lattice drawn by hand, every street
## of it walkable and every block a house, so a way is known from the lattice alone; the day's routes are a fake's.

## The day's routes: the streets it is handed.
class Routes extends RouteSource:
	var _keys: Array[Vector3i] = []

	func _init(keys: Array[Vector3i]) -> void:
		_keys = keys

	## Overrides RouteSource.walks_the_street.
	func walks_the_street(segment: StreetNetwork.Segment, _along := -1) -> bool:
		return _keys.has(segment.key())

func run(t: TestRunner) -> void:
	_test_the_shortest_way_goes_whole_streets_between_its_ends(t)
	_test_the_days_routes_are_preferred(t)
	_test_a_shut_street_is_gone_round(t)
	_test_two_places_on_one_street_need_what_lies_between(t)

func _city() -> CityMap:
	var map := CityMap.new(Lattices.game())
	var lattice := map.lattice()
	var size := map.size_in_tiles()
	for y in size.y:
		for x in size.x:
			var offsets := lattice.offsets_at(Vector2i(x, y))
			map.set_tile(Vector2i(x, y), GameEnums.TileType.SIDEWALK if offsets.x >= 0 or offsets.y >= 0 else GameEnums.TileType.BUILDING)
	return map

func _middle(map: CityMap, street: StreetNetwork.Segment) -> Vector2:
	return map.tile_rect_to_world(street.tile_rect()).get_center()

func _street(map: CityMap, from: Vector2i, horizontal: bool) -> StreetNetwork.Segment:
	return map.street_network().by_key(StreetNetwork.Segment.new(map.lattice(), from, horizontal).key())

## Whether the whole of `street` is on `way`.
func _has(map: CityMap, way: Array[Rect2], street: StreetNetwork.Segment) -> bool:
	return way.any(func(rect: Rect2) -> bool: return rect.encloses(map.tile_rect_to_world(street.tile_rect())))

func _test_the_shortest_way_goes_whole_streets_between_its_ends(t: TestRunner) -> void:
	var map := _city()
	var first := _street(map, Vector2i(2, 3), true)
	var last := _street(map, Vector2i(5, 3), true)
	var way := NeededWay.new(map, null).ground(_middle(map, first), _middle(map, last))
	t.check(way.size() == 4, "straight on: its two ends and the two streets between (%d)" % way.size())
	t.check(_has(map, way, _street(map, Vector2i(3, 3), true)) and _has(map, way, _street(map, Vector2i(4, 3), true)), "both whole, so both sidewalks")
	t.check(not _has(map, way, first) and not _has(map, way, last), "the first and the last only on the side the way goes")

func _test_the_days_routes_are_preferred(t: TestRunner) -> void:
	var map := _city()
	var from := _middle(map, _street(map, Vector2i(2, 3), true))
	var to := _middle(map, _street(map, Vector2i(4, 5), true))
	for by: Array in [[_street(map, Vector2i(3, 3), false), _street(map, Vector2i(3, 4), false)],
			[_street(map, Vector2i(4, 3), false), _street(map, Vector2i(4, 4), false)]]:
		var keys: Array[Vector3i] = []
		for street: StreetNetwork.Segment in by:
			keys.append(street.key())
		var way := NeededWay.new(map, Routes.new(keys)).ground(from, to)
		t.check(by.all(func(street: StreetNetwork.Segment) -> bool: return _has(map, way, street)), "of two ways as long the one the day's routes run on")

func _test_a_shut_street_is_gone_round(t: TestRunner) -> void:
	var map := _city()
	var shut := _street(map, Vector2i(3, 3), true)
	for tile in map.rect_tiles(shut.mouth_rect(true)):
		map.set_tile(tile, GameEnums.TileType.BUILDING)
	var way := NeededWay.new(map, null).ground(_middle(map, _street(map, Vector2i(2, 3), true)), _middle(map, _street(map, Vector2i(4, 3), true)))
	t.check(way.size() > 3 and not _has(map, way, shut), "round a street that is shut across (%d)" % way.size())

func _test_two_places_on_one_street_need_what_lies_between(t: TestRunner) -> void:
	var map := _city()
	var street := _street(map, Vector2i(3, 3), true)
	var ground := map.tile_rect_to_world(street.tile_rect())
	var way := NeededWay.new(map, null).ground(ground.position + Vector2(40.0, 8.0), ground.position + Vector2(120.0, 8.0))
	t.check(way.size() == 1 and is_equal_approx(way[0].size.y, ground.size.y) and way[0].size.x < ground.size.x, "the part between, from wall to wall")
