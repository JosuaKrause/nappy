extends RefCounted
## `CityState`, where each block is along its arc: **a step is taken on its own day, not a day
## after it**. A step's `from_day` is the earliest day it may be taken, so the day itself takes it,
## whether the day arrives (`begin_day()`) or the cause its step waits for does (`apply_cause()`),
## and the day before it takes nothing.
##
## Hand-built arcs (`BlockPlan`) on one block, so the day a step falls on is the case's own and no
## generated city has to happen to put a step on the day asked; the generated arcs are held by
## `tests/test_blocks.gd`.

const BLOCK := Vector2i(3, 2)
const STEP_DAY := 8

func run(t: TestRunner) -> void:
	_test_a_scheduled_step_is_taken_on_its_own_day(t)
	_test_a_cause_takes_its_step_on_its_own_day(t)

func _plans(cause: GameEnums.BlockCause) -> Dictionary:
	var plan := BlockPlan.of(GameEnums.BlockPurpose.PARK) \
			.then(GameEnums.BlockPurpose.REQUISITIONED, STEP_DAY, cause)
	return {BLOCK: plan}

func _test_a_scheduled_step_is_taken_on_its_own_day(t: TestRunner) -> void:
	var plans := _plans(GameEnums.BlockCause.SCHEDULED)
	var state := CityState.new()
	state.begin_day(plans, STEP_DAY - 1)
	t.check(state.purpose_of(plans, BLOCK) == GameEnums.BlockPurpose.PARK,
			"the day before its step, a block is still what it started as")
	state.begin_day(plans, STEP_DAY)
	t.check(state.purpose_of(plans, BLOCK) == GameEnums.BlockPurpose.REQUISITIONED,
			"on the day of its step, a block has taken it")

func _test_a_cause_takes_its_step_on_its_own_day(t: TestRunner) -> void:
	var plans := _plans(GameEnums.BlockCause.FIRE)
	var state := CityState.new()
	t.check(not state.apply_cause(plans, BLOCK, GameEnums.BlockCause.FIRE, STEP_DAY - 1),
			"a fire the day before its step's day moves nothing")
	t.check(state.apply_cause(plans, BLOCK, GameEnums.BlockCause.FIRE, STEP_DAY)
			and state.purpose_of(plans, BLOCK) == GameEnums.BlockPurpose.REQUISITIONED,
			"a fire on its step's own day takes the step")
