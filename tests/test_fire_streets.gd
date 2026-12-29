extends RefCounted
## `FireStreets`: where a house may burn on day 3 and which streets are kept open for its engine, on the drawn streets of a
## full-size map (`StreetMap.full()`) under a walk whose streets and front tiles a case sets.
##
## **One case asks the engine's warning as well** (`PendingWarning.on_its_route()`): that `IN_A_ROW` streets hold the road
## the engine asks for wherever she sees the fire from is what the number is for, and it spans the two.

const StreetMap := preload("res://tests/fixtures/street_map.gd")

const FIRE_DAY := 3
## A street across the screen with nothing on it, and one a precinct paves from its block 4 to 5.
const ROW := 7
const PAVED_ROW := 4

## A walk along the streets it is handed, on every tile of them.
class _Walk extends RouteSource:
	var streets: Array[StreetNetwork.Segment] = []

	## Overrides RouteSource.streets_on_the_walk.
	func streets_on_the_walk() -> Array[StreetNetwork.Segment]:
		return streets

	## Overrides RouteSource.walks_the_street.
	func walks_the_street(segment: StreetNetwork.Segment, _along := -1) -> bool:
		return streets.any(func(street: StreetNetwork.Segment) -> bool: return street.key() == segment.key())

	## Overrides RouteSource.carries_a_route.
	func carries_a_route(tile: Vector2i) -> bool:
		return streets.any(func(street: StreetNetwork.Segment) -> bool: return street.tile_rect().has_point(tile))

func run(t: TestRunner) -> void:
	_test_a_house_burns_where_three_streets_in_a_row_carry_cars(t)
	_test_the_row_that_opens_the_fewest_more_streets_is_kept(t)
	_test_nothing_is_kept_where_no_row_stands_or_nothing_burns(t)
	_test_three_streets_hold_the_engines_road_wherever_she_sees_the_fire(t)

func _across(x: int, y := ROW) -> Vector3i:
	return Vector3i(x, y, 0)

func _walk(map: CityMap, keys: Array[Vector3i]) -> _Walk:
	var walk := _Walk.new()
	for key in keys:
		walk.streets.append(map.street_network().by_key(key))
	return walk

func _on(map: CityMap, keys: Array[Vector3i], day := FIRE_DAY, region := RegionPlan.new()) -> FireStreets:
	return FireStreets.plan_day(Shipped.rows(), map, DaySpec.for_day(day), _walk(map, keys), region)

func _open(map: CityMap, fires: FireStreets) -> Array[Vector3i]:
	var found: Array[Vector3i] = []
	for segment in map.street_network().segments():
		if fires.keeps_open(segment.key()):
			found.append(segment.key())
	return found

func _test_a_house_burns_where_three_streets_in_a_row_carry_cars(t: TestRunner) -> void:
	var map := StreetMap.full()
	var up := Vector3i(5, ROW, 1)
	var fires := _on(map, [_across(6), up])
	t.check(fires.may_burn_on(_across(6)) and not fires.may_burn_on(up),
			"a house burns on the street of her routes that runs across, none on the one that runs up")
	t.check(_open(map, fires) == ([_across(5), _across(6), _across(7)] as Array[Vector3i]),
			"it and the street to either side of it are kept open (%s)" % [_open(map, fires)])
	t.check(not fires.may_burn_on(_across(5)), "no house burns on a street kept open that no route walks")

func _test_the_row_that_opens_the_fewest_more_streets_is_kept(t: TestRunner) -> void:
	var map := StreetMap.full()
	t.check(_open(map, _on(map, [_across(4), _across(5), _across(6)])).size() == 3,
			"streets her routes walk already are kept before any other")
	t.check(_open(map, _on(map, [_across(0)])) == ([_across(0), _across(1), _across(2)] as Array[Vector3i]),
			"at the city's edge the row runs inward")

