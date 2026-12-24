class_name BoomLook
extends SpreadLook
## A door's boom (`BarrierKit.boom()`): its arm goes up and comes down in pictures of `BarrierKit.BOOM_STEP_SECONDS` each,
## from the moment the arm its body follows is raised or lowered (`EventInstance.is_raised()`).
##
## **The body goes at once and the picture after it**, a quarter of a second at most, and nobody meets the arm between:
## she stands `CHECKPOINT_BOOM_RADIUS` and her own radius off its line when it goes up, and it never comes down while she or
## a car is under it (`Crowd._stop_for_gates()`).
##
## **On a street running across it is two nodes.** The arm turns on the upper curb, so raised it stands behind whoever is
## on the road, and the fork and the signs at the lower curb stand before them.

## Whether its arm is up, as last seen, and when that changed on the event's clock. An arm it finds up or down stays so.
var _up := false
var _moved_at := -INF
var _seen := false

## Overrides SpreadLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	var here := _picture_now()
	if canvas == event:
		if _shadow != null:
			_shadow.cast_picture_more(here.shadow(), -here.middle_of_the_shadow())
		elif step() == 0:
			_draw_body_shadow(canvas)
	if not _drawn_by_its_slices(canvas):
		_drawer.paint(canvas, here.picture(), _where(here, Vector2.ZERO))

func _where(here: BarrierKit.Picture, origin: Vector2) -> Rect2:
	return Rect2(origin - here.middle(), EventPictures.native_size(here.picture()))

func _runs_up() -> bool:
	return EventPictures.gate_runs_north_south(event.facing_now())

func _picture_now() -> BarrierKit.Picture:
	return BarrierKit.boom(_runs_up(), step(), event.has_power())

## Which of its pictures the arm is in now, 0 lowered.
func step() -> int:
	if not _seen or event.is_raised() != _up:
		_moved_at = event.clock() if _seen else -INF
		_seen = true
		_up = event.is_raised()
	var last := BarrierKit.boom_steps() - 1
	var gone := last
	if event.clock() - _moved_at < last * BarrierKit.BOOM_STEP_SECONDS:
		gone = 1 + floori((event.clock() - _moved_at) / BarrierKit.BOOM_STEP_SECONDS)
	return gone if _up else last - gone

## The arm's step, and whether its lamps are lit.
##
## Overrides EventLook._step_in_key.
func _step_in_key() -> int:
	return step() * 2 + (1 if event.has_power() else 0)

## The upper curb and the lower one, on a street running across.
##
## Overrides SpreadLook._slice_plan.
func _slice_plan() -> PackedVector2Array:
	if _runs_up():
		return PackedVector2Array()
	var half := _body.obstructs_within()
	return PackedVector2Array([Vector2(0.0, -half), Vector2(0.0, half)])

## Overrides SpreadLook.draw_the_slice.
func draw_the_slice(canvas: CanvasItem, index: int) -> void:
	var here := _picture_now()
	var whole := _where(here, -_slice_feet[index])
	var cut := BarrierKit.BOOM_CUT - _slice_feet[index].y
	var band := whole
	if index == 0:
		band.size.y = cut - whole.position.y
	else:
		band = Rect2(whole.position.x, cut, whole.size.x, whole.end.y - cut)
	_drawer.paint_band(canvas, here.picture(), whole, band)

## The arm at its highest, over the ground its body closes.
##
## Overrides EventLook._front_box.
func _front_box() -> Rect2:
	var box := Rect2()
	for at in BarrierKit.boom_steps():
		box = box.merge(_where(BarrierKit.boom(_runs_up(), at), Vector2.ZERO))
	return box

## The long shadow of the picture it shows. With none drawn (`--polygon-shadows`) its body's while the arm is down, and none
## once it moves: a band across a free road would be the shadow of nothing.
##
## Overrides EventLook.shadow_outlines.
func shadow_outlines(origin := Vector2.ZERO) -> Array[PackedVector2Array]:
	if _shadow != null:
		return _shadow.outlines(origin)
	return super(origin) if step() == 0 else []
