class_name DoorStepOut
extends Node
## **The game walks her out of her door**: the first steps of a day, taken by the game and
## not by her. She walks straight down by herself (`Stroller.lead()`, at her own walking speed) to where
## play begins and, on days 1 and 2, turns on the spot to face the way the day's
## tutorial route goes (`TutorialRoute.facing_from()`); then she is given back, and
## the first press that moves her is hers *(inbox #2101 in tiny-swan: "on day 1 and 2 she then
## automatically walks down and faces the correct direction before the player gains control")*.
##
## **She comes from inside her home** (`wait_behind()`): she waits behind the wall, out of sight, and once her
## door stands open (`DoorOpening`) she sets off, is seen from the doorway on and is never put down on the
## sidewalk at once *(the player: "no getting out of the home is the point")*. **Her view stands still until
## she is where play begins**, on that very spot, so nothing in the picture moves but her, and the view she
## is given back with is the one she walked into. The whole of it runs before the day begins, whoever runs
## it keeping this node and her awake while the tree is paused.
##
## A rig's start and an authored scene's have no door sequence: there she stands before her door
## and is walked down in the running day (`begin()`).
##
## Her own body, gait and camera are the ordinary ones. Nothing can hold her on the way (`lead()` puts her collision
## away), and the walk is given back whatever the day does (`cancel()`). Flow layer: it steers one
## `Stroller` and knows nothing of who starts it or why.

## Her feet are past the foot of the wall her door is in: she is outside. She is still drawn over the doorway
## then, so the door waits for her picture to be clear of it (`DoorOpening`).
signal came_through

## She stands where play begins, facing the way she is to go, and is given back.
signal walked_out

## How near her facing must come to the way asked before the turn is done: the cosine of the angle
## left. Her turn closes the angle exactly (`Stroller` rotates by at most a step and no more than
## the difference), so this is only a guard against a rounding of the last step.
const FACING_DONE := 0.9999
## How near its end, in px, the walk down is done; she is put on the spot itself.
const THERE := 0.5
## How far behind the top of the doorway she waits, in px: the stroller she pushes stands ahead of
## her, and none of it shows below the lintel until she sets off.
const WAITS_BEHIND := 32.0

## Where the walk is: waiting behind the wall, down to where play begins, turning to the way she is to go, or not walking.
enum Stage { OVER, WAITS, DOWN, TURN }

var _player: Stroller = null
var _stage := Stage.OVER
var _down_to := 0.0
var _facing := Vector2.DOWN
## The foot of the wall she comes out through, a world y; `-INF` for a walk that begins outside.
var _wall_foot := -INF

func _ready() -> void:
	set_physics_process(false)

## Takes her by the hand where she stands: she walks straight down until she is `down_to` (a world y,
## the sidewalk's) and then turns to `facing`, a unit direction.
func begin(player: Stroller, down_to: float, facing: Vector2) -> void:
	_player = player
	_down_to = down_to
	_facing = facing.normalized()
	_wall_foot = -INF
	_stage = Stage.DOWN
	set_physics_process(true)
	_step()

## **Stands her out of sight inside her home, behind `doorway`** (the opening in the wall, in world px), to
## come out to `to`, below it, and face `facing` there. Her view rests on `to` from here until she is there.
func wait_behind(player: Stroller, doorway: Rect2, to: Vector2, facing: Vector2) -> void:
	cancel()
	_player = player
	_down_to = to.y
	_facing = facing.normalized()
	_wall_foot = doorway.end.y
	_stage = Stage.WAITS
	player.reset_at(to)
	player.focus_camera_on(to)
	player.come_from_behind(doorway, Vector2(to.x, doorway.position.y - WAITS_BEHIND))
	player.lead(Vector2.DOWN, 0.0)

## She sets off from where she waits (`wait_behind()`); nothing at any other time.
func set_off() -> void:
	if _stage == Stage.WAITS:
		_stage = Stage.DOWN
		set_physics_process(true)
		_step()

## The walk is over now: she stands where it ends, facing the way she is to go. Nothing when there is none.
func arrive_now() -> void:
	if _stage == Stage.OVER:
		return
	_player.reset_at(Vector2(_player.global_position.x, _down_to), _facing)
	_come_through()
	_end()

## Seconds the walk still takes, its turn included, by her walking and her turning speed; 0 when there is none.
func seconds_left() -> float:
	if _stage == Stage.OVER or not is_instance_valid(_player):
		return 0.0
	return maxf(_down_to - _player.global_position.y, 0.0) / Tuning.WALK_SPEED \
			+ absf(_player.facing_direction().angle_to(_facing)) / Stroller.FACING_TURN_SPEED

## Gives her back where she stands, whatever the stage: the day ended or restarted under the walk.
func cancel() -> void:
	if _stage == Stage.OVER:
		return
	_stage = Stage.OVER
	set_physics_process(false)
	if is_instance_valid(_player):
		_player.release()
	_player = null

func _physics_process(_delta: float) -> void:
	_step()

## One tick of the walk: on to the next stage once this one is done, then steered, or given back.
func _step() -> void:
	if not is_instance_valid(_player):
		_stage = Stage.OVER
		set_physics_process(false)
		return
	if _player.global_position.y > _wall_foot:
		_come_through()
	if _stage == Stage.DOWN and _player.global_position.y >= _down_to - THERE:
		_player.global_position.y = _down_to
		_stage = Stage.TURN
	if _stage == Stage.TURN and _player.facing_direction().dot(_facing) >= FACING_DONE:
		_end()
		return
	_steer()

## Says once that she is through the wall, of a walk that began inside.
func _come_through() -> void:
	if _wall_foot > -INF:
		_wall_foot = -INF
		came_through.emit()

## Down at her walking pace, the last tick's step no longer than what is left; then a zero-speed lead along
## the way she is to go, which turns her on the spot.
func _steer() -> void:
	if _stage == Stage.DOWN:
		var left := _down_to - _player.global_position.y
		_player.lead(Vector2.DOWN, minf(Tuning.WALK_SPEED, left * float(Engine.physics_ticks_per_second)))
	else:
		_player.lead(_facing, 0.0)

func _end() -> void:
	_stage = Stage.OVER
	set_physics_process(false)
	_player.release()
	_player.release_camera_focus()
	_player = null
	walked_out.emit()
