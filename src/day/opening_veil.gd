class_name OpeningVeil
extends CanvasLayer
## **The morning fade at the end of day 1's opening pan** (`OpeningShot`): a warm, pale cover over the
## world and under the HUD that rises as the pan comes home, is at its strongest as the view goes back
## to her, and has fallen to nothing by the time her door has shut, so the pan eases into play and the
## open door is still told from the shut one at every strength it has. Flow layer: it reads the shot's
## clock and draws a rectangle, and holds no input, no clock of the day and nothing of its engagement,
## so play begins on the frame it would without it.
##
## **The curve**, in the shot's own time: `0` until `RISE_SECONDS` before the hand-over, rising evenly
## to `PEAK` at the hand-over (the shot's last frame, her door open and she not yet shown), then
## falling evenly to `0` over `OpeningShot.DOOR_CLOSE_SECONDS` (to the frame her door has shut). The
## fall's seconds count from the tick the hand-over happens in, so the first frame of play is already
## below the peak and never the strongest. **A skipped shot makes none of its own** (`OpeningShot.was_skipped()`):
## a press before the rise leaves no veil, and a press once it has begun lets the veil fall from the
## strength it stood at, evenly, in the time that strength takes to fall at the curve's own pace, so
## nothing is ended in one frame over a picture that holds still (the door's beat) or cut under it.
##
## Lives under `Main`, runs while the tree is paused as the shot does, and frees itself once it has
## fallen to nothing.

## How strong the cover is at most, as its opacity: low enough that the open door reads through it.
const PEAK := 0.4
## Seconds before the hand-over the cover starts to rise.
const RISE_SECONDS := 0.8
## The cover's colour, a warm pale morning light; its opacity is the veil's strength.
const COLOUR := Color(1.0, 0.9, 0.7)

var _shot: OpeningShot = null
var _cover: ColorRect = null
## Seconds since the tick the hand-over happened in, counted from this node's own ticks.
var _since := 0.0
var _strength := 0.0
## The strength a skip found the veil at, which it falls from; negative while the shot is not skipped.
var _fall_from := -1.0

func _init() -> void:
	name = "OpeningVeil"
	# Over the world, under the HUD (layer 1): a layer's place among its siblings is its index, so
	# this one stands above the world's own canvas and below every layer made after it.
	layer = 0
	_cover = ColorRect.new()
	_cover.name = "Cover"
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.color = Color(COLOUR.r, COLOUR.g, COLOUR.b, 0.0)
	add_child(_cover)
	set_physics_process(false)

## The strength `seconds_to_go` before the hand-over, rising: 0 until `RISE_SECONDS` before it and
## `PEAK` at it.
static func _rising(seconds_to_go: float) -> float:
	return PEAK * clampf(1.0 - seconds_to_go / RISE_SECONDS, 0.0, 1.0)

## The strength `seconds_since` the hand-over's tick, falling: `PEAK` at it and 0 when the door has
## shut, `OpeningShot.DOOR_CLOSE_SECONDS` later.
static func _falling(seconds_since: float) -> float:
	return PEAK * clampf(1.0 - seconds_since / OpeningShot.DOOR_CLOSE_SECONDS, 0.0, 1.0)

## Starts the veil on `shot`'s clock, which must have begun.
func watch(shot: OpeningShot) -> void:
	_shot = shot
	_shot.finished.connect(_on_the_shot_finished)
	set_physics_process(true)

## A press that skips the shot before the rise has begun ends the veil in the call that hands the view
## back, before the frame draws, so the first frame of play has none (the physics tick would end it a
## frame late); one after it lets the veil fall from where it stands (`_fall_from`).
func _on_the_shot_finished() -> void:
	if not _shot.was_skipped():
		return
	if _strength <= 0.0:
		_cover.color.a = 0.0
		queue_free()
		return
	_fall_from = _strength
	_since = 0.0

func _physics_process(delta: float) -> void:
	if _fall_from >= 0.0:
		_since += delta
		_strength = _fall_from * _falling(_since * PEAK / _fall_from) / PEAK
		_cover.color.a = _strength
		if _strength <= 0.0:
			queue_free()
		return
	if not is_instance_valid(_shot) or _shot.was_skipped():
		queue_free()
		return
	if _shot.has_handed_back():
		_since += delta
		_strength = _falling(_since)
	else:
		_strength = _rising(_shot.seconds_until_the_hand_over())
	_cover.color.a = _strength
	if _shot.has_handed_back() and _strength <= 0.0:
		queue_free()
