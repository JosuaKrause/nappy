extends RefCounted
## `PlanBoxes`, what a candidate's room is weighed among the placed plans by: each plan's box (the
## one `EventPlan.bounds()` answers), the reach of its field and whether it is placed, kept by the
## plan's `line_version()` and made again where the plan moved. Plans built by hand as the day's are
## (`EventPlan`), data with no city and no day behind them.

func run(t: TestRunner) -> void:
	_test_an_entry_says_what_the_plan_says(t)
	_test_an_entry_follows_a_plan_that_moves(t)

func _test_an_entry_says_what_the_plan_says(t: TestRunner) -> void:
	var boxes := PlanBoxes.new()
	var still := EventPlan.new(Shipped.rows().by_id("barricade"), Vector2(300, 500))
	var going := EventPlan.new(Shipped.rows().by_id("barricade"), Vector2(100, 160),
			PackedVector2Array([Vector2(100, 160), Vector2(260, 400)]))
	var unplaced := EventPlan.new(Shipped.rows().by_id("barricade"), Vector2.INF)
	for plan: EventPlan in [still, going]:
		var entry := boxes.entry_of(plan)
		var box: Rect2 = plan.bounds()
		t.check(entry[PlanBoxes.LEFT] == box.position.x and entry[PlanBoxes.TOP] == box.position.y
				and entry[PlanBoxes.RIGHT] == box.end.x and entry[PlanBoxes.BOTTOM] == box.end.y,
				"a placed plan's entry holds the box round what it measures from: %s" % box)
		t.check(entry[PlanBoxes.PLACED] == 1.0 and entry[PlanBoxes.FIELD_REACH] == plan.field_reach(),
				"and says it is placed, with the reach of its field")
	t.check(boxes.entry_of(unplaced)[PlanBoxes.PLACED] == 0.0, "a plan with no place says it is not placed")
	boxes.read_ahead([still, going, unplaced] as Array[EventPlan])
	t.check(boxes.entry_of(going)[PlanBoxes.RIGHT] == 260.0, "the entries are there after they are made ahead")

func _test_an_entry_follows_a_plan_that_moves(t: TestRunner) -> void:
	var boxes := PlanBoxes.new()
	var plan := EventPlan.new(Shipped.rows().by_id("barricade"), Vector2(300, 500))
	var first := plan.bounds().position
	t.check(boxes.entry_of(plan)[PlanBoxes.LEFT] == first.x, "a plan is boxed where it stands")
	plan.came_at(Vector2(900, 1200))
	var moved := plan.bounds().position
	var entry := boxes.entry_of(plan)
	t.check(moved != first and entry[PlanBoxes.LEFT] == moved.x and entry[PlanBoxes.TOP] == moved.y,
			"and boxed again where it stands now, once it has moved")
	var sited := EventPlan.new(Shipped.rows().by_id("barricade"), Vector2(40, 40))
	plan.stand_where(sited)
	var stood := plan.bounds().position
	t.check(stood != moved and boxes.entry_of(plan)[PlanBoxes.LEFT] == stood.x,
			"and boxed again where a siting stood it")
