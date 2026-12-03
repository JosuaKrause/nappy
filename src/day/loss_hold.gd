class_name LossHold
extends Node
## The beat a lost day holds before its summary, so the player sees what caused it without a word
## (show, not tell). The world stops on the frame of the loss; when one thing caused it (the car
## that struck her, the event that struck her, the event that charged the baby most), the camera
## eases to frame her and that thing together, zoomed in, and holds there; when no one thing did
## (the crowd, the traffic as a whole, her own running), it eases in on her the same way. A tap or
## a key skips it. `finished` says when the summary may come up.
##
## **The cause is picked out, not drawn on**: a white flash opens the beat (`LossFlash`), and under
## it the frozen frame loses its colour to grey (`LossDrain`), every halo, caret and her
## exclamation mark but the cause's comes down, and the cause's own halo is a neutral white rim
## (`LossFocus`), and the cause's own picture is drawn over the grey in colour
## (`LossCauseCopy`): the one thing on screen that keeps its colour. The corners darken in with the zoom. Its camera is a plain
## `Camera2D` of its own, made current over hers (hers is paused with the world), and freed at the
## end, which hands the view back to hers.
##
## Lives under `Main`, so it keeps running while the tree is paused.

signal finished

## **The beat has three parts**, the game going to "oh no, I lost" and then to "why did I lose":
## the frame freezes and a flash goes up, under which the world cuts to grey with only the cause
## in colour and halo; a still moment on that frame; and the framing of the cause. How long the
## first two last together, from the loss, in seconds: the flash fades out within it.
const STILL_SECONDS := 0.35
## How long the white flash takes to fade out. One flash, never repeated.
const FLASH_SECONDS := 0.15
## The flash's opacity at its start. White, because red already means danger in the cue vocabulary
## (the doubled red caret, the red halo) and a red flash would read as one more cue of it; white
## says only that something happened.
const FLASH_STRENGTH := 0.6
## Seconds the camera takes to ease from her view to the framing. The grey (`LossDrain`) and the
## cues taken down (`LossFocus`) do not ease: they are there under the flash.
const EASE_SECONDS := 0.7
## Seconds the framing holds after the ease, before the summary.
const HOLD_SECONDS := 1.5
## How dark the corners of the screen get as the camera zooms in, from 0 to 1: a soft vignette,
## clear in the middle and darkest at the corners, eased in with the zoom, held through the hold
## and gone with the hand-back (`LossDrain`).
const VIGNETTE_STRENGTH := 0.85
## How much of each half of the screen, along its own axis, the vignette leaves clear: the middle
## third of the screen is about 0.33. The framing keeps her and the cause inside it where they fit
## (`_zoom_for()`).
const CLEAR_SHARE := 0.35
## The room, in screen px, kept between her or the cause and the screen's edge.
const MARGIN := 90.0
## How far the framing zooms in past her own zoom, as a factor of it: the lost day marks its cause
## (or her) by closing in a little, so a cause standing on her or beside her is no longer almost the
## view she had. Less where her and the cause together do not fit in the margin at that zoom.
const ZOOM_IN := 1.25
## How far the framing may zoom out to fit a far cause, as a share of her own zoom; a cause farther
## than that is framed as far as it goes with her still in view. A cause on her screen is never
## framed wider than her own view; one that charged the baby from beyond it (a crying day's: the
## field of a fire truck or a firefight reaches 340 to 380 px, a finale's explosion 520 px, against
## the 180 px half-height of her screen at her zoom) is.
const FARTHEST_ZOOM := 0.5

var _camera: Camera2D = null
var _drain: LossDrain = null
var _flash: LossFlash = null
var _focus: LossFocus = null
var _copy: LossCauseCopy = null
var _from_centre := Vector2.ZERO
var _to_centre := Vector2.ZERO
var _from_zoom := 1.0
var _to_zoom := 1.0
var _elapsed := 0.0
var _running := false

func _ready() -> void:
	set_physics_process(false)
	set_process_unhandled_input(false)

## The zoom that frames her and the cause together on a screen of `view_size` px, her own being
## `zoom`, with the camera turned by `turned` radians (0 while the view is not rotated): the
## closest at which both stand inside the vignette's clear middle (`CLEAR_SHARE`), at most
## `ZOOM_IN` times hers (what it is when the cause stands on her or beside her, or is her), and at
## least `FARTHEST_ZOOM` of hers. **A cause that stands on her own screen is never framed wider
## than her own view**, even where the clear middle would ask for it: it then stands in the
## vignette's shade rather than the picture zooming out. One she could not see is framed wider, until
## both are inside the clear middle or the screen's `MARGIN`, never past `FARTHEST_ZOOM`.
static func _zoom_for(her: Vector2, cause: Vector2, view_size: Vector2, zoom: float,
		turned: float) -> float:
	var half := (cause - her).rotated(-turned).abs() * 0.5
	var clear := view_size * 0.5 * CLEAR_SHARE
	var inside_clear := INF
	var on_screen := INF
	var room := (view_size - Vector2(MARGIN, MARGIN) * 2.0).max(Vector2.ZERO)
	if half.length() > 0.0:
		inside_clear = 1.0 / Vector2(half.x / clear.x, half.y / clear.y).length()
		on_screen = INF
		if half.x > 0.0:
			on_screen = minf(on_screen, room.x / (half.x * 2.0))
		if half.y > 0.0:
			on_screen = minf(on_screen, room.y / (half.y * 2.0))
	var wanted := clampf(inside_clear, zoom * FARTHEST_ZOOM, zoom * ZOOM_IN)
	if on_screen >= zoom:
		wanted = maxf(wanted, zoom)
	return wanted

