extends RefCounted
## `LanePlan`: for how many ticks a body of the crowd goes on as it does. Plain state, so nothing is stood in for.

func run(t: TestRunner) -> void:
	_test_it_lasts_for_its_ticks(t)
	_test_ending_it_is_always_safe(t)
	_test_a_cut_only_shortens_it(t)
	_test_no_ticks_are_no_plan(t)
	_test_it_is_for_one_pace(t)

## How many ticks are gone by `plan` until it is over.
func _ticks_of(plan: LanePlan) -> int:
	var ticks := 0
	while plan.is_laid():
		plan.pass_a_tick()
		ticks += 1
	return ticks

func _test_it_lasts_for_its_ticks(t: TestRunner) -> void:
	var plan := LanePlan.new()
	t.check(not plan.is_laid(), "a body begins with no plan")
	plan.lay(60.0, 7)
	t.check(_ticks_of(plan) == 7, "a plan of seven ticks is gone by for seven, and then the body steps whole")
	plan.pass_a_tick()
	t.check(not plan.is_laid(), "a tick more lays none")
	plan.lay(60.0, 7)
	plan.lay(60.0, 3)
	t.check(_ticks_of(plan) == 3, "the plan laid last is the one that counts")

func _test_ending_it_is_always_safe(t: TestRunner) -> void:
	var plan := LanePlan.new()
	plan.end()
	t.check(not plan.is_laid(), "ending where none is laid leaves none")
	plan.lay(60.0, 7)
	plan.end()
	plan.end()
	t.check(not plan.is_laid(), "an ended plan is over, however often it is ended")
	plan.cut_to(5)
	t.check(not plan.is_laid(), "and a cut does not bring it back")

func _test_a_cut_only_shortens_it(t: TestRunner) -> void:
	var plan := LanePlan.new()
	plan.lay(60.0, 7)
	plan.cut_to(20)
	t.check(_ticks_of(plan) == 7, "a cut further off than its end changes nothing")
	plan.lay(60.0, 7)
	plan.cut_to(2)
	t.check(_ticks_of(plan) == 2, "a nearer one ends it there")
	plan.lay(60.0, 7)
	plan.cut_to(0)
	t.check(not plan.is_laid(), "a cut that leaves no tick ends it")

func _test_no_ticks_are_no_plan(t: TestRunner) -> void:
	var plan := LanePlan.new()
	for ticks: int in [0, -3]:
		plan.lay(60.0, ticks)
		t.check(not plan.is_laid(), "%d ticks are no plan" % ticks)

func _test_it_is_for_one_pace(t: TestRunner) -> void:
	var plan := LanePlan.new()
	plan.lay(61.25, 7)
	t.check(plan.is_for(61.25) and not plan.is_for(61.26) and not plan.is_for(0.0),
			"a plan is for the pace it was laid for and no other")
	plan.lay(0.0, 7)
	t.check(plan.is_laid() and plan.is_for(0.0), "one who stands has a plan too")
