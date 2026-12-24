extends RefCounted
## `DoorOpening`: her street door's sequence at the start of a day. The door opens and stands open
## for the open beat with her still inside; at its end she sets off, and once she is through the wall the door is
## shut a short moment after the first picture in which she is drawn clear of the doorway, once, whether that comes
## before the day may begin or after; and the day may begin when she is where it does. Watched through real physics frames on a
## door that records what it is told (`tests/fake_home_door.gd`), a walk that walks nobody
## (`tests/fake_door_step_out.gd`) and a stand-in for her that says it is drawn over the door or not
## (`tests/fake_stroller.gd`), so what the sequence tells them and what it says when are what the
## game sees; the door's own pictures are `tests/test_home_block.gd`'s, the walk `tests/test_door_step_out.gd`'s,
## what she is drawn over `tests/test_stroller.gd`'s.

const FakeHomeDoor := preload("res://tests/fake_home_door.gd")
const FakeDoorStepOut := preload("res://tests/fake_door_step_out.gd")

## What each picture would show, read after everything else in a process frame has run, which is what
## the frame's drawing then shows: whether she is drawn clear of the doorway, whether the door stands
## open, how many physics ticks had run, and the seconds of the frames so far.
class Pictures extends Node:
	var _door: FakeHomeDoor
	var _clear := false
	var _seconds := 0.0
	var _seen: Array[Array] = []

	func _init(door: FakeHomeDoor) -> void:
		_door = door
		process_priority = 1000

	func clear() -> void:
		_clear = true

	func _process(delta: float) -> void:
		_seconds += delta
		_seen.append([_clear, _door.stands_open(), Engine.get_physics_frames(), _seconds, delta])

	## Every picture so far, as `[she is drawn clear, the door is open, physics ticks run, seconds so far, the
	## seconds this one took]`.
	func seen() -> Array[Array]:
		return _seen

## A door, a walk, her and the sequence that runs them.
class Rig:
	var door := FakeHomeDoor.new()
	var walk := FakeDoorStepOut.new()
	var her := FakeStroller.new()
	var opening := DoorOpening.new()
	## What stood at the door each time the day could begin: true if it stood open.
	var out: Array[bool] = []

	func _init(t: TestRunner) -> void:
		door.name = "HomeDoor"
		walk.name = "DoorStepOut"
		opening.name = "DoorOpening"
		# Out of the tree: she is only asked what she is drawn over, and is drawn over the door until told otherwise.
		her.say_drawn_over(true)
		for node: Node in [door, walk, opening]:
			t.add_child(node)
		opening.use_the_door(door)
		opening.use_the_walk(walk)
		opening.use_her(her)
		opening.stepped_out.connect(func() -> void: out.append(door.stands_open()))

	func free_all() -> void:
		for node: Node in [opening, walk, door, her]:
			node.free()

func run(t: TestRunner) -> void:
	await _test_the_door_opens_she_comes_out_and_it_shuts_behind_her(t)
	await _test_it_shuts_a_moment_after_the_first_picture_she_is_drawn_clear_in_at_any_rate(t)
	await _test_she_still_before_the_door_has_it_stand_open_after_the_day_may_begin(t)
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
	t.check(rig.door.swings() == ["open"] and rig.out.is_empty(),
			"through the wall and still drawn over the doorway, she has it stand open (%s)" % [rig.door.swings()])
	t.check(rig.her.asked_about() == rig.door.doorway(), "it is the doorway she is asked about")
	rig.her.say_drawn_over(false)
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	rig.her.say_drawn_over(true)
	await _wait_past_the_empty_moment(t)
	t.check(rig.door.swings() == ["open"],
			"back over the doorway before the moment is out, she keeps it open (%s)" % [rig.door.swings()])
	rig.her.say_drawn_over(false)
	await _wait_past_the_empty_moment(t)
	t.check(rig.door.swings() == ["open", "shut"] and rig.out.is_empty(),
			"drawn clear of it, the door shuts behind her, and the day waits on (%s)" % [rig.door.swings()])
	rig.her.say_drawn_over(true)
	await _wait_past_the_empty_moment(t)
	t.check(rig.door.swings() == ["open", "shut"], "and does not open again for her coming back")
	rig.walk.be_there()
	t.check(rig.out.size() == 1 and not rig.opening.is_holding() and rig.opening.seconds_until_she_steps_out() == 0.0,
			"and the day may begin when she is where it does")
	rig.free_all()

