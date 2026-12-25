class_name RatLook
extends EventLook
## The rat that crosses the escape's basement before her, from its model, in a picture for each of the eight ways it can go. The one that
## only sits there is the room's (`BuildingRooms`).
##
## It runs by the ground it has covered, a bound every `_BOUND` px, so it stands still while it waits.

## The box one picture fills about its feet, in px.
const BOX := Rect2(-15.0, -15.0, 30.0, 25.0)

const _PICTURE := "illustrated/escape-basement/rat_run_%s_%d"
const _BOUND := 24.0

var _bounds := Stride.new(6, _BOUND)

## Overrides EventLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	select_view(event.facing_now())
	_hold_the_page(BuildingRooms.GROUP)
	_draw_body_shadow(canvas)
	# Its feet are in its pictures, so the lift the canvas carries is taken off again.
	_drawer.paint(canvas, _PICTURE % [GroundShadow.WAYS[_view_sector], _bounds.picture_after(event.path_travelled())],
			Rect2(BOX.position - Vector2(0.0, current_bob()), BOX.size))

## Overrides EventLook._step_in_key.
func _step_in_key() -> int:
	return _bounds.picture_after(event.path_travelled())

## Overrides EventLook._front_box.
func _front_box() -> Rect2:
	return BOX
