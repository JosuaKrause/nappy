class_name LeafBlowerLook
extends EventLook
## The man with the leaf blower, drawn from his model: he stands on his spot and sweeps the tube from side to
## side over the leaves he has blown together, which lie on the ground ahead of him, and where the air hits
## them leaves and dust fly up and come down again.
##
## **He faces the way he was sited** (`PlanBuilder.parked_heading()`), one of the four ways a street runs, and
## each has pictures of its own, since the blower and its hose are on his right.
##
## **One sweep there and back is one round of what flies**, `SWEEP` pictures of `PICTURE_SECONDS` each on the
## event's own clock (`EventInstance.clock()`), so a paused game holds it. On the way back he is in the pictures
## of the way there.
##
## **The leaves lie flat under everybody**: they have no body, so she and the crowd walk through them, and they
## are a node of their own on the shadows' layer, over their own long shadow. What flies is drawn with the man,
## before him where he faces up the screen and after him otherwise. **A rim traces the man alone**: the noise is
## his.
##
## **They are laid out from the middle of the sidewalk he faces along** (`BodyStance.aside_to_the_ground_ahead()`), which
## is his own line but on a corner, so that nothing of them lies on the road or in a wall.

## The pictures of one sweep there and back, and how long each shows.
const SWEEP := 40
const PICTURE_SECONDS := 0.05
## The man's picture in the middle of his sweep, the tube straight ahead.
const MIDDLE := SWEEP / 4

## Where the ground he stands on is on each canvas, in px, which the render writes beside the pictures
## (`pictures/sweeper.json` and `pictures/leaves.json` in
## `docs/evidence/curly-walrus-the-shouting-man-and-the-leaf-blower-2026-12-24/`).
const MAN_AT := Vector2(29.0, 37.0)
const MANS_SHADOW_AT := Vector2(31.0, 16.0)
const HEAP_AT := Vector2(70.0, 46.0)
const HEAPS_SHADOW_AT := Vector2(70.0, 44.0)
const AIR_AT := Vector2(61.0, 54.0)

const _MAN := "illustrated/sweeper/stand_%s_%d"
const _MANS_SHADOW := "illustrated/long-shadows/sweeper_stand_%s_%d"
const _HEAP := "illustrated/leaves/heap_%s"
const _HEAPS_SHADOW := "illustrated/long-shadows/leaves_heap_%s"
const _AIR := "illustrated/leaves/air_%s_%d"

## The leaves on the ground, a child of the event under everything that stands, or null until `build_nodes()`.
var _heap: Heap = null

## The leaves he has blown together. It holds its look weakly, so a freed look draws nothing.
class Heap extends Node2D:
	var _look: WeakRef

	func _init(look: LeafBlowerLook) -> void:
		_look = weakref(look)

	func _draw() -> void:
		var look := _look.get_ref() as LeafBlowerLook
		if look != null:
			look.draw_the_heap(self)

## The man's picture while what flies is in its picture `n`: from the middle of the sweep to one side, across
## to the other and back.
static func _mans_picture(n: int) -> int:
	return SWEEP / 2 - absi(posmod(n + MIDDLE, SWEEP) - SWEEP / 2)

## Which picture of its round what flies is in now.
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
		_shadow.cast_picture_more(StringName(_HEAPS_SHADOW % way), _stance.aside_to_the_ground_ahead() - HEAPS_SHADOW_AT)
		_shadow.cast_picture_more(StringName(_MANS_SHADOW % [way, man / 2]), -MANS_SHADOW_AT)
	else:
		_draw_body_shadow(canvas)
	if way == "north":
		_lay(canvas, _AIR % [way, n], AIR_AT, _stance.aside_to_the_ground_ahead())
	_lay(canvas, _MAN % [way, man], MAN_AT)
	if way != "north":
		_lay(canvas, _AIR % [way, n], AIR_AT, _stance.aside_to_the_ground_ahead())

## Draws the leaves that lie on the ground, on their own node.
func draw_the_heap(canvas: CanvasItem) -> void:
	_lay(canvas, _HEAP % _way(), HEAP_AT, _stance.aside_to_the_ground_ahead())

## Lays `picture` on `canvas` with the ground he stands on, `at` on the picture, at the event's own place or `aside`
## of it.
func _lay(canvas: CanvasItem, picture: String, at: Vector2, aside := Vector2.ZERO) -> void:
	_drawer.paint(canvas, picture, Rect2(aside - at, EventPictures.native_size(picture)))

## Overrides EventLook._step_in_key.
func _step_in_key() -> int:
	return _now()

## The box about his feet that he, his leaves, what flies over them and the shadows of it all are drawn in,
## whichever way he faces.
static func box() -> Rect2:
	var whole := Rect2()
	for laid: Array in [[_MAN % ["east", 0], MAN_AT], [_MANS_SHADOW % ["east", 0], MANS_SHADOW_AT],
			[_HEAP % "east", HEAP_AT], [_HEAPS_SHADOW % "east", HEAPS_SHADOW_AT], [_AIR % ["east", 0], AIR_AT]]:
		var at: Vector2 = laid[1]
		whole = whole.merge(Rect2(-at, EventPictures.native_size(str(laid[0]))))
	return whole

## Overrides EventLook._front_box.
func _front_box() -> Rect2:
	return box()

## Overrides EventLook.shadow_outlines.
func shadow_outlines(origin := Vector2.ZERO) -> Array[PackedVector2Array]:
	return _shadow.outlines(origin) if _shadow != null else _body_shadow_outlines(origin)

## Overrides EventLook.build_nodes.
func build_nodes() -> void:
	if _skip_draw or _heap != null:
		return
	_heap = Heap.new(self)
	_heap.name = "Heap"
	DrawLayer.draw_on(_heap, DrawLayer.Layer.SHADOWS)
	event.add_child(_heap)

## Overrides EventLook.move_nodes.
func move_nodes(_redraw := false) -> void:
	if _heap != null:
		_heap.visible = _shows_anything()
