class_name WayDepth
extends Way
## A 3D scene whose depth is the row of the ground. The camera looks straight at the picture's plane, so a
## picture lands on the same pixels as in 2D, and how near a card is to the camera is the ground row under
## it: one depth for a card that stands, a slope for a roof and a van's top, and the car's height picture
## pixel by pixel. The graphics card compares the depths, so the order things are drawn in does not
## matter and all the cards of one page are one draw. The ground and the shadows stay 2D, behind it.
##
## Solid pixels are drawn first and write their depth; with `soft_edges` the see-through ones are drawn
## after them, farthest first, tested against it. Without, a pixel is drawn whole or not at all.

const FAR := 2000.0
## How much nearer each next picture of one thing is, in rows, so that a coat's trim lies on the coat, and
## each next thing, so that two on the very same row keep the order the game has them in.
const NEXT := 0.0005
const NEXT_THING := 0.002

var soft_edges := true

## The cards of one page, in one MultiMesh: those that stay, or those that move.
class Batch extends RefCounted:
	var cards: Array[Card] = []
	var mesh := MultiMesh.new()
	var buffer := PackedFloat32Array()
	var moves := false

	func write(view: Rect2) -> void:
		var at := 0
		for card in cards:
			card.write(buffer, at, view)
			at += STRIDE
		mesh.buffer = buffer

const STRIDE := 20

class Card extends RefCounted:
	var thing: SceneData.Thing
	var piece: SceneData.Piece
	var near := 0.0
	var rect := Rect2()
	var source := Rect2()
	## The ground row at the rect's middle, and how much it falls for each row up.
	var row := 0.0
	var slope := 0.0

	func write(buffer: PackedFloat32Array, at: int, view: Rect2) -> void:
		var middle := rect.get_center() + thing.at - view.position
		buffer[at] = -rect.size.x if piece.mirrored else rect.size.x
		buffer[at + 3] = middle.x
		buffer[at + 5] = rect.size.y
		buffer[at + 7] = -middle.y
		buffer[at + 9] = -slope * rect.size.y
		buffer[at + 10] = 1.0
		buffer[at + 11] = row + thing.at.y - view.position.y + near
		buffer[at + 12] = piece.tint.r
		buffer[at + 13] = piece.tint.g
		buffer[at + 14] = piece.tint.b
		buffer[at + 15] = piece.tint.a
		var shown := piece.source if source.size == piece.source.size else source
		buffer[at + 16] = shown.position.x
		buffer[at + 17] = shown.position.y
		buffer[at + 18] = shown.size.x
		buffer[at + 19] = shown.size.y

var _batches: Array[Batch] = []
var _street: SceneData
var _shadows: Array[WaySorted.Stand] = []

func build(street: SceneData) -> void:
	_street = street
	var world := Way.world_under(self, street)
	for shadow in street.shadows:
		_shadow(world, shadow, null)
	for thing in street.things:
		if thing.shadow != null:
			_shadow(world, thing.shadow, thing)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var shown := get_viewport().get_visible_rect().size * 0.5
	camera.size = shown.y
	camera.near = 1.0
	camera.far = FAR
	camera.position = Vector3(shown.x * 0.5, -shown.y * 0.5, FAR * 0.5)
	var surroundings := Environment.new()
	surroundings.background_mode = Environment.BG_CANVAS
	surroundings.background_canvas_max_layer = 0
	# Asked of the world's own environment, never of the camera's: the 2D under the 3D is drawn only for it.
	var around := WorldEnvironment.new()
	around.environment = surroundings
	add_child(around)
	add_child(camera)
	var sorted := {}
	for thing in street.things:
		for i in thing.pieces.size():
			_cut(sorted, thing, i)
	for key: String in sorted:
		_stand_up(key, sorted[key] as Array[Card])

func _shadow(world: Node2D, shadow: SceneData.Piece, thing: SceneData.Thing) -> void:
	var stand := WaySorted.Stand.new()
	stand.thing = thing
	stand.pieces = [shadow]
	stand.pages = _street.pages
	stand.origin = shadow.rect.position
	stand.position = stand.origin
	world.add_child(stand)
	if thing != null:
		_shadows.append(stand)

