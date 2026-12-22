extends RefCounted
## A pole of day 12's barrier (`CordonPole`): it falls from his hand and stands at its place.

const RecordingAtlas := preload("res://tests/recording_atlas.gd")
const PLACE := Vector2(100, 60)

func run(t: TestRunner) -> void:
	await _test_one_put_down_stands_from_the_start(t)
	_test_one_let_go_falls_to_its_place(t)
	await _test_the_frames_take_it_there(t)

static func _a_pole(t: TestRunner) -> CordonPole:
	var pole := CordonPole.new()
	pole.use_atlas(RecordingAtlas.new())
	pole.position = PLACE
	t.add_child(pole)
	return pole

func _test_one_put_down_stands_from_the_start(t: TestRunner) -> void:
	var pole := _a_pole(t)
	await t.get_tree().process_frame
	t.check(pole.fastening() == PLACE - Vector2(0, CordonPole.HOUSING),
			"it stands, with the tape's fastening over its foot")
	pole.free()

## Stepped by times the test chooses (`fall_on()`, the step each frame takes), with no frame passing between
## them: how long a frame takes is the machine's, and one may be longer than the whole fall.
func _test_one_let_go_falls_to_its_place(t: TestRunner) -> void:
	var pole := _a_pole(t)
	var hand := PLACE + Vector2(-14, -9)
	var landed := PLACE - Vector2(0, CordonPole.HOUSING)
	pole.fall_from(hand, 0.2)
	t.check(pole.fastening().is_equal_approx(hand - Vector2(0, CordonPole.HOUSING - CordonPole.GRIP)),
			"it sets off upright out of his hand")
	var last := pole.fastening()
	var back := 0
	var on_the_way := 0
	for _step in 30:
		pole.fall_on(0.02)
		var at := pole.fastening()
		back += 1 if at.x < last.x - 0.001 else 0
		on_the_way += 1 if at.x > hand.x + 0.5 and at.x < PLACE.x - 0.5 else 0
		last = at
	t.check(on_the_way >= 5 and back == 0, "it keeps his way forward, from his hand to its place "
			+ "(%d steps on the way, %d of them back)" % [on_the_way, back])
	t.check(pole.fastening() == landed, "and stands at its place")
	t.check(pole.position == PLACE, "which it sorts by all the way")
	pole.free()

## The frames take that step by themselves, however long each of them is.
func _test_the_frames_take_it_there(t: TestRunner) -> void:
	var pole := _a_pole(t)
	var landed := PLACE - Vector2(0, CordonPole.HOUSING)
	pole.fall_from(PLACE + Vector2(-14, -9), 0.2)
	var give_up_at := Time.get_ticks_msec() + 20000
	while pole.fastening() != landed and Time.get_ticks_msec() < give_up_at:
		await t.get_tree().process_frame
	t.check(pole.fastening() == landed, "and the frames take it to its place")
	pole.free()
