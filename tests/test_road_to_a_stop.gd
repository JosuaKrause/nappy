extends RefCounted
## `RoadToAStop`: the roads a car sent to a place of its own comes by, on a drawn map of five by five junction boxes;
## and `PendingWarning.on_its_route()` asked of the one round the corner, with its own street shut past the crossing;
## and how much of a road is left where a pedestrian street lies across it.

const StreetMap := preload("res://tests/fixtures/street_map.gd")

func run(t: TestRunner) -> void:
	_test_a_straight_road_is_read_from_its_stop_up(t)
	_test_the_road_round_the_next_crossing_is_driven_on_the_carriageway(t)
	_test_a_long_car_stops_where_it_is_round(t)
	_test_the_engine_comes_round_the_corner_where_its_street_is_shut(t)
	_test_a_road_stops_short_of_paving(t)

func _map(precincts: Array[Vector4i] = []) -> CityMap:
	var lattice := Lattices.square_tiles()
	var map := CityMap.new(lattice, lattice.box_rect(Vector2i.ONE * 4).end)
	for span in precincts:
		map.add_precinct(span)
	map.index_posts()
	StreetLayout.lay(map)
	return map

## A stop in the lane of the middle street up the screen that is driven down it, half way between the middle crossing and
## the next below.
func _stop(map: CityMap) -> Vector2:
	var up := map.lattice().up()
	var across := map.lattice().across()
	return Vector2(CrowdLanes.lane_centre(up, 2, CrowdLanes.road_lane(up, 1.0)), (across.end_px(2) + across.start_px(3)) * 0.5)

## A car short enough for the corners of this map's narrow streets.
func _car() -> VehicleFootprint:
	return VehicleFootprint.of(VehicleFootprint.EVENTS_VEHICLE_TURNING)

func _test_a_straight_road_is_read_from_its_stop_up(t: TestRunner) -> void:
	var road := RoadToAStop.straight(Vector2(100.0, 900.0), Vector2.DOWN, 500.0)
	t.close_to(road.length(), 500.0, "as long as it is asked to be")
	t.check(road.at(200.0) == Vector2(100.0, 700.0), "up it is against the way it is driven")
	t.close_to(road.level_with(Vector2(400.0, 650.0)), 250.0, "level with her is the point of it nearest her")
	t.check(road.way_down(200.0) == PackedVector2Array([Vector2(100.0, 700.0), Vector2(100.0, 900.0)]),
			"and it is driven down to its stop")

func _test_the_road_round_the_next_crossing_is_driven_on_the_carriageway(t: TestRunner) -> void:
	var map := _map()
	var stop := _stop(map)
	for along_it: Vector2 in [Vector2.RIGHT, Vector2.LEFT]:
		var road := RoadToAStop.round_the_next_crossing(map, stop, Vector2.DOWN, along_it, _car())
		t.check(road != null, "there is a road round the crossing driven %s" % along_it)
		if road == null:
			continue
		var way := road.way_down(road.length())
		t.check(way[way.size() - 1] == stop and (way[1] - way[0]).normalized().is_equal_approx(along_it),
				"it starts down the street that crosses and ends at the stop (%s)" % way)
		var off_the_road := 0
		var up := 0.0
		# Its far end is over the map's own edge sidewalk, where no car is created.
		while up < road.length() - Tuning.TILE_SIZE * 2.0:
			off_the_road += int(not map.is_carriageway(map.world_to_tile(road.at(up))))
			up += 8.0
		t.check(off_the_road == 0, "every point of it is on the road (%d are not)" % off_the_road)
	t.check(RoadToAStop.round_the_next_crossing(map, Vector2(stop.x, 40.0), Vector2.DOWN, Vector2.RIGHT, _car()) == null,
			"and none where the street has no crossing further up")

