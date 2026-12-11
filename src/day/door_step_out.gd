class_name DoorStepOut
extends Node
## **The game walks her out of her door**: the first steps of day 1 and day 2, taken by the game and
## not by her. She is put down where stepping out of the door facing south puts her
## (`CityMap.stepping_out_position()`), walks straight down onto the sidewalk by herself
## (`Stroller.lead()`, at her own walking speed), and turns on the spot to face the way the day's
## tutorial route goes (`TutorialRoute.facing_from()`); then she is given back, and
## the first press that moves her is hers *(inbox #2101 in tiny-swan: "on day 1 and 2 she then
## automatically walks down and faces the correct direction before the player gains control")*.
##
## Her own body, gait, camera and clock are the ordinary ones: the camera follows the steps as it
## follows any, its look-ahead easing toward the way she goes, and the day's clock runs, since the
## walk is a second or so of the day. Nothing can hold her on the way (`lead()` puts her collision
## away), and the walk is given back whatever the day does (`cancel()`). Flow layer: it steers one
## `Stroller` and knows nothing of who starts it or why.

## How near her facing must come to the way asked before the turn is done: the cosine of the angle
## left. Her turn closes the angle exactly (`Stroller` rotates by at most a step and no more than
## the difference), so this is only a guard against a rounding of the last step.
const FACING_DONE := 0.9999

## Where the walk is: down to the sidewalk, turning to the route's way, or not walking.
enum Stage { OVER, DOWN, TURN }

var _player: Stroller = null
var _stage := Stage.OVER
var _down_to := 0.0
var _facing := Vector2.DOWN

func _ready() -> void:
	set_physics_process(false)

## Takes her by the hand at her door: she walks straight down until she is `down_to` (a world y,
## the sidewalk's) and then turns to `facing`, a unit direction.
func begin(player: Stroller, down_to: float, facing: Vector2) -> void:
	_player = player
	_down_to = down_to
	_facing = facing.normalized()
	_stage = Stage.DOWN
	set_physics_process(true)
	_step()

## Gives her back where she stands, whatever the stage: the day ended or restarted under the walk.
func cancel() -> void:
	if _stage != Stage.OVER:
		_end()

func _physics_process(_delta: float) -> void:
	_step()

## One tick of the walk: on to the next stage once this one is done, then steered, or given back.
func _step() -> void:
	if not is_instance_valid(_player):
		_stage = Stage.OVER
		set_physics_process(false)
		return
	if _stage == Stage.DOWN and _player.global_position.y >= _down_to:
		_stage = Stage.TURN
	if _stage == Stage.TURN and _player.facing_direction().dot(_facing) >= FACING_DONE:
		_end()
		return
	_steer()

## Down at her walking pace; then a zero-speed lead along the route's way, which turns her on the spot.
func _steer() -> void:
	if _stage == Stage.DOWN:
		_player.lead(Vector2.DOWN, Tuning.WALK_SPEED)
	else:
		_player.lead(_facing, 0.0)

func _end() -> void:
	_stage = Stage.OVER
	set_physics_process(false)
	_player.release()
	_player = null
