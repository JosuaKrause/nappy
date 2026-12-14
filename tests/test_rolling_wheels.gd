extends RefCounted
## The wheels with spokes that roll under a modelled vehicle (`RollingWheels`): which picture of the
## wheels a vehicle shows for the ground it has covered, the bob read on the same steps, and the
## number its redraw key carries. `tests/test_car_views.gd` holds what a car of the crowd draws of it.

## The slowest creep, a car in a turn, the patrol's pace, and the crowd's slowest and fastest.
const SPEEDS: Array[float] = [4.0, Tuning.CAR_TURN_SPEED, 74.0, Tuning.CAR_SPEED.x, Tuning.CAR_SPEED.y]

## A sector seen from the side, whose wheels show what is inside them.
const EAST := 0

func run(t: TestRunner) -> void:
	_test_the_wheels_roll_forward_at_every_speed(t)
	_test_the_steps_come_evenly(t)
	_test_driving_on_asks_for_one_drawing_a_step(t)
	_test_the_wheels_and_the_bob_join_up_where_the_ground_starts_over(t)
	_test_a_bob_that_settles_is_drawn_as_it_settles(t)
	_test_only_a_wheel_whose_inside_shows_has_steps(t)

static func _tick() -> float:
	return 1.0 / float(Engine.physics_ticks_per_second)

## Which of its pictures the wheel shows after `travelled` px, 0 as it starts.
static func _shown(travelled: float) -> int:
	var names: Array[String] = ["wheels", "wheels_1", "wheels_2"]
	return names.find(RollingWheels.picture("wheels", EAST, travelled))

## The ground covered after each tick of ten seconds at `speed`.
static func _road(speed: float) -> Array[float]:
	var road: Array[float] = []
	for i in roundi(10.0 / _tick()):
		road.append(float(i) * speed * _tick())
	return road

## **From one tick to the next a wheel stays or takes the next picture, and never the one before or
## two at once**: a spoke is then always nearest to where the one behind it stood, which is what reads
## as rolling forward.
func _test_the_wheels_roll_forward_at_every_speed(t: TestRunner) -> void:
	for speed in SPEEDS:
		var previous := 0
		var steps := 0
		var wrong := 0
		for travelled in _road(speed):
			var shown := _shown(travelled)
			if shown == (previous + 1) % RollingWheels.PICTURES:
				steps += 1
			elif shown != previous:
				wrong += 1
			previous = shown
		t.check(wrong == 0 and steps >= 3,
				"at %.0fpx/s the wheels take %d steps, every one of them forward (%d not)"
				% [speed, steps, wrong])

## **No limp**: at a steady speed the waits between two steps differ by one tick at the most.
func _test_the_steps_come_evenly(t: TestRunner) -> void:
	for speed in SPEEDS:
		var waits: Array[int] = []
		var previous := 0
		var since := -1
		for travelled in _road(speed):
			since += 1
			var shown := _shown(travelled)
			if shown != previous:
				waits.append(since)
				since = 0
			previous = shown
		waits.remove_at(0)
		t.check(not waits.is_empty() and waits.max() - waits.min() <= 1,
				"at %.0fpx/s the wheels step every %d to %d ticks"
				% [speed, waits.min(), waits.max()])

## At a steady speed the key moves where the wheels take a step and nowhere else, and the bob with it.
func _test_driving_on_asks_for_one_drawing_a_step(t: TestRunner) -> void:
	for speed in SPEEDS:
		var apart := 0
		var held := 0
		var road := _road(speed)
		for i in range(1, road.size()):
			var stepped := _shown(road[i]) != _shown(road[i - 1])
			var asked := RollingWheels.drawing(road[i]) != RollingWheels.drawing(road[i - 1])
			apart += 1 if asked != stepped else 0
			if not stepped and RollingWheels.lift(road[i]) != RollingWheels.lift(road[i - 1]):
				held += 1
		t.check(apart == 0, "at %.0fpx/s a drawing is owed exactly where the wheels step (%d apart)"
				% [speed, apart])
		t.check(held == 0, "and the body never moves between two of them (%d times)" % held)

## A caller wraps the ground it has covered at `RollingWheels.CYCLE`: the wheels, the bob and the key
## are there what they were at the start, and the last step before it goes on to the first.
func _test_the_wheels_and_the_bob_join_up_where_the_ground_starts_over(t: TestRunner) -> void:
	var different := 0
	for i in roundi(RollingWheels.CYCLE):
		var on := float(i) + 0.5
		var again := on + RollingWheels.CYCLE
		if _shown(on) != _shown(again) or RollingWheels.drawing(on) != RollingWheels.drawing(again) \
				or not is_equal_approx(RollingWheels.lift(on), RollingWheels.lift(again)):
			different += 1
	t.check(different == 0, "every pixel of the cycle is the same a cycle later (%d are not)" % different)
	t.check(_shown(RollingWheels.CYCLE - 0.5) == RollingWheels.PICTURES - 1 and _shown(0.0) == 0,
			"and the wheels step from the last picture to the first where it starts over")

## **Between two steps the key still moves as the bob fades**, which is how a car that brakes settles:
## two heights under one key are never as much as a quarter of a pixel and a half apart.
func _test_a_bob_that_settles_is_drawn_as_it_settles(t: TestRunner) -> void:
	var top := WheelBob.WAVELENGTH * 0.5
	var drawn := RollingWheels.lift(top, 1.0)
	var key := RollingWheels.drawing(top, 1.0)
	var furthest := 0.0
	var drawings := 0
	for i in range(100, -1, -1):
		var amplitude := float(i) / 100.0
		if RollingWheels.drawing(top, amplitude) != key:
			key = RollingWheels.drawing(top, amplitude)
			drawn = RollingWheels.lift(top, amplitude)
			drawings += 1
		furthest = maxf(furthest, absf(RollingWheels.lift(top, amplitude) - drawn))
	t.check(drawings > 1 and furthest < 1.5 / RollingWheels.SETTLING_STEPS_PER_PX,
			"a bob that fades on one spot is drawn %d times, %.3fpx behind at the most"
			% [drawings, furthest])
	t.check(RollingWheels.lift(top, 0.0) == 0.0, "and ends on the wheels")

## From the front and from behind nothing of a wheel's inside shows, so those views name one picture
## all the way round; every other view names each of them.
func _test_only_a_wheel_whose_inside_shows_has_steps(t: TestRunner) -> void:
	for sector in range(8):
		var named := {}
		for step in RollingWheels.PICTURES:
			named[RollingWheels.picture("wheels", sector, float(step) * RollingWheels.STEP)] = true
		var from_an_end := absf(Vector2.from_angle(deg_to_rad(sector * 45.0)).x) < 0.1
		t.check(named.size() == (1 if from_an_end else RollingWheels.PICTURES),
				"sector %d shows %d picture(s) of its wheels" % [sector, named.size()])
