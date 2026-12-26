extends RefCounted
## `PushingFigure`: which picture of the parent and of the stroller the ground covered comes to, and
## where the two stand to each other. No scene and no bake: it answers in names and places.

const WALKING := 1.0
const RUNNING := Tuning.RUN_SPEED / Tuning.WALK_SPEED

## Ground that is walked as it is seen, a px up the screen a px across it.
var _as_seen := UnshortenedGround.new(1.0)

func run(t: TestRunner) -> void:
	_test_standing_walking_and_running_are_three_sets(t)
	_test_every_way_has_its_own_picture(t)
	_test_one_cycle_of_ground_shows_every_picture_once_in_order(t)
	_test_walking_they_are_drawn_where_the_picture_belongs(t)
	_test_between_two_ticks_the_walk_is_between_them(t)
	_test_a_step_rate_is_its_own_sideways_and_up_the_screen(t)
	_test_by_a_share_they_step_and_roll_by_the_ground_and_are_drawn_as_seen(t)
	_test_going_over_to_a_run_keeps_the_step(t)
	_test_no_tick_skips_a_picture_of_the_wheels(t)
	_test_a_restart_begins_the_step_and_the_wheels_again(t)
	_test_the_stroller_stands_ahead_the_way_they_face(t)

## Whether a speed is a run is told to it (`Stroller.run_excess_ratio()`), and is `tests/test_stroller.gd`'s.
func _test_standing_walking_and_running_are_three_sets(t: TestRunner) -> void:
	for father: bool in [false, true]:
		var figure := PushingFigure.new(father)
		var folder := "illustrated/%s/" % ("father" if father else "mother")
		t.check(figure.parent_picture(0, 0.0, false) == folder + "stand_east", "at rest the parent stands")
		t.check(figure.parent_picture(0, 0.5, false) == folder + "walk_east_0", "slowed, they walk")
		t.check(figure.parent_picture(0, WALKING, false) == folder + "walk_east_0",
				"and walk at the whole walking speed")
		t.check(figure.parent_picture(0, RUNNING, true) == folder + "run_east_0", "at a run they run")

func _test_every_way_has_its_own_picture(t: TestRunner) -> void:
	var figure := PushingFigure.new(false)
	for speed: float in [0.0, WALKING, RUNNING]:
		var parents: Dictionary = {}
		for sector in SixteenDirection.COUNT:
			parents[figure.parent_picture(sector, speed, speed == RUNNING)] = true
		t.check(parents.size() == 16, "sixteen ways are sixteen pictures at %.1f of a walk" % speed)
	var strollers: Dictionary = {}
	for sector in SixteenDirection.COUNT:
		strollers[figure.stroller_picture(sector)] = true
	t.check(strollers.size() == 16, "and sixteen of the stroller")

## Covered little by little, the pictures follow one another, the last to the first again, each for an even
## share of the cycle's ground, whichever way the parent goes.
func _test_one_cycle_of_ground_shows_every_picture_once_in_order(t: TestRunner) -> void:
	for speed: float in [WALKING, RUNNING]:
		var pictures := _pictures_at(speed)
		for way: Vector2 in [Vector2.RIGHT, Vector2.UP, Vector2.ONE.normalized()]:
			var figure := PushingFigure.new(false)
			var shown: Array[int] = [figure.frame(speed == RUNNING)]
			for _i in 20 * pictures:
				_go(figure, way * _cycle_at(speed) / (10.0 * pictures), speed == RUNNING, _as_seen)
				if figure.frame(speed == RUNNING) != shown[-1]:
					shown.append(figure.frame(speed == RUNNING))
			var in_order := shown.size() == 2 * pictures + 1
			for i in shown.size():
				in_order = in_order and shown[i] == i % pictures
			t.check(in_order, "two cycles at %.1f of a walk going %s show every picture twice in order (%s)"
					% [speed, way, shown])

func _pictures_at(speed: float) -> int:
	return PushingFigure.WALK_PICTURES if speed == WALKING else PushingFigure.RUN_PICTURES

func _cycle_at(speed: float) -> float:
	return PushingFigure.MOTHERS_WALK_CYCLE if speed == WALKING else PushingFigure.RUN_CYCLE

