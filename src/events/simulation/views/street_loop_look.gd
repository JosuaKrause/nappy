class_name StreetLoopLook
extends EventLook
## A row drawn as a thing that shuts its street from house to house and never stands still (`StreetLoop`): its long shadow
## on the event's own canvas, and the picture its clock is at on two nodes beside it, which wear what turns its numbers
## into colors. Only one in view turns its pictures.
##
## **What stands and what lies flat are sorted apart** (`StreetLoop.Loop.standing()`, `flat()`): the ground it shuts is sorted
## where the thing ends down the screen, and the water on either side of it where the picture begins, so that it lies under
## her and under every pole that stands in it.
##
## **Its picture is on those nodes alone**, so a row drawn so is a silent one: a halo and the picture of what ended a day are
## traced from the event's own drawing, and here that is the shadow.


## A node some parts of the picture are on.
class Moving extends Node2D:
	var _drawer: EventDrawer
	var _loop: StreetLoop.Loop
	var _parts: Array[Rect2]
	var _below: float
	var _number := -1

	## Draws `parts` of the pictures of `loop`, sorted `below` px below the middle of its ground.
	func _init(drawer: EventDrawer, loop: StreetLoop.Loop, parts: Array[Rect2], below: float) -> void:
		name = "Moving"
		_parts = parts
		_below = below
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

	## Where it stands, for a thing with the middle of its ground at `middle`.
	func feet(middle: Vector2) -> Vector2:
		return middle + Vector2(0.0, _below)

	func _draw() -> void:
		var picture := _loop.picture(maxi(_number, 0))
		var whole := Rect2(-_loop.middle() - Vector2(0.0, _below), EventPictures.native_size(picture))
		for part in _parts:
			_drawer.paint_band(self, picture, whole, Rect2(whole.position + part.position, part.size))


## The flat water and what stands, in the order they are drawn; empty until they are built.
var _moving: Array[Node2D] = []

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
	if _skip_draw or not _moving.is_empty():
		return
	var loop := _loop()
	var canvas := EventPictures.native_size(loop.picture(0))
	_moving = [Moving.new(_drawer, loop, loop.flat(canvas), -loop.middle().y),
			Moving.new(_drawer, loop, [loop.standing(canvas)], loop.stands_below())]
	_update_scenery()
	_put_it_beside_the_event.call_deferred()

## Overrides EventLook.enter_tree.
func enter_tree() -> void:
	build_nodes()

func _put_it_beside_the_event() -> void:
	if _moving.is_empty() or _moving[0].is_inside_tree() or not event.is_inside_tree():
		return
	var feet := PackedVector2Array()
	for node: Moving in _moving:
		feet.append(node.feet(event.body_position()))
	event.add_slices_beside_it(_moving, feet)
	move_nodes()

## Overrides EventLook.move_nodes.
func move_nodes(_redraw := false) -> void:
	for node: Moving in _moving:
		if node.is_inside_tree():
			node.global_position = node.feet(event.body_position())
			node.visible = _shows_anything()

## Overrides EventLook.release_nodes.
func release_nodes() -> void:
	for node in _moving:
		if is_instance_valid(node):
			node.queue_free()
	_moving = []

## Overrides EventLook._update_scenery.
func _update_scenery() -> void:
	for node: Moving in _moving:
		node.turn_to(_now())

## The long shadow of its model, and none where shadows are drawn as polygons, as the ground is torn open and not covered.
##
## Overrides EventLook.shadow_outlines.
func shadow_outlines(origin := Vector2.ZERO) -> Array[PackedVector2Array]:
	return _shadow.outlines(origin) if _shadow != null else ([] as Array[PackedVector2Array])