## **A long car that is not round before its stop stops where it is**, as long as that is no further than it may go on; a
## turn round its own curb's corner is over before the stop, which it then ends at. On the game's own streets, which its turns are laid
## for.
func _test_a_long_car_stops_where_it_is_round(t: TestRunner) -> void:
	var map := StreetMap.full()
	var engine := VehicleFootprint.of(&"fire_truck")
	for travel: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		var vertical := travel.y != 0.0
		var street := map.lattice().streets(vertical)
		var crossing := map.lattice().cross_streets(vertical)
		var on := travel.x + travel.y
		var reach := engine.half_length(vertical) + RoadsToAFront.CLEAR
		var line := CrowdLanes.lane_centre(street, 3, CrowdLanes.road_lane(street, on))
		var from := crossing.end_px(3) + reach
		var to := crossing.start_px(4) - reach
		var stop := _place(vertical, line, from if on > 0.0 else to)
		var furthest := _place(vertical, line, to if on > 0.0 else from)
		var later := 0
		for along_it: Vector2 in [travel.orthogonal(), -travel.orthogonal()]:
			var road := RoadToAStop.round_the_next_crossing(map, stop, travel, along_it, engine, furthest)
			t.check(road != null, "coming %s it has a road to a stop close behind the corner, driven %s" % [travel, along_it])
			if road == null:
				continue
			var there := road.at(0.0)
			later += int(there != stop)
			t.check((there - stop).dot(travel) >= 0.0 and (furthest - there).dot(travel) >= 0.0
					and absf((there - stop).dot(travel.orthogonal())) < 0.01,
					"it stops in its lane, no further on than it may (%.0f of %.0f)"
					% [(there - stop).dot(travel), (furthest - stop).dot(travel)])
			var way := road.way_down(road.length())
			t.check(TrailingBack.new(map.ground_rule().drawn()).facing(way, way.size() - 1, way[-1].distance_to(way[-2]))
					.dot(travel) > 0.9999, "and is round by then")
			if there != stop:
				t.check(RoadToAStop.round_the_next_crossing(map, stop, travel, along_it, engine) == null,
						"where it may go no further on it has no road round that corner")
		t.check(later == 1, "coming %s it goes past the stop from the turn over the far lane alone (%d)" % [travel, later])

static func _place(vertical: bool, line: float, along: float) -> Vector2:
	return Vector2(line, along) if vertical else Vector2(along, line)

func _test_the_engine_comes_round_the_corner_where_its_street_is_shut(t: TestRunner) -> void:
	var map := _map()
	var stop := _stop(map)
	var engine := Shipped.rows().by_id("fire_truck")
	var her := stop + Vector2(60.0, 0.0)
	var above := map.world_to_tile(Vector2(stop.x, map.lattice().across().start_px(2))) + Vector2i.UP * 2
	map.obstruct_tiles(1, [above, above + Vector2i.LEFT, above + Vector2i.RIGHT])
	var runs_on := PendingWarning.reach_during_the_badge(engine) + Tuning.TILE_SIZE
	var straight := RoadToAStop.straight(stop, Vector2.DOWN, stop.y - Tuning.TILE_SIZE)
	t.check(PendingWarning.on_its_route(map, engine, her, straight, null, runs_on) == Vector2.INF,
			"its street shut past the crossing, there is no place straight up it")
	var round_it := RoadToAStop.round_the_next_crossing(map, stop, Vector2.DOWN, Vector2.RIGHT, _car())
	var place := PendingWarning.on_its_route(map, engine, her, round_it, null, runs_on)
	t.check(place != Vector2.INF, "round the corner there is one (%s)" % place)

## A precinct along the middle street across the screen, which the stop's street crosses in a paved box: a road
## up it is cut short of the box by the car's reach, the road round that crossing is cut where it enters it, a road that
## meets no paving is the road itself, and a stop on paving has none.
func _test_a_road_stops_short_of_paving(t: TestRunner) -> void:
	var precincts: Array[Vector4i] = [Vector4i(0, 2, 0, 3)]
	var map := _map(precincts)
	var stop := _stop(map)
	var reach := 29.0
	var box_edge := map.lattice().across().end_px(2)
	var straight := RoadToAStop.straight(stop, Vector2.DOWN, stop.y - Tuning.TILE_SIZE).short_of_paving(map, reach)
	t.check(straight != null and straight.at(0.0) == stop, "a road with paving further up it is kept from its stop")
	if straight:
		var short := stop.y - box_edge - straight.length()
		t.check(short >= reach and short <= reach + Tuning.TILE_SIZE,
				"it ends the car's reach short of the paved box, and no more than a tile further (%.0fpx)" % short)
		t.check(map.is_driveable_at(false, map.world_to_tile(straight.at(straight.length()) + Vector2.UP * reach)),
				"so a car at its far end has no part of itself on the paving")
	for along_it: Vector2 in [Vector2.RIGHT, Vector2.LEFT]:
		var round_it := RoadToAStop.round_the_next_crossing(map, stop, Vector2.DOWN, along_it, _car())
		var kept := round_it.short_of_paving(map, reach)
		t.check(kept == null or kept.length() < stop.y - box_edge,
				"the road round the paved box's corner does not run into it, driven %s" % along_it)
	var clear := RoadToAStop.straight(stop, Vector2.UP, Tuning.TILE_SIZE * 2.0)
	t.check(clear.short_of_paving(map, reach) == clear, "a road that meets no paving is the road it was")
	t.check(RoadToAStop.straight(Vector2(stop.x, box_edge - 10.0), Vector2.DOWN, 500.0).short_of_paving(map, reach) == null,
			"and a stop on paving has no road")