## **While one picture shows, a walking parent is drawn on one place of the ground**, and the next picture
## one picture's ground further on, so that the foot in the pictures stays where it stands; and that place
## is never further than half a picture's ground from where they are. Standing and running they are drawn
## where they are.
func _test_walking_they_are_drawn_where_the_picture_belongs(t: TestRunner) -> void:
	var a_picture := PushingFigure.MOTHERS_WALK_CYCLE / PushingFigure.WALK_PICTURES
	for way: Vector2 in [Vector2.RIGHT, Vector2.UP, Vector2(-1.0, 1.0).normalized()]:
		var figure := PushingFigure.new(false)
		var ground := 0.0
		var astray := 0.0
		var furthest := 0.0
		for i in 200:
			var moved := 0.3 + 0.013 * i
			_go(figure, way * moved, false, _as_seen)
			ground += moved
			var drawn := way * ground + figure.off_their_ground(WALKING, false)
			var pictures_gone := roundf(drawn.dot(way) / a_picture)
			astray = maxf(astray, drawn.distance_to(way * pictures_gone * a_picture))
			astray = maxf(astray, 0.0 if posmod(int(pictures_gone), PushingFigure.WALK_PICTURES)
					== figure.frame(false) else INF)
			furthest = maxf(furthest, figure.off_their_ground(WALKING, false).length())
		t.check(astray < 0.01, "going %s they are on the picture's own place (%.3f px off it)" % [way, astray])
		t.check(furthest > 0.25 * a_picture and furthest <= 0.5 * a_picture + 0.001,
				"which is up to half a picture from where they are (%.2f px)" % furthest)
		t.check(figure.off_their_ground(0.0, false) == Vector2.ZERO and figure.off_their_ground(RUNNING, true) == Vector2.ZERO,
				"and nothing of it standing or running")

## The engine draws a body between its last two ticks, and the walk is the one of that place: at the end of
## the way the last tick's own, at its start the one of the tick before.
func _test_between_two_ticks_the_walk_is_between_them(t: TestRunner) -> void:
	var a_tick := Vector2.LEFT * Tuning.WALK_SPEED / Engine.physics_ticks_per_second
	var figure := PushingFigure.new(false)
	for tick in 40:
		var before := figure.frame(false)
		var off_before := figure.off_their_ground(WALKING, false)
		_go(figure, a_tick, false, _as_seen)
		var after := figure.frame(false)
		figure.show_between_ticks(0.0)
		if figure.frame(false) != before \
				or (tick > 0 and not figure.off_their_ground(WALKING, false).is_equal_approx(off_before)):
			t.check(false, "at the start of a tick's way they are as they were at its end (tick %d)" % tick)
			return
		figure.show_between_ticks(1.0)
		if figure.frame(false) != after:
			t.check(false, "and at its end as the tick left them (tick %d)" % tick)
			return
	figure.restart()
	_go(figure, Vector2.LEFT * PushingFigure.MOTHERS_WALK_CYCLE * 0.5, false, _as_seen)
	figure.show_between_ticks(0.5)
	t.check(figure.frame(false) == PushingFigure.WALK_PICTURES >> 2, "half way into half a cycle is a quarter of it")

## Asked to step quicker up the screen, they do so there and not sideways, and on a diagonal in between; the
## run is no walk and keeps its own.
func _test_a_step_rate_is_its_own_sideways_and_up_the_screen(t: TestRunner) -> void:
	var share := PushingFigure.FATHERS_WALK_CYCLE / 16.0
	var frames: Array[int] = []
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN, Vector2.ONE.normalized()]:
		var figure := PushingFigure.new(true)
		figure.step_at(Vector2(1.0, 2.0))
		_go(figure, way * share, false, _as_seen)
		frames.append(figure.frame(false))
	var a_sixteenth := PushingFigure.WALK_PICTURES >> 4
	t.check(frames.slice(0, 4) == [a_sixteenth, a_sixteenth, 2 * a_sixteenth,
			2 * a_sixteenth], "twice the rate up and down the screen and once sideways (%s)" % [frames])
	t.check(frames[4] > a_sixteenth and frames[4] < 2 * a_sixteenth, "a diagonal is in between (%s)" % [frames])
	var runner := PushingFigure.new(true)
	runner.step_at(Vector2(1.0, 2.0))
	_go(runner, Vector2.UP * PushingFigure.RUN_CYCLE / PushingFigure.RUN_PICTURES, true, _as_seen)
	t.check(runner.frame(true) == 1, "a run up the screen steps as it does without")

## Where a way up the screen is seen shorter than it is, a parent who goes it steps and rolls as one who goes as much
## ground across it, walking and running. The picture that shows has its place on the ground as seen, so the
## places of two pictures in a row are nearer each other by the share.
func _test_by_a_share_they_step_and_roll_by_the_ground_and_are_drawn_as_seen(t: TestRunner) -> void:
	for share: float in [0.4, 0.643]:
		var travel := UnshortenedGround.new(share)
		for runs: bool in [false, true]:
			var across := PushingFigure.new(false)
			var down := PushingFigure.new(false)
			var ground := 0.0
			var apart := 0
			var astray := 0.0
			var a_picture := PushingFigure.MOTHERS_WALK_CYCLE / PushingFigure.WALK_PICTURES * share
			for i in 200:
				var moved := 0.3 + 0.013 * i
				ground += moved
				_go(across, Vector2.RIGHT * moved, runs, travel)
				_go(down, Vector2.DOWN * moved * share, runs, travel)
				# The same view of both, so that only the step and the wheels could tell them apart.
				if down.parent_picture(0, WALKING, runs) != across.parent_picture(0, WALKING, runs) \
						or down.stroller_picture(0) != across.stroller_picture(0):
					apart += 1
				var drawn := ground * share + down.off_their_ground(WALKING, runs).y
				astray = maxf(astray, 0.0 if runs else absf(drawn - roundf(drawn / a_picture) * a_picture))
			t.check(apart == 0, "at a share of %.3f a %s down the screen shows what one across it does (%d of 200 ticks do not)"
					% [share, "run" if runs else "walk", apart])
			t.check(astray < 0.01, "and is drawn on the picture's own place as seen (%.3f px off it)" % astray)

