extends RefCounted
## `MorningFade`, the layer that draws the morning fade from the title to the park, against a fake
## clock that answers from a script of frames (`tests/fake_morning_fade_clock.gd`) and a fake shot that
## ends when told (`tests/fake_opening_shot.gd`): that it shows what its clock says on real frames,
## announces black once, ends with its clock, and ends at once, on the normal picture, when the shot
## it watches hands the view back. The timing is `test_morning_fade_clock.gd`'s and the shot's skip
## `test_opening_shot.gd`'s; that `main` hands the layer its shot is `test_main.gd`'s.

const FakeClock := preload("res://tests/fake_morning_fade_clock.gd")
const FakeShot := preload("res://tests/fake_opening_shot.gd")

func run(t: TestRunner) -> void:
	await _test_the_layer_shows_its_clock_announces_black_once_and_frees_itself_when_done(t)
	await _test_the_layer_ends_on_the_normal_picture_when_the_shot_is_cut(t)

func _cover(fade: MorningFade) -> ColorRect:
	return fade.get_node("Cover") as ColorRect

## **The layer draws what its clock says**: the out phase's cover at first, black announced once
## with the in phase's cover showing from then, and when the clock is done the layer's cover is
## clear and the layer is freed.
func _test_the_layer_shows_its_clock_announces_black_once_and_frees_itself_when_done(
		t: TestRunner) -> void:
	var fade := MorningFade.new(FakeClock.new(3, 6))
	t.add_child(fade)
	t.check(_cover(fade).color == FakeClock.OUT_COVER, "the layer starts on the out phase's cover")
	var blacks: Array[Color] = []
	fade.went_black.connect(func() -> void: blacks.append(_cover(fade).color))
	var covers: Array[Color] = []
	var give_up_at := Time.get_ticks_msec() + 5000
	while is_instance_valid(fade) and Time.get_ticks_msec() < give_up_at:
		covers.append(_cover(fade).color)
		await t.get_tree().process_frame
	t.check(blacks == [FakeClock.IN_COVER], "black is announced once, with the in cover showing (%s)" % [blacks])
	t.check(covers.has(FakeClock.OUT_COVER) and covers.has(FakeClock.IN_COVER),
			"both phases' covers were shown")
	t.check(not is_instance_valid(fade), "the layer frees itself when its clock is done")

## **A shot that is cut short lands the layer on the normal picture in the same call**, the clock told to
## skip and the cover clear before the next frame, and the layer is freed with that frame.
func _test_the_layer_ends_on_the_normal_picture_when_the_shot_is_cut(t: TestRunner) -> void:
	var clock := FakeClock.new(1, 1000000)
	var fade := MorningFade.new(clock)
	t.add_child(fade)
	var shot := FakeShot.new()
	shot.name = "FakeShot"
	fade.watch(shot)
	var give_up_at := Time.get_ticks_msec() + 5000
	while clock.phase() == MorningFadeClock.Phase.OUT and Time.get_ticks_msec() < give_up_at:
		await t.get_tree().process_frame
	t.check(clock.phase() == MorningFadeClock.Phase.IN and _cover(fade).color.a > 0.0,
			"the fade is in its rise with a cover over the view")
	shot.cut()
	t.check(clock.skips() == 1 and _cover(fade).color.a == 0.0,
			"the cut skips the clock and clears the cover in the same call")
	await t.get_tree().process_frame
	t.check(not is_instance_valid(fade), "and the layer is freed")
	shot.free()
