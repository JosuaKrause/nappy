class_name WayShader
extends Way
## 2D with the heights compared by a shader. What is deep on the ground or high over it (buildings, cars,
## vans) is drawn twice: into a picture of heights of the screen's size, and, sorted by its feet, onto the
## screen. Then everybody who stands on one line of the ground is drawn, sorted by their feet, and leaves
## out the pixels where that picture is the higher. Two deep things are still sorted by their feet.

const ROWS_OVER := 400.0

var _sorted: Array[WaySorted.Stand] = []
var _target: SubViewport

func extra_viewports() -> Array[RID]:
	return [_target.get_viewport_rid()]

func build(street: SceneData) -> void:
	_target = SubViewport.new()
	_target.size = Vector2i(1280, 720)
	_target.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_target.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	_target.transparent_bg = true
	_target.disable_3d = true
	add_child(_target)
	var world := Way.world_under(self, street)
	var shadows := Node2D.new()
	var deep := Node2D.new()
	var upright := Node2D.new()
	for layer: Node2D in [shadows, deep, upright]:
		layer.y_sort_enabled = layer != shadows
		world.add_child(layer)
	var first := street.view.position.y - ROWS_OVER
	var compare := ShaderMaterial.new()
	compare.shader = load("res://upright.gdshader")
	compare.set_shader_parameter("heights", _target.get_texture())
	compare.set_shader_parameter("first_row", first)
	upright.material = compare
	var heights := Node2D.new()
	_target.canvas_transform = Way.stand_at(street.view)
	heights.y_sort_enabled = true
	var write := ShaderMaterial.new()
	write.shader = load("res://height.gdshader")
	write.set_shader_parameter("first_row", first)
	heights.material = write
	_target.add_child(heights)
	for shadow in street.shadows:
		_sorted_stand(shadows, street, null, [shadow], shadow.rect.position)
	for thing in street.things:
		if thing.pieces.is_empty():
			continue
		if thing.shadow != null:
			_sorted_stand(shadows, street, thing, [thing.shadow], thing.shadow.rect.position)
		var middle := thing.pieces[0].rect.get_center().x
		if _is_deep(thing):
			_sorted_stand(deep, street, thing, thing.pieces, Vector2(middle, thing.row))
			_write_heights(heights, street, thing, Vector2(middle, thing.pieces[0].foot))
			continue
		for piece in thing.pieces:
			if _sorted.is_empty() or _sorted[-1].thing != thing or _sorted[-1].get_parent() != upright \
					or absf(_sorted[-1].origin.y - piece.foot) > 0.5:
				_sorted_stand(upright, street, thing, [], Vector2(middle, piece.foot))
			_sorted[-1].pieces.append(piece)

func _is_deep(thing: SceneData.Thing) -> bool:
	return thing.kind == "building" or thing.pieces.any(func(piece: SceneData.Piece) -> bool:
		return piece.rises != "up")

func _sorted_stand(under: Node2D, street: SceneData, thing: SceneData.Thing,
		pieces: Array[SceneData.Piece], at: Vector2) -> void:
	var stand := WaySorted.Stand.new()
	stand.thing = thing
	stand.pieces = pieces
	stand.pages = street.pages
	stand.origin = at
	stand.position = at
	stand.use_parent_material = true
	under.add_child(stand)
	_sorted.append(stand)

func _write_heights(under: Node2D, street: SceneData, thing: SceneData.Thing, at: Vector2) -> void:
	var high := HeightStand.new()
	high.street = street
	high.thing = thing
	high.origin = at
	high.position = at
	high.use_parent_material = true
	under.add_child(high)
	_high_stands.append(high)

var _high_stands: Array[HeightStand] = []

## What a deep thing puts into the picture of heights: a wall and a roof for a building, each a plain
## rectangle, with the units on the roof over them; the car's height picture once; a van's own picture.
class HeightStand extends Node2D:
	var street: SceneData
	var thing: SceneData.Thing
	var origin := Vector2.ZERO

	func _draw() -> void:
		if thing.kind == "building":
			_draw_building()
			return
		var piece := thing.pieces[0]
		var told := _copy(piece)
		if piece.rises == "map":
			told.page = "heights"
			told.tint = Color(0.5, 0.0, 0.0)
		else:
			told.tint = Color(0.0, piece.wall / 255.0, 0.0)
		Way.lay(self, street.pages, told, origin)

	func _copy(piece: SceneData.Piece) -> SceneData.Piece:
		var told := SceneData.Piece.new()
		told.page = piece.page
		told.source = piece.source
		told.rect = piece.rect
		told.mirrored = piece.mirrored
		return told

	func _draw_building() -> void:
		var front := Rect2()
		var roof := Rect2()
		var wall := 0.0
		for piece in thing.pieces:
			if piece.rises == "roof":
				roof = piece.rect if not roof.has_area() else roof.merge(piece.rect)
				wall = piece.wall
			elif absf(piece.foot - thing.row) < 0.5:
				front = piece.rect if not front.has_area() else front.merge(piece.rect)
		if front.has_area():
			draw_rect(Rect2(front.position - origin, front.size), Color(0.0, 0.0, 0.0))
		if roof.has_area():
			draw_rect(Rect2(roof.position - origin, roof.size), Color(1.0, wall / 255.0, 0.0))
		for piece in thing.pieces:
			if piece.rises == "up" and absf(piece.foot - thing.row) >= 0.5:
				# A unit on the roof stands at its own foot, north of the wall's: its ground row less the wall.
				var told := _copy(piece)
				told.tint = Color(0.0, 0.0, 0.0)
				Way.lay(self, street.pages, told, origin)

func follow() -> void:
	for stand in _sorted:
		if stand.thing != null and stand.thing.pace != Vector2.ZERO:
			stand.position = stand.origin + stand.thing.at
			if stand.thing.turned_a_picture:
				stand.queue_redraw()
	for high in _high_stands:
		if high.thing.pace != Vector2.ZERO:
			high.position = high.origin + high.thing.at
