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
##
## **It also holds how far the camera travelled on that tick and how much that grew**, and from them the
## margin the drawn camera can stand off the place (`margin()`, `VisibleView.margin_after()`): the picture is drawn on the line
## through the last two tick places, up to about one and a half ticks of the camera's travel past the
## earlier one, so a thing placed out of sight is placed beyond the place read grown by that.

## The place held on the last tick, valid once `_held`.
var _place := Vector2.ZERO
## How far the camera travelled on the last tick, in world px.
var _travel := 0.0
## How much further it travelled on the last tick than on the one before, in world px; 0 where it
## slowed or held its pace. A camera that speeds up (an ease's smoothstep, a start from rest) outruns
## a margin made of the last tick's travel alone.
var _growth := 0.0
## A step the camera is about to make from standstill (`expect_a_step()`), until the next tick holds it.
var _expected_step := 0.0
var _held := false
var _camera: Camera2D

func _init(camera: Camera2D) -> void:
	_camera = camera

func _physics_process(_delta: float) -> void:
	hold_now()

## Takes the camera's place as it stands, once a tick.
func hold_now() -> void:
	var place := screen_centre_of(_camera)
	var travel := _place.distance_to(place) if _held else 0.0
	_growth = maxf(travel - _travel, 0.0)
	_travel = travel
	_expected_step = 0.0
	_place = place
	_held = true

## Holds `place` as the tick's, for a caller that has just put the camera somewhere outright
## (`Stroller.reset_at()`), where the picture does not travel from the place it left (the camera's
## interpolation is reset with it). `first_step` is how far the camera moves on its first tick from
## there (the look-ahead easing in), held as the last tick's travel and as its growth, since the
## camera goes from rest to that step at once.
func hold_at(place: Vector2, first_step := 0.0) -> void:
	_travel = first_step
	_growth = first_step
	_expected_step = 0.0
	_place = place
	_held = true

## **Tells the node the camera is about to start moving by `step` px on its next tick** (an ease onto a
## hut, or off it, begins from standstill), which the last tick's travel cannot foresee: held as the last
## tick's travel and growth, if they are less, until the camera's next step has been held, so that
## `margin()` covers the first step and the growth in travel is still the camera's own.
func expect_a_step(step: float) -> void:
	_expected_step = maxf(_expected_step, step)

## How far the drawn camera can stand off `where()`, per side, in world px, for the travel of the
## last tick (`VisibleView.margin_after()`).
func margin() -> float:
	return VisibleView.margin_after(maxf(_travel, _expected_step), maxf(_growth, _expected_step))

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
