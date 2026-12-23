extends RefCounted
## `VehicleSpec`: what calls a car out (`VehicleSpec.answers_a_call()`), asked of each of the three kinds. That a
## live car stands for her when it does is `tests/test_pursuer_on_foot.gd`'s.

func run(t: TestRunner) -> void:
	var plain := VehicleSpec.driving()
	t.check(not plain.answers_a_call(false) and not plain.answers_a_call(true),
			"a car nothing calls out is on no call, standing for her or not")
	var by_her := VehicleSpec.driving().called_by_her()
	t.check(not by_her.answers_a_call(false) and by_her.answers_a_call(true),
			"one she calls out is on a call while it stands for her and driving by on none")
	var sent := VehicleSpec.driving().called_to_a_scene()
	t.check(sent.answers_a_call(false) and sent.answers_a_call(true),
			"one sent to a scene is on a call from the start")
