extends RefCounted
## `MorningFadeClock` and `MorningFade`, the morning fade from the title to the park: the clock's
## phases, their order and the cover each shows, read by stepping the clock itself (a pure counter of
## the seconds it is handed, so there is nothing to mock), and the layer that draws it, watched on
## real frames beside a real `OpeningShot` (a hand-laid line, a camera standing for hers, a door that
## records what it is told) because the layer's two jobs are reading that clock and ending when the
## shot's skip hands the view back.

const FakeHomeDoor := preload("res://tests/fake_home_door.gd")

## A step small enough to see every frame of a phase: a sixtieth of a second.
const STEP := 1.0 / 60.0

func run(t: TestRunner) -> void:
	_test_the_fade_goes_to_black_then_comes_up_through_morning_colours_to_normal(t)
	_test_a_skip_lands_on_the_normal_picture_and_none_is_asked_of_the_black(t)
	await _test_the_layer_lifts_the_black_under_a_shot_and_goes_with_its_skip(t)
	await _test_the_layer_runs_its_whole_length_unskipped(t)

## **The phases and their order, and what the cover is across them.** Stepped a frame at a time from
## the start: the title is covered more with every step until it is black, and the one step that
## reaches black says so, once; then the park comes up, the cover falling with every step to nothing
## and its colour going from black to the morning colour and holding it; and the clock is done on
## the last. A cover that never reached black, that was warm before it, that tinted the picture at
## the end or that fell in a different order fails one of these.
func _test_the_fade_goes_to_black_then_comes_up_through_morning_colours_to_normal(
		t: TestRunner) -> void:
	var clock := MorningFadeClock.new()
	var phases: Array[MorningFadeClock.Phase] = [clock.phase()]
	var blacks := 0
	var covers: Array[Color] = [clock.cover()]
	var at_black := -1
	for step in ceili((MorningFadeClock.OUT_SECONDS + MorningFadeClock.IN_SECONDS) / STEP) + 4:
		if clock.advance(STEP):
			blacks += 1
			at_black = covers.size()
		if clock.phase() != phases.back():
			phases.append(clock.phase())
		covers.append(clock.cover())
	t.check(phases == [MorningFadeClock.Phase.OUT, MorningFadeClock.Phase.IN, MorningFadeClock.Phase.DONE],
			"the phases run out, in, done and in that order (%s)" % [phases])
	t.check(blacks == 1 and at_black > 0, "black is reached once (%d times)" % blacks)
	if at_black <= 0:
		return
	var darkening := true
	for i in range(1, at_black + 1):
		darkening = darkening and covers[i].a >= covers[i - 1].a and covers[i].r == 0.0
	t.check(darkening and covers[0].a == 0.0 and covers[1].a > 0.0 and covers[at_black / 2].a < 1.0 and is_equal_approx(covers[at_black].a, 1.0),
			"the title is covered more with every step, in black, until the cover is whole")
	var lifting := true
	var warm_seen := false
	for i in range(at_black + 1, covers.size()):
		lifting = lifting and covers[i].a < covers[i - 1].a
		warm_seen = warm_seen or covers[i].is_equal_approx(Color(MorningFadeClock.MORNING, covers[i].a))
		if covers[i].a <= 0.0:
			break
	t.check(lifting, "the park comes up with every step, the cover falling")
	t.check(warm_seen, "through the morning colour, not only from black to clear")
	t.check(covers[covers.size() - 1].a == 0.0 and clock.phase() == MorningFadeClock.Phase.DONE,
			"and the end is the normal picture with no cover at all (%.3f)"
			% covers[covers.size() - 1].a)
	var seconds_in := float(covers.size() - 1 - at_black) * STEP
	t.check(absf(seconds_in - MorningFadeClock.IN_SECONDS) < 0.1 + 3.0 * STEP,
			"the park takes about its length to come up from black (%.2f s)" % seconds_in)

