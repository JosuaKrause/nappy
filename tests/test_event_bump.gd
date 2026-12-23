extends RefCounted
## An event's figure who walks is met as a walker of the crowd is (`EventBump`): he is moved apart from
## her, steps aside for as long as she is there, goes back to his way, and is startled once a contact. The
## figure he moves and the ground he moves over are fakes: a place and a heading, and ground that is open
## or shut on every side.

const TICK := 1.0 / 60.0
const WAY := Vector2(500.0, 300.0)

func run(t: TestRunner) -> void:
	_test_he_steps_aside_and_goes_back(t)
	_test_a_contact_startles_once(t)
	_test_with_no_ground_to_step_onto_only_she_is_moved(t)
	_test_he_does_not_step_off_the_curb(t)
	_test_one_who_runs_behind_is_met_where_he_is(t)

## A figure that walks, standing at `at`, going east.
class Walking:
	extends EventInstance.Figure
	var _at := WAY
	var _lived := 0.0
	var _curb := INF

	func _init() -> void:
		super(null)

	## Overrides EventInstance.Figure.place.
	func place() -> Vector2:
		return _at

	## Overrides EventInstance.Figure.stands_on_the_road.
	func stands_on_the_road() -> bool:
		return _at.y > _curb

	## The road begins at `y`.
	func walk_beside_a_road_from(y: float) -> void:
		_curb = y

	## Overrides EventInstance.Figure.age.
	func age() -> float:
		return _lived

	## `seconds` go by.
	func live(seconds: float) -> void:
		_lived += seconds

	## Overrides EventInstance.Figure.heading.
	func heading() -> Vector2:
		return Vector2.RIGHT

	## Overrides EventInstance.Figure.arrive_at.
	func arrive_at(at: Vector2) -> void:
		_at = at

## Ground no step can be taken on.
class Shut:
	extends Navigator

	## Overrides Navigator.step.
	func step(_from: Vector2, _delta: Vector2, _mover: Mover) -> Vector2:
		return Vector2.ZERO

func _bump_of(figure: Walking, ground: Navigator, followers: Array[Vector2] = [],
		trail: EventTrail = null) -> EventBump:
	return EventBump.new(figure, ground, Mover.on_foot(EventInstance.FIGURE_RADIUS), followers, trail)

func _test_he_steps_aside_and_goes_back(t: TestRunner) -> void:
	var figure := Walking.new()
	var bump := _bump_of(figure, Navigator.new())
	var her := WAY + Vector2(5.0, -2.0)
	t.check(bump.beside(WAY) == WAY, "nobody in his way, he keeps to it")
	var push := bump.meet(her, func() -> void: pass)
	t.check(push.y < 0.0, "she is pushed off to her side of his way")
	t.check(figure.place().y > WAY.y, "and he is moved to the other")
	t.check(bump.beside(WAY).is_equal_approx(figure.place()), "and walks on beside his way")
	bump.meet(WAY + Vector2(200.0, 0.0), func() -> void: pass)
	for i in ceili((Tuning.BUMP_STEP_ASIDE_TIME + 1.0) / TICK):
		bump.step(TICK)
	t.check(bump.beside(WAY) == WAY, "and is back on it a while after she has passed")

func _test_a_contact_startles_once(t: TestRunner) -> void:
	var figure := Walking.new()
	var bump := _bump_of(figure, Shut.new())
	var begun := [0]
	var began := func() -> void: begun[0] += 1
	var her := WAY + Vector2(4.0, 0.0)
	t.check(bump.startle_at(her) == 0.0, "he excites nobody before she touches him")
	for i in 30:
		bump.meet(her, began)
	t.check(begun[0] == 1, "a contact held for half a second is one contact")
	var at_once := bump.startle_at(her)
	t.check(at_once > 0.0, "and it excites the baby")
	figure.live(TICK * 10.0)
	t.check(bump.startle_at(her) < at_once, "less from moment to moment")
	figure.live(Crowd.BUMP_DURATION)
	t.check(bump.startle_at(her) == 0.0, "and then no more")
	bump.meet(her + Vector2(100.0, 0.0), began)
	bump.meet(her, began)
	t.check(begun[0] == 2, "walked into again after she was clear of him, he is startled again")

func _test_with_no_ground_to_step_onto_only_she_is_moved(t: TestRunner) -> void:
	var figure := Walking.new()
	var bump := _bump_of(figure, Shut.new())
	var push := bump.meet(WAY + Vector2(0.0, 6.0), func() -> void: pass)
	t.check(push.y > 0.0, "against a wall he still pushes her off")
	t.check(figure.place() == WAY and bump.beside(WAY) == WAY, "and walks on along his way")

func _test_he_does_not_step_off_the_curb(t: TestRunner) -> void:
	var figure := Walking.new()
	figure.walk_beside_a_road_from(WAY.y + 6.0)
	var bump := _bump_of(figure, Navigator.new())
	for i in 30:
		bump.meet(WAY + Vector2(0.0, -2.0), func() -> void: pass)
	t.check(figure.place().y <= WAY.y + 6.0, "he goes aside as far as the curb and no further")
	t.check(bump.meet(WAY + Vector2(0.0, -2.0), func() -> void: pass).y < 0.0, "and she is pushed the rest")

func _test_one_who_runs_behind_is_met_where_he_is(t: TestRunner) -> void:
	var figure := Walking.new()
	var trail := EventTrail.new(figure, 60.0)
	trail.step(TICK)
	var bump := _bump_of(figure, Navigator.new(), [Vector2(-50.0, 0.0)], trail)
	t.check(bump.meet(WAY + Vector2(-25.0, 0.0), func() -> void: pass) == Vector2.ZERO,
			"between the two of them she touches nobody")
	t.check(bump.meet(WAY + Vector2(-50.0, 4.0), func() -> void: pass).y > 0.0,
			"and the one behind pushes her off as the first does")
	t.check(figure.place() == WAY, "without moving the first")
