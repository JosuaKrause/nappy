extends RefCounted
## `CurbPlaces`, the places the crowd stands at while it waits for the main road's light: who gets which, that they leave her
## room to go through and behind, and that a place given back is free again. Asked on `StreetMap.full()` with no crowd.

## Her width, and how far from their middle somebody of the crowd is in the way, in px.
const HER := 28.0
const THEIRS := 7.0

func run(t: TestRunner) -> void:
	var map := StreetMap.full()
	var lights := FakeWalkLight.new(map)
	_test_the_first_ones_stand_beside_each_other_at_the_curb(t, map, lights)
	_test_she_has_room_between_and_behind_them(t, map, lights)
	_test_a_place_given_back_is_free(t, map, lights)
	_test_red_is_only_where_a_light_decides(t, map, lights)

func _places(map: CityMap, lights: TrafficSignals, how_many: int, within: float) -> Array[int]:
	var curbs := CurbPlaces.new(map, lights)
	var taken: Array[int] = []
	for who in how_many:
		taken.append(curbs.take(who + 1, CurbPlaces.curb_of(2, 1.0, 0), 0, within))
	return taken

func _test_the_first_ones_stand_beside_each_other_at_the_curb(t: TestRunner, map: CityMap, lights: TrafficSignals) -> void:
	var curbs := CurbPlaces.new(map, lights)
	var taken := _places(map, lights, 4, curbs.corner_px())
	var stops: Array[float] = []
	for place in taken:
		stops.append(curbs.stop_before_the_curb(place))
	t.check(CurbPlaces.file_of(taken[0]) == 0 and CurbPlaces.file_of(taken[1]) == 1 and stops[0] == stops[1],
			"the second one stands in the other lane, as near the curb as the first")
	t.check(stops[2] == stops[3] and stops[2] > stops[0], "the next two stand behind them")

func _test_she_has_room_between_and_behind_them(t: TestRunner, map: CityMap, lights: TrafficSignals) -> void:
	var curbs := CurbPlaces.new(map, lights)
	for sidewalk: int in [0, 1]:
		var apart := curbs.line(2, sidewalk, 1) - curbs.line(2, sidewalk, 0)
		t.check(apart - 2.0 * (THEIRS + WaitAtTheCurb.APART) >= HER,
				"she goes through between two who stand at the curb (%.0f px from one to the other)" % apart)
	# Along the main road, whoever walks in a lane of its sidewalk or down its middle passes them and touches nobody.
	var street := map.lattice().streets(true)
	var main := map.main_road_corridor()
	var curb_x := street.middle_px(main) - street.road_px() * 0.5
	var by_the_wall := curb_x - CrowdLanes.walker_lane_centre(street, main, 0, street.sidewalk_lanes())
	var by_the_curb := curb_x - CrowdLanes.walker_lane_centre(street, main, 1, street.sidewalk_lanes())
	for off: float in [by_the_wall, by_the_curb, (by_the_wall + by_the_curb) * 0.5]:
		for place in _places(map, lights, 4, curbs.corner_px()):
			var stands := curbs.stop_before_the_curb(place)
			t.check(absf(stands - off) >= Crowd.BUMP_RADIUS,
					"somebody %.0f px from the curb is passed %.0f px from it" % [stands, off])
	# With the corner full, the next ones stand off it.
	var full := CurbPlaces.new(map, lights)
	var curb := CurbPlaces.curb_of(2, 1.0, 0)
	for who in 4:
		full.take(who + 1, curb, 0, full.corner_px())
	var fifth := full.take(5, curb, 0, full.reach())
	t.check(fifth != CurbPlaces.NONE and full.stop_before_the_curb(fifth) - THEIRS >= full.corner_px(),
			"a fifth one stands behind the corner and leaves the main road's sidewalk free")

func _test_a_place_given_back_is_free(t: TestRunner, map: CityMap, lights: TrafficSignals) -> void:
	var curbs := CurbPlaces.new(map, lights)
	var curb := CurbPlaces.curb_of(2, 1.0, 0)
	var place := curbs.take(7, curb, 0, curbs.corner_px())
	t.check(curbs.has_somebody_in(curb, 0) and not curbs.has_somebody_in(curb, 1), "a place is held by who took it")
	curbs.give_back(8, curb, place)
	t.check(curbs.has_somebody_in(curb, 0), "and given back by nobody else")
	curbs.give_back(7, curb, place)
	t.check(not curbs.has_somebody_in(curb, 0), "and is free once they give it back")
	curbs.take(7, curb, 0, curbs.corner_px())
	curbs.empty()
	t.check(not curbs.has_somebody_in(curb, 0), "and with the day over")

func _test_red_is_only_where_a_light_decides(t: TestRunner, map: CityMap, lights: FakeWalkLight) -> void:
	var curbs := CurbPlaces.new(map, lights)
	curbs.refresh()
	t.check(curbs.is_red(2), "the light for people on foot is red")
	lights.show_people(true)
	curbs.refresh()
	t.check(not curbs.is_red(2), "and green")
	lights.show_people(false)
	lights.cut_the_power()
	curbs.refresh()
	t.check(not curbs.is_red(2), "and with the power out neither")
