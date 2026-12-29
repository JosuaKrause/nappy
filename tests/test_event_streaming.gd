extends RefCounted
## **What `EventStreaming.stream_around()` brings into the world and takes out of it on a tick is what
## asking every plan of the walk would**, though it asks only the plans picked for the ground round
## her (`PlansWithinReach`). Each tick here is held against that rule worked out over every plan of
## the walk: a plan not in the world comes in once it is within the stream radius of her, one in the
## world goes once it is past the radius and the hysteresis, unless it is kept or she could be
## watching it, and those that come on one tick come in the walk's order.
##
## **Real parts**: the world, the spawner and the walk are the ones `EventManager` makes, over a map
## with no ground, since what streams in is a live event standing in that world; nothing steps it.
## The pick is the streaming's own and is made by it.

const REACH := Tuning.EVENT_STREAM_RADIUS
## Rows that stand at a point, one of them a vehicle whose body is several tiles long.
const STANDING := ["market_stall", "alley_robbery", "delivery_van", "cafe_tables"]
## A row that walks a route.
const WALKING := "cyclist"
## Where the plans of a scattered walk stand: a square this wide, in px.
const SPAN := 6000.0

class _Stage:
	var holder := WorldContext.new()
	var world: EventWorld
	var walk := WalkEvents.new()
	var streaming: EventStreaming

	func _init(t: TestRunner) -> void:
		t.add_child(holder)
		world = EventWorld.new(EventSurroundings.new().reading(Shipped.rows())
				.on(CityMap.new(Lattices.game())).drawn_in(holder))
		world.use_run(RunState.new())
		streaming = EventStreaming.new(world, EventSpawner.new(world, WarningBoard.new(world)), walk)

	func free_all() -> void:
		streaming.clear()
		holder.free()

	## Streams round `at` and says what differs from asking every plan of the walk, "" for nothing.
	func tick(at: Vector2) -> String:
		var was: Dictionary[EventPlan, bool] = {}
		var watched: Dictionary[EventPlan, bool] = {}
		for plan in walk.plans():
			was[plan] = plan.is_in_the_world()
			if was[plan]:
				var live := streaming.event_of(plan)
				watched[plan] = live.global_position.distance_to(at) <= live.out_of_sight_beyond()
		streaming.stream_around(at)
		var reach := streaming.stream_radius()
		var last_new := -1
		for i in walk.plans().size():
			var plan := walk.plans()[i]
			var distance := plan.streaming_distance_from(at)
			var expected: bool = was[plan]
			if distance == INF:
				pass
			elif not was[plan]:
				expected = distance <= reach
			elif distance > reach + Tuning.EVENT_STREAM_HYSTERESIS \
					and not plan.is_kept_in_the_world() and not watched[plan]:
				expected = false
			if plan.is_in_the_world() != expected:
				return "plan %d (%s), %.1fpx from her at %s, is %sin the world" % [i, plan.row_id(),
						distance, at, "" if plan.is_in_the_world() else "not "]
			if expected and not was[plan]:
				var came := world.instances().find(streaming.event_of(plan))
				if came <= last_new:
					return "plan %d came into the world before a plan ahead of it in the walk" % i
				last_new = came
		return ""

func run(t: TestRunner) -> void:
	_test_she_walks_runs_and_jumps_among_plans_added_moved_and_spent(t)
	_test_a_plan_comes_in_as_soon_as_she_is_within_reach(t)
	_test_a_plan_stood_near_her_comes_in(t)
	_test_a_plan_that_comes_again_far_from_her_is_taken_out(t)
	_test_a_new_radius_and_a_new_walk_are_streamed_at_once(t)
	_test_the_plans_far_from_her_are_not_asked(t)

func _plan(id: String, at: Vector2) -> EventPlan:
	var route := PackedVector2Array()
	if id == WALKING:
		route = PackedVector2Array([at, at + Vector2(700.0, 0.0)])
	return EventPlan.new(Shipped.rows().by_id(id), at, route)