## The cards of one picture of a thing: one, or two for a van, whose side stands and whose top is level.
func _cut(sorted: Dictionary, thing: SceneData.Thing, index: int) -> void:
	var piece := thing.pieces[index]
	var rect := piece.rect
	match piece.rises:
		"roof":
			_card(sorted, thing, piece, index, rect, rect.get_center().y + piece.wall, 1.0)
		"map":
			# The body bobs a fraction of a row over the wheels, so the pictures of a car lie that far apart.
			_card(sorted, thing, piece, index, rect, rect.get_center().y + index * 0.7, 1.0)
		"box":
			var level := clampf(roundf(rect.end.y - piece.foot + rect.size.y - piece.wall), 0.0, rect.size.y)
			var top := Rect2(rect.position, Vector2(rect.size.x, level))
			_card(sorted, thing, piece, index, top, top.get_center().y + piece.wall, 1.0)
			_card(sorted, thing, piece, index, Rect2(rect.position + Vector2(0.0, level),
					Vector2(rect.size.x, rect.size.y - level)), piece.foot, 0.0)
		_:
			_card(sorted, thing, piece, index, rect, piece.foot, 0.0)

func _card(sorted: Dictionary, thing: SceneData.Thing, piece: SceneData.Piece, index: int, rect: Rect2,
		row: float, slope: float) -> void:
	if not rect.has_area():
		return
	var card := Card.new()
	card.thing = thing
	card.piece = piece
	card.near = NEXT * index + NEXT_THING * _street.things.find(thing)
	card.rect = rect
	card.row = row
	card.slope = slope
	card.source = Rect2(piece.source.position + (rect.position - piece.rect.position) / piece.rect.size * piece.source.size,
			rect.size / piece.rect.size * piece.source.size)
	var key := "%s %s %s" % ["car" if piece.rises == "map" else "card", piece.page,
			"moves" if thing.pace != Vector2.ZERO else "stays"]
	var list: Array[Card] = []
	(sorted.get_or_add(key, list) as Array[Card]).append(card)

func _stand_up(key: String, cards: Array[Card]) -> void:
	var page := key.get_slice(" ", 1)
	var batch := Batch.new()
	batch.cards = cards
	batch.moves = key.ends_with("moves")
	var texture: Texture2D = _street.pages[page]
	batch.buffer.resize(cards.size() * STRIDE)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = _material(key.get_slice(" ", 0), texture)
	batch.mesh.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh.use_colors = true
	batch.mesh.use_custom_data = true
	batch.mesh.mesh = quad
	batch.mesh.instance_count = cards.size()
	batch.mesh.custom_aabb = AABB(Vector3(-2000.0, -2000.0, -FAR * 0.4), Vector3(5000.0, 5000.0, FAR * 0.8))
	_far_first(batch)
	batch.write(_street.view)
	_batches.append(batch)
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = batch.mesh
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shown)

func _material(kind: String, page: Texture2D) -> ShaderMaterial:
	var solid := ShaderMaterial.new()
	solid.shader = load("res://%s_%s.gdshader" % [kind, "solid" if soft_edges else "hard"])
	_hand(solid, page)
	if soft_edges:
		var edge := ShaderMaterial.new()
		edge.shader = load("res://%s_edge.gdshader" % kind)
		_hand(edge, page)
		solid.next_pass = edge
	return solid

func _hand(material: ShaderMaterial, page: Texture2D) -> void:
	material.set_shader_parameter("page", page)
	material.set_shader_parameter("heights", _street.pages["heights"])
	material.set_shader_parameter("depth_of_a_row", 1.0 / (FAR - 1.0))

func _far_first(batch: Batch) -> void:
	batch.cards.sort_custom(func(a: Card, b: Card) -> bool:
		return a.row + a.thing.at.y + a.near < b.row + b.thing.at.y + b.near)

func follow() -> void:
	for batch in _batches:
		if batch.moves:
			if soft_edges:
				_far_first(batch)
			batch.write(_street.view)
	for stand in _shadows:
		if stand.thing.pace != Vector2.ZERO:
			stand.position = stand.origin + stand.thing.at
			if stand.thing.turned_a_picture:
				stand.queue_redraw()
