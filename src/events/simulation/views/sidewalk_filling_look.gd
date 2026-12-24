class_name SidewalkFillingLook
extends EventLook
## A row drawn as a thing that fills its sidewalk (`SidewalkFilling`): the one picture its model has for the sidewalk it
## stands on, laid with its ground on the body's, and its long shadow.

## Its picture on the sidewalk it stands on.
func _here() -> SidewalkFilling.Picture:
	return SidewalkFilling.of(_body.fills_as()).at(_stance.sidewalk_place())

## Overrides EventLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	var here := _here()
	if _shadow != null and _stands_on(canvas):
		_shadow.cast_picture_more(here.shadow(), -here.middle_of_the_shadow())
	var picture := here.picture()
	_drawer.paint(canvas, picture, Rect2(-here.middle(), EventPictures.native_size(picture)))

## The long shadow of its model, and with none drawn (`--polygon-shadows`) the outline of its ground.
##
## Overrides EventLook.shadow_outlines.
func shadow_outlines(origin := Vector2.ZERO) -> Array[PackedVector2Array]:
	if _shadow != null:
		return _shadow.outlines(origin)
	return super(origin)

## Overrides EventLook._ground_line.
func _ground_line() -> float:
	return _stance.footprint().end.y - _stance.center().y