func _somewhere(rng: RandomNumberGenerator) -> Vector2:
	return Vector2(rng.randf_range(0.0, SPAN), rng.randf_range(0.0, SPAN))

func _row(rng: RandomNumberGenerator) -> String:
	if rng.randf() < 0.2:
		return WALKING
	return STANDING[rng.randi_range(0, STANDING.size() - 1)]

func _test_she_walks_runs_and_jumps_among_plans_added_moved_and_spent(t: TestRunner) -> void:
	var stage := _Stage.new(t)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var plans: Array[EventPlan] = []
	for i in 150:
		plans.append(_plan(_row(rng), _somewhere(rng)))
	stage.walk.take(plans)
	var at := Vector2(SPAN, SPAN) * 0.5
	var heading := Vector2.RIGHT
	var streamed_in := 0
	var wrong := ""
	for tick in 3000:
		if tick % 90 == 0:
			heading = Vector2.from_angle(rng.randf() * TAU)
		# A walk, a run and now and then a jump: a door, a checkpoint's far side, a day begun again.
		at += heading * (2.0 if tick % 600 < 400 else 3.8)
		if tick % 400 == 399:
			at = _somewhere(rng)
		if at.x < 0.0 or at.y < 0.0 or at.x > SPAN or at.y > SPAN:
			heading = -heading
			at = at.clamp(Vector2.ZERO, Vector2(SPAN, SPAN))
		var near := at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, REACH + 200.0)
		var one := stage.walk.plans()[rng.randi_range(0, stage.walk.plans().size() - 1)]
		if tick % 37 == 0:
			stage.streaming.add(_plan(_row(rng), near if tick % 74 == 0 else _somewhere(rng)))
		if tick % 23 == 0 and not one.has_been_in_the_world():
			# Stood somewhere else, as her walk's siting does, near her or far from her.
			one.stand_where(_plan(one.row_id(), near if tick % 46 == 0 else _somewhere(rng)))
			stage.streaming.move_the_body(one)
		if tick % 151 == 0 and not one.is_in_the_world():
			one.spend()
		if tick % 211 == 0 and not one.is_spent():
			stage.streaming.keep_live(one.row_id(), one.placed_at())
		var in_world := stage.world.instances().size()
		wrong = stage.tick(at)
		streamed_in += maxi(stage.world.instances().size() - in_world, 0)
		if wrong != "":
			wrong = "tick %d: %s" % [tick, wrong]
			break
	t.check(wrong == "", "every tick streams what asking every plan would (%s)" % wrong)
	t.check(wrong != "" or streamed_in > 100, "the walk met plans (%d streamed in)" % streamed_in)
	stage.free_all()

## A step of a px at a time toward plans standing at every distance from a little past her reach to
## well past it, so whatever the pick was made from, she comes within reach of some before the next.
func _test_a_plan_comes_in_as_soon_as_she_is_within_reach(t: TestRunner) -> void:
	var stage := _Stage.new(t)
	var start := Vector2(3000.0, 3000.0)
	var plans: Array[EventPlan] = []
	for k in range(1, 400, 3):
		plans.append(_plan("market_stall", start + Vector2(REACH + k, 0.0)))
		plans.append(_plan("alley_robbery", start - Vector2(REACH + k, 0.0).rotated(0.6)))
	stage.walk.take(plans)
	var wrong := ""
	for heading: Vector2 in [Vector2.RIGHT, -Vector2.RIGHT.rotated(0.6)]:
		var at := start
		stage.tick(at)
		for _step in 420:
			at += heading
			if wrong == "":
				wrong = stage.tick(at)
	t.check(wrong == "", "a plan comes in on the tick she comes within reach of it (%s)" % wrong)
	stage.free_all()

