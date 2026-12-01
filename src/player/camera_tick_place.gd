class_name CameraTickPlace
extends Node
## **Where her camera looked from on the tick**, held once a tick: the camera's
## `get_screen_center_position()` read in this node's own physics step, which runs right after the
## camera's (this node is the stroller's child added after the `Camera2D`, and a tick takes the
## children of a node in order). With the camera's physics interpolation on, the engine takes the
## smoothing step on the tick, so the place after the step is one of the tick and agrees across runs
## on every tick, whatever frames were drawn in between; **every drawn frame then overwrites the
## camera's own place with one between two ticks**, so a read made at the top of a later tick answers a
## fact of the frame's timing. This node steps nothing and writes no law of its own: it reports what
## the camera's step made of the tick.
##
## Whether a reader sees this tick's place or the last one's is the tree's order: a reader that runs
## before the stroller in the tick (the day's events do) sees the place this node held on the tick
## before.

## The place held on the last tick, valid once `_held`.
var _place := Vector2.ZERO
var _held := false
var _camera: Camera2D

func _init(camera: Camera2D) -> void:
	_camera = camera

func _physics_process(_delta: float) -> void:
	hold_now()

## Takes the camera's place as it stands, once a tick.
func hold_now() -> void:
	hold_at(screen_centre_of(_camera))

## Holds `place` as the tick's: for a caller that has just put the camera somewhere outright
## (`Stroller.reset_at()`), whose `reset_smoothing()` snaps the camera onto its target on the next
## step, and so is not readable until then. The next reader sees where the camera is about to stand,
## not the place it left.
func hold_at(place: Vector2) -> void:
	_place = place
	_held = true

## The place held on the last tick; before any has been held, the camera's place as it stands.
func where() -> Vector2:
	return _place if _held else screen_centre_of(_camera)

## Where `camera` is drawing from now: its screen centre, which carries the look-ahead and
## the smoothing. A camera that is not the current one has no screen centre at all, since Godot only
## recomputes it for the one being drawn, so its transform is the honest answer there.
static func screen_centre_of(camera: Camera2D) -> Vector2:
	if camera.is_current():
		return camera.get_screen_center_position()
	return camera.global_position
