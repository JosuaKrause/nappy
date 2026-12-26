extends RefCounted
## `WalkEvents`, the walk's events read through one object while she walks: its plans in the order
## they stream, every plan but the one being placed, the doors and the day's calm areas, checked
## here once on rows built by hand, with what stands inside an area and the day's locations it was
## handed. Everything that reads the walk is handed it, or a stand-in with
## the answers set (`tests/fake_walk_events.gd`).

func run(t: TestRunner) -> void:
	_test_a_plan_placed_while_she_walks_joins_the_walk(t)
	_test_everything_but_leaves_out_the_plan_being_placed(t)
	_test_clearing_forgets_the_walk(t)
	_test_a_point_is_clear_of_the_walk_past_each_plans_clearance(t)
	_test_a_body_solid_on_a_rectangle_keeps_its_whole_circle_clear(t)
	_test_the_walk_asks_only_the_plans_that_keep_ground_clear_and_keeps_up_with_the_walk(t)
	_test_what_stands_inside_an_area(t)
	_test_the_plans_placed_and_not_yet_spent(t)
	_test_the_walk_sorts_the_plans_a_place_sets_off_and_the_ones_that_call_in(t)
	_test_the_walk_holds_the_days_locations(t)

func _row(id: String, at: Vector2) -> EventPlan:
	return EventPlan.new(Shipped.rows().by_id(id), at)

func _test_a_plan_placed_while_she_walks_joins_the_walk(t: TestRunner) -> void:
	var first := _row("busker", Vector2(64, 64))
	var walk := WalkEvents.new()
	walk.take([first] as Array[EventPlan])
	var mast := _row("loudspeaker", Vector2(320, 320))
	walk.add(mast)
	t.check(walk.plans() == ([first, mast] as Array[EventPlan]),
			"a plan placed while she walks streams after every plan already in the walk")

func _test_everything_but_leaves_out_the_plan_being_placed(t: TestRunner) -> void:
	var a := _row("busker", Vector2(64, 64))
	var b := _row("roadblock", Vector2(320, 64))
	var c := _row("cafe_tables", Vector2(640, 64))
	var walk := WalkEvents.new()
	walk.take([a, b, c] as Array[EventPlan])
	t.check(walk.everything_but(b) == ([a, c] as Array[EventPlan]),
			"a plan being moved is not spaced against its own old body")
	t.check(walk.everything_but() == ([a, b, c] as Array[EventPlan]),
			"and with nothing left out it is the whole walk, in order")
	var elsewhere := _row("skip", Vector2(960, 64))
	t.check(walk.everything_but(elsewhere) == ([a, b, c] as Array[EventPlan]),
			"a plan not yet in the walk (a place from her route's bag) leaves nothing out")

func _test_clearing_forgets_the_walk(t: TestRunner) -> void:
	var walk := WalkEvents.new()
	var draw := UnitDraw.new(DayUnits.of(Lattices.game(), [] as Array[Location], 1), null,
			UnitFills.new({}, 1, 1.0, RowGround.Weights.of(1, 1, 1, 1, 1), Callable()),
			[] as Array[EventPlan], DayLocations.new())
	walk.take([_row("busker", Vector2(64, 64))] as Array[EventPlan], CalmAreas.new(),
			PackedVector2Array([Vector2(640, 64)]), null, null, null, draw)
	walk.clear()
	t.check(walk.plans().is_empty() and walk.calm() == null and walk.doors().is_empty()
			and walk.unit_draw() == null,
			"a cleared walk holds nothing of the last one, its units' draw included")

