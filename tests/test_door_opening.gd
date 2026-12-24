extends RefCounted
## `DoorOpening`: her street door's sequence at the start of a day. The door opens and stands open
## for the open beat with her still inside; at its end she sets off, the door stands open until she is through it
## and is shut in the very next picture, once; and the day may begin when she is where it does. Watched through real physics frames on a
## door that records what it is told (`tests/fake_home_door.gd`) and a walk that walks nobody
## (`tests/fake_door_step_out.gd`), so what the sequence tells the two and what it says when are what the
## game sees; the door's own pictures are `tests/test_home_block.gd`'s, the walk `tests/test_door_step_out.gd`'s.

const FakeHomeDoor := preload("res://tests/fake_home_door.gd")
const FakeDoorStepOut := preload("res://tests/fake_door_step_out.gd")

## What each picture would show, read after everything else in a process frame has run, which is what
## the frame's drawing then shows: whether she has come through, whether the door stands
## open, and how many physics ticks had run.
class Pictures extends Node:
	var _door: FakeHomeDoor
	var _out := false
	var _seen: Array[Array] = []

	func _init(door: FakeHomeDoor, walk: DoorStepOut) -> void:
		_door = door
		process_priority = 1000
		walk.came_through.connect(func() -> void: _out = true)

	func _process(_delta: float) -> void:
		_seen.append([_out, _door.stands_open(), Engine.get_physics_frames()])

	## Every picture so far, as `[she is through, the door is open, physics ticks run]`.
	func seen() -> Array[Array]:
		return _seen

## A door, a walk and the sequence that runs the two.
class Rig:
	var door := FakeHomeDoor.new()
	var walk := FakeDoorStepOut.new()
	var opening := DoorOpening.new()
	## What stood at the door each time the day could begin: true if it stood open.
	var out: Array[bool] = []

	func _init(t: TestRunner) -> void:
		door.name = "HomeDoor"
		walk.name = "DoorStepOut"
		opening.name = "DoorOpening"
		for node: Node in [door, walk, opening]:
			t.add_child(node)
		opening.use_the_door(door)
		opening.use_the_walk(walk)
		opening.stepped_out.connect(func() -> void: out.append(door.stands_open()))

	func free_all() -> void:
		for node: Node in [opening, walk, door]:
			node.free()

func run(t: TestRunner) -> void:
	await _test_the_door_opens_she_comes_out_and_it_shuts_behind_her(t)
	await _test_it_is_open_as_she_comes_through_and_shut_in_the_next_picture_at_any_rate(t)
	await _test_stepping_out_now_ends_the_sequence_and_the_door_still_shuts(t)
	await _test_a_pause_that_opens_as_she_steps_out_leaves_the_door_to_shut(t)
	await _test_a_sequence_that_has_ended_can_run_again(t)

func _ticks(seconds: float) -> int:
	return int(ceil(seconds * float(Engine.physics_ticks_per_second)))

func _test_the_door_opens_she_comes_out_and_it_shuts_behind_her(t: TestRunner) -> void:
	var rig := Rig.new(t)
	t.check(not rig.opening.is_holding() and rig.door.swings().is_empty(), "nothing happens before it begins")
	var whole := rig.opening.takes()
	rig.opening.begin()
	t.check(rig.door.stands_open() and rig.opening.is_holding() and rig.walk.told().is_empty(),
			"it opens the door at once and holds, she still inside")
	t.check(is_equal_approx(rig.opening.seconds_until_she_steps_out(), whole),
			"and says the whole of it is still to come (%.2f of %.2f s)" % [rig.opening.seconds_until_she_steps_out(), whole])
	for _tick in _ticks(DoorOpening.OPEN_SECONDS * 0.5):
		await t.get_tree().physics_frame
	t.check(rig.walk.told().is_empty() and rig.door.stands_open(),
			"half-way through the open beat she has not set off and the door is open")
	var left := rig.opening.seconds_until_she_steps_out()
	t.check(left > FakeDoorStepOut.TAKES and left < whole, "and it says what is left of the beat and her walk (%.2f s)" % left)
	for _tick in _ticks(DoorOpening.OPEN_SECONDS * 0.5 + 0.1):
		await t.get_tree().physics_frame
	t.check(rig.walk.told() == ["set off"] and rig.door.stands_open() and rig.out.is_empty() and rig.opening.is_holding(),
			"when the beat is over she sets off once, the door open and the day still held")
	rig.walk.come_through()
	for _frame in 3:
		await t.get_tree().process_frame
	t.check(rig.door.swings() == ["open", "shut"] and rig.out.is_empty(),
			"the door shuts behind her once she is through it, and the day waits on (%s)" % [rig.door.swings()])
	rig.walk.be_there()
	t.check(rig.out.size() == 1 and not rig.opening.is_holding() and rig.opening.seconds_until_she_steps_out() == 0.0,
			"and the day may begin when she is where it does")
	rig.free_all()

