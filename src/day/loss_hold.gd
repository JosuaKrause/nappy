class_name LossHold
extends Node
## The beat a lost day holds before its summary, so the player sees what caused it without a word
## (show, not tell). The world stops on the frame of the loss; when one thing caused it (the car
## that struck her, the event that struck her, the event that charged the baby most), the camera
## eases to frame her and that thing together, zoomed in, and holds there; when no one thing did
## (the crowd, the traffic as a whole, her own running, the clock running out), it eases in on her
## the same way, standing below the sentence so her thought bubble is not covered. **Nothing skips it**: a tap, a key, Esc and the window losing focus leave it running to
## its end, since a skip is a way to miss the one thing the beat is for, and she is walked by taps
## and keys, so a press in flight when the day ends would skip it on its first frame
## (`Main._unhandled_input()` opens no pause over it). The reason the loss gives is on screen under
## the flash and through the hold (a layer handed in, `LossReason`), so a scene the picture does not
## explain still is.
## `finished` says when the summary may come up.
##
## **The cause is picked out, not drawn on**: a white flash opens the beat (`LossFlash`), and under
## it the frozen frame loses its colour to grey (`LossDrain`). Every halo but the cause's, every
## caret (the cause's too), her exclamation mark and the screen-edge badge come down, and the
## cause's own halo is a neutral white rim (`LossFocus`), and the cause's own picture is drawn over
## the grey in colour (`LossCauseCopy`): the one thing on screen that keeps its colour. The corners
## darken in with the zoom. **The HUD keeps its colour** (the red excitement bar among it): the
## player's words are that the entity is the only coloured thing, and the meters are the screen's, not
## the world's, a pick of the orchestrator's open to the player's overturn. The thought bubble over
## her and the baby's sign stay up, in grey.
## All of this but the framing goes back when the beat ends; the grey behind the screen that follows
## is `Main`'s, a `LossDrain` of its own.
## Its camera is a plain `Camera2D` of its own, made current over hers (hers is paused with the
## world). **It keeps the view, framing and all, behind the screen that follows**, until whoever
## plays the day or the section again asks for the view back (`hand_the_view_back()`, which retires
## it, `CameraHandover`). **The camera never zooms out**:
## a cause off her screen is framed at her own zoom or closer, leaning toward it as far as she stays
## inside the margin.
##
## A screen turned while it holds the view turns it too (`turn()`).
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
## The room, in screen px, left between the loss's sentence and the thought bubble over her when no one
## thing is framed (`hold_on_her()`).
const WORDS_GAP := 12.0
## How far the framing zooms in past her own zoom, as a factor of it: the lost day marks its cause
## (or her) by closing in a little, so a cause standing on her or beside her is no longer almost the
## view she had. The framing is the closest at which her and the cause stand inside the clear
## middle (`CLEAR_SHARE`), up to this factor, and never below her own zoom.
const ZOOM_IN := 1.25

var _camera: Camera2D = null
var _drain: LossDrain = null
var _flash: LossFlash = null
var _focus: LossFocus = null
var _copy: LossCauseCopy = null
var _reason: CanvasLayer = null
var _her := Vector2.ZERO
var _cause := Vector2.ZERO
var _words_end := 0.0
var _her_zoom := 1.0
var _from_centre := Vector2.ZERO
var _to_centre := Vector2.ZERO
var _from_zoom := 1.0
var _to_zoom := 1.0
var _elapsed := 0.0
var _running := false

func _ready() -> void:
	set_physics_process(false)

## The zoom that frames her and the cause together on a screen of `view_size` px, her own being
## `zoom`, with the camera turned by `turned` radians (0 while the view is not rotated): the
## closest at which both stand inside the vignette's clear middle (`CLEAR_SHARE`), at most
## `ZOOM_IN` times hers (what it is when the cause stands on her or beside her, or is her) and
## **never below hers**: a cause that does not fit the clear middle at her own zoom, on her screen
## or off it, stands in the vignette's shade or out of the picture (`_centre_for()` keeps her in it),
## and the picture does not zoom out.
static func _zoom_for(her: Vector2, cause: Vector2, view_size: Vector2, zoom: float,
		turned: float) -> float:
	var half := (cause - her).rotated(-turned).abs() * 0.5
	if half.is_zero_approx():
		return zoom * ZOOM_IN
	var clear := view_size * 0.5 * CLEAR_SHARE
	var inside_clear := 1.0 / Vector2(half.x / clear.x, half.y / clear.y).length()
	return clampf(inside_clear, zoom, zoom * ZOOM_IN)

## The world point the camera centres on at `zoom`: halfway between her and the cause, moved
## toward her only as far as it takes to keep her inside the screen's margin when the cause is too
## far to frame (the picture then leans toward the cause as far as it can, and the cause is out of it).
static func _centre_for(her: Vector2, cause: Vector2, view_size: Vector2, zoom: float,
		turned: float) -> Vector2:
	var apart := (cause - her).rotated(-turned)
	var reach := (view_size / 2.0 - Vector2(MARGIN, MARGIN)).max(Vector2.ZERO) / zoom
	var centre := Vector2(clampf(apart.x * 0.5, -reach.x, reach.x),
			clampf(apart.y * 0.5, -reach.y, reach.y))
	return her + centre.rotated(turned)

