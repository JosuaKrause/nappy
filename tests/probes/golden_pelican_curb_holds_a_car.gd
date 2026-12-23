extends "res://tests/test_crowd_on_streets.gd"
## Evidence probe for golden-pelican: does a car go on past somebody who stands still at the curb of a crosswalk? She stands
## `back` px behind the curb, on a street running up the screen and on one across it; each `F` line says after how many
## seconds the car has passed, -1 for not within twenty. Not a suite: it prints rather than asserts.
##
##     tools/test.sh probes/golden_pelican_curb_holds_a_car.gd

func run(t: TestRunner) -> void:
	for vertical: bool in [true, false]:
		for back: float in [1.0, 5.0, 10.0, 14.0, 18.0, 22.0, 30.0]:
			var map := StreetMap.full()
			var crowd := _an_empty_street_crowd(t, map)
			var street := Lattices.game().streets(vertical)
			var cross := Lattices.game().cross_streets(vertical)
			var top := cross.start_px(2)
			# On the side whose lane goes toward the high end: west of a street up, south of one across.
			var curb := street.start_px(2) + (street.sidewalk_px() - back if vertical else street.width_px() - street.sidewalk_px() + back)
			var into := top + cross.sidewalk_px() * 0.5
			var her := _her_at(t, crowd, Vector2(curb, into) if vertical else Vector2(into, curb))
			var car := place_on(crowd, map, CrowdAgent.Kind.CAR, 2, CrowdLanes.road_lane(street, 1.0), top - 190.0, 1.0, vertical)
			var past := -1.0
			for tick in 30 * 20:
				await t.get_tree().physics_frame
				var at := car.position.y if vertical else car.position.x
				if past < 0.0 and at > top + cross.sidewalk_px():
					past = tick / 30.0
			print("F %s back %.0f past at %.1f" % ["up" if vertical else "across", back, past])
			crowd.use_player(null)
			crowd.use_focus(null)
			her.free()
			free_crowd(crowd)