## **Whether a point stands clear of the walk's events** (`is_clear_at()`, what the park cordon keeps
## its last gap clear of): inside a body's clearance is not clear, past it is; a spent plan, one not
## placed, and one inside the ground left out are not asked.
func _test_a_point_is_clear_of_the_walk_past_each_plans_clearance(t: TestRunner) -> void:
	var her := 14.0
	var block := _row("barricade", Vector2(320, 320))
	var reach := block.clearance(her)
	var walk := WalkEvents.new()
	walk.take([block] as Array[EventPlan])
	t.check(not walk.is_clear_at(block.placed_at() + Vector2(reach - 2.0, 0), her),
			"a point inside a barricade's clearance is not clear of the walk")
	t.check(walk.is_clear_at(block.placed_at() + Vector2(reach + 2.0, 0), her),
			"and a point just past it is")
	var near := block.placed_at() + Vector2(reach * 0.5, 0)
	t.check(walk.is_clear_at(near, her, Rect2(block.placed_at() - Vector2(8, 8), Vector2(16, 16))),
			"a plan inside the ground left out is not asked")
	block.spend()
	t.check(walk.is_clear_at(near, her), "nor is a plan spent for the day")
	var unplaced := _row("barricade", Vector2.INF)
	walk.take([unplaced] as Array[EventPlan])
	t.check(walk.is_clear_at(near, her), "nor one the day never placed")

## **A body solid on a rectangle keeps the whole circle round it clear too** (`EventPlan.clearance()`): a point past the
## ground it covers and inside the circle is not clear: what shuts a street,
## a parked vehicle and what fills a sidewalk.
func _test_a_body_solid_on_a_rectangle_keeps_its_whole_circle_clear(t: TestRunner) -> void:
	var her := 14.0
	var asked := 0
	for id: String in ["burst_water_main", "delivery_van", "market_stall", "cafe_tables"]:
		var plan := _row(id, Vector2(320, 320))
		t.check(plan.stands_on_its_ground(), "a %s is solid on a rectangle" % id)
		var walk := WalkEvents.new()
		walk.take([plan] as Array[EventPlan])
		var reach := plan.clearance(her)
		for toward: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
			var point := plan.placed_at() + toward * (reach - 2.0)
			if plan.shut_ground().is_within(point, her):
				continue
			asked += 1
			t.check(not walk.is_clear_at(point, her),
					"a point past the ground of a %s and inside the circle round it is not clear" % id)
	t.check(asked > 0, "there were such points to ask (%d)" % asked)

## **Only the plans that keep ground clear are asked, and the ones kept follow the walk**
## (`is_clear_at()`): a plan placed while she walks is asked from the next question on, a new walk
## asks only its own plans, a plan that keeps no ground clear is never in the way wherever it stands,
## and a question for a figure of another width is answered for that width, not the one asked before.
func _test_the_walk_asks_only_the_plans_that_keep_ground_clear_and_keeps_up_with_the_walk(
		t: TestRunner) -> void:
	var her := 14.0
	var block := _row("barricade", Vector2(320, 320))
	var singer := _row("cat_dash", Vector2(960, 320))
	var walk := WalkEvents.new()
	walk.take([singer] as Array[EventPlan])
	var near_block := block.placed_at() + Vector2(block.clearance(her) * 0.5, 0)
	t.check(singer.clearance(her) == 0.0 and walk.is_clear_at(near_block, her)
			and walk.is_clear_at(singer.placed_at(), her),
			"with only a cat that keeps no ground clear in the walk, every point is clear, its own among them")
	walk.add(block)
	t.check(not walk.is_clear_at(near_block, her),
			"a barricade placed while she walks is asked from the next question on")
	var just_past := block.placed_at() + Vector2(block.clearance(her) + 4.0, 0)
	var wider := block.clearance(her + 40.0)
	t.check(walk.is_clear_at(just_past, her) and not walk.is_clear_at(just_past, her + 40.0)
			and wider > block.clearance(her), "a wider figure is asked its own clearance (%.0fpx)" % wider)
	t.check(walk.is_clear_at(just_past, her), "and the narrower one is asked its own again")
	var second := _row("barricade", Vector2(640, 320))
	walk.add(second)
	t.check(not walk.is_clear_at(second.placed_at(), her), "a second one is asked as well")
	walk.take([second] as Array[EventPlan])
	t.check(walk.is_clear_at(near_block, her) and not walk.is_clear_at(second.placed_at(), her),
			"a new walk asks its own plans and none of the last one's")
	walk.clear()
	t.check(walk.is_clear_at(second.placed_at(), her), "and a cleared walk none")