func _test_nothing_is_kept_where_no_row_stands_or_nothing_burns(t: TestRunner) -> void:
	# A precinct on two blocks leaves streets 6 and on free, and 3 and before.
	var paved := StreetMap.full(StreetMap.MAIN_ROAD, [Vector4i(0, PAVED_ROW, 4, 5)] as Array[Vector4i])
	var beside := _on(paved, [_across(6, PAVED_ROW), _across(4, PAVED_ROW)])
	t.check(not beside.may_burn_on(_across(4, PAVED_ROW)), "no house burns on a pedestrian street")
	t.check(_open(paved, beside) == ([_across(6, PAVED_ROW), _across(7, PAVED_ROW), _across(8, PAVED_ROW)] as Array[Vector3i]),
			"beside one the row runs away from it")
	# One that runs up across the row paves the whole junction where it crosses, before street 6.
	var crossed := StreetMap.full(StreetMap.MAIN_ROAD, [Vector4i(1, 6, ROW - 1, ROW)] as Array[Vector4i])
	var by_the_crossing := _on(crossed, [_across(5), _across(6)])
	t.check(by_the_crossing.is_empty(), "nothing burns on a street that meets a pedestrian street's paving at its end")
	t.check(_open(crossed, _on(crossed, [_across(7)])) == ([_across(7), _across(8), _across(9)] as Array[Vector3i]),
			"and a row beside that street does not reach over it")
	var map := StreetMap.full()
	var region := RegionPlan.new()
	region.add_wall(map.street_network().by_key(_across(5)))
	region.add_door(map.street_network().by_key(_across(8)))
	t.check(_on(map, [_across(6)], FIRE_DAY, region).is_empty(), "between a wall and a door two streets apart nothing burns")
	t.check(_on(map, [_across(6)], FIRE_DAY + 1).is_empty(), "a day with no fire keeps no street open")

## **Three streets, shut at either end, always hold a place for the engine**: whatever tile of whichever of them burns and
## wherever she sees it from along the street, one of the two ways straight along it has one.
func _test_three_streets_hold_the_engines_road_wherever_she_sees_the_fire(t: TestRunner) -> void:
	var map := StreetMap.full()
	var engine := Shipped.rows().by_id("fire_truck")
	var up := map.lattice().up()
	var west := up.start_px(ROW)
	var east := up.end_px(ROW + FireStreets.IN_A_ROW)
	var runs_on := PendingWarning.reach_with_the_growth(engine) + Tuning.TILE_SIZE
	var roads := RoadsToAFront.new(map)
	var asked := 0
	var without := ""
	var x := up.end_of(ROW)
	while x < up.start_of(ROW + FireStreets.IN_A_ROW):
		var front := map.tile_to_world(Vector2i(x, map.lattice().across().start_of(ROW)))
		x += 1
		if map.pavement_inward(map.world_to_tile(front)) == Vector2i.ZERO:
			continue
		var stop := roads.stops_for(front, 0.0)[0]
		var to_the_east := stop.at(Vector2.RIGHT)
		var to_the_west := stop.at(Vector2.LEFT)
		for step in range(-40, 41):
			var her := front + Vector2(step * 8.0, 0.0)
			var view := VisibleView.around(her + Stroller.lead_for(Vector2(signf(step + 0.5), 0.0)), null)
			if not view.sees(front):
				continue
			asked += 1
			if PendingWarning.on_its_route(null, engine, her, RoadToAStop.straight(to_the_east, Vector2.LEFT,
					east - to_the_east.x), view, runs_on) == Vector2.INF \
					and PendingWarning.on_its_route(null, engine, her, RoadToAStop.straight(to_the_west, Vector2.RIGHT,
					to_the_west.x - west), view, runs_on) == Vector2.INF:
				without += " %.0f from %.0f" % [front.x - west, her.x - front.x]
	t.check(asked > 1000 and without == "", "the engine comes straight along the street (%d asked, none:%s)" % [asked, without])