## **Read picture by picture, at the game's 30 ticks a second and at 60, with a frame rate far above
## the ticks and one far below them**, her drawing coming clear on a tick, as she walks, or between two
## ticks: the door stands open in every picture before that one, in that one, so the doorway is seen open and
## empty, and on for `DoorOpening.EMPTY_SECONDS`, to the frame, and is shut from then on.
func _test_it_shuts_a_moment_after_the_first_picture_she_is_drawn_clear_in_at_any_rate(t: TestRunner) -> void:
	var ticks := Engine.physics_ticks_per_second
	var fps := Engine.max_fps
	for rate: int in [30, 60]:
		# Pictures a second: many to a tick, then several ticks to a picture.
		for frames: int in [240, 8]:
			for between_ticks: bool in [false, true]:
				Engine.physics_ticks_per_second = rate
				Engine.max_fps = frames
				var rig := Rig.new(t)
				var pictures := Pictures.new(rig.door)
				t.add_child(pictures)
				rig.opening.begin()
				rig.walk.come_through()
				await t.get_tree().process_frame
				await t.get_tree().process_frame
				if not between_ticks:
					await t.get_tree().physics_frame
				rig.her.say_drawn_over(false)
				pictures.clear()
				await _wait_past_the_empty_moment(t)
				var seen := pictures.seen()
				var first := _first_clear(seen)
				var shut := _first_shut(seen)
				var told := "(%d ticks, %d pictures a second, coming clear %s)" % [rate, frames,
						"between ticks" if between_ticks else "on a tick"]
				t.check(first > 0 and shut > first and seen.slice(0, shut).all(
						func(picture: Array) -> bool: return picture[1]),
						"the door stands open in every picture before she is drawn clear, and in the first she is %s" % told)
				var empty_for: float = (seen[shut - 1][3] as float) - (seen[first][3] as float) if shut > first else -1.0
				var last_took: float = seen[shut][4] if shut > 0 else 0.0
				t.check(shut > first and empty_for < DoorOpening.EMPTY_SECONDS + 0.001
						and empty_for + last_took >= DoorOpening.EMPTY_SECONDS - 0.001,
						"and is shut in the first picture the empty moment is out in %s (%.3f s empty, then %.3f s)"
						% [told, empty_for, last_took])
				t.check(shut >= 0 and seen.slice(shut).all(
						func(picture: Array) -> bool: return not picture[1]),
						"and in every one after %s" % told)
				if frames < rate and not between_ticks:
					t.check(first > 0 and (seen[first][2] as int) - (seen[first - 1][2] as int) > 1,
							"and a picture there covers more than one tick, or this checks nothing %s" % told)
				pictures.free()
				rig.free_all()
	Engine.physics_ticks_per_second = ticks
	Engine.max_fps = fps

## **Where play begins with her still drawn over the doorway, the day begins with the door open**, and it
## shuts in the picture she steps off it, however much later.
func _test_she_still_before_the_door_has_it_stand_open_after_the_day_may_begin(t: TestRunner) -> void:
	var rig := Rig.new(t)
	rig.opening.begin()
	for _tick in _ticks(DoorOpening.OPEN_SECONDS + 0.1):
		await t.get_tree().physics_frame
	rig.walk.come_through()
	rig.walk.be_there()
	for _tick in 10:
		await t.get_tree().physics_frame
	t.check(rig.out == [true] and rig.door.swings() == ["open"],
			"the day may begin with the door open behind her, and it stays so while she stands there (%s)"
			% [rig.door.swings()])
	rig.her.say_drawn_over(false)
	await _wait_past_the_empty_moment(t)
	t.check(rig.door.swings() == ["open", "shut"], "and shuts as she steps off it (%s)" % [rig.door.swings()])
	rig.free_all()

