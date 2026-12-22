extends RefCounted
## `PushingFigure`: which picture of the parent and of the stroller the ground covered comes to, and
## where the two stand to each other. No scene and no bake: it answers in names and places.

const WALKING := 1.0
const RUNNING := Tuning.RUN_SPEED / Tuning.WALK_SPEED

func run(t: TestRunner) -> void:
	_test_standing_walking_and_running_are_three_sets(t)
	_test_every_way_has_its_own_picture(t)
	_test_one_cycle_of_ground_shows_every_picture_once_in_order(t)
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
		for sector in range(8):
			parents[figure.parent_picture(sector, speed, speed == RUNNING)] = true
		t.check(parents.size() == 8, "eight ways are eight pictures at %.1f of a walk" % speed)
	var strollers: Dictionary = {}
	for sector in range(8):
		strollers[figure.stroller_picture(sector)] = true
	t.check(strollers.size() == 8, "and eight of the stroller")

## Covered a pixel at a time, the pictures follow one another, the last to the first again, each for
## an eighth of the cycle's ground.
func _test_one_cycle_of_ground_shows_every_picture_once_in_order(t: TestRunner) -> void:
	for speed: float in [WALKING, RUNNING]:
		var cycle := PushingFigure.WALK_CYCLE if speed == WALKING else PushingFigure.RUN_CYCLE
		var figure := PushingFigure.new(false)
		var shown: Array[int] = [figure.frame()]
		for _i in 160:
			figure.cover(cycle / 80.0, speed == RUNNING)
			if figure.frame() != shown[-1]:
				shown.append(figure.frame())
		t.check(shown.slice(0, 16) == [0, 1, 2, 3, 4, 5, 6, 7, 0, 1, 2, 3, 4, 5, 6, 7],
				"two cycles at %.1f of a walk show every picture twice in order (%s)" % [speed, shown])

func _test_going_over_to_a_run_keeps_the_step(t: TestRunner) -> void:
	var figure := PushingFigure.new(false)
	figure.cover(PushingFigure.WALK_CYCLE * 3.0 / 8.0, false)
	t.check(figure.parent_picture(2, WALKING, false) == "illustrated/mother/walk_south_3", "three eighths of a walk")
	t.check(figure.parent_picture(2, RUNNING, true) == "illustrated/mother/run_south_3",
			"and going over to a run is on the same step")
	figure.cover(PushingFigure.RUN_CYCLE / 8.0, true)
	t.check(figure.parent_picture(2, RUNNING, true) == "illustrated/mother/run_south_4",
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
			figure.cover(speed * Tuning.WALK_SPEED / Engine.physics_ticks_per_second,
					speed == RUNNING)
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
	figure.cover(PushingFigure.WALK_CYCLE * 0.4, false)
	t.check(figure.frame() != 0 and figure.stroller_picture(0) != PushingFigure.stroller_region(0),
			"part of the way into a step")
	figure.restart()
	t.check(figure.frame() == 0 and figure.stroller_picture(0) == PushingFigure.stroller_region(0),
			"restarted, both are at their first picture")

## The stroller stands the way they face, the same to the left as to the right, and is the farther of
## the two only when they go up the screen: from the side too its place is a little up the screen.
func _test_the_stroller_stands_ahead_the_way_they_face(t: TestRunner) -> void:
	for sector in range(8):
		var place := PushingFigure.stroller_place(sector)
		# From the parent's place going level, which takes out how far up every way it stands; the camera
		# foreshortens the depth, so a diagonal's place is ahead on both axes, not at 45 degrees.
		var ahead := place - Vector2(0.0, PushingFigure.stroller_place(0).y)
		t.check(ahead.sign() == Vector2.from_angle(sector * PI / 4.0).round().sign(),
				"facing %d the stroller is ahead (%s)" % [sector * 45, place])
		t.check(place == PushingFigure.stroller_place(posmod(4 - sector, 8)) * Vector2(-1.0, 1.0),
				"and as far ahead as facing the other side")
		t.check(PushingFigure.is_stroller_farther(sector) == (sector in [5, 6, 7]),
				"facing %d it is drawn %s" % [sector * 45, "first" if sector in [5, 6, 7] else "last"])