## **A skip lands on the normal picture at any point of the park's coming up**, the cover gone at
## once and the clock done; a skip before black does nothing, since there is no park to land on, and
## the fade still reaches black after it.
func _test_a_skip_lands_on_the_normal_picture_and_none_is_asked_of_the_black(
		t: TestRunner) -> void:
	var fractions: Array[float] = [0.0, 0.25, 0.6, 0.95]
	for fraction in fractions:
		var clock := MorningFadeClock.new()
		clock.advance(MorningFadeClock.OUT_SECONDS)
		clock.advance(MorningFadeClock.IN_SECONDS * fraction)
		clock.skip()
		t.check(clock.phase() == MorningFadeClock.Phase.DONE and clock.cover().a == 0.0,
				"a skip %.0f%% into the park's coming up lands on the normal picture"
				% (fraction * 100.0))
	var early := MorningFadeClock.new()
	early.advance(MorningFadeClock.OUT_SECONDS * 0.5)
	early.skip()
	t.check(early.phase() == MorningFadeClock.Phase.OUT and early.cover().a > 0.0,
			"a skip before black changes nothing")
	t.check(early.advance(MorningFadeClock.OUT_SECONDS), "and black is still reached after it")

func _her_camera(t: TestRunner) -> Camera2D:
	var camera := Camera2D.new()
	camera.name = "HerCamera"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.zoom = Vector2(2.0, 2.0)
	t.add_child(camera)
	camera.global_position = Vector2(900.0, 900.0)
	camera.make_current()
	camera.reset_physics_interpolation()
	return camera

func _cover(fade: MorningFade) -> ColorRect:
	return fade.get_node("Cover") as ColorRect

## **The layer, on real frames**: it starts black-bound and covers the title; once black is
## reached it announces it once, and the shot is begun at that moment (as `Main` does) with the
## fade watching it; a key press that skips the shot then lands on the normal picture in the same
## call, and the layer is freed with the frame.
func _test_the_layer_lifts_the_black_under_a_shot_and_goes_with_its_skip(t: TestRunner) -> void:
	var hers := _her_camera(t)
	var shot := OpeningShot.new()
	shot.name = "OpeningShot"
	t.add_child(shot)
	var door := FakeHomeDoor.new()
	door.name = "HomeDoor"
	t.add_child(door)
	var fade := MorningFade.new(MorningFadeClock.new())
	t.add_child(fade)
	var blacks: Array[float] = []
	fade.went_black.connect(func() -> void:
		blacks.append(_cover(fade).color.a)
		var line: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(600.0, 0.0)]
		shot.begin(hers, line, door)
		fade.watch(shot))
	var give_up_at := Time.get_ticks_msec() + 5000
	while blacks.is_empty() and Time.get_ticks_msec() < give_up_at:
		await t.get_tree().process_frame
	t.check(blacks.size() == 1 and blacks[0] >= 0.95 and shot.is_running(),
			"the shot begins under a whole cover (%s)" % [blacks])
	var lifted_at := Time.get_ticks_msec() + 200
	while Time.get_ticks_msec() < lifted_at:
		await t.get_tree().process_frame
	t.check(is_instance_valid(fade) and _cover(fade).color.a < blacks[0] and blacks.size() == 1,
			"the park comes up from there and black is announced once")
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	t.get_viewport().push_input(key)
	t.check(not shot.is_running() and _cover(fade).color.a == 0.0,
			"a press that skips the shot lands on the normal picture in the same call")
	await t.get_tree().process_frame
	t.check(not is_instance_valid(fade), "and the layer is freed")
	for node: Node in [shot, door, hers]:
		node.free()

## An unskipped fade runs its two phases in real time and frees itself, the cover gone at the end.
func _test_the_layer_runs_its_whole_length_unskipped(t: TestRunner) -> void:
	var fade := MorningFade.new(MorningFadeClock.new())
	t.add_child(fade)
	var most := 0.0
	var give_up_at := Time.get_ticks_msec() + 8000
	while is_instance_valid(fade) and Time.get_ticks_msec() < give_up_at:
		most = maxf(most, _cover(fade).color.a)
		await t.get_tree().process_frame
	t.check(not is_instance_valid(fade) and most >= 0.95,
			"an unskipped fade goes to black and then ends, freeing itself (%.2f at most)" % most)
