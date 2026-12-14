class_name Way
extends Node
## One way of drawing the street. `build()` stands it up, `follow()` brings it to where the street's things
## are now, `extra_viewports()` names what it draws into beside the screen.

func build(_street: SceneData) -> void:
	pass

func follow() -> void:
	pass

func extra_viewports() -> Array[RID]:
	return []

## Draws `piece` on `canvas` as the game does, with `origin` the canvas's own place in the world.
static func lay(canvas: CanvasItem, pages: Dictionary, piece: SceneData.Piece, origin: Vector2) -> void:
	var page: Texture2D = pages[piece.page]
	var rect := Rect2(piece.rect.position + piece.at - origin, piece.rect.size)
	if not piece.mirrored:
		canvas.draw_texture_rect_region(page, rect, piece.source, piece.tint)
		return
	var middle := rect.get_center().x
	canvas.draw_set_transform_matrix(Transform2D(Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2(middle, 0.0)))
	canvas.draw_texture_rect_region(page, Rect2(Vector2(-rect.size.x * 0.5, rect.position.y), rect.size),
			piece.source, piece.tint)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

## The camera of the 2D ways: the street's view filling the screen, two screen pixels to a world pixel.
static func stand_at(view: Rect2) -> Transform2D:
	return Transform2D(0.0, Vector2(2.0, 2.0), 0.0, -view.position * 2.0)

## The 2D world of a way under `way`, seen by that camera, with the street's ground in it.
static func world_under(way: Way, street: SceneData) -> Node2D:
	var world := Node2D.new()
	way.add_child(world)
	way.get_viewport().canvas_transform = stand_at(street.view)
	if street.ground != null:
		var ground := Sprite2D.new()
		ground.texture = street.ground
		ground.centered = false
		ground.position = street.view.position
		ground.scale = street.view.size / street.ground.get_size()
		world.add_child(ground)
	return world
