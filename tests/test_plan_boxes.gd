extends RefCounted
## `PlanBoxes`, which placed plans could matter to a stretch of ground: `near()` leaves out a plan whose
## box is at least `maxf(spacing, its field's reach)` (and the slack) from the box asked about, keeps
## the order of the rest, skips a plan with no place, and follows a plan that moves (the entry is
## kept by the plan's `line_version()`). Plans built by hand as the day's are (`EventPlan`), data with
## no city and no day behind them. `read_ahead()` makes the entries early and nothing outside can tell
## it from a first question, so the suites that measure the dawn hold it, not this one.

## A row with a field of no reach (nothing about it matters beyond the spacing) and one whose field
## reaches `reach`.
func _quiet() -> EventDef:
	return EventDraft.new("quiet_by_hand", Lattices.game()).build()

func _loud(reach: float) -> EventDef:
	var bare := _quiet()
	var draft := bare.redraft()
	draft.field(bare.field().holding_to(30.0).reaching(reach))
	return draft.build()

func run(t: TestRunner) -> void:
	_test_a_plan_is_asked_where_its_box_is_within_the_reach(t)
	_test_a_wide_field_widens_its_own_reach(t)
	_test_a_plan_that_moves_is_boxed_where_it_stands_now(t)
	_test_the_rows_answer_what_near_answers(t)

func _test_a_plan_is_asked_where_its_box_is_within_the_reach(t: TestRunner) -> void:
	var boxes := PlanBoxes.new()
	var quiet := _quiet()
	var inside := EventPlan.new(quiet, Vector2(190, 0))
	var outside := EventPlan.new(quiet, Vector2(212, 0))
	var unplaced := EventPlan.new(quiet, Vector2.INF)
	var going := EventPlan.new(quiet, Vector2(500, 0),
			PackedVector2Array([Vector2(500, 0), Vector2(190, 90)]))
	var plans: Array[EventPlan] = [outside, inside, unplaced, going]
	var box := Rect2(Vector2(0, 0), Vector2(10, 10))
	var found := boxes.near(box, 200.0, plans)
	t.check(found == ([inside, going] as Array[EventPlan]),
			"the plans whose box is within 200px of the box, in their order: one standing 180px "
			+ "off and one whose route comes to it, not the one 202px off nor the one with no place (%d)"
			% found.size())
	t.check(boxes.near(box, 200.0, [] as Array[EventPlan]).is_empty(), "no plans, none near")

func _test_a_wide_field_widens_its_own_reach(t: TestRunner) -> void:
	var boxes := PlanBoxes.new()
	var loud := _loud(400.0)
	var near_loud := EventPlan.new(loud, Vector2(390, 0))
	var far_loud := EventPlan.new(loud, Vector2(420, 0))
	var near_quiet := EventPlan.new(_quiet(), Vector2(390, 0))
	var plans: Array[EventPlan] = [near_loud, far_loud, near_quiet]
	var found := boxes.near(Rect2(Vector2.ZERO, Vector2.ZERO), 64.0, plans)
	t.check(loud.field_reach() >= 400.0 and found == ([near_loud] as Array[EventPlan]),
			"a plan whose field reaches 400px is asked at 390px and not at 420px, where the same "
			+ "spacing leaves a plan with no field out at 390px")

func _test_a_plan_that_moves_is_boxed_where_it_stands_now(t: TestRunner) -> void:
	var boxes := PlanBoxes.new()
	var plan := EventPlan.new(_quiet(), Vector2(50, 0))
	var plans: Array[EventPlan] = [plan]
	var box := Rect2(Vector2.ZERO, Vector2.ZERO)
	t.check(not boxes.near(box, 100.0, plans).is_empty(), "a plan 50px off is near")
	plan.came_at(Vector2(900, 0))
	t.check(boxes.near(box, 100.0, plans).is_empty(), "and not once it has come at a place 900px off")
	plan.stand_where(EventPlan.new(_quiet(), Vector2(20, 0)))
	t.check(not boxes.near(box, 100.0, plans).is_empty(), "and near again once a siting stood it 20px off")

## `near_in()` over the rows `rows_of()` read is `near()` over the plans: the same plans in the same
## order, for boxes at every distance from a field of quiet and loud plans, one with no place and
## one on a route, and the same spacing and reach at the comparison's edge.
func _test_the_rows_answer_what_near_answers(t: TestRunner) -> void:
	var boxes := PlanBoxes.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	var rows := [_quiet(), _loud(150.0), _loud(400.0)]
	var plans: Array[EventPlan] = []
	for i in 60:
		var place := Vector2(rng.randf_range(-800.0, 800.0), rng.randf_range(-800.0, 800.0))
		if i % 11 == 0:
			plans.append(EventPlan.new(rows[0], Vector2.INF))
		elif i % 7 == 0:
			plans.append(EventPlan.new(rows[1], place, PackedVector2Array([place, place + Vector2(200.0, 90.0)])))
		else:
			plans.append(EventPlan.new(rows[i % 3], place))
	var read := boxes.rows_of(plans)
	var differ := 0
	var some := 0
	var fewer := 0
	for k in 200:
		var box := Rect2(Vector2(rng.randf_range(-900.0, 900.0), rng.randf_range(-900.0, 900.0)),
				Vector2(rng.randf_range(0.0, 300.0), rng.randf_range(0.0, 300.0)))
		var spacing := rng.randf_range(0.0, 300.0)
		var asked := boxes.near(box, spacing, plans)
		if boxes.near_in(read, plans, box, spacing) != asked:
			differ += 1
		some += int(not asked.is_empty())
		fewer += int(asked.size() < plans.size())
	t.check(differ == 0, "near_in() over the rows is near() over the plans (%d of 200 boxes differ)" % differ)
	t.check(some > 20 and fewer > 20, "with boxes that find plans (%d) and leave some out (%d)" % [some, fewer])
