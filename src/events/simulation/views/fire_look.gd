class_name FireLook
extends EventLook
## A burning building: the fire in the windows of the building it stands before, on its roof and on
## its ground floor, and the smoke over them (`BuildingFire`), or the five flames of a fire that
## stands on its own ground.
##
## Two fires share one look. **A fire with a body burns where it stands**: the finale's stairwell
## fire (`EventCatalogue.building_fire()`), which is the hazard there. **A fire with none burns on
## the building its row stands before**: the street fire, *"the fire goes on the building. the
## challenge is the fire truck not the fire"* (PLAYTEST-144, statement 12) and *"it only makes sense
## for the fire to come out of the windows and potentially have some stuff on the roof, too"*
## (inbox #2272 in sandy-heron), which has no body and no shadow to draw, only the picture. With no
## building behind it (a rig's open ground), it burns where it stands like the other.

## The fire on the building it stands before, or null where it burns where it stands, and where that
## building's front has its foot in this event's own space: found on the first ask, since a sited fire
## never moves (`_fire_on_a_front()`).
var _on_a_front: BuildingFire = null

var _front_foot := Vector2.ZERO

var _looked_for_a_front := false

## Overrides EventLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	if _look.picture() != EventDef.Look.BURNING_BUILDING:
		return
	var fire := _fire_on_a_front()
	if fire == null:
		_draw_fire_where_it_stands(canvas)
	else:
		_draw_fire_on_a_front(canvas, fire)

## `_on_a_front`, found on its first ask.
func _fire_on_a_front() -> BuildingFire:
	if not _looked_for_a_front:
		_looked_for_a_front = true
		var facade: BuildingFacade = event.facade_behind() if not _body.has_a_body() else null
		if facade != null:
			_on_a_front = BuildingFire.new(facade)
			_front_foot = facade.foot() - event.global_position
	return _on_a_front

func _draw_fire_on_a_front(canvas: CanvasItem, fire: BuildingFire) -> void:
	var step := BuildingFire.step_at(event.age())
	for part in fire.smoke():
		_drawer.paint_faded(canvas, part.picture_at(step), _moved(part.rect()),
				Transform2D(0.0, _front_foot) * part.outline(), part.shares())
	for piece in fire.pieces():
		_drawer.paint(canvas, piece.picture_at(step), _moved(piece.rect()))
	for overlay in fire.standing_out():
		_drawer.stand(canvas, overlay.picture(), _front_foot + overlay.foot())

func _moved(rect: Rect2) -> Rect2:
	return Rect2(rect.position + _front_foot, rect.size)

## Flames scaled by what the event is currently emitting, so a fire visibly roars, over the body's
## own shadow: five flames 11px apart, spanning the ±31px the 30px body is half of.
func _draw_fire_where_it_stands(canvas: CanvasItem) -> void:
	var strength := maxf(0.2, _share_of_its_peak_now())
	if _body.has_a_body():
		_draw_body_shadow(canvas)
	for i in 5:
		var offset := (i - 2.0) * 11.0
		var flicker := 1.0 + 0.25 * sin(event.age() * 9.0 + i * 1.7)
		var height := (34.0 + i % 2 * 14.0) * strength * flicker
		_drawer.stand(canvas, EventPictures.FLAME, Vector2(offset, 0.0), Vector2(18.0, height))

## The five flames of a fire that burns where it stands are sized off the clock and never hold still; a
## fire on a front shows one picture after another and is drawn anew only for the next
## (`_picture_key()`).
##
## Overrides EventLook._picture_never_settles.
func _picture_never_settles() -> bool:
	return _fire_on_a_front() == null or super()

## A fire on a front adds which pictures of its loops it shows, in the key's `z`, where a walking
## figure has its bob: a fire never walks.
##
## Overrides EventLook._picture_key.
func _picture_key() -> Vector4i:
	var key := super()
	if _fire_on_a_front() != null:
		key.z = BuildingFire.step_at(event.age())
	return key

## Everything a fire on a front draws, which is far more than its own picture: the whole burning
## front, its ground floor and the smoke over it.
##
## Overrides EventLook._front_box.
func _front_box() -> Rect2:
	var fire := _fire_on_a_front()
	return _moved(fire.box()).grow(1.0) if fire != null else Rect2()
