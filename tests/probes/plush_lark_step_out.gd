extends "res://tests/step_out_rig.gd"
## **She steps off the curb of a crosswalk on every tick of the traffic's turn** (`tests/step_out_rig.gd`), walking and
## running, on both streets, in front of each lane from either curb, a car setting off and one coming at full speed: one
## `STEP` line a way with how often she was struck and the worst of it. What `tests/test_crosswalk_step_out.gd` asks a
## part of. Run it with `tools/test.sh probes/plush_lark_step_out.gd`; `STEP_ONLY=<words>` runs the ways whose line has them.

func run(t: TestRunner) -> void:
	var map := StreetMap.full()
	for way in ways():
		if not in_words(way).contains(OS.get_environment("STEP_ONLY")):
			continue
		for pace: float in [Tuning.WALK_SPEED, Tuning.RUN_SPEED]:
			var struck: Array[String] = []
			var cases := 0
			for after in 150:
				var met := stepped_out(t, map, way, after, pace)
				cases += 1
				if met["struck"]:
					struck.append("%d:%.0fpx@%.0f" % [after, met["ahead"], met["speed"]])
			print("STEP %s, at %.0f px/s: struck %d of %d %s" % [in_words(way), pace, struck.size(), cases, " ".join(struck)])
	give_up_the_crowd()
	t.check(true, "ran")
