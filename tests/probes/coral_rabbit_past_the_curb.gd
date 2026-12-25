extends "res://tests/test_car_past_the_curb.gd"
## **Whether a car goes on past somebody who stands near the curb, px by px** (the queue entry coral-rabbit): what
## `tests/test_car_past_the_curb.gd` asks at a few places, at every px from the curb's edge to 14 behind it and every way a
## car comes. An `EDGE` line for each place where not every car had gone past her when the time was up or one came
## within a px of her, and one for all of them.
##
## Run it with `tools/test.sh probes/coral_rabbit_past_the_curb.gd`.

## Overrides test_car_past_the_curb.run.
func run(t: TestRunner) -> void:
	var map := StreetMap.full()
	var asked := 0
	var all_past := 0
	var nearest := INF
	for vertical: bool in [true, false]:
		for goes: Goes in [Goes.BEFORE, Goes.PAST, Goes.TURNS_LOW, Goes.TURNS_HIGH]:
			for back in 15:
				var went := _cars_go_by(t, map, vertical, goes, back, false)
				asked += 1
				all_past += int(went.past == CARS)
				nearest = minf(nearest, went.nearest)
				if went.past < CARS or went.nearest < 1.0:
					print("EDGE a street %s, %s, %d px behind the curb: %d of %d cars past her, the nearest %.1f px" % ["up" if vertical else "across",
							Goes.keys()[goes], back, went.past, CARS, went.nearest])
	print("EDGE all: %d places, every car past her at %d, the nearest %.1f px" % [asked, all_past, nearest])
	give_up_the_crowd()
	t.check(true, "ran")
