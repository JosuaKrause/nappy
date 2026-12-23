extends RefCounted
## `DoorOpening`: her street door's sequence at the start of a day. The door opens and stands open
## for the open beat with her not yet out; she steps out at its end with it still open in the first
## picture she is in, and it is shut in the very next, once. Watched through real physics frames on a door that records what it is told
## (`tests/fake_home_door.gd`), so what the sequence tells the door and what it says when are what the
## game sees; the door's own pictures are `tests/test_home_block.gd`'s.

const FakeHomeDoor := preload("res://tests/fake_home_door.gd")

## What each picture would show, read after everything else in a process frame has run, which is what
## the frame's drawing then shows: whether she has been told to step out, whether the door stands
## open, and how many physics ticks had run.
class Pictures extends Node:
	var _door: FakeHomeDoor
	var _out := false
	var _seen: Array[Array] = []

	func _init(door: FakeHomeDoor, opening: DoorOpening) -> void:
		_door = door
		process_priority = 1000
		opening.stepped_out.connect(func() -> void: _out = true)

	func _process(_delta: float) -> void:
		_seen.append([_out, _door.stands_open(), Engine.get_physics_frames()])

	## Every picture so far, as `[she is out, the door is open, physics ticks run]`.
	func seen() -> Array[Array]:
		return _seen

func run(t: TestRunner) -> void:
	await _test_the_door_opens_she_steps_out_and_it_shuts_behind_her(t)
	await _test_it_is_open_in_her_first_picture_and_shut_in_the_next_at_any_rate(t)
	await _test_stepping_out_now_ends_the_open_beat_and_the_door_still_shuts(t)
	await _test_a_pause_that_opens_as_she_steps_out_leaves_the_door_to_shut(t)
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
	# What stood at the door each time she was told to step out: true if it stood open.
	var out: Array[bool] = []
	opening.stepped_out.connect(func() -> void: out.append(door.stands_open()))
	t.check(not opening.is_holding() and door.swings().is_empty(), "nothing happens before it begins")
	opening.begin()
	t.check(door.stands_open() and opening.is_holding() and out.is_empty(),
			"it opens the door at once and holds, she not yet out")
	for _tick in _ticks(DoorOpening.OPEN_SECONDS * 0.5):
		await t.get_tree().physics_frame
	t.check(out.is_empty() and opening.is_holding() and door.stands_open(),
			"half-way through the open beat she is still in and the door open")
	t.check(opening.seconds_until_she_steps_out() > 0.0
			and opening.seconds_until_she_steps_out() < DoorOpening.OPEN_SECONDS,
			"and it says what is left of the beat (%.2f s)" % opening.seconds_until_she_steps_out())
	for _tick in _ticks(DoorOpening.OPEN_SECONDS * 0.5 + 0.1):
		await t.get_tree().physics_frame
	t.check(out == [true] and not opening.is_holding(),
			"when the beat is over she steps out once, the door still open")
	t.check(opening.seconds_until_she_steps_out() == 0.0, "and nothing is left of the beat")
	for _frame in 3:
		await t.get_tree().process_frame
	t.check(door.swings() == ["open", "shut"] and not door.stands_open(),
			"the door shuts behind her, once (%s)" % [door.swings()])
	opening.free()
	door.free()

