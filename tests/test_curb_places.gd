extends RefCounted
## `CurbPlaces`, the places the crowd stands at while it waits at a curb, and the ground they are laid on (`CurbGround`): who gets
## which, that they leave her room to go through and behind, and that a place given back is free again. Asked on
## `StreetMap.full()` with no crowd, for who walks across the screen (over the main road) and for who walks up it.

## Her width, and how far from their middle somebody of the crowd is in the way, in px.
const HER := 28.0
const THEIRS := 7.0

func run(t: TestRunner) -> void:
	var map := StreetMap.full()
	var lights := FakeWalkLight.new(map)
	for vertical: bool in [false, true]:
		_test_the_first_ones_stand_beside_each_other_at_the_curb(t, map, lights, vertical)
		_test_she_has_room_between_and_behind_them(t, map, lights, vertical)
	_test_a_place_given_back_is_free(t, map, lights)
	_test_red_is_only_where_a_light_decides(t, map, lights)

## The curb of the northern (or western) sidewalk of the third street, before the main road or the same-numbered street across.
func _curb(map: CityMap, vertical := false) -> Vector4i:
	return CurbPlaces.curb_of(vertical, 3 if vertical else map.main_road_corridor(), 2, 1.0, 0)

func _places(map: CityMap, lights: TrafficSignals, vertical: bool, how_many: int, within: float) -> Array[int]:
	var curbs := CurbPlaces.new(map, lights)
	var taken: Array[int] = []
	for who in how_many:
		taken.append(curbs.take(who + 1, curbs.ground(vertical), _curb(map, vertical), 0, within))
	return taken

func _test_the_first_ones_stand_beside_each_other_at_the_curb(t: TestRunner, map: CityMap, lights: TrafficSignals, vertical: bool) -> void:
	var curbs := CurbPlaces.new(map, lights)
	var taken := _places(map, lights, vertical, 4, curbs.ground(vertical).corner_px())
	var stops: Array[float] = []
	for place in taken:
		stops.append(curbs.stop_before_the_curb(curbs.ground(vertical), place))
	t.check(CurbPlaces.file_of(taken[0]) == 0 and CurbPlaces.file_of(taken[1]) == 1 and stops[0] == stops[1],
			"the second one stands in the other lane, as near the curb as the first")
	t.check(stops[2] == stops[3] and stops[2] > stops[0], "the next two stand behind them")

func _test_she_has_room_between_and_behind_them(t: TestRunner, map: CityMap, lights: TrafficSignals, vertical: bool) -> void:
	var curbs := CurbPlaces.new(map, lights)
	var ground := curbs.ground(vertical)
	for sidewalk: int in [0, 1]:
		var apart := ground.line(2, sidewalk, 1) - ground.line(2, sidewalk, 0)
		t.check(apart - 2.0 * (THEIRS + WaitAtTheCurb.APART) >= HER,
				"she goes through between two who stand at the curb (%.0f px from one to the other)" % apart)
	# Along the street they stand beside, whoever walks in a lane of its sidewalk or down its middle passes them and touches nobody.
	var street := map.lattice().cross_streets(vertical)
	var road := _curb(map, vertical).x
	var curb := street.middle_px(road) - street.road_px() * 0.5
	var by_the_wall := curb - CrowdLanes.walker_lane_centre(street, road, 0, street.sidewalk_lanes())
	var by_the_curb := curb - CrowdLanes.walker_lane_centre(street, road, 1, street.sidewalk_lanes())
	for off: float in [by_the_wall, by_the_curb, (by_the_wall + by_the_curb) * 0.5]:
		for place in _places(map, lights, vertical, 4, ground.corner_px()):
			var stands := curbs.stop_before_the_curb(ground, place)
			# A street that runs across the screen has the narrower sidewalk: a px less between the lines.
			t.check(absf(stands - off) >= Crowd.BUMP_RADIUS - float(vertical) * 2.0,
					"somebody %.0f px from the curb is passed %.0f px from it" % [stands, off])
	# With the corner full, the next ones stand off it.
	var full := CurbPlaces.new(map, lights)
	for who in 4:
		full.take(who + 1, ground, _curb(map, vertical), 0, ground.corner_px())
	var fifth := full.take(5, ground, _curb(map, vertical), 0, full.reach(ground))
	t.check(fifth != CurbPlaces.NONE and full.stop_before_the_curb(ground, fifth) - THEIRS >= ground.corner_px(),
			"a fifth one stands behind the corner and leaves the other street's sidewalk free")

func _test_a_place_given_back_is_free(t: TestRunner, map: CityMap, lights: TrafficSignals) -> void:
	var curbs := CurbPlaces.new(map, lights)
	var ground := curbs.ground(false)
	var curb := _curb(map)
	var place := curbs.take(7, ground, curb, 0, ground.corner_px())
	t.check(curbs.has_somebody_in(curb, 0) and not curbs.has_somebody_in(curb, 1), "a place is held by who took it")
	curbs.give_back(8, curb, place)
	t.check(curbs.has_somebody_in(curb, 0), "and given back by nobody else")
	curbs.give_back(7, curb, place)
	t.check(not curbs.has_somebody_in(curb, 0), "and is free once they give it back")
	t.check(not curbs.has_somebody_in(_curb(map, true), 0), "nor is anybody at a curb of another street")
	curbs.take(7, ground, curb, 0, ground.corner_px())
	curbs.empty()
	t.check(not curbs.has_somebody_in(curb, 0), "and with the day over")

func _test_red_is_only_where_a_light_decides(t: TestRunner, map: CityMap, lights: FakeWalkLight) -> void:
	var curbs := CurbPlaces.new(map, lights)
	var main := map.main_road_corridor()
	curbs.refresh()
	t.check(curbs.is_red(false, main, 2), "the light for people on foot is red")
	t.check(not curbs.is_red(false, main + 1, 2) and not curbs.is_red(true, 2, main), "and over no other road, nor over the street beside it")
	lights.show_people(true)
	curbs.refresh()
	t.check(not curbs.is_red(false, main, 2), "and green")
	lights.show_people(false)
	lights.cut_the_power()
	curbs.refresh()
	t.check(not curbs.is_red(false, main, 2), "and with the power out neither")
