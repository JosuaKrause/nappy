extends RefCounted
## **The man a van lets out who takes a passer-by** (`EventGrab`), through the event he is: his notice
## through, he runs at the nearest passer-by the crowd names, takes the one he reaches and walks back
## with them, or gives up and walks back with nobody, each with one `taken` line. The crowd is a
## `PassersBy` whose three answers are this suite's own, as the composition root hands the real ones in
## (`PassersBy.use()`); the man is a real event over open ground, stepped by hand, where she stands
## far from him so nothing but the take decides what he does.
##
## **Why this suite combines modules** (**writing-tests**): `EventGrab` is composed only by
## `EventBehaviours.compose()` for the `EventInstance` that is the man, and asks that event's own narrow view of
## itself for where he stands, his heading and his stride, so a fake figure would assert the fake. The man, his
## map and his mover are therefore real, over open ground; what is faked is the one thing that is not his:
## the crowd (`PassersBy`, whose answers are this suite's own) and where she stands. Where a test asks which
## way he looks on the frame he is out, a real unmarked van puts him down (`_van_beside()`): the game puts a man
## down only through the van's `EventInstance.let_out()`, which hands him the van he looks away from, and a fake
## event would stand in for the one call that test is about.

const STEP := 1.0 / 60.0

## A teller that counts what the man tells it and sends nothing, in the place of the world's.
class _CountingReports extends EventReports:
	var taken := 0

	## Overrides EventReports.tell_passer_by_taken.
	func tell_passer_by_taken() -> void:
		taken += 1

## Where she stands: far from him, and her view is not asked of a rig with no camera.
const HER_PLACE := Vector2(900.0, 0.0)

func run(t: TestRunner) -> void:
	_test_he_looks_at_the_one_he_is_after_while_his_hand_is_up(t)
	_test_he_keeps_to_the_one_he_looked_at_though_another_comes_nearer(t)
	_test_he_looks_away_from_the_van_with_nobody_in_reach(t)
	_test_he_takes_the_one_he_reaches(t)
	_test_he_walks_back_with_nobody_when_none_is_near(t)
	_test_he_gives_up_after_a_walker_he_cannot_catch(t)
	_test_he_gives_up_when_the_crowd_lets_none_go(t)
	_test_he_never_goes_for_her(t)
	_test_the_walker_he_runs_at_stays_his_when_it_leaves_her_view(t)
	_test_the_walker_he_runs_at_stays_his_though_another_stands_nearer(t)
	_test_the_walker_he_runs_at_is_let_go_beyond_his_reach(t)
	_test_he_runs_at_a_passer_by_at_his_own_pace_and_walks_back_at_his_departure_pace(t)
	_test_his_run_round_trips(t)
	_test_a_take_is_told_to_whoever_counts_and_a_walk_back_with_nobody_is_not(t)

## The man a cold unmarked van lets out, on day 1's ground.
static func _man() -> EventDef:
	var rows := Shipped.rows()
	return rows.man_out_of(rows.by_id("abduction"), DaySpec.for_day(1))

## A man standing at the origin whose crowd answers with `nearest` and `take`, his trace read into
## `lines`, her place told to `where`.
func _man_with(passers: PassersBy, lines: Array[String], where: WhereSheIs,
		reports: EventReports = null) -> EventInstance:
	var surroundings := EventSurroundings.new().reading(Shipped.rows()).hearing(where) \
			.tracing_to(RecordingTrace.new(lines))
	var crowd := surroundings.passers_by()
	crowd.use(func(to: Vector2, within: float, inside: Rect2) -> Vector2:
				return passers.nearest(to, within, inside),
			func(at: Vector2, within: float) -> Vector2:
				return passers.the_one_at(at, within),
			func(at: Vector2, within: float) -> PasserBy:
				return passers.take(at, within))
	var instance := EventInstance.new(reports)
	instance.setup(_man(), Vector2.ZERO, PackedVector2Array(), Vector2.RIGHT, surroundings)
	where.tell(HER_PLACE)
	return instance

## A crowd with one walker standing where `walker` says, who is given up when asked for.
static func _crowd_of_one(walker: Vector2) -> PassersBy:
	var crowd := PassersBy.new()
	crowd.use(func(_to: Vector2, _within: float, _inside: Rect2) -> Vector2: return walker,
			func(_at: Vector2, _within: float) -> Vector2: return walker,
			func(at: Vector2, _within: float) -> PasserBy: return PasserBy.standing_at(at, Color.RED))
	return crowd

func _advance(instance: EventInstance, seconds: float) -> void:
	for i in int(round(seconds / STEP)):
		instance.step(STEP)

