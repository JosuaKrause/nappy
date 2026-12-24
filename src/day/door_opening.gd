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
##   home is the point")*, and once she is outside, **in the very next picture it is shut** (`swing_shut()`);
## - she stands where play begins (`stepped_out`): the day begins and she is the player's.
##
## **A picture is a process frame**, the one thing that is drawn once: the door shuts on the first one
## after the one she came through in, at any tick rate and frame rate, whether she did on a
## physics tick or between two. A tick count would not hold it, since a slow frame covers several ticks
## and a fast screen draws several pictures in one. She is south of the door then and is drawn over it,
## so it shuts behind her and never across her.
##
## **The one place the start of a day at her door is held.** Day 1's opening shot ends in it
## (`OpeningShot`, which holds its camera still until she has stepped out) and every other day that
## starts at her door is opened through it (`Main._open_her_door_for_the_day()`), so the door is the same
## movement on every day. A sealed door (`City.SEALED_DOOR_TEXTURE`) opens and shuts too, in its own
## pictures. Flow layer: it swings one door and sets off one walk it is handed, and knows nothing of who runs it or what
## stands behind the beat; it runs on its own clock, so whoever runs it keeps it processing while the
## tree is paused, or a pause that opens as she steps out would hold the door open.

## She has walked out and stands where play begins: the day begins.
signal stepped_out

## Seconds her door stands open with the view held on it before she sets off: long enough for the
## open door to be seen as open, short enough to read as one movement with her coming out.
const OPEN_SECONDS := 0.5

## Where the sequence is: not running, the door open with her still inside, or her on her way out.
enum Stage { OVER, OPEN, COMES_OUT }

var _door: City.HomeDoor = null
var _walk: DoorStepOut = null
var _stage := Stage.OVER
## Seconds left of the open beat.
var _left := 0.0
## The process frame she came through in, whose picture is the last with the door open.
var _out_in := 0

func _ready() -> void:
	set_physics_process(false)
	set_process(false)

## Hands over the door the sequence swings: her street door, the city's (`City.home_door()`).
func use_the_door(door: City.HomeDoor) -> void:
	_door = door

## Hands over the walk she comes out by, which has her waiting inside (`DoorStepOut.wait_behind()`) each time
## the sequence begins.
func use_the_walk(walk: DoorStepOut) -> void:
	_walk = walk
	_walk.came_through.connect(_shut_with_the_next_picture)
	_walk.walked_out.connect(_on_walked_out)

## Opens the door and starts the open beat. Said again while the sequence runs, it starts the open
## beat over.
func begin() -> void:
	_door.swing_open()
	_stage = Stage.OPEN
	_left = OPEN_SECONDS
	set_physics_process(true)
	set_process(false)

## Ends the sequence now: she stands where play begins, and the door shuts, as at its own end.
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

## `Engine.get_process_frames()` is the same
## from the tick or the press she came through on to the drawing of that frame, so nothing later in the
## same frame shuts the door early.
func _shut_with_the_next_picture() -> void:
	_out_in = Engine.get_process_frames()
	set_process(true)

func _process(_delta: float) -> void:
	if Engine.get_process_frames() > _out_in:
		set_process(false)
		_door.swing_shut()

func _on_walked_out() -> void:
	if is_holding():
		_stage = Stage.OVER
		stepped_out.emit()