## **What stands inside an area** (`placed_within()`, what a section holds for day 13's swap): the
## walk's placed, unspent plans standing in it, and not one outside it, one spent, or one never placed.
func _test_what_stands_inside_an_area(t: TestRunner) -> void:
	var inside := _row("busker", Vector2(100, 100))
	var outside := _row("cafe_tables", Vector2(400, 100))
	var spent := _row("cafe_tables", Vector2(120, 120))
	spent.spend()
	var unplaced := _row("cat_dash", Vector2.INF)
	var walk := WalkEvents.new()
	walk.take([inside, outside, spent, unplaced] as Array[EventPlan])
	t.check(walk.placed_within(Rect2(64, 64, 128, 128)) == ([inside] as Array[EventPlan]),
			"what stands inside an area is the placed, unspent plans standing in it")

## **The live plans** (`placed_and_unspent()`, what the director keeps a row sent ahead of her clear of):
## the placed ones not yet spent, in the walk's order, one a plan placed later joins and one spent
## since drops out, and not one never placed.
func _test_the_plans_placed_and_not_yet_spent(t: TestRunner) -> void:
	var first := _row("busker", Vector2(100, 100))
	var second := _row("cafe_tables", Vector2(400, 100))
	var spent := _row("cafe_tables", Vector2(120, 120))
	spent.spend()
	var unplaced := _row("cat_dash", Vector2.INF)
	var walk := WalkEvents.new()
	walk.take([first, spent, unplaced, second] as Array[EventPlan])
	t.check(walk.placed_and_unspent() == ([first, second] as Array[EventPlan]),
			"the live plans are the placed ones not yet spent, in the walk's order")
	var later := _row("cat_dash", Vector2(900, 100))
	walk.add(later)
	first.spend()
	t.check(walk.placed_and_unspent() == ([second, later] as Array[EventPlan]),
			"a plan added joins them and one spent since leaves them")

## The plans the set-off watch and the summon visit each tick are the walk's plans of those rows, in
## the walk's order, with every plan added since sorted too and a new walk sorted afresh.
func _test_the_walk_sorts_the_plans_a_place_sets_off_and_the_ones_that_call_in(t: TestRunner) -> void:
	var plain := _row("busker", Vector2(64, 64))
	var fire := _row("burning_building", Vector2(320, 64))
	var blast := _row("finale_explosion", Vector2(640, 64))
	var walk := WalkEvents.new()
	walk.take([plain, fire, blast] as Array[EventPlan])
	t.check(walk.plans_that_call_in() == ([fire] as Array[EventPlan])
			and walk.plans_set_off_by_a_place() == ([blast] as Array[EventPlan]),
			"a plan whose row calls another in, and one a place sets off, are told from the rest")
	var second_fire := _row("burning_building", Vector2(960, 64))
	var second_blast := _row("finale_explosion", Vector2(1280, 64))
	walk.add(second_fire)
	walk.add(plain)
	walk.add(second_blast)
	t.check(walk.plans_that_call_in() == ([fire, second_fire] as Array[EventPlan])
			and walk.plans_set_off_by_a_place() == ([blast, second_blast] as Array[EventPlan]),
			"a plan added while she walks is sorted after the ones already in the walk")
	walk.take([blast] as Array[EventPlan])
	t.check(walk.plans_that_call_in().is_empty()
			and walk.plans_set_off_by_a_place() == ([blast] as Array[EventPlan]),
			"a new walk is sorted afresh")
	walk.clear()
	walk.add(fire)
	t.check(walk.plans_that_call_in() == ([fire] as Array[EventPlan])
			and walk.plans_set_off_by_a_place().is_empty(),
			"a cleared walk keeps nothing of the last one's sorting")

## **The day's locations it was handed** (`locations()`), and none once it forgets the walk.
func _test_the_walk_holds_the_days_locations(t: TestRunner) -> void:
	var locations := DayLocations.new()
	var walk := WalkEvents.new()
	walk.take([] as Array[EventPlan], null, PackedVector2Array(), null, locations)
	t.check(walk.locations() == locations, "the walk answers the day's locations it was handed")
	walk.clear()
	t.check(walk.locations() == null, "and none once it forgets the walk")
