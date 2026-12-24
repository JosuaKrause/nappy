extends DoorOpening
## A door opening that only records what it is told and answers what a suite makes it answer, for a
## suite about who runs her door's sequence rather than how long its beats last
## (`DoorOpening`'s own timing is `tests/test_door_opening.gd`'s). It swings no door and keeps no
## time: a suite steps her out with `step_out_now()`. A `Node`: the suite that makes one frees it.

## How many times it was begun.
var _begun := 0
## Whether it stands in its open beat.
var _in_open_beat := false
## What it answers for the seconds left of the open beat.
var _seconds_left := DoorOpening.OPEN_SECONDS

## Overrides DoorOpening.begin.
func begin() -> void:
	_begun += 1
	_in_open_beat = true

## Overrides DoorOpening.step_out_now.
func step_out_now() -> void:
	if _in_open_beat:
		_in_open_beat = false
		stepped_out.emit()

## Overrides DoorOpening.takes.
func takes() -> float:
	return DoorOpening.OPEN_SECONDS

## Overrides DoorOpening.is_holding.
func is_holding() -> bool:
	return _in_open_beat

## Overrides DoorOpening.seconds_until_she_steps_out.
func seconds_until_she_steps_out() -> float:
	return _seconds_left if _in_open_beat else 0.0

## How many times it was begun.
func times_begun() -> int:
	return _begun

## What the seconds left of the open beat read from now on.
func say_seconds_left(seconds: float) -> void:
	_seconds_left = seconds
