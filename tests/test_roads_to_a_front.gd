extends RefCounted
## `RoadsToAFront`: how much road a front's own street has, and where a car called to the front may stop, on the
## drawn streets of a full-size map with precincts of the suite's own.
##
## **One case asks the engine's warning as well** (`PendingWarning.on_its_route()` down a `RoadToAStop`), since the
## length of road a front's street needs, `RoadsToAFront.ROOM_BUT_FOR_ITS_LENGTH` and the engine's own, is what that warning takes of it and nothing else: the
## guarantee is that a front with that much road has a place for its engine wherever she sees the fire from, and it
## spans the two.

const StreetMap := preload("res://tests/fixtures/street_map.gd")

## A horizontal street with no precinct along it, crossed by the two vertical ones of `_between_two_paved_boxes()`.
const STREET := 7
const PRECINCT := 4

func run(t: TestRunner) -> void:
	_test_a_street_is_short_of_road_by_its_paving(t)
	_test_the_room_is_what_the_engines_warning_takes(t)
	_test_a_front_with_road_has_its_kerb_alone(t)
	_test_it_stops_in_the_lane_it_comes_down(t)
	_test_it_stops_before_what_burns_and_clear_of_the_crosswalks(t)
	_test_a_stop_beside_paving_is_clear_of_it(t)
	_test_a_front_on_a_precinct_has_the_roads_ends_beside_it(t)

## Precincts up the vertical streets `west` and `east`, each paving the box street `STREET` crosses it in, so the
## stretch of street between the two boxes has paving at both its ends.
func _between_two_paved_boxes(west: int, east: int) -> CityMap:
	var precincts: Array[Vector4i] = [Vector4i(1, west, STREET - 1, STREET), Vector4i(1, east, STREET - 1, STREET)]
	return StreetMap.full(StreetMap.MAIN_ROAD, precincts)

func _front(map: CityMap, street: int, x: int) -> Vector2i:
	return Vector2i(x, map.lattice().across().start_of(street))

func _engine() -> EventDef:
	return Shipped.rows().by_id("fire_truck")

func _test_a_street_is_short_of_road_by_its_paving(t: TestRunner) -> void:
	var precincts: Array[Vector4i] = [Vector4i(0, PRECINCT, 3, 5), Vector4i(1, 8, 6, 7)]
	var map := StreetMap.full(StreetMap.MAIN_ROAD, precincts)
	var roads := RoadsToAFront.new(map)
	var up := map.lattice().up()
	t.check(roads.is_short_of_road(_front(map, PRECINCT, up.end_of(4) + 2)), "a front on a precinct has no road")
	t.check(not roads.is_short_of_road(_front(map, PRECINCT, up.end_of(6) + 1)),
			"one beside a precinct's end has the road that runs on from there")
	t.check(not roads.is_short_of_road(_front(map, STREET, up.end_of(7) + 2)),
			"one beside a box a precinct crosses its street in has the road on its other side")
	t.check(not roads.is_short_of_road(_front(map, 6, up.end_of(0) + 1)),
			"and a street with no paving is not short of road beside the map's edge")
	var between := _between_two_paved_boxes(7, 8)
	t.check(RoadsToAFront.new(between).is_short_of_road(_front(between, STREET, up.end_of(7) + 5)),
			"a block with a paved box at either end is short of road")

## **That much is the least road that always has a place for the engine**, on one side of the fire alone: with that much
## before the paving there is one from everywhere she sees the fire from, whichever way the camera leads, and with a
## tile less there is somewhere she has none.
func _test_the_room_is_what_the_engines_warning_takes(t: TestRunner) -> void:
	var room := RoadsToAFront.ROOM_BUT_FOR_ITS_LENGTH + 2.0 * _engine().vehicle_ground().half_length(false)
	t.check(_places_without_an_engine(room) == 0,
			"with %.0fpx of road the engine has a place wherever she sees the fire from" % room)
	t.check(_places_without_an_engine(room - Tuning.TILE_SIZE) > 0, "with a tile less it has not")

