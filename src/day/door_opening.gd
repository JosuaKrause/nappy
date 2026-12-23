class_name DoorOpening
extends Node
## **Her street door opens as a day begins and shuts as soon as she is out** *(inbox #2153 in
## misty-llama: "no, the door opening should happen every day.")*: the door opens
## (`City.HomeDoor.swing_open()`) and stands open for `OPEN_SECONDS` with her not yet shown, then on
## one tick it shuts (`swing_shut()`) and she steps out (`stepped_out`: she is shown, the view is hers
## and play begins), so the next picture drawn has her and the shut door *(inbox #2081 in
## dappled-otter: "the door should open, then the player should spawn, and the door should close
## again"; inbox #2673: "in general doors should close immediately after the person appeared")*. She
## stands south of the door and is drawn over it, so it shuts behind her and never across her.
##
## **The one place the door's beat and its length are held.** Day 1's opening shot ends in it
## (`OpeningShot`, which holds its camera on the door through the open beat) and every other day that
## starts at her door is opened through it (`Main._open_her_door_for_the_day()`), so the door is the same
## movement on every day. A sealed door (`City.SEALED_DOOR_TEXTURE`) opens and shuts too, in its own
## pictures. Flow layer: it swings one door it is handed and knows nothing of who runs it or what
## stands behind the beat; the beat runs on its own clock, so whoever runs it keeps it processing
## while the tree is paused.

## The open beat is over and she steps out: the door is shut, she is shown, the day begins.
signal stepped_out

## Seconds her door stands open with the view held on it before she steps out: long enough for the
## open door to be seen as open, short enough to read as one movement with her appearing.
const OPEN_SECONDS := 0.5

var _door: City.HomeDoor = null
## Whether the door stands open with her not yet out.
var _holding := false
## Seconds left of the open beat.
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
	_holding = true
	_left = OPEN_SECONDS
	set_physics_process(true)

## Ends the open beat now: the door shuts and she steps out, as at the beat's own end. Nothing when
## the door is not in its open beat.
func step_out_now() -> void:
	if _holding:
		_step_out()

## Whether the door stands open with her not yet out: the beat the view is held on.
func is_holding() -> bool:
	return _holding

## Seconds until she steps out: what is left of the open beat while it runs, 0 when it is not.
func seconds_until_she_steps_out() -> float:
	return maxf(_left, 0.0) if _holding else 0.0

func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_step_out()

func _step_out() -> void:
	_holding = false
	set_physics_process(false)
	_door.swing_shut()
	stepped_out.emit()