## The world point the camera centres on at `zoom`: halfway between her and the cause, moved
## toward her only as far as it takes to keep her inside the screen's margin when the cause is too
## far to frame.
static func _centre_for(her: Vector2, cause: Vector2, view_size: Vector2, zoom: float,
		turned: float) -> Vector2:
	var apart := (cause - her).rotated(-turned)
	var reach := (view_size / 2.0 - Vector2(MARGIN, MARGIN)).max(Vector2.ZERO) / zoom
	var centre := Vector2(clampf(apart.x * 0.5, -reach.x, reach.x),
			clampf(apart.y * 0.5, -reach.y, reach.y))
	return her + centre.rotated(turned)

## Stops the world, flashes, holds the frame a moment, and eases the view from `drawing`, the camera
## showing her now, to the framing of her at `her` and the cause at `cause`, on a screen of
## `view_size` px. `focus` takes the cues but the cause's away (null leaves them).
func begin(drawing: Camera2D, her: Vector2, cause: Vector2, view_size: Vector2,
		focus: LossFocus = null) -> void:
	_frame(drawing, her, cause, view_size, focus)

func _frame(drawing: Camera2D, her: Vector2, cause: Vector2, view_size: Vector2,
		focus: LossFocus) -> void:
	_focus = focus
	var turned := 0.0 if drawing.ignore_rotation else drawing.global_rotation
	_from_centre = drawing.get_screen_center_position()
	_from_zoom = drawing.zoom.x
	_to_zoom = _zoom_for(her, cause, view_size, _from_zoom, turned)
	_to_centre = _centre_for(her, cause, view_size, _to_zoom, turned)
	_camera = Camera2D.new()
	_camera.name = "LossCamera"
	_camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	_camera.ignore_rotation = drawing.ignore_rotation
	_camera.rotation = drawing.global_rotation
	_camera.limit_left = drawing.limit_left
	_camera.limit_right = drawing.limit_right
	_camera.limit_top = drawing.limit_top
	_camera.limit_bottom = drawing.limit_bottom
	_camera.zoom = Vector2(_from_zoom, _from_zoom)
	_camera.position = _from_centre
	add_child(_camera)
	_camera.make_current()
	_camera.reset_physics_interpolation()
	_drain = LossDrain.new()
	add_child(_drain)
	_drain.drain_to(1.0)
	_drain.clear_in_the_middle(CLEAR_SHARE)
	if _focus:
		_focus.clear_to(1.0)
		_copy = _focus.cause_copy()
		if _copy:
			add_child(_copy)
	_flash = LossFlash.new()
	add_child(_flash)
	_start()

## Whether the beat is running: begun and neither run out nor skipped. While it is, the window losing
## focus opens no pause over it (`Main._pause_on_focus_lost()`).
func is_running() -> bool:
	return _running

## Stops the world and eases the view in on her alone, for a loss no one thing caused (the same
## zoom as a cause beside her gets).
func hold_on_her(drawing: Camera2D, her: Vector2, view_size: Vector2,
		focus: LossFocus = null) -> void:
	_frame(drawing, her, her, view_size, focus)

func _start() -> void:
	_elapsed = 0.0
	_running = true
	if is_inside_tree():
		get_tree().paused = true
	set_physics_process(true)
	set_process_unhandled_input(true)

func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _flash:
		_flash.show_at(_flash_opacity_at(_elapsed))
	if _camera:
		var ease_share := _ease_share_at(_elapsed)
		_camera.global_position = _from_centre.lerp(_to_centre, ease_share)
		var zoom := lerpf(_from_zoom, _to_zoom, ease_share)
		_camera.zoom = Vector2(zoom, zoom)
		_drain.vignette_to(VIGNETTE_STRENGTH * ease_share)
	if _elapsed >= STILL_SECONDS + EASE_SECONDS + HOLD_SECONDS:
		_finish()

## How far the framing has eased, 0 through the flash and the still moment, 1 once it has arrived.
static func _ease_share_at(elapsed: float) -> float:
	return smoothstep(0.0, 1.0, clampf((elapsed - STILL_SECONDS) / EASE_SECONDS, 0.0, 1.0))

## The flash's opacity `elapsed` seconds into the beat. **The one place a reduced-motion setting
## would silence the flash**: it answers 0 for it, and nothing else reads `FLASH_STRENGTH`.
static func _flash_opacity_at(elapsed: float) -> float:
	return FLASH_STRENGTH * clampf(1.0 - elapsed / FLASH_SECONDS, 0.0, 1.0)


## A tap or a key ends the beat at once, and is not passed on to what is under it.
func _unhandled_input(event: InputEvent) -> void:
	if not _running or event.is_echo() or not event.is_pressed():
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch \
			or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		_finish()

func _finish() -> void:
	if not _running:
		return
	_running = false
	set_physics_process(false)
	set_process_unhandled_input(false)
	if _camera:
		# Freeing the current camera hands the view back to hers.
		_camera.free()
		_camera = null
	if _drain:
		_drain.free()
		_drain = null
	if _flash:
		_flash.free()
		_flash = null
	if _copy:
		_copy.free()
		_copy = null
	if _focus:
		_focus.restore()
		_focus = null
	finished.emit()