## Stops the world, flashes, holds the frame a moment, and eases the view from `drawing`, the camera
## showing her now, to the framing of her at `her` and the cause at `cause`, on a screen of
## `view_size` px. `focus` takes the cues but the cause's away (null leaves them). `reason` is a layer
## saying the loss's own sentence (`DaySummary.echo_the_title()`), shown once the flash has gone and
## kept through the hold, and freed with the beat (null shows none).
func begin(drawing: Camera2D, her: Vector2, cause: Vector2, view_size: Vector2,
		focus: LossFocus = null, reason: CanvasLayer = null) -> void:
	_frame(drawing, her, cause, view_size, focus, reason)

func _frame(drawing: Camera2D, her: Vector2, cause: Vector2, view_size: Vector2,
		focus: LossFocus, reason: CanvasLayer, words_end := 0.0) -> void:
	_focus = focus
	_her = her
	_cause = cause
	_words_end = words_end
	_from_centre = drawing.get_screen_center_position()
	_from_zoom = drawing.zoom.x
	_her_zoom = _from_zoom
	_aim(view_size, _turned_by(drawing))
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
		_focus.clear()
		_copy = _focus.cause_copy()
		if _copy:
			add_child(_copy)
	if reason:
		_reason = reason
		add_child(_reason)
	_flash = LossFlash.new()
	add_child(_flash)
	_start()

## How far `drawing` turns the view, in radians: 0 while it ignores its rotation.
static func _turned_by(drawing: Camera2D) -> float:
	return 0.0 if drawing.ignore_rotation else drawing.global_rotation

## Works out the framing (`_to_zoom`, `_to_centre`) of her and the cause on a screen of `view_size` px
## turned by `turned` radians, below the sentence when it is asked to be.
func _aim(view_size: Vector2, turned: float) -> void:
	_to_zoom = _zoom_for(_her, _cause, view_size, _her_zoom, turned)
	_to_centre = _centre_for(_her, _cause, view_size, _to_zoom, turned)
	if _words_end > 0.0:
		# Design-box down is world down: the world is turned to stand upright in that box.
		_to_centre += Vector2(0.0, -_drop_for(_words_end, view_size, _to_zoom, turned) / _to_zoom)

## **The screen turned while the beat's camera holds the view** (a phone turned from landscape to
## portrait or back, during the beat or behind the screen after it):
## the beat's camera takes the rotation `drawing`, her camera, has been given, and the framing is
## worked out again for the new screen shape `view_size`. The ease carries on from where the view had
## got to, so nothing jumps and the beat's clock is untouched.
func turn(drawing: Camera2D, view_size: Vector2) -> void:
	if _camera == null:
		return
	var share := _ease_share_at(_elapsed)
	var centre_now := _camera.global_position
	var zoom_now := _camera.zoom.x
	_camera.ignore_rotation = drawing.ignore_rotation
	_camera.rotation = drawing.global_rotation
	_aim(view_size, _turned_by(drawing))
	if share < 0.999:
		_from_centre = (centre_now - _to_centre * share) / (1.0 - share)
		_from_zoom = (zoom_now - _to_zoom * share) / (1.0 - share)
	else:
		_from_centre = _to_centre
		_from_zoom = _to_zoom
	_camera.global_position = _from_centre.lerp(_to_centre, share)
	var zoom := lerpf(_from_zoom, _to_zoom, share)
	_camera.zoom = Vector2(zoom, zoom)
	_camera.reset_physics_interpolation()

## **Hands the view back to her camera**, which processes again and follows her: the beat's camera,
## which holds its framing until this is asked, is retired. Nothing to do on a beat that holds no
## view.
func hand_the_view_back() -> void:
	if _camera:
		CameraHandover.retire(_camera)
		_camera = null

## Whether the beat is running: begun and not yet run out. While it is, the window losing
## focus opens no pause over it (`Main._pause_on_focus_lost()`).
func is_running() -> bool:
	return _running

## How far, in screen px, she stands below the middle of a screen of `view_size` px at `zoom` so that
## her thought bubble's top clears `words_end`, the design-box row the loss's sentence ends at, by
## `WORDS_GAP`; at most as far as keeps her inside the margin, and 0 when the middle already clears it.
static func _drop_for(words_end: float, view_size: Vector2, zoom: float, turned: float) -> float:
	var height := view_size.rotated(-turned).abs().y
	var wanted := words_end + WORDS_GAP - ThoughtBubble.CLOUD.position.y * zoom - height * 0.5
	return clampf(wanted, 0.0, maxf(height * 0.5 - MARGIN, 0.0))

## Stops the world and eases the view in on her alone, for a loss no one thing caused (the same
## zoom as a cause beside her gets). **She is framed below the sentence** (`words_end`, the design-box
## row it ends at; `LossReason.bottom()`), so her thought bubble, the second channel for that cause,
## stays in view and the words cover nothing of her. 0 frames her at the middle.
func hold_on_her(drawing: Camera2D, her: Vector2, view_size: Vector2,
		focus: LossFocus = null, reason: CanvasLayer = null, words_end := 0.0) -> void:
	_frame(drawing, her, her, view_size, focus, reason, words_end)

func _start() -> void:
	_elapsed = 0.0
	_running = true
	if is_inside_tree():
		get_tree().paused = true
	set_physics_process(true)

func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _flash:
		_flash.show_at(_flash_opacity_at(_elapsed))
	if _reason:
		_reason.visible = _elapsed >= FLASH_SECONDS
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


func _finish() -> void:
	if not _running:
		return
	_running = false
	set_physics_process(false)
	if _drain:
		_drain.free()
		_drain = null
	if _flash:
		_flash.free()
		_flash = null
	if _copy:
		_copy.free()
		_copy = null
	if _reason:
		_reason.free()
		_reason = null
	if _focus:
		_focus.restore()
		_focus = null
	finished.emit()
