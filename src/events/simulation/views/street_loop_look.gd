class_name StreetLoopLook
extends EventLook
## A row drawn as a thing that shuts its street from house to house and never stands still (`StreetLoop`): its long shadow
## on the event's own canvas, and the picture its clock is at on a node beside it, which stands where the thing ends down
## the screen and wears what turns its numbers into colors. Only one in view turns its pictures.


## The node the picture is on.
class Moving extends Node2D:
	var _drawer: EventDrawer
	var _loop: StreetLoop.Loop
	var _number := -1

	func _init(drawer: EventDrawer, loop: StreetLoop.Loop) -> void:
		name = "Moving"
		_drawer = drawer
		_loop = loop
		material = drawer.material_of(loop.picture(0))
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	## Shows the picture at `seconds` on the thing's own clock, drawn again only when it is another one.
	func turn_to(seconds: float) -> void:
		var number := _loop.number_at(seconds)
		if number == _number:
			return
		_number = number
		queue_redraw()

	## The number of the picture it shows.
	func shown() -> int:
		return _number

	func _draw() -> void:
		var picture := _loop.picture(maxi(_number, 0))
		_drawer.paint(self, picture, Rect2(-_loop.middle() - Vector2(0.0, _loop.stands_below()),
				EventPictures.native_size(picture)))


var _moving: Moving

## Its pictures for the street it stands on.
func _loop() -> StreetLoop.Loop:
	return _stance.street_loop()

## Its own time: no two begin their round together.
func _now() -> float:
	return event.clock() + event.idle_offset() * _loop().lasts()

## Overrides EventLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	if _shadow != null and _stands_on(canvas):
		_shadow.cast_picture_more(_loop().shadow(), -_loop().middle())

## Overrides EventLook.build_nodes.
func build_nodes() -> void:
	if _skip_draw or _moving != null:
		return
	_moving = Moving.new(_drawer, _loop())
	_moving.turn_to(_now())
	_put_it_beside_the_event.call_deferred()

## Overrides EventLook.enter_tree.
func enter_tree() -> void:
	build_nodes()

func _put_it_beside_the_event() -> void:
	if _moving == null or _moving.is_inside_tree() or not event.is_inside_tree():
		return
	event.add_slices_beside_it([_moving] as Array[Node2D], PackedVector2Array([_feet()]))
	move_nodes()

func _feet() -> Vector2:
	return event.body_position() + Vector2(0.0, _loop().stands_below())

## Overrides EventLook.move_nodes.
func move_nodes(_redraw := false) -> void:
	if _moving != null and _moving.is_inside_tree():
		_moving.global_position = _feet()
		_moving.visible = _shows_anything()

## Overrides EventLook.release_nodes.
func release_nodes() -> void:
	if is_instance_valid(_moving):
		_moving.queue_free()
	_moving = null

## Overrides EventLook._update_scenery.
func _update_scenery() -> void:
	if _moving != null:
		_moving.turn_to(_now())

## The long shadow of its model, and none where shadows are drawn as polygons, as the ground is torn open and not covered.
##
## Overrides EventLook.shadow_outlines.
func shadow_outlines(origin := Vector2.ZERO) -> Array[PackedVector2Array]:
	return _shadow.outlines(origin) if _shadow != null else ([] as Array[PackedVector2Array])
