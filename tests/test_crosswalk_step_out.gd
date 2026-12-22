extends "res://tests/step_out_rig.gd"
## **No step off the curb of a crosswalk is into a car that strikes her**, at any moment of the seconds the traffic goes
## on past her: from beside a car setting off, and in front of one that came at full speed. The traffic has its turn only
## because a car passes her there no faster than it can stop from before she could be in its way
## (`CarStrategy.pass_her_at_a_crosswalk()`), and this holds it to that, walking and running, from the curb's edge and from
## half a tile behind it, her stroller over the curb or along it: no part of her is touched by a front or a side that
## moves (`VehicleTouch`). The rig's header says
## why it runs the crowd, the car and the wish together; `tests/probes/plush_lark_step_out.gd` asks every tick.

## Every how many ticks she steps out, and until when: long enough for the car to have come and gone.
const EVERY := 11
const UNTIL := 150

func run(t: TestRunner) -> void:
	var map := StreetMap.full()
	var turn := 0
	var in_front := 0
	for way in ways():
		var struck: Array[String] = []
		for pace: float in [Tuning.WALK_SPEED, Tuning.RUN_SPEED]:
			back_by = 1.0 if turn % 2 == 0 else 16.0
			faces_the_road = turn % 4 < 2
			# Each way begins on another tick, so between them the moments fall closer than `EVERY`.
			turn = (turn + 3) % EVERY
			for after in range(turn, UNTIL, EVERY):
				var met := stepped_out(t, map, way, after, pace)
				in_front += int(met["ahead"] > 0.0 and met["ahead"] < 60.0 and met["speed"] >= Tuning.CAR_STRIKE_MIN_SPEED)
				if met["struck"]:
					struck.append("%d ticks in at %.0f px/s, %.0f px ahead of a car at %.0f px/s"
							% [after, pace, met["ahead"], met["speed"]])
		t.check(struck.is_empty(), "%s never strikes her stepping out: %s" % [in_words(way), "; ".join(struck)])
	give_up_the_crowd()
	t.check(in_front >= 10, "she stepped out close in front of a car that drives (%d times)" % in_front)