## **Read picture by picture, at the game's 30 ticks a second and at 60, with a frame rate far above
## the ticks and one far below them**, stepping out at the beat's end, which falls on a tick, or
## between two ticks, as a press does: the door stands open in the first picture she is out in and is
## shut in the very next and every one after.
func _test_it_is_open_in_her_first_picture_and_shut_in_the_next_at_any_rate(t: TestRunner) -> void:
	var ticks := Engine.physics_ticks_per_second
	var fps := Engine.max_fps
	for rate: int in [30, 60]:
		# Pictures a second: many to a tick, then several ticks to a picture.
		for frames: int in [240, 8]:
			for between_ticks: bool in [false, true]:
				Engine.physics_ticks_per_second = rate
				Engine.max_fps = frames
				var door := _door(t)
				var opening := _opening(t, door)
				var pictures := Pictures.new(door, opening)
				t.add_child(pictures)
				opening.begin()
				if between_ticks:
					await t.get_tree().process_frame
					await t.get_tree().process_frame
					opening.step_out_now()
				var limit := 600
				while _first_out(pictures.seen()) < 0 and limit > 0:
					limit -= 1
					await t.get_tree().process_frame
				for _frame in 4:
					await t.get_tree().process_frame
				var seen := pictures.seen()
				var first := _first_out(seen)
				var told := "(%d ticks, %d pictures a second, stepping out %s)" % [rate, frames,
						"between ticks" if between_ticks else "at the beat's end"]
				t.check(first >= 0 and first + 2 < seen.size() and seen[first][1],
						"the door stands open in the first picture she is in %s" % told)
				t.check(first >= 0 and seen.slice(first + 1).all(
						func(picture: Array) -> bool: return not picture[1]),
						"and is shut in the very next and after %s" % told)
				if frames < rate and not between_ticks:
					t.check(first > 0 and (seen[first][2] as int) - (seen[first - 1][2] as int) > 1,
							"and a picture there covers more than one tick, or this checks nothing %s" % told)
				pictures.free()
				opening.free()
				door.free()
	Engine.physics_ticks_per_second = ticks
	Engine.max_fps = fps

## The index of the first picture she is out in; -1 before there is one.
func _first_out(seen: Array[Array]) -> int:
	for i in seen.size():
		if seen[i][0]:
			return i
	return -1

func _test_stepping_out_now_ends_the_open_beat_and_the_door_still_shuts(t: TestRunner) -> void:
	var door := _door(t)
	var opening := _opening(t, door)
	var out: Array[bool] = []
	opening.stepped_out.connect(func() -> void: out.append(door.stands_open()))
	opening.step_out_now()
	t.check(out.is_empty() and door.swings().is_empty(), "stepping out is nothing before it begins")
	opening.begin()
	opening.step_out_now()
	t.check(out == [true] and door.swings() == ["open"],
			"stepping out at once ends the beat with the door open (%s)" % [door.swings()])
	opening.step_out_now()
	for _tick in _ticks(DoorOpening.OPEN_SECONDS + 0.1):
		await t.get_tree().physics_frame
	t.check(out == [true] and door.swings() == ["open", "shut"],
			"she steps out only once, and the door still shuts behind her (%s)" % [door.swings()])
	opening.free()
	door.free()

## **A pause that opens as she steps out does not hold the door open**: processing while the tree is
## paused, as `Main` runs it, the sequence shuts the door with the next picture all the same.
func _test_a_pause_that_opens_as_she_steps_out_leaves_the_door_to_shut(t: TestRunner) -> void:
	var door := _door(t)
	var opening := _opening(t, door)
	opening.process_mode = Node.PROCESS_MODE_ALWAYS
	var pictures := Pictures.new(door, opening)
	pictures.process_mode = Node.PROCESS_MODE_ALWAYS
	t.add_child(pictures)
	opening.stepped_out.connect(func() -> void: t.get_tree().paused = true)
	opening.begin()
	await t.get_tree().process_frame
	opening.step_out_now()
	for _frame in 4:
		await t.get_tree().process_frame
	var paused := t.get_tree().paused
	t.get_tree().paused = false
	var seen := pictures.seen()
	var first := _first_out(seen)
	t.check(paused and first >= 0 and first + 2 < seen.size() and seen[first][1],
			"with a pause opening as she steps out the door stands open in her first picture")
	t.check(first >= 0 and seen.slice(first + 1).all(
			func(picture: Array) -> bool: return not picture[1]),
			"and is shut in the very next and after, the tree still paused")
	pictures.free()
	opening.free()
	door.free()

func _test_a_sequence_that_has_ended_can_run_again(t: TestRunner) -> void:
	var door := _door(t)
	var opening := _opening(t, door)
	var out: Array[bool] = []
	opening.stepped_out.connect(func() -> void: out.append(true))
	for _day in 2:
		opening.begin()
		for _tick in _ticks(DoorOpening.OPEN_SECONDS + 0.2):
			await t.get_tree().physics_frame
	t.check(out.size() == 2 and door.swings() == ["open", "shut", "open", "shut"],
			"a second day's door opens and shuts as the first did (%s)" % [door.swings()])
	opening.free()
	door.free()