## How many of `lines` are a take, and the lines.
static func _takes(lines: Array[String]) -> Array[String]:
	var takes: Array[String] = []
	for line in lines:
		if line.begins_with("taken "):
			takes.append(line)
	return takes

## **He looks at the one he is after from the frame he is out** (inbox #2329 in pebbly-otter): a walker who walks past him
## on the far side from her is followed with his eyes on every tick of his raised hand, and he runs the way
## he looked. She stands where she would be looked at by the man who comes for her.
func _test_he_looks_at_the_one_he_is_after_while_his_hand_is_up(t: TestRunner) -> void:
	var walker := [Vector2(-40.0, -50.0)]
	var crowd := PassersBy.new()
	crowd.use(func(_to: Vector2, _within: float, _inside: Rect2) -> Vector2: return walker[0],
			func(_at: Vector2, _within: float) -> Vector2: return walker[0],
			func(at: Vector2, _within: float) -> PasserBy: return PasserBy.standing_at(at, Color.RED))
	var instance := _man_with(crowd, [], WhereSheIs.nowhere())
	var van := _van_beside(instance)
	t.check(_looks_at(instance, walker[0]), "he looks at the walker on the frame he is put down (%s)" % instance.facing_now())
	var followed := true
	var ticks := 0
	var looked := Vector2.ZERO
	while ticks < 600:
		walker[0] += Vector2(0.0, Tuning.WALK_SPEED * STEP)
		instance.step(STEP)
		if not instance.is_telegraphing():
			break
		looked = instance.facing_now()
		followed = followed and _looks_at(instance, walker[0]) and instance.global_position == Vector2.ZERO
		ticks += 1
	t.check(followed and ticks > 30,
			"and goes on looking at them as they walk, where he stands, through his raised hand (%d ticks)" % ticks)
	instance.step(STEP)
	t.check(instance.global_position.normalized().dot(looked) > 0.99,
			"then he runs the way he looked (%s, %s)" % [instance.global_position, looked])
	instance.free()
	van.free()

## A second walker comes nearer him than the one he looks at while his hand is up: he keeps to the first.
func _test_he_keeps_to_the_one_he_looked_at_though_another_comes_nearer(t: TestRunner) -> void:
	var a_at := Vector2(-60.0, 0.0)
	var b_at := Vector2(0.0, 30.0)
	var b_there := [false]
	var taken_at: Array[Vector2] = []
	var walkers := func() -> Array[Vector2]:
		var there: Array[Vector2] = [a_at]
		if b_there[0]:
			there.append(b_at)
		return there
	var crowd := PassersBy.new()
	crowd.use(func(to: Vector2, within: float, _inside: Rect2) -> Vector2: return _nearest_of(walkers.call(), to, within),
			func(at: Vector2, within: float) -> Vector2: return _nearest_of(walkers.call(), at, within),
			func(at: Vector2, _within: float) -> PasserBy:
				taken_at.append(at)
				return PasserBy.standing_at(at, Color.RED))
	var instance := _man_with(crowd, [], WhereSheIs.nowhere())
	_advance(instance, _man().telegraphs_for() * 0.5)
	b_there[0] = true
	_advance(instance, _man().telegraphs_for() * 0.4)
	t.check(instance.is_telegraphing() and _looks_at(instance, a_at), "he looks at the one he looked at first")
	_advance(instance, 2.0)
	t.check(taken_at == [a_at], "and takes that one (%s)" % str(taken_at))
	instance.free()

## With nobody in reach he looks out from the van's door, not at her: he is not after her.
func _test_he_looks_away_from_the_van_with_nobody_in_reach(t: TestRunner) -> void:
	var instance := _man_with(PassersBy.new(), [], WhereSheIs.nowhere())
	var van := _van_beside(instance)
	_advance(instance, _man().telegraphs_for() * 0.5)
	t.check(instance.is_telegraphing() and instance.facing_now().is_equal_approx(Vector2.DOWN),
			"with nobody to look at he looks out from the van he got out of (%s)" % instance.facing_now())
	instance.free()
	van.free()

## An unmarked van standing just up the screen of `man`, who has got out of it (`EventInstance.let_out()`).
func _van_beside(man: EventInstance) -> EventInstance:
	var van := EventInstance.new()
	van.setup(Shipped.rows().by_id("abduction"), man.global_position + Vector2(0.0, -24.0), PackedVector2Array(),
			Vector2.RIGHT, EventSurroundings.new().reading(Shipped.rows()))
	van.let_out(man)
	return van

## Whether `man` faces `place` from where he stands.
static func _looks_at(man: EventInstance, place: Vector2) -> bool:
	return man.facing_now().normalized().dot(man.global_position.direction_to(place)) > 0.9999