## How many of the places she sees a fire from, along its street, have no place for the engine on a road that ends
## in paving `room` px from the fire, the way `RoadToAStop.short_of_paving()` cuts it.
func _places_without_an_engine(room: float) -> int:
	var engine := _engine()
	var road := RoadToAStop.straight(Vector2.ZERO, Vector2.LEFT,
			room - engine.vehicle_ground().half_length(false) - RoadToAStop.PAVING_STEP)
	var runs_on := PendingWarning.reach_with_the_growth(engine) + Tuning.TILE_SIZE
	var gaps := 0
	for step in range(-130, 131):
		var her := Vector2(step * 4.0, 0.0)
		for lead: Vector2 in [Stroller.lead_for(Vector2.LEFT), Stroller.lead_for(Vector2.RIGHT),
				Stroller.longest_lead_for(Vector2.LEFT), Stroller.longest_lead_for(Vector2.RIGHT)]:
			var view := VisibleView.around(her + lead, null)
			if view.sees(Vector2.ZERO):
				gaps += int(PendingWarning.on_its_route(null, engine, her, road, view, runs_on) == Vector2.INF)
	return gaps

func _test_a_front_with_road_has_its_kerb_alone(t: TestRunner) -> void:
	var map := StreetMap.full()
	var at := map.tile_to_world(_front(map, STREET, map.lattice().up().end_of(3) + 4))
	var stops := RoadsToAFront.new(map).stops_for(at, 340.0)
	t.check(stops.size() == 1 and stops[0].ways_out().size() == 2,
			"a front on a street of road is come to across from it, from either way (%d stops)" % stops.size())

## Come down the street either way it stops in the lane it drives in, on the right of its road, and no nearer the curb than
## its own side.
func _test_it_stops_in_the_lane_it_comes_down(t: TestRunner) -> void:
	var map := StreetMap.full()
	var at := map.tile_to_world(_front(map, STREET, map.lattice().up().end_of(3) + 4))
	var street := map.lattice().across()
	var stop := RoadsToAFront.new(map).stops_for(at, 340.0)[0]
	for way in stop.ways_out():
		var into := street.into_px(stop.at(way).y)
		var lane := street.lane(CrowdLanes.road_lane(street, -way.x))
		t.check(lane.holds(into) and stop.at(way).x == at.x, "from %s it stops in its own lane (%.0f)" % [way, into])
		var half := _engine().vehicle_ground().half_width(false)
		t.check(lane.band().x <= into - half and into + half <= lane.band().y, "with none of it over the curb")

## **Before the middle of what burns, wherever on the front the fire's own tile is, and with none of the car over a
## crossing**: on a street across the screen and on one up it, come down either way, a fire that burns anywhere from one end
## of the block to the other is stopped for as near to its middle as that leaves.
func _test_it_stops_before_what_burns_and_clear_of_the_crosswalks(t: TestRunner) -> void:
	var map := StreetMap.full()
	var roads := RoadsToAFront.new(map)
	var ground := _engine().vehicle_ground()
	for vertical: bool in [false, true]:
		var street := map.lattice().streets(vertical)
		var crossing := map.lattice().cross_streets(vertical)
		var half := ground.half_length(vertical)
		var from := crossing.end_px(3)
		var to := crossing.start_px(4)
		var beside := street.middle_px(STREET) - street.road_px() * 0.5 - 1.0
		var moved := 0
		var wrong := ""
		for burning: float in [from, from + 32.0, (from + to) * 0.5, to - 32.0, to]:
			for tile_at: float in [from + 1.0, to - 1.0]:
				var stop := roads.stops_for(_seen(vertical, beside, tile_at), 0.0, _seen(vertical, beside, burning))[0]
				for way in stop.ways_out():
					var along := stop.at(way).y if vertical else stop.at(way).x
					var clear := along - half >= from and along + half <= to
					var as_near := absf(along - burning) < 0.01 or absf(along - half - from) <= RoadsToAFront.CLEAR + 0.01 \
							or absf(along + half - to) <= RoadsToAFront.CLEAR + 0.01
					moved += int(absf(along - burning) >= 0.01)
					var on := stop.furthest_on(way).y if vertical else stop.furthest_on(way).x
					var is_further := (along - on) * (way.x + way.y) >= 0.0
					if not clear or not as_near or not is_further or on - half < from or on + half > to:
						wrong += " %.0f for %.0f from %s" % [along - from, burning - from, way]
		t.check(wrong == "" and moved == 16, "%s it stops before the fire, or clear of the crosswalk beside it (%d moved%s)"
				% ["up the screen" if vertical else "across it", moved, wrong])

