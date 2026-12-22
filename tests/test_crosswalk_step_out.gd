extends "res://tests/step_out_rig.gd"
## **No step off the curb of a crosswalk is into a car that drives**, while the traffic goes on past her: beside a car
## setting off, and in front of one that came at full speed. The traffic has its turn only because a car passes her there no
## faster than it can come to a stand from before she could touch it (`CarStrategy.pass_her_at_a_crosswalk()`), and this
## holds it to that: at a walk and a run, straight across and turned up to 45 degrees toward the car and along with it, from
## the curb's edge back to the wall, anywhere along the crosswalk, her stroller over the curb or along it. No part of her
## is met by a front or a side that moves. The rig's header says why it runs the crowd, the car and the wish together;
## `tests/probes/plush_lark_step_out.gd` asks thousands more, every second tick among them. The crosswalk past a
## junction, and the one a car turns onto, are `tests/test_crosswalk_step_out_past_a_junction.gd`'s.

## Where the car's middle is when she steps, in px short of her: from its braking way off to its tail beside her, which is
## where a car that is too fast meets her.
const FROM := 110.0
const TO := -45.0
## By how many ticks she steps out wherever the car is.
const UNTIL := 150
## How many moments each way of stepping is asked at, in front of the lane beside her.
const MOMENTS := 3
const BACKS: Array[float] = [1.0, 10.0, 17.0, 24.0, 40.0]

func run(t: TestRunner) -> void:
	var map := StreetMap.full()
	_test_running_to_meet_a_car_that_still_slows_down(t, map)
	var case := 0
	var close := 0
	for way in ways():
		var met_a_car: Array[String] = []
		for pace: float in [Tuning.WALK_SPEED, Tuning.RUN_SPEED]:
			for turned in ANGLES:
				for moment in MOMENTS if is_beside_her(way) else 1:
					# Each case is set apart from the one before in all of it, so that between them they lie everywhere.
					case += 1
					var step := Step.new()
					step.pace = pace
					step.turned = turned
					step.back_by = BACKS[case % BACKS.size()]
					step.along = fposmod(case * 0.382, 1.0)
					step.faces_the_road = case % 4 < 2
					step.once_ahead = lerpf(TO, FROM, fposmod(case * 0.618, 1.0))
					var met := stepped_out(t, map, way, UNTIL, step)
					close += int(absf(met["ahead"]) < 90.0 and met["speed"] >= Tuning.CAR_STRIKE_MIN_SPEED)
					if met["struck"] or met["touched"] > 0.0:
						met_a_car.append("%s: %.0f px short of her at %.0f px/s, %s" % [step.in_words(), met["ahead"], met["speed"],
								"struck" if met["struck"] else "touched at %.0f" % met["touched"]])
		t.check(met_a_car.is_empty(), "%s meets her on no step off the curb: %s" % [in_words(way), "; ".join(met_a_car)])
	give_up_the_crowd()
	t.check(close >= 100, "she stepped out close to a car that drives (%d of %d times)" % [close, case])

## **She runs off the curb a little toward a car that came fast in the far lane and is still slowing down for her**: it
## counts the way she comes along the road to meet it, so it is at a stand when they meet. The moments are few, so they are
## asked closely.
func _test_running_to_meet_a_car_that_still_slows_down(t: TestRunner, map: CityMap) -> void:
	var met_a_car: Array[String] = []
	for way in ways():
		if not way[3] or is_beside_her(way):
			continue
		# How far behind the curb and along the crosswalk.
		for from: Vector2 in [Vector2(2.0, 0.76), Vector2(23.0, 0.2)]:
			for ahead in range(76, 92, 2):
				var step := Step.new()
				step.pace = Tuning.RUN_SPEED
				step.turned = 12.0
				step.back_by = from.x
				step.along = from.y
				step.once_ahead = ahead
				var met := stepped_out(t, map, way, UNTIL, step)
				if met["struck"] or met["touched"] > 0.0:
					met_a_car.append("%s, %s" % [in_words(way), step.in_words()])
	t.check(met_a_car.is_empty(), "nor running to meet one that still slows down: %s" % "; ".join(met_a_car))
