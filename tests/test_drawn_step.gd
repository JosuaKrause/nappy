extends RefCounted
## How far somebody drawn from a model has walked in the frame that is drawn (`DrawnStep`): what each tick
## covered counted up, back as well as on, and between two ticks the share of the last one the engine draws
## them at. Which picture that is, is `Stride`'s, and each figure's own suite says that it asks.

func run(t: TestRunner) -> void:
	_test_it_counts_what_every_tick_covered(t)
	_test_between_two_ticks_it_is_between_them(t)
	_test_a_body_that_is_not_interpolated_is_drawn_at_its_last_tick(t)

func _test_it_counts_what_every_tick_covered(t: TestRunner) -> void:
	var step := DrawnStep.new()
	step.take(3.0)
	step.take(2.0)
	t.check(step.at_the_tick() == 5.0 and step.shown() == 5.0, "two ticks' ground is both of it, and it shows")
	step.take(-4.0)
	t.check(step.at_the_tick() == 1.0, "and ground they were pushed back over is taken off again")
	step.restart()
	t.check(step.at_the_tick() == 0.0 and step.shown() == 0.0, "started again, they have covered none")
	step.show_between_ticks(0.0)
	t.check(step.shown() == 0.0, "nor in the last tick")

func _test_between_two_ticks_it_is_between_them(t: TestRunner) -> void:
	for last: float in [4.0, -4.0, 0.0]:
		var step := DrawnStep.new()
		step.take(10.0)
		step.take(last)
		var shown: Array[float] = []
		for into: float in [0.0, 0.25, 1.0]:
			step.show_between_ticks(into)
			shown.append(step.shown())
		t.check(shown == ([10.0, 10.0 + 0.25 * last, 10.0 + last] as Array[float]),
				"a tick of %.0f shows from where the one before ended to where it ends (%s)" % [last, shown])
		t.check(step.at_the_tick() == 10.0 + last, "and the tick's own count stays what it is")

func _test_a_body_that_is_not_interpolated_is_drawn_at_its_last_tick(t: TestRunner) -> void:
	var body := Node2D.new()
	body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	t.add_child(body)
	t.check(DrawnStep.into_the_tick(body) == 1.0, "a body the engine does not draw between ticks is at the last")
	body.free()
