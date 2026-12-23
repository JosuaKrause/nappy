extends RefCounted
## An event's figure who walks is met as a walker of the crowd is (`EventBump`): he is moved apart from
## her, steps aside for as long as she is there, goes back to his way, and is startled once a contact. The
## figure he moves and the ground he moves over are fakes: a place and a heading, and ground that is open
## or shut on every side. The street under him is a fake as well: a curb and a crosswalk.

const TICK := 1.0 / 60.0
const WAY := Vector2(500.0, 300.0)

func run(t: TestRunner) -> void:
	_test_he_steps_aside_and_goes_back(t)
	_test_a_contact_startles_once(t)
	_test_with_no_ground_to_step_onto_only_she_is_moved(t)
	_test_leaned_on_he_goes_one_step_aside(t)
	_test_he_is_never_pushed_onto_the_road(t)
	_test_he_comes_back_to_his_ways_end(t)
	_test_one_who_runs_behind_is_met_where_he_is(t)

## A figure that walks, standing at `at`, going east.
class Walking:
	extends EventInstance.Figure
	var _at := WAY
	var _lived := 0.0

	func _init() -> void:
		super(null)

	## Overrides EventInstance.Figure.place.
	func place() -> Vector2:
		return _at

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

## A sidewalk above a road, and a sidewalk alone where no road is laid: south of `road_from` it is the
## carriageway, but for a crosswalk between two places along it.
class Street:
	extends WorldMap
	var _road_from := INF
	var _paint_from := INF
	var _paint_to := -INF

	func with_a_road_from(y: float) -> Street:
		_road_from = y
		return self

	func with_a_crosswalk(from: float, to: float) -> Street:
		_paint_from = from
		_paint_to = to
		return self

	## Overrides WorldMap.is_street.
	func is_street(_tile: Vector2i) -> bool:
		return true

	## Overrides WorldMap.is_carriageway.
	func is_carriageway(tile: Vector2i) -> bool:
		return tile_to_world(tile).y > _road_from

	## Overrides WorldMap.is_crossing.
	func is_crossing(tile: Vector2i) -> bool:
		var at := tile_to_world(tile)
		return is_carriageway(tile) and at.x > _paint_from and at.x < _paint_to

func _bump_of(figure: Walking, ground: Navigator, map: WorldMap = null, followers: Array[Vector2] = [],
		trail: EventTrail = null) -> EventBump:
	return EventBump.new(figure, ground, Mover.on_foot(EventInstance.FIGURE_RADIUS),
			map if map != null else Street.new(), true, followers, trail)

## Walks him `seconds` along `way` from its start at `speed`, she leaning on him from `side` of him for the first
## `leans` of them, and answers the furthest he was ever off his way, the most he moved in one tick beyond his
## own pace, and whether he ended on it: he stands beside the point his way has reached, or his way waits.
func _leaned_on(figure: Walking, bump: EventBump, way: PackedVector2Array, side: Vector2, leans: float,
		seconds: float, seen := Callable()) -> Array[float]:
	const PACE := 60.0
	var come := 0.0
	var furthest := 0.0
	var most := 0.0
	figure.arrive_at(way[0])
	for i in int(seconds / TICK):
		var was := figure.place()
		var on_it := _along(way, come)
		if not bump.steps_back(TICK):
			come += PACE * TICK
			on_it = _along(way, come)
			var at := bump.beside(on_it, TICK)
			if at != Vector2.INF:
				figure.arrive_at(at)
		bump.step(TICK)
		figure.live(TICK)
		if i * TICK < leans:
			bump.meet(figure.place() - side * 6.0, func() -> void: pass)
		else:
			bump.meet(Vector2.INF, func() -> void: pass)
		furthest = maxf(furthest, figure.place().distance_to(on_it))
		most = maxf(most, was.distance_to(figure.place()) - PACE * TICK)
		if seen.is_valid():
			seen.call(figure.place(), on_it)
	return [furthest, most, figure.place().distance_to(_along(way, come))]

func _along(way: PackedVector2Array, come: float) -> Vector2:
	for i in range(1, way.size()):
		var leg := way[i - 1].distance_to(way[i])
		if come <= leg:
			return way[i - 1].move_toward(way[i], come)
		come -= leg
	return way[way.size() - 1]

func _test_he_steps_aside_and_goes_back(t: TestRunner) -> void:
	var figure := Walking.new()
	var bump := _bump_of(figure, Navigator.new())
	var her := WAY + Vector2(5.0, -2.0)
	t.check(bump.beside(WAY, TICK) == WAY, "nobody in his way, he keeps to it")
	var push := bump.meet(her, func() -> void: pass)
	t.check(push.y < 0.0, "she is pushed off to her side of his way")
	t.check(figure.place().y > WAY.y, "and he is moved to the other")
	t.check(bump.beside(WAY, TICK).is_equal_approx(figure.place()), "and walks on beside his way")
	bump.meet(WAY + Vector2(200.0, 0.0), func() -> void: pass)
	for i in ceili((Tuning.BUMP_STEP_ASIDE_TIME + 1.0) / TICK):
		bump.step(TICK)
		bump.beside(WAY, TICK)
	t.check(bump.beside(WAY, TICK) == WAY, "and is back on it a while after she has passed")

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
	t.check(figure.place() == WAY and bump.beside(WAY, TICK) == WAY, "and walks on along his way")