func _test_going_over_to_a_run_keeps_the_step(t: TestRunner) -> void:
	var figure := PushingFigure.new(false)
	_go(figure, Vector2.DOWN * PushingFigure.MOTHERS_WALK_CYCLE * 3.0 / 8.0, false, _as_seen)
	t.check(figure.parent_picture(4, WALKING, false) == "illustrated/mother/walk_south_12",
			"three eighths of a walk")
	t.check(figure.parent_picture(4, RUNNING, true) == "illustrated/mother/run_south_3",
			"and going over to a run is on the same step")
	_go(figure, Vector2.DOWN * PushingFigure.RUN_CYCLE / 8.0, true, _as_seen)
	t.check(figure.parent_picture(4, RUNNING, true) == "illustrated/mother/run_south_4",
			"from where the run goes on by its own longer stride")

## **From one tick to the next the wheels stay or take the next picture**, at every speed the two go at:
## two on at once, a spoke would be nearer to the place of the one before it and the wheel would flicker
## or roll backward. What the pictures are and when they step is `tests/test_rolling_wheels.gd`'s.
func _test_no_tick_skips_a_picture_of_the_wheels(t: TestRunner) -> void:
	var names: Array[String] = []
	for wheels in RollingWheels.PICTURES:
		names.append(RollingWheels.picture(PushingFigure.stroller_region(0), 0, wheels * RollingWheels.STEP))
	for speed: float in [0.2, WALKING, RUNNING]:
		var figure := PushingFigure.new(false)
		var previous := 0
		var steps := 0
		var wrong := 0
		for _i in 10 * Engine.physics_ticks_per_second:
			_go(figure, Vector2.RIGHT * speed * Tuning.WALK_SPEED / Engine.physics_ticks_per_second, speed == RUNNING, _as_seen)
			var shown := names.find(figure.stroller_picture(0))
			if shown == (previous + 1) % names.size():
				steps += 1
			elif shown != previous:
				wrong += 1
			previous = shown
		t.check(steps >= names.size() and wrong == 0,
				"at %.1f of a walk the wheels take %d steps, every one to the next picture (%d not)"
				% [speed, steps, wrong])

func _test_a_restart_begins_the_step_and_the_wheels_again(t: TestRunner) -> void:
	var figure := PushingFigure.new(false)
	_go(figure, Vector2.RIGHT * PushingFigure.MOTHERS_WALK_CYCLE * 0.4, false, _as_seen)
	t.check(figure.frame(false) != 0 and figure.stroller_picture(0) != PushingFigure.stroller_region(0),
			"part of the way into a step")
	figure.restart()
	t.check(figure.frame(false) == 0 and figure.stroller_picture(0) == PushingFigure.stroller_region(0),
			"restarted, both are at their first picture")

## The stroller stands the way they face, the same to the left as to the right, and is the farther of
## the two only when they go up the screen: from the side too its place is a little up the screen.
func _test_the_stroller_stands_ahead_the_way_they_face(t: TestRunner) -> void:
	for sector in SixteenDirection.COUNT:
		var place := PushingFigure.stroller_place(sector)
		# From the parent's place going level, which takes out how far up every way it stands; the camera
		# foreshortens the depth, so a diagonal's place is ahead on both axes, not at 45 degrees.
		var ahead := place - Vector2(0.0, PushingFigure.stroller_place(0).y)
		t.check(ahead.sign() == Vector2.from_angle(sector * PI / 8.0).snappedf(0.01).sign(),
				"facing %s the stroller is ahead (%s)" % [SixteenDirection.WAYS[sector], place])
		t.check(place == PushingFigure.stroller_place(posmod(8 - sector, 16)) * Vector2(-1.0, 1.0),
				"and as far ahead as facing the other side")
		t.check(PushingFigure.is_stroller_farther(sector) == (sector > 8),
				"facing %s it is drawn %s" % [SixteenDirection.WAYS[sector], "first" if sector > 8 else "last"])

## Takes `figure` on by `moved` with nothing in the way: the body goes where the legs take it.
static func _go(figure: ParentFigure, moved: Vector2, runs: bool, travel: UnshortenedGround) -> void:
	figure.cover(moved, moved, runs, travel)
