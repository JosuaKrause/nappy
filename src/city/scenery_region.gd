class_name SceneryRegion
extends Node2D
## **One region of the ground, drawn into the rectangles the grid gives its tiles**: every tile laid here is a
## picture of the composed sheet (`GroundSheet`) drawn into its own rectangle, by what the picture is
## (`GroundPieces`: a floor repeats by its place in the world and is cut at the rectangle, an edge lies flush on
## its band's line, a mark lies on the middle). A region holds the pieces it was laid with and draws them through
## the drawer it was handed, retained until it is laid more.
##
## It keeps which source and which cell of its picture each tile was laid with, since the game asks nothing of
## a tile's rectangle once the picture is laid and a headless run draws no pixels (`source_at()`).

func _init() -> void:
	set_meta(FrameTiming.DRAW_KIND_META, FrameTiming.Draw.SCENERY)

## What every piece is laid through, handed by the ground that makes the region before it enters the tree.
var _drawer: SceneryDrawer
var _sheet: GroundSheet
## Each laid tile's source and the cell of its picture, `Vector3i(source, x, y)`.
var _laid: Dictionary = {}
## The rectangle each piece fills, and the rectangle of the sheet it is drawn from, in laying order.
var _into: Array[Rect2] = []
var _from: Array[Rect2] = []

## Hands the region what its pieces are laid through and the sheet they come from, before it enters the tree.
func use_sheet(sheet: GroundSheet, drawer: SceneryDrawer) -> void:
	_sheet = sheet
	_drawer = drawer

## Lays the picture cell `coords` of source `source` into `rect`, the rectangle `tile` has.
func lay(tile: Vector2i, rect: Rect2, source: int, coords: Vector2i) -> void:
	_laid[tile] = Vector3i(source, coords.x, coords.y)
	var picture := _sheet.picture(source, coords)
	if not picture.has_area():
		return
	match GroundPieces.kind_of(source):
		GroundPieces.Kind.EDGE:
			_lay_edge(rect, source, picture)
		GroundPieces.Kind.MARK:
			_lay_mark(rect, source, picture)
		_:
			_repeat(rect, picture, Vector2.ZERO)
	queue_redraw()

## The source tile `tile` was laid with, or -1 where this region laid none.
func source_at(tile: Vector2i) -> int:
	var laid: Vector3i = _laid.get(tile, Vector3i(-1, -1, -1))
	return laid.x

## The cell of its source's picture tile `tile` was laid with, or (-1, -1) where this region laid none.
func atlas_at(tile: Vector2i) -> Vector2i:
	var laid: Vector3i = _laid.get(tile, Vector3i(-1, -1, -1))
	return Vector2i(laid.y, laid.z)

## Every tile this region laid.
func laid_tiles() -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	tiles.assign(_laid.keys())
	return tiles

## Draws `picture` repeated into `rect`, its repeats starting at `anchor`, one piece for each repeat the
## rectangle crosses.
func _repeat(rect: Rect2, picture: Rect2, anchor: Vector2) -> void:
	# The rectangle that is one whole repeat of the picture, every tile of a block, is the picture itself.
	if rect.size == picture.size and RectCut.offset_of(rect.position, picture.size, anchor) == Vector2.ZERO:
		_into.append(rect)
		_from.append(picture)
		return
	for part in RectCut.parts(rect, picture.size, anchor):
		_into.append(part)
		_from.append(Rect2(picture.position + RectCut.offset_of(part.position, picture.size, anchor),
				part.size))

## An edge: the picture, 32 px across, flush with the side of `rect` its line is on and laid from the
## rectangle's start along it (a street's tile is 32 px long, so it is one piece), and the floor it lies beside
## in what is left of the rectangle.
func _lay_edge(rect: Rect2, source: int, picture: Rect2) -> void:
	var side := GroundPieces.line_side(source)
	var edge := rect
	var rest := rect
	if side.x != 0 and rect.size.x > picture.size.x:
		edge.size.x = picture.size.x
		rest.size.x = rect.size.x - picture.size.x
		if side.x > 0:
			edge.position.x = rect.end.x - picture.size.x
		else:
			rest.position.x = rect.position.x + picture.size.x
	if side.y != 0 and rect.size.y > picture.size.y:
		edge.size.y = picture.size.y
		rest.size.y = rect.size.y - picture.size.y
		if side.y > 0:
			edge.position.y = rect.end.y - picture.size.y
		else:
			rest.position.y = rect.position.y + picture.size.y
	if rest != rect:
		_lay_floor_under(rest, source)
	_repeat(edge, picture, edge.position)

## A mark: its picture on the middle of `rect`, over the floor it marks wherever that is not the whole rectangle.
func _lay_mark(rect: Rect2, source: int, picture: Rect2) -> void:
	if rect.size != picture.size:
		_lay_floor_under(rect, source)
	_into.append(Rect2(rect.get_center() - picture.size * 0.5, picture.size))
	_from.append(picture)

## The floor `source` lies on, repeated into `rect`.
func _lay_floor_under(rect: Rect2, source: int) -> void:
	var under := _sheet.picture(GroundPieces.floor_under(source), Vector2i.ZERO)
	if under.has_area():
		_repeat(rect, under, Vector2.ZERO)

func _draw() -> void:
	var texture := _sheet.texture()
	for index in _into.size():
		_drawer.draw(self, texture, _into[index], _from[index])
