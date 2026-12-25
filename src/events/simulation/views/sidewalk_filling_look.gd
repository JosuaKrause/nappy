class_name SidewalkFillingLook
extends EventLook
## A row drawn as a thing that fills its sidewalk (`SidewalkFilling`): the one picture its model has for the sidewalk it
## stands on, laid with its ground on the body's, its long shadow, and who is there (`SidewalkFilling.Picture.people()`), on a
## clock of the place's own that knows nothing of her. Half of the dug-up sidewalks, by the place they are at, have nobody.

## Overrides EventLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	var here := _stance.filling_picture()
	if _shadow != null and _stands_on(canvas):
		_shadow.cast_picture_more(here.shadow(), -here.middle_of_the_shadow())
	var picture := here.picture()
	_drawer.paint(canvas, picture, Rect2(-here.middle(), EventPictures.native_size(picture)))
	var people := _people()
	var now := 0.0 if people.is_empty() else _now(people[0])
	for one in people:
		if one.has_shadows() and _shadow != null and _stands_on(canvas):
			_shadow.cast_picture_more(one.shadow(now), -one.middle_of_the_shadow())
		var shown := one.picture(now)
		_drawer.paint(canvas, shown, Rect2(-one.middle(), EventPictures.native_size(shown)))

## Who is there: nobody at every second place of a thing that has people at times alone.
func _people() -> Array[PlacePerson]:
	var here := _stance.filling_picture()
	if here.is_left_alone_at_times() and event.picture_variant() == 0:
		return []
	return here.people()

## The place's own time, for `somebody` there: no two places begin their round together.
func _now(somebody: PlacePerson) -> float:
	return event.clock() + event.idle_offset() * somebody.round_seconds()

## A drawing for each step of the round of who is there.
##
## Overrides EventLook._step_in_key.
func _step_in_key() -> int:
	var people := _people()
	return super() if people.is_empty() else people[0].step_at(_now(people[0]))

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