func _test_he_takes_the_one_he_reaches(t: TestRunner) -> void:
	var lines: Array[String] = []
	var take := _man().pursuit().take()
	var instance := _man_with(_crowd_of_one(Vector2(take.grabs_within() * 0.5, 0.0)), lines,
			WhereSheIs.nowhere())
	_advance(instance, _man().telegraphs_for() + 0.2)
	t.check(_takes(lines).is_empty(), "nothing is taken while his hand is raised")
	_advance(instance, 3.0)
	var takes := _takes(lines)
	t.check(takes.size() == 1 and takes[0].contains("takes a passer-by"),
			"he takes the walker he reaches, once (%s)" % str(takes))
	t.check(instance.is_on_its_way_out() or instance.is_gone(), "and walks back to the van's door")
	_advance(instance, 5.0)
	t.check(_takes(lines).size() == 1, "and says so only once")
	instance.free()

func _test_he_walks_back_with_nobody_when_none_is_near(t: TestRunner) -> void:
	var lines: Array[String] = []
	var instance := _man_with(PassersBy.new(), lines, WhereSheIs.nowhere())
	_advance(instance, _man().telegraphs_for() + 1.0)
	var takes := _takes(lines)
	t.check(takes.size() == 1 and takes[0].contains("takes nobody"),
			"with nobody in reach when his second ends he takes nobody, once (%s)" % str(takes))
	t.check(instance.is_on_its_way_out() or instance.is_gone(), "and walks back to the van")
	instance.free()

## A walker who stays the same distance ahead of him however far he runs.
func _test_he_gives_up_after_a_walker_he_cannot_catch(t: TestRunner) -> void:
	var lines: Array[String] = []
	var take := _man().pursuit().take()
	var ahead := PassersBy.new()
	var instance := _man_with(ahead, lines, WhereSheIs.nowhere())
	ahead.use(func(to: Vector2, _within: float, _inside: Rect2) -> Vector2:
				return to + Vector2(take.grabs_within() * 0.9, 0.0),
			func(at: Vector2, _within: float) -> Vector2:
				return at + Vector2(take.grabs_within() * 0.9, 0.0),
			func(_at: Vector2, _within: float) -> PasserBy: return null)
	_advance(instance, _man().telegraphs_for() + take.gives_up_after() * 0.5)
	t.check(_takes(lines).is_empty(), "he is still running at one before his time is up")
	_advance(instance, take.gives_up_after() * 0.5 + 1.0)
	var takes := _takes(lines)
	t.check(takes.size() == 1 and takes[0].contains("none reached in time"),
			"and walks back with nobody once it is, once (%s)" % str(takes))
	instance.free()

func _test_he_gives_up_when_the_crowd_lets_none_go(t: TestRunner) -> void:
	var lines: Array[String] = []
	var take := _man().pursuit().take()
	var crowd := PassersBy.new()
	var instance := _man_with(crowd, lines, WhereSheIs.nowhere())
	crowd.use(func(_to: Vector2, _within: float, _inside: Rect2) -> Vector2:
				return Vector2(take.grabs_within() * 0.5, 0.0),
			func(_at: Vector2, _within: float) -> Vector2:
				return Vector2(take.grabs_within() * 0.5, 0.0),
			func(_at: Vector2, _within: float) -> PasserBy: return null)
	_advance(instance, _man().telegraphs_for() + 3.0)
	var takes := _takes(lines)
	t.check(takes.size() == 1 and takes[0].contains("none reached in time"),
			"a walker the crowd will not give up is nobody he holds (%s)" % str(takes))
	instance.free()

