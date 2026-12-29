class_name RatLook
extends EventLook
## The rat that crosses the escape's basement before her, from its model, in a picture for each of the eight ways it can go. The one that
## only sits there is the room's (`BuildingRooms`).
##
## It runs by the ground it has covered, a bound every `_BOUND` px. **While it waits it sniffs**, its nose up and down again to the
## floor, by its own clock, in the stance its bound begins in: so it may set off from any of these pictures.

## The box one picture fills about its feet, in px.
const BOX := Rect2(-15.0, -15.0, 30.0, 25.0)

const _PICTURE := "illustrated/escape-basement/rat_run_%s_%d"
const _BOUND := 24.0
const _SNIFFING := "illustrated/escape-basement/rat_wait_%s_%d"
## What it shows as it sniffs, one after the other: the first picture of its bound, or, from `_RUNNING_PICTURES` on, one of those
## with its nose up and its nose down. And how long each stands, in seconds.
const _RUNNING_PICTURES := 6
const _SNIFFS: Array[int] = [0, _RUNNING_PICTURES, 0, _RUNNING_PICTURES + 1]
const _SNIFF_FOR := 0.13

var _bounds := Stride.new(_RUNNING_PICTURES, _BOUND)

## Which of its pictures it shows: those of its bound, then those of its sniffing.
func _picture_now() -> int:
	if event.gait_is_moving():
		return _bounds.picture_after(event.path_travelled())
	return _SNIFFS[int(event.clock() / _SNIFF_FOR + event.idle_offset() * _SNIFFS.size()) % _SNIFFS.size()]

## Overrides EventLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	select_view(event.facing_now())
	_hold_the_page(BuildingRooms.GROUP)
	_draw_body_shadow(canvas)
	var now := _picture_now()
	var way := GroundShadow.WAYS[_view_sector]
	var picture := _PICTURE % [way, now] if now < _RUNNING_PICTURES else _SNIFFING % [way, now - _RUNNING_PICTURES]
	# Its feet are in its pictures, so the lift the canvas carries is taken off again.
	_drawer.paint(canvas, picture, Rect2(BOX.position - Vector2(0.0, current_bob()), BOX.size))

## Overrides EventLook._step_in_key.
func _step_in_key() -> int:
	return _picture_now()

## Overrides EventLook._front_box.
func _front_box() -> Rect2:
	return BOX
