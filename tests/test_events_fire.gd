extends RefCounted
## Day 3's fire: budgeted at dawn with no position and sited by `EventDirector` from the walk she
## turns out to take -- *"the fire should come first and be on your way guaranteed (a dynamic event
## dependent on the route you chose that day)"* (PLAYTEST-117).
##
## These drive the director directly, with her position and velocity written rather than walked, so
## the geometry is the test's own: what a city's borders happen to leave room for is the integration
## question and it is asked in `tests/test_event_manager.gd`, against a real manager and a real
## player. What is asked here is the rule.
##
## **No case builds a city or plans a day**: the director is handed a hand-drawn street map (`StreetMap.full()`), the fire
## a plan of its own and the walk a staircase of straight runs at right angles laid out here, which
## follows none of the map's streets and runs past its edge: the director asks the map only how far
## she is from home (`EventDirector.ON_HER_WAY_BEYOND_HOME`), and a map with no home puts home at
## its origin. What a planned day holds of
## them, that day 3's fire and the crews are the only rows owed her walk and that a crew is handed to
## it, is the dawn's, asked in `tests/test_events_scheduler.gd`.

const STEP := 1.0 / 60.0
## Where the staircase of her walk starts, more than `ON_HER_WAY_BEYOND_HOME` from the home of a
## map with none, which is its origin.
const STAIR_START := Vector2(800.0, 800.0)
## How long each run of the staircase is, and how many it has: about five seconds of walking a run.
const STAIR_RUN := 480.0
const STAIR_STEPS := 40

func run(t: TestRunner) -> void:
	_test_the_director_puts_it_in_front_of_her(t)
	_test_the_fire_follows_her_walk_until_it_is_real(t)
	_test_a_corner_is_not_a_change_of_mind(t)
	_test_the_engine_parks_at_the_fire(t)
	_test_a_rig_meets_the_three_things_that_arrive(t)
	_test_hard_fail_only_when_active(t)


## Walks a synthetic player down `route` from `at`, stepping the director every frame, and returns
## where she finished. She moves at `Tuning.WALK_SPEED` because the director's own clock only runs
## while she is actually going somewhere, and the heading it reads is the direction of the next
## point of the route — so the walk is a walk of the day's own corridor rather than a line through
## the lattice, which is what the siting is stated over.
##
## `_last_heading` carries the direction of the last step out, for a caller that needs to ask what
## she was travelling on the frame something happened.
var _last_heading := Vector2.RIGHT

func _walk_the_director(director: EventDirector, plans: Array[EventPlan],
		at: Vector2, route: PackedVector2Array, seconds: float, until := Callable()) -> Vector2:
	var left := seconds
	for i in range(_nearest_on(route, at), route.size()):
		var toward := route[i] - at
		while toward.length() > Tuning.WALK_SPEED * STEP and left > 0.0:
			_last_heading = toward.normalized()
			var velocity := _last_heading * Tuning.WALK_SPEED
			at += velocity * STEP
			left -= STEP
			director.site_what_is_on_her_way(STEP, at, velocity)
			if until.is_valid() and until.call():
				return at
			toward = route[i] - at
		if left <= 0.0:
			return at
	return at

func _nearest_on(route: PackedVector2Array, at: Vector2) -> int:
	var best := 0
	var best_distance := INF
	for i in route.size():
		var distance := route[i].distance_to(at)
		if distance < best_distance:
			best_distance = distance
			best = i
	return best

## A walk as the line she walks: a staircase of `STAIR_STEPS` runs of `STAIR_RUN` east
## and north in turn, out from a point beyond the director's reach of home
## (`EventDirector.ON_HER_WAY_BEYOND_HOME`) when `outward`, back to it when not. Each turning is a
## right angle, and the walk is longer than a minute of the director's looks.
func _fire_route(outward := true) -> PackedVector2Array:
	var points := PackedVector2Array()
	var at := STAIR_START
	points.append(at)
	for step in STAIR_STEPS:
		at += Vector2(STAIR_RUN, 0.0) if step % 2 == 0 else Vector2(0.0, STAIR_RUN)
		points.append(at)
	if not outward:
		points.reverse()
	return points

## Day 3's fire as the dawn hands it to her walk: one plan with no position, which these tests
## site, so each builds it fresh. What the dawn plans of it is the scheduler's suite's question.
func _fire_day_plans() -> Array[EventPlan]:
	return [EventPlan.new(Shipped.rows().by_id("burning_building"), Vector2.INF)]