## Waits well past the moment the empty doorway is seen for before the door shuts, on the engine's own clock,
## which runs while the tree is paused.
func _wait_past_the_empty_moment(t: TestRunner) -> void:
	await t.get_tree().create_timer(DoorOpening.EMPTY_SECONDS * 2.0, true).timeout
	for _frame in 2:
		await t.get_tree().process_frame

## The index of the first picture the door is shut in; -1 before there is one.
func _first_shut(seen: Array[Array]) -> int:
	for i in seen.size():
		if not seen[i][1]:
			return i
	return -1

## The index of the first picture she is drawn clear in; -1 before there is one.
func _first_clear(seen: Array[Array]) -> int:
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
			"stepping out at once has her there in the same call, the door still open (%s)" % [rig.door.swings()])
	rig.opening.step_out_now()
	for _tick in _ticks(DoorOpening.OPEN_SECONDS + 0.1):
		await t.get_tree().physics_frame
	t.check(rig.out.size() == 1 and rig.walk.told() == ["arrive"] and rig.door.swings() == ["open"],
			"she steps out only once, and while she is drawn over the doorway the door stays open (%s)"
			% [rig.door.swings()])
	rig.her.say_drawn_over(false)
	await _wait_past_the_empty_moment(t)
	t.check(rig.door.swings() == ["open", "shut"], "drawn clear of it, it shuts (%s)" % [rig.door.swings()])
	rig.free_all()
	# Cut short to a spot clear of the door, it shuts by the same rule, a moment later.
	rig = Rig.new(t)
	rig.opening.begin()
	rig.her.say_drawn_over(false)
	rig.opening.step_out_now()
	t.check(rig.door.swings() == ["open"], "cut short to where she is clear, the empty doorway is seen open")
	await _wait_past_the_empty_moment(t)
	t.check(rig.door.swings() == ["open", "shut"], "and then shuts (%s)" % [rig.door.swings()])
	rig.free_all()

## **A pause that opens as she steps out does not hold the door open**: processing while the tree is
## paused, as `Main` runs it, the sequence shuts the door as soon as she is drawn clear all the same.
func _test_a_pause_that_opens_as_she_steps_out_leaves_the_door_to_shut(t: TestRunner) -> void:
	var rig := Rig.new(t)
	rig.opening.process_mode = Node.PROCESS_MODE_ALWAYS
	rig.opening.stepped_out.connect(func() -> void: t.get_tree().paused = true)
	rig.opening.begin()
	await t.get_tree().process_frame
	rig.opening.step_out_now()
	rig.her.say_drawn_over(false)
	await _wait_past_the_empty_moment(t)
	var paused := t.get_tree().paused
	t.get_tree().paused = false
	t.check(paused and rig.door.swings() == ["open", "shut"],
			"with a pause open the door still shuts (%s)" % [rig.door.swings()])
	rig.free_all()

## A second day finds the door's watch from the day before put away: she waits inside, drawn over nothing,
## while the newly opened door stands open.
func _test_a_sequence_that_has_ended_can_run_again(t: TestRunner) -> void:
	var rig := Rig.new(t)
	rig.opening.begin()
	for _tick in _ticks(DoorOpening.OPEN_SECONDS + 0.1):
		await t.get_tree().physics_frame
	rig.walk.come_through()
	rig.walk.be_there()
	# The first day ends with her still before the door, so it was never shut.
	rig.opening.begin()
	rig.her.say_drawn_over(false)
	for _frame in 3:
		await t.get_tree().process_frame
	t.check(rig.door.swings() == ["open", "open"], "the next day's door stands open while she waits inside (%s)"
			% [rig.door.swings()])
	for _tick in _ticks(DoorOpening.OPEN_SECONDS + 0.1):
		await t.get_tree().physics_frame
	rig.walk.come_through()
	rig.walk.be_there()
	await _wait_past_the_empty_moment(t)
	t.check(rig.out.size() == 2 and rig.walk.told() == ["set off", "set off"]
			and rig.door.swings() == ["open", "open", "shut"],
			"and shuts once she is through and clear (%s)" % [rig.door.swings()])
	rig.free_all()
