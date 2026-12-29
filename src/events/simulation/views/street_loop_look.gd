class_name StreetLoopLook
extends EventLook
## A row drawn as a thing that shuts its street from house to house (`StreetLoop`): each of its parts
## on a node of its own beside the event, sorted where that part stands, so that she is before one barricade and behind the next
## and what lies in the ground is under her. What moves wears what turns its numbers into colors, and is
## drawn again when its clock is at another picture; what stands still is drawn once. Only one in view turns its pictures.
##
## **Its picture is on those nodes alone**, so a row drawn so is a silent one: a halo and the picture of what ended a day are
## traced from the event's own drawing, and here there is none. Its long shadow is the event's, one picture, where it has one
## (`StreetLoop.Loop.shadow()`): the fence round street works and a fallen house front do, the burst water main does not ("don't draw a
## shadow for water main breaks", PLAYTEST-66).


## A node one part of it is on.
class Laid extends Node2D:
	var _drawer: EventDrawer
	var _part: StreetLoop.Part
	var _picture: String

	func _init(drawer: EventDrawer, part: StreetLoop.Part) -> void:
		name = "Laid"
		_drawer = drawer
		_part = part
		_picture = part.picture_at(0.0)
		material = drawer.material_of(_picture)
		modulate = part.color()
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	## Shows the picture at `seconds` on the thing's own clock, drawn again only when it is another one.
	func turn_to(seconds: float) -> void:
		var picture := _part.picture_at(seconds)
		if picture == _picture:
			return
		_picture = picture
		queue_redraw()

	## Where it stands, for a thing with the middle of its ground at `middle`.
	func feet(middle: Vector2) -> Vector2:
		return middle + Vector2(0.0, _part.piece().foot())

	func _draw() -> void:
		var whole := Rect2(-_part.middle() - Vector2(0.0, _part.piece().foot()), EventPictures.native_size(_picture))
		for shown in _part.piece().parts():
			_drawer.paint_band(self, _picture, whole,
					Rect2(whole.position + shown.position, shown.size) if shown.has_area() else whole)


## Its parts, in the order they are drawn; empty until they are built.
var _laid: Array[Node2D] = []
## Those of them that turn their pictures.
var _turning: Array[Laid] = []

## Its pictures for the street it stands on.
func _loop() -> StreetLoop.Loop:
	return _stance.street_loop()

## Its own time: no two begin their round together.
func _now() -> float:
	return event.clock() + event.idle_offset() * _loop().lasts()

## Nothing of it is on the event's own canvas but its shadow.
##
## Overrides EventLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	if _loop().shadow() != &"" and _shadow != null and _stands_on(canvas):
		_shadow.cast_picture_more(_loop().shadow(), -_loop().middle_of_the_shadow())

## The long shadow of its model, and with none drawn (`--polygon-shadows`) the outline of its ground.
##
## Overrides EventLook.shadow_outlines.
func shadow_outlines(origin := Vector2.ZERO) -> Array[PackedVector2Array]:
	return _shadow.outlines(origin) if _shadow != null else super(origin)

## Overrides EventLook.build_nodes.
func build_nodes() -> void:
	if _skip_draw or not _laid.is_empty():
		return
	for part in _loop().parts():
		var node := Laid.new(_drawer, part)
		_laid.append(node)
		if part.moves():
			_turning.append(node)
	_update_scenery()
	_put_it_beside_the_event.call_deferred()

## Overrides EventLook.enter_tree.
func enter_tree() -> void:
	build_nodes()

func _put_it_beside_the_event() -> void:
	if _laid.is_empty() or _laid[0].is_inside_tree() or not event.is_inside_tree():
		return
	var feet := PackedVector2Array()
	for node: Laid in _laid:
		feet.append(node.feet(event.body_position()))
	event.add_slices_beside_it(_laid, feet)
	move_nodes()

## Overrides EventLook.move_nodes.
func move_nodes(_redraw := false) -> void:
	for node: Laid in _laid:
		if node.is_inside_tree():
			node.global_position = node.feet(event.body_position())
			node.visible = _shows_anything()

## Overrides EventLook.release_nodes.
func release_nodes() -> void:
	super()
	for node in _laid:
		if is_instance_valid(node):
			node.queue_free()
	_laid = []
	_turning = []

## Overrides EventLook._update_scenery.
func _update_scenery() -> void:
	if _turning.is_empty():
		return
	var now := _now()
	for node in _turning:
		node.turn_to(now)
