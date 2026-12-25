class_name FireLook
extends EventLook
## A burning building: the fire in the windows of the building it stands before, on its roof and on
## its ground floor, and the smoke over them (`BuildingFire`), or the flames on the
## stairs of the escape's building.
##
## Two fires share one look. **A fire with a body burns on the stairs**: the finale's stairwell
## fire (`EventCatalogue.building_fire()`), which is the hazard there. Its flames are the burning building's, set
## on the steps, over her and between the rails of the two flights (`BuildingRooms`, which has the fire's light, smoke
## and sparks too). They keep their own color in the stairwell's red light, and are brighter and darker with what the
## fire costs at the moment. **A fire with none burns on
## the building its row stands before**: the street fire, *"the fire goes on the building. the
## challenge is the fire truck not the fire"* (PLAYTEST-144, statement 12) and *"it only makes sense
## for the fire to come out of the windows and potentially have some stuff on the roof, too"*
## (inbox #2272 in sandy-heron), which has no body and no shadow to draw, only the picture. With no
## building behind it (a rig's open ground), it burns where it stands, as five flames.
##
## **A fire on a front stands at the wall and not at the row's own feet**, which are out on the sidewalk: it is
## drawn on a node of its own at the front's foot (`OnTheFront`), so whoever walks between the row and the wall
## passes before the burning shop and not behind it.

## How far before the wall's foot the fire sorts: over the building, whose foot that is, and under everybody on
## the sidewalk.
const _BEFORE_THE_WALL := 1.0

## The flames on the stairs: the pictures of their loop, and where one lies from the row's own feet.
const _ON_THE_STAIRS := "illustrated/escape-rooms/fire_%d"
const _ON_THE_STAIRS_PICTURES := 8
const _ON_THE_STAIRS_BOX := Rect2(-89.0, -58.0, 104.0, 179.0)
## How bright those flames are while the fire costs least, as a share of their own color.
const _AT_ITS_LEAST := 0.75

## The fire on the building it stands before, or null where it burns where it stands, and where that
## building's front has its foot in this event's own space: found on the first ask, since a sited fire
## never moves (`_fire_on_a_front()`).
var _on_a_front: BuildingFire = null

var _front_foot := Vector2.ZERO

var _looked_for_a_front := false

## The node the fire on a front or on the stairs is drawn on, from the first drawn frame it is in the tree, or null.
var _at_the_wall: OnTheFront = null

## **The fire on a front, at the foot of its wall**: it draws through the look that made it
## (`draw_at_the_wall()`), which it holds weakly, as a café's slice does, so with its look gone it draws nothing.
class OnTheFront extends Node2D:
	var _look: WeakRef

	func _init(look: FireLook) -> void:
		_look = weakref(look)

	func _draw() -> void:
		var look := _look.get_ref() as FireLook
		if look != null:
			look.draw_at_the_wall(self)

## The fire on `canvas`, the node at the wall or on the stairs, as it lies about the row's own feet.
func draw_at_the_wall(canvas: OnTheFront) -> void:
	if _body.has_a_body():
		_draw_fire_on_the_stairs(canvas)
		return
	_draw_fire_on_a_front(canvas, _fire_on_a_front(), Vector2.UP * _BEFORE_THE_WALL)

## Overrides EventLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	if _look.picture() != EventDef.Look.BURNING_BUILDING or (canvas == event and _at_the_wall != null):
		return
	if _body.has_a_body():
		if canvas != event:
			_draw_fire_on_the_stairs(canvas)
		return
	var fire := _fire_on_a_front()
	if fire == null:
		_draw_fire_where_it_stands(canvas)
	else:
		_draw_fire_on_a_front(canvas, fire, _front_foot)

## Stands the fire's node at the wall, or on the stairs over her, on the first drawn frame the event is in the tree, shows it while the event
## is and draws it again for its next pictures.
##
## Overrides EventLook.move_nodes.
func move_nodes(redraw := false) -> void:
	if _at_the_wall == null:
		var on_the_stairs := _body.has_a_body()
		if not event.is_inside_tree() or event.get_parent() == null \
				or (not on_the_stairs and _fire_on_a_front() == null):
			return
		if on_the_stairs:
			_drawer.hold(BuildingRooms.GROUP)
		var at := event.global_position
		if not on_the_stairs:
			at += _front_foot + Vector2.DOWN * _BEFORE_THE_WALL
		_at_the_wall = OnTheFront.new(self)
		_at_the_wall.name = "FireOnTheFront"
		_at_the_wall.position = at
		event.add_beside_it(_at_the_wall, DrawLayer.Layer.OVERHANGS if on_the_stairs else DrawLayer.Layer.ENTITIES)
		_at_the_wall.global_position = at
		_at_the_wall.reset_physics_interpolation()
		event.queue_redraw()
	_at_the_wall.visible = _shows_anything()
	if _body.has_a_body():
		var own := BuildingRooms.own_light(event.light_over_it())
		var bright := lerpf(_AT_ITS_LEAST, 1.0, _share_of_its_peak_now())
		_at_the_wall.self_modulate = Color(own.r * bright, own.g * bright, own.b * bright)
	if redraw:
		_at_the_wall.queue_redraw()

