extends RefCounted
## `DoorOpening`: her street door's sequence at the start of a day. The door opens and stands open
## for the open beat with her not yet out, she steps out when it ends, and the door shuts behind her a
## close beat later, once. Watched through real physics frames on a door that records what it is told
## (`tests/fake_home_door.gd`), so what the sequence tells the door and what it says when are what the
## game sees; the door's own pictures are `tests/test_home_block.gd`'s.

const FakeHomeDoor := preload("res://tests/fake_home_door.gd")

func run(t: TestRunner) -> void:
	await _test_the_door_opens_she_steps_out_and_it_shuts_behind_her(t)
	await _test_stepping_out_now_ends_the_open_beat_and_the_door_still_shuts(t)
	await _test_a_sequence_that_has_ended_can_run_again(t)

func _opening(t: TestRunner, door: FakeHomeDoor) -> DoorOpening:
	var opening := DoorOpening.new()
	opening.name = "DoorOpening"
	t.add_child(opening)
	opening.use_the_door(door)
	return opening

func _door(t: TestRunner) -> FakeHomeDoor:
	var door := FakeHomeDoor.new()
	door.name = "HomeDoor"
	t.add_child(door)
	return door

func _ticks(seconds: float) -> int:
	return int(ceil(seconds * float(Engine.physics_ticks_per_second)))

func _test_the_door_opens_she_steps_out_and_it_shuts_behind_her(t: TestRunner) -> void:
	var door := _door(t)
	var opening := _opening(t, door)
	var out: Array[bool] = []
	var closed: Array[bool] = []
	opening.stepped_out.connect(func() -> void: out.append(door.stands_open()))
	opening.closed.connect(func() -> void: closed.append(true))
	t.check(not opening.is_holding() and door.swings().is_empty(), "nothing happens before it begins")
	opening.begin()
	t.check(door.stands_open() and opening.is_holding() and out.is_empty(),
			"it opens the door at once and holds, she not yet out")
	for _tick in _ticks(DoorOpening.OPEN_SECONDS * 0.5):
		await t.get_tree().physics_frame
	t.check(out.is_empty() and opening.is_holding(), "half-way through the open beat she is still in")
	t.check(opening.seconds_until_she_steps_out() > 0.0
			and opening.seconds_until_she_steps_out() < DoorOpening.OPEN_SECONDS,
			"and it says what is left of the beat (%.2f s)" % opening.seconds_until_she_steps_out())
	for _tick in _ticks(DoorOpening.OPEN_SECONDS * 0.5 + 0.1):
		await t.get_tree().physics_frame
	t.check(out == [true] and not opening.is_holding(),
			"when the beat is over she steps out once, the door still open")
	t.check(closed.is_empty() and opening.seconds_until_she_steps_out() == 0.0,
			"and the door has not shut yet")
	for _tick in _ticks(DoorOpening.CLOSE_SECONDS + 0.1):
		await t.get_tree().physics_frame
	t.check(closed.size() == 1 and door.swings() == ["open", "shut"] and not door.stands_open(),
			"the door shuts behind her a moment later, once (%s)" % [door.swings()])
	opening.free()
	door.free()

func _test_stepping_out_now_ends_the_open_beat_and_the_door_still_shuts(t: TestRunner) -> void:
	var door := _door(t)
	var opening := _opening(t, door)
	var out: Array[bool] = []
	var closed: Array[bool] = []
	opening.stepped_out.connect(func() -> void: out.append(door.stands_open()))
	opening.closed.connect(func() -> void: closed.append(true))
	opening.step_out_now()
	t.check(out.is_empty() and door.swings().is_empty(), "stepping out is nothing before it begins")
	opening.begin()
	opening.step_out_now()
	t.check(out == [true] and door.swings() == ["open"],
			"stepping out at once ends the beat with the door open")
	opening.step_out_now()
	t.check(out == [true], "and she steps out only once")
	for _tick in _ticks(DoorOpening.CLOSE_SECONDS + 0.1):
		await t.get_tree().physics_frame
	t.check(closed.size() == 1 and door.swings() == ["open", "shut"],
			"the door still shuts behind her, never left open (%s)" % [door.swings()])
	opening.free()
	door.free()

func _test_a_sequence_that_has_ended_can_run_again(t: TestRunner) -> void:
	var door := _door(t)
	var opening := _opening(t, door)
	var out: Array[bool] = []
	opening.stepped_out.connect(func() -> void: out.append(true))
	for _day in 2:
		opening.begin()
		for _tick in _ticks(DoorOpening.OPEN_SECONDS + DoorOpening.CLOSE_SECONDS + 0.2):
			await t.get_tree().physics_frame
	t.check(out.size() == 2 and door.swings() == ["open", "shut", "open", "shut"],
			"a second day's door opens and shuts as the first did (%s)" % [door.swings()])
	opening.free()
	door.free()