## **Read picture by picture, at the game's 30 ticks a second and at 60, with a frame rate far above
## the ticks and one far below them**, she coming through on a tick, as she does walking, or
## between two ticks, as a press puts her there: the door stands open in the picture of the frame she comes
## through in and is shut in the very next and every one after.
func _test_it_is_open_as_she_comes_through_and_shut_in_the_next_picture_at_any_rate(t: TestRunner) -> void:
	var ticks := Engine.physics_ticks_per_second
	var fps := Engine.max_fps
	for rate: int in [30, 60]:
		# Pictures a second: many to a tick, then several ticks to a picture.
		for frames: int in [240, 8]:
			for between_ticks: bool in [false, true]:
				Engine.physics_ticks_per_second = rate
				Engine.max_fps = frames
				var rig := Rig.new(t)
				var pictures := Pictures.new(rig.door, rig.walk)
				t.add_child(pictures)
				rig.opening.begin()
				await t.get_tree().process_frame
				await t.get_tree().process_frame
				if between_ticks:
					rig.opening.step_out_now()
				else:
					await t.get_tree().physics_frame
					rig.walk.come_through()
				for _frame in 4:
					await t.get_tree().process_frame
				var seen := pictures.seen()
				var first := _first_out(seen)
				var told := "(%d ticks, %d pictures a second, coming through %s)" % [rate, frames,
						"between ticks" if between_ticks else "on a tick"]
				t.check(first >= 0 and first + 2 < seen.size() and seen[first][1],
						"the door stands open in the picture she comes through in %s" % told)
				t.check(first >= 0 and seen.slice(first + 1).all(
						func(picture: Array) -> bool: return not picture[1]),
						"and is shut in the very next and after %s" % told)
				if frames < rate and not between_ticks:
					t.check(first > 0 and (seen[first][2] as int) - (seen[first - 1][2] as int) > 1,
							"and a picture there covers more than one tick, or this checks nothing %s" % told)
				pictures.free()
				rig.free_all()
	Engine.physics_ticks_per_second = ticks
	Engine.max_fps = fps

## The index of the first picture she is through in; -1 before there is one.
func _first_out(seen: Array[Array]) -> int:
	for i in seen.size():
		if seen[i][0]:
			return i
	return -1

func _test_stepping_out_now_ends_the_sequence_and_the_door_still_shuts(t: TestRunner) -> void:
	var rig := Rig.new(t)
	rig.opening.step_out_now()
	t.check(rig.out.is_empty() and rig.door.swings().is_empty() and rig.walk.told().is_empty(),
			"stepping out is nothing before it begins")
	rig.opening.begin()
	rig.opening.step_out_now()
	t.check(rig.out == [true] and rig.door.swings() == ["open"] and rig.walk.told() == ["arrive"],
			"stepping out at once has her there in the same call, the door open (%s)" % [rig.door.swings()])
	rig.opening.step_out_now()
	for _tick in _ticks(DoorOpening.OPEN_SECONDS + 0.1):
		await t.get_tree().physics_frame
	t.check(rig.out.size() == 1 and rig.walk.told() == ["arrive"] and rig.door.swings() == ["open", "shut"],
			"she steps out only once, and the door still shuts behind her (%s)" % [rig.door.swings()])
	rig.free_all()

## **A pause that opens as she steps out does not hold the door open**: processing while the tree is
## paused, as `Main` runs it, the sequence shuts the door with the next picture all the same.
func _test_a_pause_that_opens_as_she_steps_out_leaves_the_door_to_shut(t: TestRunner) -> void:
	var rig := Rig.new(t)
	rig.opening.process_mode = Node.PROCESS_MODE_ALWAYS
	var pictures := Pictures.new(rig.door, rig.walk)
	pictures.process_mode = Node.PROCESS_MODE_ALWAYS
	t.add_child(pictures)
	rig.opening.stepped_out.connect(func() -> void: t.get_tree().paused = true)
	rig.opening.begin()
	await t.get_tree().process_frame
	rig.opening.step_out_now()
	for _frame in 4:
		await t.get_tree().process_frame
	var paused := t.get_tree().paused
	t.get_tree().paused = false
	var seen := pictures.seen()
	var first := _first_out(seen)
	t.check(paused and first >= 0 and first + 2 < seen.size() and seen[first][1],
			"with a pause opening as she steps out the door stands open in that picture")
	t.check(first >= 0 and seen.slice(first + 1).all(
			func(picture: Array) -> bool: return not picture[1]),
			"and is shut in the very next and after, the tree still paused")
	pictures.free()
	rig.free_all()

func _test_a_sequence_that_has_ended_can_run_again(t: TestRunner) -> void:
	var rig := Rig.new(t)
	for _day in 2:
		rig.opening.begin()
		for _tick in _ticks(DoorOpening.OPEN_SECONDS + 0.1):
			await t.get_tree().physics_frame
		rig.walk.come_through()
		rig.walk.be_there()
		for _frame in 3:
			await t.get_tree().process_frame
	t.check(rig.out.size() == 2 and rig.walk.told() == ["set off", "set off"]
			and rig.door.swings() == ["open", "shut", "open", "shut"],
			"a second day's door opens and shuts as the first did (%s)" % [rig.door.swings()])
	rig.free_all()
