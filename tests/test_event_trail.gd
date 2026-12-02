extends RefCounted
## `EventTrail`: the ground its event covered, as far back as the row trails, which the
## schoolchildren behind their leader stand along. The event is a stand-in `Figure` whose place and
## heading the case sets, as `EventInstance` answers them; the trail is stepped as `EventInstance`
## steps a behaviour. What the pack draws along it is `tests/test_event_views.gd`'s, and its round
## trip through a streamed-out instance is `tests/test_event_behaviours.gd`'s.

## How far the case's row trails, in px: the schoolchildren's own.
const TRAILS := 56.0

## The event a trail follows, standing where the case puts it and facing the way it says.
class _Event extends EventInstance.Figure:
	var at := Vector2.ZERO
	var facing := Vector2.RIGHT

	func _init() -> void:
		super(null)

	## Overrides EventInstance.Figure.place.
	func place() -> Vector2:
		return at

	## Overrides EventInstance.Figure.heading.
	func heading() -> Vector2:
		return facing

func run(t: TestRunner) -> void:
	_test_it_lies_along_the_ground_its_event_covered(t)
	_test_it_keeps_the_ground_covered_while_its_event_leaves(t)
	_test_a_fresh_trail_runs_straight_back_behind_the_heading(t)
	_test_standing_still_covers_no_ground(t)
	_test_a_move_to_other_ground_starts_it_again(t)

## Walks `event` from where it stands by `steps` steps of `step`, the trail kept after each, as its
## event's tick keeps it after whatever moved it.
static func _walk(trail: EventTrail, event: _Event, step: Vector2, steps: int) -> void:
	event.facing = step.normalized()
	for _i in steps:
		event.at += step
		trail.step(1.0 / 60.0)

## Walks `event` as `_walk()` does, but on its way out: the trail kept by the step a leaving event's
## tick runs (`EventInstance._tick()`, `step_leaving()` after its departure moved it).
static func _leave(trail: EventTrail, event: _Event, step: Vector2, steps: int) -> void:
	event.facing = step.normalized()
	for _i in steps:
		event.at += step
		trail.step_leaving(1.0 / 60.0)

## **Where it stood is read back along the ground it covered**, round the corner it turned: 60px
## east and then 60px south, half of the way back is the corner's side, and past the corner the
## first leg; ahead of where it stands is where it stands. The ground covered is the 120px walked.
func _test_it_lies_along_the_ground_its_event_covered(t: TestRunner) -> void:
	var event := _Event.new()
	var trail := EventTrail.new(event, TRAILS)
	trail.step(1.0 / 60.0)
	_walk(trail, event, Vector2(2.0, 0.0), 30)
	_walk(trail, event, Vector2(0.0, 2.0), 30)
	t.check(trail.place_back(0.0).is_equal_approx(Vector2(60.0, 60.0))
			and trail.place_back(-10.0).is_equal_approx(Vector2(60.0, 60.0)),
			"none of the way back, or ahead, it is where it stands")
	t.check(trail.place_back(30.0).is_equal_approx(Vector2(60.0, 30.0))
			and trail.place_back(60.0).is_equal_approx(Vector2(60.0, 0.0))
			and trail.place_back(90.0).is_equal_approx(Vector2(30.0, 0.0)),
			"30, 60 and 90px back it stood down the second leg, at the corner and on the first leg")
	t.close_to(trail.ground_covered(), 120.0, "the ground covered is the ground walked", 0.001)

## **While its event leaves, the trail keeps the ground it covers**, round a turning it leaves by:
## its route ran 60px east, and its departure 60px south, so 30, 60 and 90px back it stood down the
## departure's leg, at the corner and on the route. Fails with `step_leaving()` keeping nothing,
## which leaves the trail where the departure began.
func _test_it_keeps_the_ground_covered_while_its_event_leaves(t: TestRunner) -> void:
	var event := _Event.new()
	var trail := EventTrail.new(event, TRAILS)
	trail.step(1.0 / 60.0)
	_walk(trail, event, Vector2(2.0, 0.0), 30)
	_leave(trail, event, Vector2(0.0, 2.0), 30)
	t.check(trail.place_back(0.0).is_equal_approx(Vector2(60.0, 60.0))
			and trail.place_back(30.0).is_equal_approx(Vector2(60.0, 30.0))
			and trail.place_back(60.0).is_equal_approx(Vector2(60.0, 0.0))
			and trail.place_back(90.0).is_equal_approx(Vector2(30.0, 0.0)),
			"leaving round a turning, it is where it stands, and 30, 60 and 90px back it stood down the leg it leaves by, at the corner and on its route")
	t.close_to(trail.ground_covered(), 120.0, "the ground covered leaving counts with the route's", 0.001)

## **A trail with nothing kept yet runs straight back behind the way its event heads**, as a pack
## made just off screen is strung out behind its leader before it has run anywhere.
func _test_a_fresh_trail_runs_straight_back_behind_the_heading(t: TestRunner) -> void:
	var event := _Event.new()
	event.at = Vector2(100.0, 100.0)
	event.facing = Vector2.UP
	var trail := EventTrail.new(event, TRAILS)
	t.check(trail.place_back(40.0).is_equal_approx(Vector2(100.0, 140.0)),
			"before its first tick, 40px back is straight behind its heading")
	trail.step(1.0 / 60.0)
	t.check(trail.place_back(40.0).is_equal_approx(Vector2(100.0, 140.0)),
			"and after it, with no ground covered, still is")

## **A stopped event covers no ground and its trail holds still**, so a pack that stops is still:
## held by the tick of an event on its route. Stopped while it leaves, the same code keeps nothing,
## and what holds the leaving step is `_test_it_keeps_the_ground_covered_while_its_event_leaves()`.
func _test_standing_still_covers_no_ground(t: TestRunner) -> void:
	var event := _Event.new()
	var trail := EventTrail.new(event, TRAILS)
	trail.step(1.0 / 60.0)
	_walk(trail, event, Vector2(2.0, 0.0), 20)
	var covered := trail.ground_covered()
	var back := trail.place_back(30.0)
	for _i in 30:
		trail.step(1.0 / 60.0)
	t.check(trail.ground_covered() == covered and trail.place_back(30.0) == back,
			"half a second standing covers nothing and moves nothing back along it")

## **A move further than the ground it keeps starts the trail again**, straight back behind its
## heading, rather than stringing the pack across the gap: an event moved to other ground.
func _test_a_move_to_other_ground_starts_it_again(t: TestRunner) -> void:
	var event := _Event.new()
	var trail := EventTrail.new(event, TRAILS)
	trail.step(1.0 / 60.0)
	_walk(trail, event, Vector2(2.0, 0.0), 20)
	event.at = Vector2(1000.0, 1000.0)
	event.facing = Vector2.DOWN
	trail.step(1.0 / 60.0)
	t.check(trail.place_back(30.0).is_equal_approx(Vector2(1000.0, 970.0)),
			"moved 1000px off, 30px back is straight behind its heading from where it now stands")