## The walker he runs at walks out of her view while he runs: it is still the one he takes, and a walker he never ran at
## is not taken out of view.
func _test_the_walker_he_runs_at_stays_his_when_it_leaves_her_view(t: TestRunner) -> void:
	var take := _man().pursuit().take()
	var walker := Vector2(take.grabs_within() * 0.9, 0.0)
	var in_view := [true]
	var crowd := PassersBy.new()
	crowd.use(func(to: Vector2, within: float, _inside: Rect2) -> Vector2:
				if not in_view[0]:
					return Vector2.INF
				return walker if to.distance_to(walker) <= within else Vector2.INF,
			func(at: Vector2, within: float) -> Vector2:
				return walker if at.distance_to(walker) <= within else Vector2.INF,
			func(at: Vector2, _within: float) -> PasserBy: return PasserBy.standing_at(at, Color.RED))
	var lines: Array[String] = []
	var instance := _man_with(crowd, lines, WhereSheIs.nowhere())
	_advance(instance, _man().telegraphs_for() + 0.2)
	in_view[0] = false
	_advance(instance, 3.0)
	var takes := _takes(lines)
	t.check(takes.size() == 1 and takes[0].contains("takes a passer-by"),
			"he takes the walker he was running at though it left her view (%s)" % str(takes))
	instance.free()
	var unseen := PassersBy.new()
	unseen.use(func(_to: Vector2, _within: float, _inside: Rect2) -> Vector2: return Vector2.INF,
			func(_at: Vector2, _within: float) -> Vector2: return walker,
			func(at: Vector2, _within: float) -> PasserBy: return PasserBy.standing_at(at, Color.RED))
	var other_lines: Array[String] = []
	var never_seen := _man_with(unseen, other_lines, WhereSheIs.nowhere())
	_advance(never_seen, _man().telegraphs_for() + 3.0)
	t.check(_takes(other_lines).size() == 1 and _takes(other_lines)[0].contains("takes nobody"),
			"a walker he never saw in her view is nobody he goes for")
	never_seen.free()

## Two walkers: A, whom he runs at, walks out of her view, and B stands in view nearer him than A. He still
## takes A: asked for where it stood a tick ago, in her view or out of it, A is his before the nearest in view.
func _test_the_walker_he_runs_at_stays_his_though_another_stands_nearer(t: TestRunner) -> void:
	var take := _man().pursuit().take()
	var a_at := Vector2(take.grabs_within() * 0.8, 0.0)
	var b_at := Vector2(10.0, 20.0)
	var state := {"a_in_view": true, "b_there": false}
	var taken_at: Array[Vector2] = []
	var crowd := PassersBy.new()
	crowd.use(func(to: Vector2, within: float, _inside: Rect2) -> Vector2:
				var walkers: Array[Vector2] = []
				if state["a_in_view"]:
					walkers.append(a_at)
				if state["b_there"]:
					walkers.append(b_at)
				return _nearest_of(walkers, to, within),
			func(at: Vector2, within: float) -> Vector2:
				var walkers: Array[Vector2] = [a_at]
				if state["b_there"]:
					walkers.append(b_at)
				return _nearest_of(walkers, at, within),
			func(at: Vector2, _within: float) -> PasserBy:
				taken_at.append(at)
				return PasserBy.standing_at(at, Color.RED))
	var lines: Array[String] = []
	var instance := _man_with(crowd, lines, WhereSheIs.nowhere())
	_advance(instance, _man().telegraphs_for() + 0.2)
	t.check(instance.global_position.x > 0.0 and taken_at.is_empty(), "he runs at A first")
	state["a_in_view"] = false
	state["b_there"] = true
	_advance(instance, 4.0)
	t.check(taken_at.size() == 1 and taken_at[0] == a_at,
			"he takes A, not B who stands nearer him in her view (%s)" % str(taken_at))
	instance.free()

## The nearest of `walkers` within `within` of `to`, or `Vector2.INF`.
static func _nearest_of(walkers: Array[Vector2], to: Vector2, within: float) -> Vector2:
	var best := Vector2.INF
	for walker in walkers:
		if to.distance_to(walker) <= within \
				and (best == Vector2.INF or to.distance_to(walker) < to.distance_to(best)):
			best = walker
	return best

## The walker he runs at flees faster than he runs, within the crowd's own lookup each tick, until it is farther
## than his reach: it is no longer his. He then runs at the nearest in her view and in reach, and takes it; with
## none he gives up.
func _test_the_walker_he_runs_at_is_let_go_beyond_his_reach(t: TestRunner) -> void:
	var take := _man().pursuit().take()
	var a_at := Vector2(take.grabs_within() * 0.5, 0.0)
	var b_at := Vector2(take.grabs_within() * 0.3, 40.0)
	for with_another: bool in [true, false]:
		var fleeing := [false]
		var taken_at: Array[Vector2] = []
		var crowd := PassersBy.new()
		crowd.use(func(_to: Vector2, _within: float, _inside: Rect2) -> Vector2:
					if not fleeing[0]:
						return a_at
					return b_at if with_another else Vector2.INF,
				func(at: Vector2, within: float) -> Vector2:
					if fleeing[0]:
						return at + Vector2(within * 0.8, 0.0)
					return a_at if at.distance_to(a_at) <= within else Vector2.INF,
				func(at: Vector2, _within: float) -> PasserBy:
					taken_at.append(at)
					return PasserBy.standing_at(at, Color.RED))
		var lines: Array[String] = []
		var instance := _man_with(crowd, lines, WhereSheIs.nowhere())
		_advance(instance, _man().telegraphs_for() + 0.1)
		fleeing[0] = true
		_advance(instance, take.gives_up_after() + 1.0)
		var takes := _takes(lines)
		if with_another:
			t.check(takes.size() == 1 and takes[0].contains("takes a passer-by") and taken_at.size() == 1
					and taken_at[0].distance_to(b_at) < take.contact() * 2.0,
					"the walker beyond his reach is let go and he takes the nearest in view instead (%s, %s)"
					% [str(takes), str(taken_at)])
		else:
			t.check(takes.size() == 1 and takes[0].contains("none reached in time"),
					"with nobody else in reach he walks back with nobody, at once (%s)" % str(takes))
		instance.free()

