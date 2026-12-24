class_name DoorOpening
extends Node
## **Her street door opens as a day begins, she walks out of it, and it shuts behind her**, by the rule of every door
## somebody comes out of *(inbox #2153 in misty-llama: "no, the door opening should happen every day.";
## inbox #2081 in dappled-otter: "the door should open, then the player should spawn, and the door should
## close again"; inbox #2673: "in general doors should close immediately after the person appeared")*:
##
## - the door opens (`City.HomeDoor.swing_open()`) and stands open for `OPEN_SECONDS` with her not yet
##   to be seen;
## - she comes out of the house through it by herself (`DoorStepOut`) *(the player: "no getting out of the
##   home is the point")*;
## - **it shuts `EMPTY_SECONDS` after the first picture in which nothing of her or of the pram is drawn over the
##   doorway** (`Stroller.draws_over()`, `City.HomeDoor.doorway()`), once she is through the wall *(the player: "in
##   the clip where she walks out the door the door closes too early")*: she is drawn upright, so her feet are past
##   the door's sill a while before the rest of her is, and the open doorway is seen empty behind her before it shuts
##   behind her;
## - she stands where play begins (`stepped_out`): the day begins and she is the player's.
##
## **It is never shut over her**: a picture in which she is drawn over the doorway again, before it has shut, starts
## the wait over.
##
## **The one rule holds whether that comes on the walk out or after she is the player's.** Where play begins
## on the sidewalk, on a day that walks a tutorial route, she is clear of the door on the way there. Where it begins
## just below the door, she is still drawn over the doorway as she stands there, and the door stands open behind her,
## as a door does, until she steps off it; while she stays before it, or walks back up to the wall, it stays open. A
## walk cut short (`step_out_now()`) is held to the same. An open door is a picture and nothing else: coming home is
## decided by where she stands, and every dawn, a loaded save's included, puts the door shut (`City.start_day()`).
##
## **The one place the start of a day at her door is held.** Day 1's opening shot ends in it
## (`OpeningShot`, which holds its camera still until she has stepped out) and every other day that
## starts at her door is opened through it (`Main._open_her_door_for_the_day()`), so the door is the same
## movement on every day. A sealed door (`City.SEALED_DOOR_TEXTURE`) opens and shuts too, in its own
## pictures. Flow layer: it swings one door, sets off one walk it is handed and asks her where she is drawn, and
## knows nothing of who runs it or what stands behind the beat; it runs on its own clock, so whoever runs it keeps it
## processing while the tree is paused, or a pause that opens as she steps out would hold the door open.

## She has walked out and stands where play begins: the day begins.
signal stepped_out

## Seconds her door stands open with the view held on it before she sets off: long enough for the
## open door to be seen as open, short enough to read as one movement with her coming out.
const OPEN_SECONDS := 0.5
## Seconds the doorway is seen open and empty behind her before the door shuts: long enough to be seen as that,
## short enough that it shuts as soon as she is out.
const EMPTY_SECONDS := 0.1

## Where in a frame's processing the doorway is looked at: after whatever moves her or changes her picture in it.
const AFTER_HER_PICTURE := 100

## Where the sequence is: not running, the door open with her still inside, or her on her way out.
enum Stage { OVER, OPEN, COMES_OUT }

var _door: City.HomeDoor = null
var _walk: DoorStepOut = null
var _her: Stroller = null
var _stage := Stage.OVER
## Seconds left of the open beat.
var _left := 0.0
## Seconds the doorway has been empty of her, up to this picture; negative while she is drawn over it.
var _empty_for := -1.0

func _ready() -> void:
	process_priority = AFTER_HER_PICTURE
	set_physics_process(false)
	set_process(false)

## Hands over the door the sequence swings: her street door, the city's (`City.home_door()`).
func use_the_door(door: City.HomeDoor) -> void:
	_door = door

## Hands over the walk she comes out by, which has her waiting inside (`DoorStepOut.wait_behind()`) each time
## the sequence begins.
func use_the_walk(walk: DoorStepOut) -> void:
	_walk = walk
	_walk.came_through.connect(_watch_the_doorway)
	_walk.walked_out.connect(_on_walked_out)

## Hands over her, whose picture the door waits to be clear of.
func use_her(her: Stroller) -> void:
	_her = her

## Opens the door and starts the open beat. Said again while the sequence runs, it starts the open
## beat over.
func begin() -> void:
	_door.swing_open()
	_stage = Stage.OPEN
	_left = OPEN_SECONDS
	set_physics_process(true)
	set_process(false)

## Ends the walk now: she stands where play begins, and the door shuts by the same rule, once nothing of her is
## drawn over it.
## Nothing when it does not run.
func step_out_now() -> void:
	if is_holding():
		_stage = Stage.COMES_OUT
		set_physics_process(false)
		_walk.arrive_now()

## Whether the sequence runs, she not yet where play begins: what the start of the day is held for.
func is_holding() -> bool:
	return _stage != Stage.OVER

## Seconds until she steps out, by the length of the beat and her walking speed; 0 when the sequence does not run.
func seconds_until_she_steps_out() -> float:
	match _stage:
		Stage.OPEN:
			return maxf(_left, 0.0) + _walk.seconds_left()
		Stage.COMES_OUT:
			return _walk.seconds_left()
		_:
			return 0.0

## Seconds the whole sequence takes, from its beginning, for the walk that has her waiting now.
func takes() -> float:
	return OPEN_SECONDS + _walk.seconds_left()

func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		set_physics_process(false)
		_stage = Stage.COMES_OUT
		_walk.set_off()

## She is through the wall: from this frame's picture on the doorway is watched for being empty of her.
func _watch_the_doorway() -> void:
	_empty_for = -1.0
	set_process(true)

func _process(delta: float) -> void:
	if not is_instance_valid(_her):
		set_process(false)
		return
	if _her.draws_over(_door.doorway()):
		_empty_for = -1.0
		return
	# The first empty picture counts nothing: it is the first one that shows the doorway empty.
	_empty_for = 0.0 if _empty_for < 0.0 else _empty_for + delta
	if _empty_for >= EMPTY_SECONDS:
		set_process(false)
		_door.swing_shut()

func _on_walked_out() -> void:
	if is_holding():
		_stage = Stage.OVER
		stepped_out.emit()
