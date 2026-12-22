extends "res://tests/step_out_rig.gd"
## **No step off the curb is into a car that drives at the crosswalk past a junction either**: a car that goes straight over
## the junction, and one that turns onto her crosswalk out of another street. The other half of what
## `tests/test_crosswalk_step_out.gd` asks, whose header and the rig's say why the crowd, the car and the wish run together;
## a suite of its own since each is as long as one should take.

const BACKS: Array[float] = [1.0, 10.0, 17.0]
## How many moments each way of stepping is asked at.
const MOMENTS := 1

func run(t: TestRunner) -> void:
	_test_a_car_that_comes_over_the_junction(t, StreetMap.full())
	give_up_the_crowd()
	_test_a_car_that_turns_onto_the_main_road(t, StreetMap.full(2))
	give_up_the_crowd()

## **At the crosswalk past a junction it is the same**, for a car that goes straight over and for one that turns onto it out of
## another street, at the corner it comes to first and at the other: while she is still waited for it holds before the
## junction, and in the traffic's turn it takes its arc no faster than it can stand from.
func _test_a_car_that_comes_over_the_junction(t: TestRunner, map: CityMap) -> void:
	var case := 0
	var close := 0
	for way in ways_over_a_junction():
		var met_a_car: Array[String] = []
		for pace: float in [Tuning.WALK_SPEED, Tuning.RUN_SPEED]:
			for turned in ANGLES:
				for moment in MOMENTS:
					case += 1
					var step := Step.new()
					step.pace = pace
					step.turned = turned
					step.back_by = BACKS[case % BACKS.size()]
					step.along = fposmod(case * 0.382, 1.0)
					step.faces_the_road = case % 4 < 2
					var after := roundi(lerpf(8.0, 120.0, fposmod(case * 0.618, 1.0)))
					var met := stepped_out(t, map, way, after, step)
					close += int(met["speed"] >= Tuning.CAR_STRIKE_MIN_SPEED)
					if met["struck"] or met["touched"] > 0.0:
						met_a_car.append("%d ticks in %s: %s" % [after, step.in_words(),
								"struck" if met["struck"] else "touched at %.0f" % met["touched"]])
		t.check(met_a_car.is_empty(), "%s meets her on no step off the curb: %s" % [in_words(way), "; ".join(met_a_car)])
	t.check(close >= 100, "she stepped out with it driving (%d of %d times)" % [close, case])

## **The green of a side street is the green she crosses the main road on**, so a car that turns onto the main road on it
## meets her on no step off the curb either.
func _test_a_car_that_turns_onto_the_main_road(t: TestRunner, map: CityMap) -> void:
	_the_crowd(t, map)
	var case := 0
	var close := 0
	for way in ways_over_a_junction():
		if way[0] or way[4] == Goes.PAST or way[3]:
			continue
		var met_a_car: Array[String] = []
		for turned in ANGLES:
			for running: bool in [false, true]:
				case += 1
				var step := Step.new()
				step.pace = Tuning.RUN_SPEED if running else Tuning.WALK_SPEED
				step.turned = turned
				step.back_by = BACKS[case % BACKS.size()]
				step.along = fposmod(case * 0.382, 1.0)
				_the_crowd(t, map)
				start_the_side_green()
				var after := roundi(lerpf(10.0, 80.0, fposmod(case * 0.618, 1.0)))
				var met := stepped_out(t, map, way, after, step)
				close += int(met["speed"] >= Tuning.CAR_STRIKE_MIN_SPEED)
				if met["struck"] or met["touched"] > 0.0:
					met_a_car.append("%d ticks in %s: %s" % [after, step.in_words(),
							"struck" if met["struck"] else "touched at %.0f" % met["touched"]])
		t.check(met_a_car.is_empty(), "onto the main road, %s meets her on no step off the curb: %s" % [in_words(way),
				"; ".join(met_a_car)])
	t.check(close >= 25, "she stepped out with it driving (%d of %d times)" % [close, case])