## He runs at a passer-by at `TakeSpec.runs_at()` and walks back with the one he holds at his own departure pace
## (`EventDef.departure_speed()`, 100 px/s for the man on foot), the first tick after the grab.
func _test_he_runs_at_a_passer_by_at_his_own_pace_and_walks_back_at_his_departure_pace(t: TestRunner) -> void:
	var take := _man().pursuit().take()
	var lines: Array[String] = []
	var instance := _man_with(_crowd_of_one(Vector2(take.grabs_within() * 0.9, 0.0)), lines,
			WhereSheIs.nowhere())
	_advance(instance, _man().telegraphs_for() + 0.2)
	var before := instance.global_position
	instance.step(STEP)
	t.check(is_equal_approx(instance.global_position.distance_to(before), take.runs_at() * STEP),
			"in one tick of running at a passer-by he covers `runs_at()` times the tick (%.3f)"
			% instance.global_position.distance_to(before))
	var ticks := 0
	while _takes(lines).is_empty() and ticks < int(take.gives_up_after() / STEP):
		instance.step(STEP)
		ticks += 1
	t.check(_takes(lines).size() == 1 and _takes(lines)[0].contains("takes a passer-by"), "and he takes them")
	var back_from := instance.global_position
	instance.step(STEP)
	t.check(is_equal_approx(instance.global_position.distance_to(back_from), _man().departure_speed() * STEP),
			"the first tick after the grab he walks back at his departure pace, %.3f of %.3f (a faster walk back fails)"
			% [instance.global_position.distance_to(back_from), _man().departure_speed() * STEP])
	instance.free()

## Her place is nowhere he runs to: he takes his errand to the walker, and she stays where she is.
func _test_he_never_goes_for_her(t: TestRunner) -> void:
	var lines: Array[String] = []
	var take := _man().pursuit().take()
	var instance := _man_with(_crowd_of_one(Vector2(-take.grabs_within() * 0.5, 0.0)), lines,
			WhereSheIs.nowhere())
	_advance(instance, _man().telegraphs_for() + 3.0)
	t.check(instance.global_position.x <= 1.0,
			"he went the other way from her (%.0f)" % instance.global_position.x)
	t.check(not instance.has_stopped_her(), "and stopped nobody")
	instance.free()

## The count of takes the page keeps (`EventReports.tell_passer_by_taken()`) is told once a take, and never for a man
## who walks back with nobody.
func _test_a_take_is_told_to_whoever_counts_and_a_walk_back_with_nobody_is_not(t: TestRunner) -> void:
	var reports := _CountingReports.new()
	var take := _man().pursuit().take()
	var nobody := _man_with(PassersBy.new(), [], WhereSheIs.nowhere(), reports)
	_advance(nobody, _man().telegraphs_for() + 3.0)
	t.check(reports.taken == 0, "a man who walks back with nobody is not counted as having taken somebody")
	var takes := _man_with(_crowd_of_one(Vector2(take.grabs_within() * 0.5, 0.0)), [], WhereSheIs.nowhere(),
			reports)
	_advance(takes, _man().telegraphs_for() + 3.0)
	_advance(takes, 5.0)
	t.check(reports.taken == 1, "a man who takes one is counted once (%d)" % reports.taken)
	nobody.free()
	takes.free()

func _test_his_run_round_trips(t: TestRunner) -> void:
	var lines: Array[String] = []
	var take := _man().pursuit().take()
	var first := _man_with(_crowd_of_one(Vector2(take.grabs_within() * 0.5, 0.0)), lines,
			WhereSheIs.nowhere())
	_advance(first, _man().telegraphs_for() + 3.0)
	var state := first.save()
	var second := _man_with(PassersBy.new(), [], WhereSheIs.nowhere())
	second.restore(state)
	t.check(second.save().state_of("EventGrab") == state.state_of("EventGrab"),
			"what he held and how long he ran come back")
	first.free()
	second.free()
