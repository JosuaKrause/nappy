extends RefCounted
## The arm that drops the barrier's poles and fetches the next (`DroppingArm`).

const TICK := 1.0 / 30.0

func run(t: TestRunner) -> void:
	_test_it_goes_to_the_bundle_and_comes_back_with_a_pole(t)
	_test_the_next_pole_is_ready_by_the_next_place(t)
	_test_after_the_last_pole_it_stays_empty(t)

func _test_it_goes_to_the_bundle_and_comes_back_with_a_pole(t: TestRunner) -> void:
	var arm := DroppingArm.new()
	t.check(arm.is_ready(), "he comes with a pole in his hand")
	arm.let_go(true)
	t.check(not CarriedPoles.has_a_pole(arm.state()), "let go, the hand is empty")
	var states: Array[int] = []
	for _step in 40:
		arm.follow(1.0, 0.0)
		if states.is_empty() or states[-1] != arm.state():
			states.append(arm.state())
	var in_order := range(CarriedPoles.STATES.size())
	t.check(states == Array(in_order, TYPE_INT, "", null), "it goes through every state in order, none twice (%s)" % [states])

## A stretch is about a tile of his walk, and he may walk its last piece with the pole already falling.
func _test_the_next_pole_is_ready_by_the_next_place(t: TestRunner) -> void:
	for pace: float in [30.0, 80.0, 160.0]:
		var arm := DroppingArm.new()
		arm.let_go(true)
		var walked := 0.0
		while not arm.is_ready() and walked < 1000.0:
			arm.follow(pace * TICK, TICK)
			walked += pace * TICK
		t.check(walked < Tuning.TILE_SIZE, "at %d px/s the next pole is in his hand after %.1f px" % [pace, walked])
	var standing := DroppingArm.new()
	standing.let_go(true)
	for _tick in 30:
		standing.follow(0.0, TICK)
	t.check(standing.is_ready(), "and one who stands fetches it as well")

func _test_after_the_last_pole_it_stays_empty(t: TestRunner) -> void:
	var arm := DroppingArm.new()
	arm.let_go(false)
	for _tick in 60:
		arm.follow(3.0, TICK)
	t.check(arm.state() == CarriedPoles.EMPTY and not arm.is_ready(), "with none left to drop it fetches none")
