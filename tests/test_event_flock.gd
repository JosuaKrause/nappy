extends RefCounted
## `EventFlock` kept to the ground (`FlockSpec.keeps_to_the_ground()`, the squirrels): what its
## animals do in each phase of their event. The event is a stand-in `Figure` whose place, heading
## and phase the case sets, as `EventInstance` answers them, and the flock and its field are the
## squirrels row's own (`Shipped.rows().by_id("squirrels")`). A flock that flies is walked in the
## tree by `tests/test_events_scenery.gd`; the round trip of every flock's save through an instance
## is `tests/test_event_behaviours.gd`'s.

const STEP := 1.0 / 60.0

## The event a flock moves, standing where the case puts it and in the phase the case says.
class _Event extends EventInstance.Figure:
	enum Phase { WAITING, WARNING, ACTIVE, LEAVING }
	var phase := Phase.WAITING
	var at := Vector2(400.0, 300.0)
	var facing := Vector2.RIGHT

	func _init() -> void:
		super(null)

	## Overrides EventInstance.Figure.place.
	func place() -> Vector2:
		return at

	## Overrides EventInstance.Figure.heading.
	func heading() -> Vector2:
		return facing

	## Overrides EventInstance.Figure.is_waiting.
	func is_waiting() -> bool:
		return phase == Phase.WAITING

	## Overrides EventInstance.Figure.is_telegraphing.
	func is_telegraphing() -> bool:
		return phase == Phase.WARNING

	## Overrides EventInstance.Figure.is_on_its_way_out.
	func is_on_its_way_out() -> bool:
		return phase == Phase.LEAVING

func run(t: TestRunner) -> void:
	_test_no_animal_lifts_or_leaves_the_spread_in_any_phase(t)
	_test_leaving_they_fall_into_a_file_behind_the_middle(t)
	_test_a_flock_put_back_mid_flight_runs_on_as_the_first(t)

## The squirrels' flock, moving `event`, built as its event builds it.
static func _flock(event: _Event) -> EventFlock:
	var def := Shipped.rows().by_id("squirrels")
	var flock := EventFlock.new(event, def.flock(), def.field())
	flock.build()
	return flock

## Steps `flock` for `seconds` in its event's phase: `step_leaving()` while it leaves, as
## `EventInstance` steps a behaviour.
static func _advance(flock: EventFlock, event: _Event, seconds: float) -> void:
	for _i in int(round(seconds / STEP)):
		if event.is_on_its_way_out():
			flock.step_leaving(STEP)
		else:
			flock.step(STEP)

## **No animal ever lifts, and every one stays inside the spread, through the wait, the alert, the
## standing beat and the run**; they shuffle while they wait and stand still through the beat. The
## event's middle turns while it leaves, as a departure planned round a corner does.
func _test_no_animal_lifts_or_leaves_the_spread_in_any_phase(t: TestRunner) -> void:
	var event := _Event.new()
	var flock := _flock(event)
	var spread := Shipped.rows().by_id("squirrels").flock().spread()
	t.check(flock.birds().size() == 3, "the group is three animals")
	var highest := 0.0
	var furthest := 0.0
	var built := flock.offsets()
	var phases: Array[_Event.Phase] = [_Event.Phase.WAITING, _Event.Phase.WARNING,
			_Event.Phase.ACTIVE, _Event.Phase.LEAVING]
	var standing_moved := 0.0
	for phase in phases:
		event.phase = phase
		var before := flock.offsets()
		for i in int(round(2.0 / STEP)):
			if phase == _Event.Phase.LEAVING:
				event.facing = Vector2.RIGHT.rotated(PI * float(i) * STEP)
			_advance(flock, event, STEP)
			for animal in flock.birds():
				highest = maxf(highest, animal.lift())
				furthest = maxf(furthest, animal.at().length())
		if phase == _Event.Phase.ACTIVE:
			for i in before.size():
				standing_moved = maxf(standing_moved, before[i].distance_to(flock.offsets()[i]))
	t.check(highest == 0.0, "no animal ever leaves the ground (highest %.1fpx)" % highest)
	t.check(furthest <= spread + 0.01,
			"every animal stays inside the %.0fpx spread throughout (furthest %.1fpx)"
			% [spread, furthest])
	t.check(standing_moved == 0.0, "they stand still through the beat before the bolt")
	var event2 := _Event.new()
	var waiting := _flock(event2)
	_advance(waiting, event2, 1.0)
	var shuffled := 0.0
	for i in built.size():
		shuffled = maxf(shuffled, built[i].distance_to(waiting.offsets()[i]))
	t.check(shuffled > 0.5, "and they shuffle about while they wait (%.1fpx in a second)" % shuffled)

## **Leaving, each animal falls in behind the group's middle, one behind another, all facing the way
## it runs, and the file turns when the middle turns.** Running east, every animal is west of the
## middle and each further back than the one before; turned south, the same file forms north of it.
func _test_leaving_they_fall_into_a_file_behind_the_middle(t: TestRunner) -> void:
	var event := _Event.new()
	var flock := _flock(event)
	event.phase = _Event.Phase.LEAVING
	var ways: Array[Vector2] = [Vector2.RIGHT, Vector2.DOWN]
	for way in ways:
		event.facing = way
		_advance(flock, event, 2.0)
		var back := -way
		var behind: Array[float] = []
		for animal in flock.birds():
			behind.append(animal.at().dot(back))
			t.check(animal.heading() == way, "each faces the way the group runs (%s)" % way)
		t.check(behind[0] > 0.0 and behind[1] > behind[0] and behind[2] > behind[1],
				"running %s, the three fall in behind the middle, one behind another (%s)"
				% [way, behind])

## **A flock put back from its save mid-run runs on exactly as the first does**: its file is worked
## out from each animal's place in the group, so nothing about it needs saving. Both are stepped a
## second on from the save and stand the same.
func _test_a_flock_put_back_mid_flight_runs_on_as_the_first(t: TestRunner) -> void:
	var event := _Event.new()
	var first := _flock(event)
	_advance(first, event, 1.0)
	event.phase = _Event.Phase.LEAVING
	event.facing = Vector2.UP
	_advance(first, event, 0.3)
	var second := _flock(event)
	second.restore(first.save())
	t.check(second.offsets() == first.offsets(), "put back, every animal stands where it was")
	event.facing = Vector2.LEFT
	_advance(first, event, 1.0)
	_advance(second, event, 1.0)
	t.check(second.offsets() == first.offsets(), "and a second on, they stand where the first do")