func _test_a_plan_stood_near_her_comes_in(t: TestRunner) -> void:
	var stage := _Stage.new(t)
	var at := Vector2(3000.0, 3000.0)
	var unsited := _plan("market_stall", Vector2.INF)
	var far := _plan("delivery_van", at + Vector2(REACH * 3.0, 0.0))
	var plans: Array[EventPlan] = [unsited, far]
	stage.walk.take(plans)
	stage.tick(at)
	for plan: EventPlan in plans:
		plan.stand_where(_plan(plan.row_id(), at + Vector2(100.0, 0.0)))
		stage.streaming.move_the_body(plan)
		var wrong := stage.tick(at)
		t.check(wrong == "" and plan.is_in_the_world(),
				"%s, stood near her, comes in on the next tick (%s)" % [plan.row_id(), wrong])
	stage.free_all()

## A plan that comes again on its own clock enters the world wherever she is, and once that clock has
## run out under its live event, is taken out again as any other: here she is far from it.
func _test_a_plan_that_comes_again_far_from_her_is_taken_out(t: TestRunner) -> void:
	var stage := _Stage.new(t)
	var at := Vector2(3000.0, 3000.0)
	var plan := _plan("market_stall", at + Vector2(REACH * 3.0, 0.0))
	plan.come_again_every(5.0)
	plan.come_first_in(1.0)
	var plans: Array[EventPlan] = [plan]
	stage.walk.take(plans)
	stage.streaming.find_what_repeats()
	stage.streaming.stream_around(at)
	stage.streaming.bring_back_what_repeats(1.5)
	t.check(plan.is_in_the_world(), "its clock brings it into the world")
	stage.streaming.bring_back_what_repeats(10.0)
	var wrong := stage.tick(at)
	t.check(wrong == "" and not plan.is_in_the_world(),
			"and, far from her, it is taken out once its clock has run out (%s)" % wrong)
	stage.free_all()

func _test_a_new_radius_and_a_new_walk_are_streamed_at_once(t: TestRunner) -> void:
	var stage := _Stage.new(t)
	var at := Vector2(3000.0, 3000.0)
	var first: Array[EventPlan] = [_plan("market_stall", at + Vector2(REACH * 3.0, 0.0))]
	stage.walk.take(first)
	stage.tick(at)
	stage.streaming.stream_within(INF)
	var wrong := stage.tick(at)
	t.check(wrong == "" and first[0].is_in_the_world(),
			"with streaming off, the whole walk comes in (%s)" % wrong)
	stage.streaming.stream_within(REACH)
	stage.tick(at)
	# Forgotten and filled again with as many plans as before, in the same array.
	stage.streaming.clear()
	var again := _plan("market_stall", at)
	stage.streaming.add(again)
	wrong = stage.tick(at)
	t.check(wrong == "" and again.is_in_the_world(),
			"after the walk is forgotten, the next plan near her comes in (%s)" % wrong)
	stage.streaming.clear()
	var next: Array[EventPlan] = [_plan("market_stall", at)]
	stage.walk.take(next)
	wrong = stage.tick(at)
	t.check(wrong == "" and next[0].is_in_the_world(),
			"and so does the plan of a walk taken after it (%s)" % wrong)
	stage.free_all()

## What the pick is for: a plan she cannot come within reach of before the next pick is left out.
func _test_the_plans_far_from_her_are_not_asked(t: TestRunner) -> void:
	var walk := WalkEvents.new()
	var at := Vector2(3000.0, 3000.0)
	var plans: Array[EventPlan] = [
		_plan("market_stall", at + Vector2(REACH * 2.0, 0.0)),
		_plan("market_stall", at + Vector2(100.0, 0.0)),
		_plan("alley_robbery", at - Vector2(REACH * 2.0, 0.0)),
		_plan("delivery_van", at - Vector2(100.0, 0.0)),
	]
	walk.take(plans)
	var asked := PlansWithinReach.new(walk).around(at, REACH)
	t.check(asked.size() == 2 and asked[0] == plans[1] and asked[1] == plans[3],
			"only the plans near her are asked, in the walk's order (%d asked)" % asked.size())