## The day-3 fire, and the whole rig it needs: its plan, a stand-in for the placement context
## (`FakeWalkSiting`, which lays the fire where a check says and answers whether it is still
## ahead as a check sets), and a director started on both. What is checked here is what the director
## decides; that the fire stands on the tree, ahead on her branch and past the streaming band is
## `tests/test_event_manager_fire.gd`'s, on a real city.
func _fire_director(day: int, plans: Array[EventPlan], siting: FakeWalkSiting) -> EventDirector:
	var director := EventDirector.new(Shipped.rows(), StreetMap.full())
	director.start_day(day, FakeWalkEvents.new().set_plans(plans), _rng(day), DaySpec.DirectorSends.THE_DAYS_ROWS, siting)
	return director

func _rng(day: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d" % [4242, day])
	return rng

func _fire_in(plans: Array[EventPlan]) -> EventPlan:
	for plan in plans:
		if plan.row_id() == "burning_building":
			return plan
	return null

func _instance(t: TestRunner, def: EventDef, at := Vector2.ZERO,
		path := PackedVector2Array()) -> EventInstance:
	var instance := EventInstance.new()
	instance.setup(def, at, path)
	t.add_child(instance)
	instance.set_process(false)
	return instance

func _advance(instance: EventInstance, seconds: float) -> void:
	for i in int(round(seconds / STEP)):
		instance.step(STEP)

## Playtest 04: *"the cat is ineffective since it happens when it spawns — the cat should get
## spawned in in front of the player while they walk, so it happens directly in front of them
## every time."*
##
## The three properties that make an interruption legal, in the order they matter. It has to be
## *in front of her*, or it is not the thing that was asked for. It has to start *outside its
## own outer radius*, or an event with no telegraph phase is being dropped on top of her. And
## the clock has to run on walking, not on wall time, or a player who stops in a park to let the
## meter recover comes back to the pavement owing four cats.
func _test_the_director_puts_it_in_front_of_her(t: TestRunner) -> void:
	var map: CityMap = StreetMap.full()
	var director := EventDirector.new(Shipped.rows(), map)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var plans: Array[EventPlan] = [
		EventPlan.new(Shipped.rows().by_id("cat_dash"), Vector2.INF),
		EventPlan.new(Shipped.rows().by_id("cat_dash"), Vector2.INF),
	]
	# Day 2: day one's first handouts are rigged to hold its dog walkers (`EventDirector`).
	director.start_day(2, FakeWalkEvents.new().set_plans(plans), rng, DaySpec.DirectorSends.THE_DAYS_ROWS)
	t.check(director.owed() == 2, "the day's budget is what the director gets to spend")
	# The dawn decides how many she is owed and the route's bag decides which row each one is, so
	# the cat this test is about is put in front of the bag on purpose rather than left to its draw.
	director.route_bag().rig(["cat_dash"], 1)

	# Somewhere on a street, walking north. `arterial_pavement` is a pavement lane by
	# construction, so the lead lands on walkable ground.
	var at := CrowdLanes.arterial_pavement(map)
	at.y = map.world_size().y * 0.5
	var north := Vector2(0.0, -Tuning.WALK_SPEED)

	# Standing still owes nothing, however long she stands there.
	var fired := false
	for i in int(round(60.0 / STEP)):
		fired = fired or not director.due(STEP, at, Vector2.ZERO).is_empty()
	t.check(not fired, "nothing crosses in front of somebody who is not going anywhere")
	t.check(director.owed() == 2, "so a minute of standing still spends none of the day")

	# Walking does.
	var due: Array = []
	for i in int(round(EventDirector.AHEAD_INTERVAL.y * 2.0 / STEP)):
		due = director.due(STEP, at, north)
		if not due.is_empty():
			break
	t.check(not due.is_empty(), "walking for the length of the interval brings one out")
	if due.is_empty():
		return

	var path := due[1] as PackedVector2Array
	t.check(path.size() == 2, "it is given a route across her line")
	var def := due[0] as EventDef
	# The cat is `holds_still()`, so its lead is `EventDef.ahead_of_player_lead()` —
	# longer than the flat `AHEAD_LEAD_DISTANCE` by exactly the ground she covers while it holds
	# its crouch — rather than the constant every other crossing row is sited at.
	var lead := def.ahead_of_player_lead()
	t.check(lead > Tuning.AHEAD_LEAD_DISTANCE,
			"the cat's own lead (%.0fpx) accounts for its held crouch, not just a flat reaction "
			% lead + "window (%.0fpx)" % Tuning.AHEAD_LEAD_DISTANCE)
	# Where the run crosses her line: the middle of a run open both ways, and off it where a solid
	# beside her pavement leaves the run coming from the open side
	# (`EventDirector.crossing_ahead_of()`).
	var crossing: Vector2 = Geometry2D.line_intersects_line(path[0], path[1] - path[0], at, north)
	t.close_to(crossing.distance_to(at), lead,
			"it crosses where she is about to be, not where she is", 1.0)
	t.check((crossing - at).normalized().dot(north.normalized()) > 0.99,
			"and that is in front of her rather than beside or behind her")
	t.close_to((path[1] - path[0]).normalized().dot(north.normalized()), 0.0,
			"the run is square across her line", 0.01)

	# The fairness half. It starts at one end of that run, and both ends are further from her
	# than the field it will emit — so she is outside it the whole time it is telegraphing, and
	# the reaction window is real rather than nominal.
	for end: Vector2 in [path[0], path[1]]:
		t.check(at.distance_to(end) > def.heard_within(),
				"she is outside its reach (%.0fpx) when it appears (%.0fpx away)"
				% [def.heard_within(), at.distance_to(end)])
	t.check(lead / Tuning.WALK_SPEED >= 1.5,
			"and the lead is %.1fs of walking, which is time to do something about it"
			% (lead / Tuning.WALK_SPEED))
	t.check(director.owed() == 1, "and the day is one cat poorer")

## **It is sited from her walk, it may be moved while it is nobody's memory yet, and it is fixed the
## moment it is real.**
##
## The third of those is the one with teeth. `EventStreaming.stream_in` records the scar and moves the
## block along its arc the first time a plan enters the world, so the city already remembers this
## fire burning *there* — and a rule that moved it afterwards would be repairing a fact rather than
## checking one before accepting it. `EventPlan.has_been_in_the_world()` is where the line is drawn, and
## it is drawn at the streaming radius rather than at the screen edge, which is six seconds of walking
## earlier.
func _test_the_fire_follows_her_walk_until_it_is_real(t: TestRunner) -> void:
	var day := Tuning.RUN_TAUGHT_DAY
	var plans := _fire_day_plans()
	var fire := _fire_in(plans)
	var out := _fire_route()
	var first := out[out.size() - 1]
	var second := out[out.size() / 2]
	var siting := FakeWalkSiting.new().set_place(fire.row_id(), first)
	var director := _fire_director(day, plans, siting)

	var at := _walk_the_director(director, plans, out[0], out, 120.0,
			func() -> bool: return fire.is_placed())
	t.check(fire.is_placed() and fire.placed_at() == first,
			"walking the day's own route out of the doorstep has the siting lay it where it answers")
	t.check(not siting.looks.is_empty() and siting.calls.size() % 3 == 0
			and siting.calls.slice(0, 3) == ["begin_look", "lay_ahead", "end_look"],
			"in a look of its own: begun, the plan asked, ended")
	if not fire.is_placed():
		return
	t.check((siting.looks[0][1] as Vector2).is_equal_approx((siting.looks[0][1] as Vector2).normalized()),
			"and a look is told her heading as a unit vector")

	# Home and out again the other way, the siting now saying it is no longer ahead. It was never in
	# the world, so it follows her: the whole of what a fork owes, and the one case a rule stated only
	# over "is it behind her" cannot answer.
	siting.set_still_ahead(false).set_place(fire.row_id(), second)
	at = _walk_the_director(director, plans, at, _fire_route(false), 200.0,
			func() -> bool: return fire.placed_at() != first)
	t.check(fire.placed_at() == second,
			"it is moved once the siting says it is no longer ahead of her for long enough")

	# Real. From here it is where the city remembers it burning, and nothing moves it.
	var burning_at := fire.placed_at()
	fire.enter_the_world(WhereItStands.nowhere())
	siting.set_place(fire.row_id(), first)
	_walk_the_director(director, plans, at, _fire_route(), 30.0)
	t.check(fire.placed_at() == burning_at,
			"once it has been in the world, walking away from it for half a minute leaves it "
			+ "exactly where it burned")

## **A corner is not a change of mind.** A route turns every block or two, and each turning leaves
## the fire a little behind square — a rule that moved it there would move it at every junction,
## which is a day spent chasing something that is always the same distance ahead.
## `EventDirector.ON_HER_WAY_BEHIND` is the coarse half of what makes the two cases different and
## `WalkSiting.still_ahead_of()` the fine one, which the siting here answers true: this is the half of
## it that would otherwise never be noticed, the *absence* of a move.
##
## **The walk has to actually turn**, or the check passes by walking in a straight line and proves
## nothing; the corner it took is measured and asserted alongside.
func _test_a_corner_is_not_a_change_of_mind(t: TestRunner) -> void:
	var day := Tuning.RUN_TAUGHT_DAY
	var plans := _fire_day_plans()
	var fire := _fire_in(plans)
	var out := _fire_route()
	var siting := FakeWalkSiting.new().set_place(fire.row_id(), out[out.size() - 1])
	var director := _fire_director(day, plans, siting)
	var at := _walk_the_director(director, plans, out[0], out, 120.0,
			func() -> bool: return fire.is_placed())
	if not fire.is_placed():
		t.check(false, "walking the day's route lays the fire")
		return
	var sited := fire.placed_at()

	# On down the same branch for twice the patience the rule has, which is several turnings.
	var before := _last_heading
	var sharpest := 1.0
	var patience := EventDirector.ON_HER_WAY_TURNED_AWAY * 2.0
	for i in int(round(patience / STEP)):
		at = _walk_the_director(director, plans, at, out, STEP)
		sharpest = minf(sharpest, before.dot(_last_heading))
	t.check(fire.placed_at() == sited,
			"carrying on down the same branch for %.0fs leaves the fire where it is" % patience)
	t.check(sharpest < 0.7,
			"and the walk really did turn a corner in that time (%.0f degrees off where it started)"
			% rad_to_deg(acos(clampf(sharpest, -1.0, 1.0))))

## **The engine parks at the fire and stays there for the rest of the day.** *(2026-09-20, the
## player, asked whether it parks, waits twenty seconds or passes through: "option A -- a fire engine
## has a high cost"; "you're not supposed to go past it".)* Driven here rather than in a city,
## because what is under test is what an instance does when its route runs out — which needs a route
## and a clock and nothing else.
##
## Four things are checked and every one of them was wrong before the flag existed. It **stops**
## where the route ended rather than driving on out of sight. It is **not over**: it still emits,
## which is the entire cost the player asked for, where `is_on_its_way_out()` would have silenced it. It
## **answers zero for its travel**, which is what the exclamation mark over her reads as a closing
## speed.
## And the distance it has covered **stops growing**, because the gait is driven by distance and a
## parked engine would otherwise bob at the kerb for ever.
func _test_the_engine_parks_at_the_fire(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("fire_truck")
	t.check(def != null and def.parks_where_it_arrives(),
			"the fire engine is the row that stops where it arrives")
	if not def:
		return
	var kerb := Vector2(def.speed() * 2.0, 0.0)
	var instance := _instance(t, def, Vector2.ZERO, PackedVector2Array([Vector2.ZERO, kerb]))
	# Past the end of a two-second route by a good margin, and then a while longer.
	_advance(instance, 4.0)
	t.check(instance.has_parked(), "it parks when its route runs out")
	t.check(not instance.is_on_its_way_out() and not instance.is_gone(),
			"and parking is not an ending: it has neither left nor finished")
	t.close_to(instance.global_position.distance_to(kerb), 0.0,
			"it is standing at the end of its route, the near kerb across from the fire", 1.0)
	t.close_to(instance.travel_velocity().length(), 0.0,
			"and it answers zero for how fast it is travelling, so nothing reads it as closing",
			0.001)
	t.check(instance.source().contribution_at(kerb + Vector2(def.core_within() * 0.5, 0.0)) > 0.0,
			"it is still emitting where it stands, which is the cost the pair is made of")
	var travelled := instance.path_travelled()
	_advance(instance, 6.0)
	t.close_to(instance.path_travelled(), travelled,
			"and ten seconds later it has covered no more ground, so the gait it is drawn with "
			+ "has stopped too", 0.001)
	t.check(instance.has_parked() and not instance.is_gone(),
			"and it is still standing there, for the rest of the day")
	instance.free()

## **The three rows that never had an impact, meeting the rig they were designed for.** The bike,
## the loose dog and the cat were each sited in a way that meant she could walk the whole day
## without ever crossing paths with one — `cyclist` and `loose_dog` on a street the day chose at
## dawn, `cat_dash` aimed at where she was rather than where she would be. This is the point of
## fixing all three: not that the siting geometry is fair on paper, but that a rig walking a real
## street actually **meets** each of them — comes within its own outer radius, the same measure
## the fairness contract and the cost table are both stated over.
##
## Driven through `EventDirector` exactly as `EventManager` drives it in play, on a real generated
## map, walking continuously the way `due()` requires before it will ever site anything.
func _test_a_rig_meets_the_three_things_that_arrive(t: TestRunner) -> void:
	for id: String in ["cat_dash", "cyclist", "loose_dog"]:
		var def := Shipped.rows().by_id(id)
		var map: CityMap = StreetMap.full()
		var director := EventDirector.new(Shipped.rows(), map)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var plans: Array[EventPlan] = [EventPlan.new(def, Vector2.INF)]
		director.start_day(def.own_first_day(), FakeWalkEvents.new().set_plans(plans), rng, DaySpec.DirectorSends.THE_DAYS_ROWS)

		# Somewhere on a street, walking north — the same rig `_test_the_director_puts_it_in_front_
		# of_her` walks, so a real street is guaranteed long enough for this.
		var at := CrowdLanes.arterial_pavement(map)
		at.y = map.world_size().y * 0.5
		var north := Vector2(0.0, -Tuning.WALK_SPEED)

		var due: Array = []
		for i in int(round(EventDirector.AHEAD_INTERVAL.y * 2.0 / STEP)):
			due = director.due(STEP, at, north)
			at += north * STEP
			if not due.is_empty():
				break
		t.check(not due.is_empty(), "'%s' is sited while she walks a real street" % id)
		if due.is_empty():
			continue

		var path := due[1] as PackedVector2Array
		# A row that comes down her line is created just out of sight down it, its telegraph spent —
		# after its warning when it telegraphs (she walks on through the badge: `EventsAhead`'s
		# `_warn_down_her_line()` and `EventSpawner.spawn_warned()`), at once when it does not
		# (`EventsAhead._send_down_her_line()`, the loose dog).
		if def.comes_down_her_line():
			var direction := (path[0] - path[1]).normalized()
			if def.warns_before_it_exists():
				for i in int(ceil(def.warned_for() / STEP)):
					at += north * STEP
			path = PendingWarning.route_down_her_line(map,
					PendingWarning.down_her_line(map, def, at, direction), at, direction)
		var instance_where := WhereSheIs.nowhere()
		var instance := EventInstance.new()
		instance.setup(def, path[0], path, Vector2.RIGHT,
				EventSurroundings.new().reading(Shipped.rows()) \
				.hearing(instance_where))
		if def.comes_down_her_line():
			instance.restore(EventSave.new(EventSpawner.age_when_warned(def), 0.0))
		t.add_child(instance)
		instance.set_process(false)

		var closest := INF
		for i in int(round(15.0 / STEP)):
			at += north * STEP
			instance_where.tell(at)
			instance.step(STEP)
			closest = minf(closest, instance.global_position.distance_to(at))
			if instance.is_gone():
				break
		t.check(closest <= def.heard_within(),
				"'%s' actually meets the rig (closest %.0fpx of a %.0fpx reach)"
				% [id, closest, def.heard_within()])
		instance.free()

func _test_hard_fail_only_when_active(t: TestRunner) -> void:
	var draft := EventDraft.new("test_hard_fail", Lattices.game())
	draft.body(BodySpec.none().walked_round().going_on())
	draft.field(FieldSpec.of(20.0, 40.0, 120.0))
	draft.lethal(LethalSpec.at_its_core())
	draft.thought(ThoughtSpec.none())
	# The telegraph is the minimum this row's own field and body ask, so it is read off the row
	# built without one.
	draft.warning(WarningSpec.lasting(draft.build().minimum_telegraph()))
	var def := draft.build()
	t.check(def.validate(), "a hard-fail event with the doubled margin is fair")

	var instance := _instance(t, def)
	t.check(not instance.is_lethal_at(Vector2.ZERO),
			"a telegraphing hard-fail event is not yet lethal - that is the warning")
	_advance(instance, def.telegraphs_for() + 0.05)
	t.check(instance.is_lethal_at(Vector2(10.0, 0.0)),
			"an active hard-fail event is lethal inside its inner radius")
	t.check(not instance.is_lethal_at(Vector2(100.0, 0.0)),
			"a hard-fail event is not lethal outside its inner radius")
	instance.free()

	var safe := Shipped.rows().by_id("cat_dash")
	var harmless := _instance(t, safe)
	_advance(harmless, safe.telegraphs_for() + 0.05)
	t.check(not harmless.is_lethal_at(Vector2.ZERO), "an ordinary event is never lethal")
	harmless.free()
