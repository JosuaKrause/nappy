class_name LeafBlowerLook
extends EventLook
## The man with the leaf blower, drawn from his model: he stands on his spot and sweeps the tube from side to
## side over the sidewalk ahead of him, and a pale puff of air comes out of it. Nothing lies on the ground there and
## nothing flies.
##
## **He faces the way he was sited** (`PlanBuilder.parked_heading()`), one of the four ways a street runs, and
## each has pictures of its own, since the blower and its hose are on his right.
##
## **One sweep there and back is `SWEEP` steps of `PICTURE_SECONDS` each on the event's own clock**
## (`EventInstance.clock()`), so a paused game holds it. On the way back he is in the pictures of the way there. **The air
## has a picture for every step**, since it goes away from him on both ways.
##
## **The air is only drawn**: nothing meets it, it casts no shadow, and a rim traces the man alone, since the noise is his.

## The steps of one sweep there and back, and how long each shows.
const SWEEP := 40
const PICTURE_SECONDS := 0.05
## The man's picture in the middle of his sweep, the tube straight ahead.
const MIDDLE := SWEEP / 4

## Where the ground he stands on is on each canvas, in px, which the render writes beside the pictures
## (`pictures/sweeper.json` in `docs/evidence/curly-walrus-the-shouting-man-and-the-leaf-blower-2026-12-24/`, and for the air
## `air.json`, which `air.py` in `docs/evidence/jolly-wombat-the-air-out-of-the-blower-2026-12-25/` writes).
const MAN_AT := Vector2(29.0, 37.0)
const MANS_SHADOW_AT := Vector2(31.0, 16.0)
const AIR_AT := Vector2(61.0, 46.0)

const _MAN := "illustrated/sweeper/stand_%s_%d"
const _AIR := "illustrated/sweeper/air_%s_%d"
const _MANS_SHADOW := "illustrated/long-shadows/sweeper_stand_%s_%d"

## The man's picture at step `n` of the sweep: from the middle of the sweep to one side, across
## to the other and back.
static func _mans_picture(n: int) -> int:
	return SWEEP / 2 - absi(posmod(n + MIDDLE, SWEEP) - SWEEP / 2)

## Which step of the sweep it is now.
func _now() -> int:
	var round_seconds := SWEEP * PICTURE_SECONDS
	return int(fposmod(event.clock() + event.idle_offset() * round_seconds, round_seconds) / PICTURE_SECONDS) % SWEEP

## The word of the way he faces, of the four a street runs.
func _way() -> String:
	var heading := event.facing_now()
	if absf(heading.x) >= absf(heading.y):
		return "east" if heading.x >= 0.0 else "west"
	return "south" if heading.y > 0.0 else "north"

## Overrides EventLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	var way := _way()
	var n := _now()
	var man := _mans_picture(n)
	if canvas != event:
		_lay(canvas, _MAN % [way, man], MAN_AT)
		return
	if _shadow != null:
		_shadow.cast_picture(StringName(_MANS_SHADOW % [way, man / 2]), -MANS_SHADOW_AT)
	else:
		_draw_body_shadow(canvas)
	# Facing up the screen he stands before the air, and behind it any other way.
	if way == "north":
		_lay(canvas, _AIR % [way, n], AIR_AT)
	_lay(canvas, _MAN % [way, man], MAN_AT)
	if way != "north":
		_lay(canvas, _AIR % [way, n], AIR_AT)

## Lays `picture` on `canvas` with the ground he stands on, `at` on the picture, at the event's own place.
func _lay(canvas: CanvasItem, picture: String, at: Vector2) -> void:
	_drawer.paint(canvas, picture, Rect2(-at, EventPictures.native_size(picture)))

## Overrides EventLook._step_in_key.
func _step_in_key() -> int:
	return _now()

## The box about his feet that he, his shadow and the air are drawn in, whichever way he faces.
static func box() -> Rect2:
	var whole := Rect2()
	for laid: Array in [[_MAN % ["east", 0], MAN_AT], [_MANS_SHADOW % ["east", 0], MANS_SHADOW_AT],
			[_AIR % ["east", 0], AIR_AT]]:
		var at: Vector2 = laid[1]
		whole = whole.merge(Rect2(-at, EventPictures.native_size(str(laid[0]))))
	return whole

## Overrides EventLook._front_box.
func _front_box() -> Rect2:
	return box()

## Overrides EventLook.shadow_outlines.
func shadow_outlines(origin := Vector2.ZERO) -> Array[PackedVector2Array]:
	return _shadow.outlines(origin) if _shadow != null else _body_shadow_outlines(origin)