## **She leans on him for five seconds**: he is moved a walker's step aside and no further, and comes back to his
## way at a walker's pace, never in one tick.
func _test_leaned_on_he_goes_one_step_aside(t: TestRunner) -> void:
	var figure := Walking.new()
	var way := PackedVector2Array([WAY, WAY + Vector2(3000.0, 0.0)])
	var found := _leaned_on(figure, _bump_of(figure, Navigator.new()), way, Vector2.DOWN, 5.0, 9.0)
	t.close_to(found[0], Tuning.BUMP_STEP_ASIDE, "leaned on, he goes a walker's step aside and no further", 0.5)
	t.check(found[2] == 0.0, "and is back on his way after she has let him be")
	t.check(_comes_back_at_a_pace(figure, _bump_of(figure, Navigator.new()), way),
			"no faster than the crowd's walkers steer back")

## Leaned on for a second, the most he moves in any tick after she has let him be.
func _comes_back_at_a_pace(figure: Walking, bump: EventBump, way: PackedVector2Array) -> bool:
	var was := [Vector2.INF]
	var most := [0.0]
	var ticks := [0]
	_leaned_on(figure, bump, way, Vector2.DOWN, 1.0, 6.0, func(at: Vector2, on_it: Vector2) -> void:
		var off := at - on_it
		if ticks[0] * TICK > 1.0:
			most[0] = maxf(most[0], off.distance_to(was[0]))
		was[0] = off
		ticks[0] += 1)
	return most[0] > 0.0 and most[0] <= LaneMover.STEER_SPEED * TICK + 0.01

## **He never leaves the sidewalk for the road**, whichever way she leans on him and wherever his way takes him: along
## the curb, round a corner that turns his step aside toward it, and over a crosswalk, whose paint he keeps to.
func _test_he_is_never_pushed_onto_the_road(t: TestRunner) -> void:
	var tile := float(Tuning.TILE_SIZE)
	var curb := 10.0 * tile
	var along_the_curb := Vector2(4.5 * tile, curb - tile * 0.5)
	var map := Street.new().with_a_road_from(curb)
	for ways: PackedVector2Array in [
			PackedVector2Array([along_the_curb, along_the_curb + Vector2(3000.0, 0.0)]),
			PackedVector2Array([along_the_curb - Vector2(0.0, 200.0), along_the_curb,
					along_the_curb + Vector2(3000.0, 0.0)])]:
		for side: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT]:
			var figure := Walking.new()
			var lowest := [0.0]
			var found := _leaned_on(figure, _bump_of(figure, Navigator.new(), map), ways, side, 5.0, 9.0,
					func(at: Vector2, _on_it: Vector2) -> void: lowest[0] = maxf(lowest[0], at.y))
			t.check(lowest[0] < curb, "leaned on from %s he stays on the sidewalk" % -side)
			t.check(found[2] == 0.0, "and goes back to his way")
	var over := along_the_curb + Vector2(4.0 * tile, 0.0)
	var painted := Street.new().with_a_road_from(curb).with_a_crosswalk(over.x - tile * 0.5, over.x + tile * 0.5)
	for side: Vector2 in [Vector2.RIGHT, Vector2.LEFT]:
		var figure := Walking.new()
		var off_the_paint := [0]
		var found := _leaned_on(figure, _bump_of(figure, Navigator.new(), painted),
				PackedVector2Array([over - Vector2(0.0, 100.0), over + Vector2(0.0, 3000.0)]), side, 5.0, 9.0,
				func(at: Vector2, _on_it: Vector2) -> void:
					var on := painted.world_to_tile(at)
					off_the_paint[0] += int(painted.is_carriageway(on) and not painted.is_crossing(on)))
		t.check(off_the_paint[0] == 0, "leaned on from %s on a crosswalk he keeps to its paint" % -side)
		t.check(found[2] == 0.0, "and goes back to the line he crosses on")

## **Where his way ends he is on it, whoever leans on him**: a door or a further leg is come to, not walked past.
func _test_he_comes_back_to_his_ways_end(t: TestRunner) -> void:
	var figure := Walking.new()
	var bump := _bump_of(figure, Navigator.new())
	var on_him := func() -> Vector2: return figure.place() - Vector2(0.0, 6.0)
	for i in 30:
		bump.meet(on_him.call() as Vector2, func() -> void: pass)
	t.check(bump.goes_back_to(WAY), "he has stepped aside, so his way waits for him")
	var ticks := 0
	while bump.steps_back(TICK) and ticks < 600:
		ticks += 1
		bump.meet(on_him.call() as Vector2, func() -> void: pass)
	t.check(ticks > 1 and ticks < 60, "he walks back to it while she leans on him (%d ticks)" % ticks)
	t.check(figure.place() == WAY and not bump.goes_back_to(WAY), "and stands on it")

func _test_one_who_runs_behind_is_met_where_he_is(t: TestRunner) -> void:
	var figure := Walking.new()
	var trail := EventTrail.new(figure, 60.0)
	trail.step(TICK)
	var bump := _bump_of(figure, Navigator.new(), null, [Vector2(-50.0, 0.0)], trail)
	t.check(bump.meet(WAY + Vector2(-25.0, 0.0), func() -> void: pass) == Vector2.ZERO,
			"between the two of them she touches nobody")
	t.check(bump.meet(WAY + Vector2(-50.0, 4.0), func() -> void: pass).y > 0.0,
			"and the one behind pushes her off as the first does")
	t.check(figure.place() == WAY, "without moving the first")
