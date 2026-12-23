extends RefCounted
## `RoadToAStop`: the roads a car sent to a place of its own comes by, on a drawn map of five by five junction boxes;
## and `PendingWarning.on_its_route()` asked of the one round the corner, with its own street shut past the crossing.

func run(t: TestRunner) -> void:
	_test_a_straight_road_is_read_from_its_stop_up(t)
	_test_the_road_round_the_next_crossing_is_driven_on_the_carriageway(t)
	_test_the_engine_comes_round_the_corner_where_its_street_is_shut(t)

func _map() -> CityMap:
	var lattice := Lattices.square_tiles()
	var map := CityMap.new(lattice, lattice.box_rect(Vector2i.ONE * 4).end)
	map.index_posts()
	StreetLayout.lay(map)
	return map

## A stop in the lane of the middle street up the screen that is driven down it, half way between the middle crossing and
## the next below.
func _stop(map: CityMap) -> Vector2:
	var up := map.lattice().up()
	var across := map.lattice().across()
	return Vector2(CrowdLanes.lane_centre(up, 2, CrowdLanes.road_lane(up, 1.0)), (across.end_px(2) + across.start_px(3)) * 0.5)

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
		var road := RoadToAStop.round_the_next_crossing(map, stop, Vector2.DOWN, along_it)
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
	t.check(RoadToAStop.round_the_next_crossing(map, Vector2(stop.x, 40.0), Vector2.DOWN, Vector2.RIGHT) == null,
			"and none where the street has no crossing further up")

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
	var round_it := RoadToAStop.round_the_next_crossing(map, stop, Vector2.DOWN, Vector2.RIGHT)
	var place := PendingWarning.on_its_route(map, engine, her, round_it, null, runs_on)
	t.check(place != Vector2.INF, "round the corner there is one (%s)" % place)
