class_name WaySorted
extends Way
## The game's way: every thing is one canvas item sorted by its feet, with the shadows on a layer under
## them. With `slices`, what the count found to be drawn wrong is cut into parts that each stand at
## their own feet: the stroller apart from her, a car into its near and its far half, each bird alone.

class Stand extends Node2D:
	var thing: SceneData.Thing
	var pieces: Array[SceneData.Piece] = []
	var pages := {}
	var origin := Vector2.ZERO

	func _draw() -> void:
		for piece in pieces:
			Way.lay(self, pages, piece, origin)

var slices := false
var _moving: Array[Stand] = []

func build(street: SceneData) -> void:
	var world := Way.world_under(self, street)
	var shadows := Node2D.new()
	var standing := Node2D.new()
	standing.y_sort_enabled = true
	world.add_child(shadows)
	world.add_child(standing)
	for shadow in street.shadows:
		_stand(shadows, street, null, [shadow], shadow.rect.position)
	for thing in street.things:
		var middle := thing.pieces[0].rect.get_center().x if not thing.pieces.is_empty() else 0.0
		if thing.shadow != null:
			_stand(shadows, street, thing, [thing.shadow], thing.shadow.rect.position)
		for part: Part in _parts(thing):
			_stand(standing, street, thing, part.pieces, Vector2(middle, part.row))

class Part extends RefCounted:
	var row := 0.0
	var pieces: Array[SceneData.Piece] = []

	func _init(at_row: float, with: Array[SceneData.Piece]) -> void:
		row = at_row
		pieces = with

func _parts(thing: SceneData.Thing) -> Array[Part]:
	if not slices:
		return [Part.new(thing.row, thing.pieces)]
	if thing.kind == "car":
		return _halves(thing)
	if thing.kind.begins_with("building"):
		return [Part.new(thing.row, thing.pieces)]
	# Every foot a thing has is a part of its own; parts of one foot stay together, in their order.
	var parts: Array[Part] = []
	for piece in thing.pieces:
		if parts.is_empty() or absf(parts[-1].row - piece.foot) > 0.5:
			parts.append(Part.new(piece.foot, []))
		parts[-1].pieces.append(piece)
	return parts

## A car's picture in two: its roof and far side stand at the row its body begins at, and the rows
## under them, its near side, at its wheels.
func _halves(thing: SceneData.Thing) -> Array[Part]:
	var near := thing.pieces[0].foot
	var depth := thing.pieces[0].rect.size.y - 14.0
	var far := Part.new(near - depth * 0.5, [])
	var front := Part.new(near, [])
	for piece in thing.pieces:
		var rows := roundf(piece.rect.size.y * 0.5)
		for lower: bool in [false, true]:
			var band := SceneData.Piece.new()
			band.page = piece.page
			band.mirrored = piece.mirrored
			band.tint = piece.tint
			var from := rows if lower else 0.0
			var tall := piece.rect.size.y - rows if lower else rows
			band.rect = Rect2(piece.rect.position + Vector2(0.0, from), Vector2(piece.rect.size.x, tall))
			band.source = Rect2(piece.source.position + Vector2(0.0, from), Vector2(piece.source.size.x, tall))
			(front if lower else far).pieces.append(band)
	return [far, front]

func _stand(under: Node2D, street: SceneData, thing: SceneData.Thing, pieces: Array[SceneData.Piece],
		at: Vector2) -> void:
	var stand := Stand.new()
	stand.thing = thing
	stand.pieces = pieces
	stand.pages = street.pages
	stand.origin = at
	stand.position = at
	under.add_child(stand)
	if thing != null and thing.pace != Vector2.ZERO:
		_moving.append(stand)

func follow() -> void:
	for stand in _moving:
		stand.position = stand.origin + stand.thing.at
		if stand.thing.turned_a_picture:
			stand.queue_redraw()