## Overrides EventLook.release_nodes.
func release_nodes() -> void:
	if _at_the_wall != null and _body.has_a_body():
		_drawer.let_go(BuildingRooms.GROUP)
	if _at_the_wall != null and is_instance_valid(_at_the_wall):
		_at_the_wall.queue_free()
	_at_the_wall = null

## A rim round the fire stands behind the fire, at the wall.
##
## Overrides EventLook.rim_holder.
func rim_holder() -> Node2D:
	return _at_the_wall

## `_on_a_front`, found on its first ask.
func _fire_on_a_front() -> BuildingFire:
	if not _looked_for_a_front:
		_looked_for_a_front = true
		var facade: BuildingFacade = event.facade_behind() if not _body.has_a_body() else null
		if facade != null:
			_on_a_front = BuildingFire.new(facade)
			_front_foot = facade.foot() - event.global_position
	return _on_a_front

## `fire` on `canvas`, with the front's foot at `foot` in the canvas's own space.
func _draw_fire_on_a_front(canvas: CanvasItem, fire: BuildingFire, foot: Vector2) -> void:
	var step := BuildingFire.step_at(event.age())
	for part in fire.smoke():
		_drawer.paint_faded(canvas, part.picture_at(step), _moved(part.rect(), foot),
				Transform2D(0.0, foot) * part.outline(), part.shares())
	for piece in fire.pieces():
		_drawer.paint(canvas, piece.picture_at(step), _moved(piece.rect(), foot))
	for overlay in fire.standing_out():
		_drawer.lay(canvas, overlay, foot)

static func _moved(rect: Rect2, foot: Vector2) -> Rect2:
	return Rect2(rect.position + foot, rect.size)

## The flames on the stairs, in the picture of their loop the fire is at.
func _draw_fire_on_the_stairs(canvas: CanvasItem) -> void:
	_drawer.paint(canvas, _ON_THE_STAIRS % posmod(BuildingFire.step_at(event.age()), _ON_THE_STAIRS_PICTURES),
			_ON_THE_STAIRS_BOX)

## Flames scaled by what the event is currently emitting, so a fire visibly roars: five flames 11px apart.
func _draw_fire_where_it_stands(canvas: CanvasItem) -> void:
	var strength := maxf(0.2, _share_of_its_peak_now())
	for i in 5:
		var offset := (i - 2.0) * 11.0
		var flicker := 1.0 + 0.25 * sin(event.age() * 9.0 + i * 1.7)
		var height := (34.0 + i % 2 * 14.0) * strength * flicker
		_drawer.stand(canvas, EventPictures.FLAME, Vector2(offset, 0.0), Vector2(18.0, height))

## The five flames of a fire that burns where it stands are sized off the clock and never hold still; a
## fire on a front or on the stairs shows one picture after another and is drawn anew only for the next
## (`_step_in_key()`).
##
## Overrides EventLook._picture_never_settles.
func _picture_never_settles() -> bool:
	return (_fire_on_a_front() == null and not _body.has_a_body()) or super()

## Which pictures of its loops a fire on a front or on the stairs shows, for the key, in the place of a walking figure's
## step: a fire never walks.
##
## Overrides EventLook._step_in_key.
func _step_in_key() -> int:
	return BuildingFire.step_at(event.age()) if _fire_on_a_front() != null or _body.has_a_body() else super()

## Everything a fire on a front draws, which is far more than its own picture: the whole burning
## front, its ground floor and the smoke over it.
##
## Overrides EventLook._front_box.
func _front_box() -> Rect2:
	if _body.has_a_body():
		return _ON_THE_STAIRS_BOX
	var fire := _fire_on_a_front()
	return _moved(fire.box(), _front_foot).grow(1.0) if fire != null else Rect2()
