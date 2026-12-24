class_name SidewalkFillingLook
extends EventLook
## A row drawn as a thing that fills its sidewalk (`SidewalkFilling`): the one picture its model has for the sidewalk it
## stands on, laid with its ground on the body's, and its long shadow. Half of the dug-up sidewalks, by the place they are
## at, have the two who work there (`SiteCrew`), on a clock of the site's own that knows nothing of her.

## Overrides EventLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	var here := _stance.filling_picture()
	if _shadow != null and _stands_on(canvas):
		_shadow.cast_picture_more(here.shadow(), -here.middle_of_the_shadow())
	var picture := here.picture()
	_drawer.paint(canvas, picture, Rect2(-here.middle(), EventPictures.native_size(picture)))
	for worker in _crew():
		if _shadow != null and _stands_on(canvas):
			_shadow.cast_picture_more(worker.shadow(_now()), -worker.middle_of_the_shadow())
		var his := worker.picture(_now())
		_drawer.paint(canvas, his, Rect2(-worker.middle(), EventPictures.native_size(his)))

## Who works at it: nobody for a thing without a crew and for every second site.
func _crew() -> Array[SiteCrew.Worker]:
	if _look.picture() != EventDef.Look.ROADWORKS or event.picture_variant() == 0:
		return []
	return SiteCrew.at(_stance.runs_up())

## The site's own time: no two begin their round together.
func _now() -> float:
	return event.clock() + event.idle_offset() * SiteCrew.round_seconds()

## A drawing for each step of the crew's round.
##
## Overrides EventLook._step_in_key.
func _step_in_key() -> int:
	return super() if _crew().is_empty() else SiteCrew.step_at(_now())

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
