extends RefCounted
## `LanePlan`: for how many ticks a body of the crowd goes on as it does. Plain state, so nothing is stood in for.

func run(t: TestRunner) -> void:
	_test_it_lasts_for_its_ticks(t)
	_test_ending_it_is_always_safe(t)
	_test_a_cut_only_shortens_it(t)
	_test_no_ticks_are_no_plan(t)
	_test_it_is_for_one_step(t)
	_test_it_goes_quietly_while_nobody_is_asked(t)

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
	plan.lay(2.0, Vector2.RIGHT, 7)
	t.check(_ticks_of(plan) == 7, "a plan of seven ticks is gone by for seven, and then the body steps whole")
	plan.pass_a_tick()
	t.check(not plan.is_laid(), "a tick more lays none")
	plan.lay(2.0, Vector2.RIGHT, 7)
	plan.lay(2.0, Vector2.RIGHT, 3)
	t.check(_ticks_of(plan) == 3, "the plan laid last is the one that counts")

func _test_ending_it_is_always_safe(t: TestRunner) -> void:
	var plan := LanePlan.new()
	plan.end()
	t.check(not plan.is_laid(), "ending where none is laid leaves none")
	plan.lay(2.0, Vector2.RIGHT, 7)
	plan.end()
	plan.end()
	t.check(not plan.is_laid(), "an ended plan is over, however often it is ended")
	plan.cut_to(5)
	t.check(not plan.is_laid(), "and a cut does not bring it back")

func _test_a_cut_only_shortens_it(t: TestRunner) -> void:
	var plan := LanePlan.new()
	plan.lay(2.0, Vector2.RIGHT, 7)
	plan.cut_to(20)
	t.check(_ticks_of(plan) == 7, "a cut further off than its end changes nothing")
	plan.lay(2.0, Vector2.RIGHT, 7)
	plan.cut_to(2)
	t.check(_ticks_of(plan) == 2, "a nearer one ends it there")
	plan.lay(2.0, Vector2.RIGHT, 7)
	plan.cut_to(0)
	t.check(not plan.is_laid(), "a cut that leaves no tick ends it")

func _test_no_ticks_are_no_plan(t: TestRunner) -> void:
	var plan := LanePlan.new()
	for ticks: int in [0, -3]:
		plan.lay(2.0, Vector2.RIGHT, ticks)
		t.check(not plan.is_laid(), "%d ticks are no plan" % ticks)

func _test_it_is_for_one_step(t: TestRunner) -> void:
	var plan := LanePlan.new()
	plan.lay(2.25, Vector2.RIGHT, 7)
	t.check(plan.is_for(2.25) and not plan.is_for(2.26) and not plan.is_for(0.0),
			"a plan is for ticks as long as it was laid for and no others")
	plan.lay(0.0, Vector2.RIGHT, 7)
	t.check(plan.is_laid() and plan.is_for(0.0), "one who stands has a plan too")

## **For as many ticks as nobody has to be asked anything it moves its body on by itself**, a tick of the plan each, says how many
## when it is asked, once, and gives back the one something came up on. A cut and an end hold for them as well.
func _test_it_goes_quietly_while_nobody_is_asked(t: TestRunner) -> void:
	var plan := LanePlan.new()
	t.check(plan.go_quietly(Vector2.ZERO) == Vector2.INF, "with no plan nobody goes anywhere")
	plan.lay(2.0, Vector2.UP, 7)
	t.check(plan.go_quietly(Vector2.ZERO) == Vector2.INF, "nor while somebody has to be asked on every tick")
	plan.be_quiet_for(3)
	var at := Vector2(10.0, 100.0)
	var ticks := 0
	while ticks < 20:
		var to := plan.go_quietly(at)
		if to == Vector2.INF:
			break
		at = to
		ticks += 1
	t.check(ticks == 3 and at == Vector2(10.0, 94.0), "three quiet ticks take it three steps on, to %s" % at)
	t.check(plan.take_the_quiet_ticks() == 3 and plan.take_the_quiet_ticks() == 0, "and are told of once")
	t.check(_ticks_of(plan) == 4, "they are ticks of the plan")
	plan.lay(2.0, Vector2.UP, 2)
	plan.be_quiet_for(9)
	plan.go_quietly(at)
	plan.give_the_tick_back()
	t.check(plan.take_the_quiet_ticks() == 0 and _ticks_of(plan) == 2, "a tick given back was none")
	plan.lay(2.0, Vector2.UP, 7)
	plan.be_quiet_for(7)
	plan.go_quietly(at)
	plan.cut_to(0)
	t.check(plan.go_quietly(at) == Vector2.INF and plan.take_the_quiet_ticks() == 1,
			"a cut stops it, and what went by is still told of")
