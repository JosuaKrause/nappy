class_name DoorOpening
extends Node
## **Her street door opens as a day begins and shuts behind her** *(inbox #2153 in misty-llama: "no,
## the door opening should happen every day.")*: the door opens (`City.HomeDoor.swing_open()`) and
## stands open for `OPEN_SECONDS` with her not yet shown, then she steps out (`stepped_out`: the view
## is hers and play begins), and `CLOSE_SECONDS` later the door shuts behind her
## (`City.HomeDoor.swing_shut()`) and `closed` says the sequence has nothing left to do *(inbox #2081
## in dappled-otter: "the door should open, then the player should spawn, and the door should close
## again")*.
##
## **The one place the door's beats and their lengths are held.** Day 1's opening shot ends in it
## (`OpeningShot`, which holds its camera on the door through the open beat) and every other day that
## starts at her door is opened through it (`Main._open_her_door_for_the_day()`), so the door is the same
## movement on every day. A sealed door (`City.SEALED_DOOR_TEXTURE`) opens and shuts too, in its own
## pictures. Flow layer: it swings one door it is handed and knows nothing of who runs it or what
## stands behind the beat; the beat runs on its own clock, so whoever runs it keeps it processing
## while the tree is paused for the open beat and lets it pause with the game afterwards.

## The open beat is over and she steps out: she is shown, the day begins.
signal stepped_out
## The door has shut behind her: the sequence has nothing left to do.
signal closed

## Seconds her door stands open with the view held on it before she steps out: long enough for the
## open door to be seen as open, short enough to read as one movement with her appearing.
const OPEN_SECONDS := 0.5
## Seconds from her stepping out to the door shutting behind her, which play runs through.
const CLOSE_SECONDS := 0.6

## Where the sequence is: the door open before she steps out, the door open after she has, or done.
enum Stage { OVER, OPEN, CLOSING }

var _door: City.HomeDoor = null
var _stage := Stage.OVER
## Seconds left of the stage.
var _left := 0.0

func _ready() -> void:
	set_physics_process(false)

## Hands over the door the sequence swings: her street door, the city's (`City.home_door()`).
func use_the_door(door: City.HomeDoor) -> void:
	_door = door

## Opens the door and starts the open beat. Said again while the sequence runs, it starts the open
## beat over.
func begin() -> void:
	_door.swing_open()
	_stage = Stage.OPEN
	_left = OPEN_SECONDS
	set_physics_process(true)

## Ends the open beat now: she steps out with the door still open, and the door shuts behind her as
## it always does. Nothing when the door is not in its open beat.
func step_out_now() -> void:
	if _stage == Stage.OPEN:
		_step_out()

## Whether the door stands open with her not yet out: the beat the view is held on.
func is_holding() -> bool:
	return _stage == Stage.OPEN

## Seconds until she steps out: what is left of the open beat while it runs, 0 when it is not.
func seconds_until_she_steps_out() -> float:
	return maxf(_left, 0.0) if _stage == Stage.OPEN else 0.0

func _physics_process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	match _stage:
		Stage.OPEN:
			_step_out()
		Stage.CLOSING:
			_door.swing_shut()
			_stage = Stage.OVER
			set_physics_process(false)
			closed.emit()

func _step_out() -> void:
	_stage = Stage.CLOSING
	_left = CLOSE_SECONDS
	stepped_out.emit()