static func _seen(vertical: bool, on_its_side: float, along: float) -> Vector2:
	return Vector2(on_its_side, along) if vertical else Vector2(along, on_its_side)

func _test_a_stop_beside_paving_is_clear_of_it(t: TestRunner) -> void:
	var map := _between_two_paved_boxes(3, 9)
	var half := _engine().vehicle_ground().half_length(false)
	var up := map.lattice().up()
	for x: int in [up.end_of(3), up.start_of(9) - 1]:
		var at := map.tile_to_world(_front(map, STREET, x))
		var stop := RoadsToAFront.new(map).stops_for(at, 0.0)[0].at(Vector2.RIGHT)
		var over := 0
		for end: float in [-half, half]:
			over += int(not map.is_driveable_at(false, map.world_to_tile(stop + Vector2(end, 0.0))))
		t.check(over == 0 and absf(stop.x - at.x) <= half + Tuning.TILE_SIZE,
				"beside a paved box the car stops along the road with no part of it on the paving (%s for %s)" % [stop, at])

## **A front on a precinct is come near by road**: every stop is on a road that runs up to a crossing beside the front,
## outside the box it stops short of, no part of the car on paving, its way out leading away from the box; the nearest
## first and none further than asked.
func _test_a_front_on_a_precinct_has_the_roads_ends_beside_it(t: TestRunner) -> void:
	var precincts: Array[Vector4i] = [Vector4i(0, PRECINCT, 7, 9)]
	var map := StreetMap.full(StreetMap.MAIN_ROAD, precincts)
	var roads := RoadsToAFront.new(map)
	var engine := _engine()
	var within := engine.heard_within()
	var up := map.lattice().up()
	var middles := 0
	for x in range(up.end_of(7), up.start_of(10)):
		var front := _front(map, PRECINCT, x)
		if map.pavement_inward(front) != Vector2i.UP:
			continue
		middles += 1
		var at := map.tile_to_world(front)
		var stops := roads.stops_for(at, within)
		var wrong := ""
		var before := 0.0
		for stop in stops:
			var way := stop.ways_out()[0]
			var there := stop.at(way)
			var half := engine.vehicle_ground().half_length(way.y != 0.0)
			for end: float in [-half, 0.0, half]:
				var tile := map.world_to_tile(there + way * end)
				var offsets := map.corridor_offsets(tile)
				if map.tile_at(tile) != GameEnums.TileType.ROAD or (offsets.x >= 0 and offsets.y >= 0):
					wrong += " %s off the open road" % tile
			var box := map.corridor_offsets(map.world_to_tile(there - way * (half + Tuning.TILE_SIZE)))
			if box.x < 0 or box.y < 0:
				wrong += " %s stops away from its box" % there
			if there.distance_to(at) > within or there.distance_to(at) < before:
				wrong += " %s out of order or reach" % there
			before = there.distance_to(at)
		t.check(not stops.is_empty() and wrong == "", "%s: a road's end is near and right (%d%s)"
				% [front, stops.size(), wrong])
	t.check(middles > 0, "the precinct has fronts (%d)" % middles)
	var inside := map.tile_to_world(_front(map, PRECINCT, up.end_of(8) + 5))
	t.check(roads.stops_for(inside, 100.0).is_empty(), "with none that near it has no stop")
	var beside_the_end := map.tile_to_world(_front(map, PRECINCT, up.end_of(7)))
	var on_its_own := 0
	for stop in roads.stops_for(beside_the_end, 600.0):
		on_its_own += int(stop.ways_out()[0] == Vector2.LEFT)
	t.check(on_its_own == 1, "at the precinct's end the street's own road is one of them (%d)" % on_its_own)
