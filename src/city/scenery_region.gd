class_name SceneryRegion
extends Node2D
## **One region of the ground, drawn into the rectangles the grid gives its tiles**: every tile laid here is a
## picture of the composed sheet (`GroundSheet`) drawn into its own rectangle, by what the picture is
## (`GroundPieces`: a floor repeats by its place in the world and is cut at the rectangle, an edge lies flush on
## its band's line, a road's whole center line lies down the middle, a mark lies on the middle). A region holds the pieces it was laid with and draws them through
## the drawer it was handed, retained until it is laid more.
##
## It keeps which source and which cell of its picture each tile was laid with (`source_at()`), which the pieces
## it draws do not say: two sources can share a picture, as the grass and the forest do.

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

## Lays the picture cell `coords` of source `source` into `rect`, the rectangle `tile` has. A floor's repeats
## start at `floor_from`, the world's corner but for a floor that repeats from its road's edge
## (`GroundPieces.repeats_from_its_road()`), whose caller hands that edge. A source `GroundPieces` has no row for
## is an engine error and leaves the tile bare.
func lay(tile: Vector2i, rect: Rect2, source: int, coords: Vector2i, floor_from := Vector2.ZERO) -> void:
	if not GroundPieces.has_row(source):
		push_error("the ground source %d has no row in GroundPieces, so tile %s is not laid" % [source, tile])
		assert(false, "every ground source has a row in GroundPieces")
		return
	_laid[tile] = Vector3i(source, coords.x, coords.y)
	match GroundPieces.kind_of(source):
		GroundPieces.Kind.FLOOR:
			_repeat(rect, _sheet.picture(source, coords), floor_from)
		GroundPieces.Kind.EDGE:
			_lay_edge(rect, source, coords, floor_from)
		GroundPieces.Kind.MIDDLE:
			_lay_middle(rect, source, coords)
		GroundPieces.Kind.MARK:
			_lay_mark(rect, source, coords, floor_from)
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
## rectangle crosses. A picture the sheet does not have draws nothing.
func _repeat(rect: Rect2, picture: Rect2, anchor: Vector2) -> void:
	if not picture.has_area():
		return
	# The rectangle that is one whole repeat of the picture, every tile of a block, is the picture itself.
	if rect.size == picture.size and RectCut.offset_of(rect.position, picture.size, anchor) == Vector2.ZERO:
		_into.append(rect)
		_from.append(picture)
		return
	for part in RectCut.parts(rect, picture.size, anchor):
		_into.append(part)
		_from.append(Rect2(picture.position + RectCut.offset_of(part.position, picture.size, anchor),
				part.size))

## An edge: the picture, 32 px across, flush with the side of `rect` its line is on, and the floor it lies
## beside in what is left of the rectangle. A rectangle narrower than the picture has the part of it at the
## line. Along the line it is laid by its place in the world, as a floor is, so the line runs on over a tile's
## joint whatever the tiles along it measure.
func _lay_edge(rect: Rect2, source: int, coords: Vector2i, floor_from := Vector2.ZERO) -> void:
	var picture := _sheet.picture(source, coords)
	if not picture.has_area():
		return
	var side := GroundPieces.line_side(source)
	var edge := rect
	var rest := rect
	var anchor := floor_from
	if side.x != 0:
		anchor.x = rect.end.x - picture.size.x if side.x > 0 else rect.position.x
		if rect.size.x > picture.size.x:
			edge.position.x = anchor.x
			edge.size.x = picture.size.x
			rest.size.x = rect.size.x - picture.size.x
			rest.position.x = rect.position.x if side.x > 0 else edge.end.x
	else:
		anchor.y = rect.end.y - picture.size.y if side.y > 0 else rect.position.y
		if rect.size.y > picture.size.y:
			edge.position.y = anchor.y
			edge.size.y = picture.size.y
			rest.size.y = rect.size.y - picture.size.y
			rest.position.y = rect.position.y if side.y > 0 else edge.end.y
	if rest != rect:
		_lay_floor_under(rest, source, floor_from)
	_repeat(edge, picture, anchor)

## A road's whole center line: each half of it an edge of its half of `rect`, so the two meet on the middle.
func _lay_middle(rect: Rect2, source: int, coords: Vector2i) -> void:
	var halves := GroundPieces.halves_of(source)
	var before := rect
	var after := rect
	if GroundPieces.line_side(halves[0]).x != 0:
		before.size.x = rect.size.x * 0.5
		after.size.x = before.size.x
		after.position.x = before.end.x
	else:
		before.size.y = rect.size.y * 0.5
		after.size.y = before.size.y
		after.position.y = before.end.y
	_lay_edge(before, halves[0], coords)
	_lay_edge(after, halves[1], coords)

## A mark: its picture on the middle of `rect`, over its floor wherever that is not the whole rectangle. A crack
## in paving laid in slabs is a picture of its own slabs, so it stands where they fall in with the paving's,
## as near the middle as that is, and is cut at the rectangle.
func _lay_mark(rect: Rect2, source: int, coords: Vector2i, floor_from := Vector2.ZERO) -> void:
	var picture := _sheet.picture(source, coords)
	if not picture.has_area():
		return
	if rect.size != picture.size:
		_lay_floor_under(rect, source, floor_from)
	var at := rect.get_center() - picture.size * 0.5
	if GroundPieces.is_laid_in_slabs(source):
		var pattern := Vector2(GroundPieces.slab_width(source), picture.size.y)
		at = floor_from + ((at - floor_from) / pattern).round() * pattern
	var shown := Rect2(at, picture.size).intersection(rect)
	_into.append(shown)
	_from.append(Rect2(picture.position + shown.position - at, shown.size))

## The floor `source` lies on, repeated into `rect` from `floor_from`.
func _lay_floor_under(rect: Rect2, source: int, floor_from := Vector2.ZERO) -> void:
	_repeat(rect, _sheet.picture(GroundPieces.floor_under(source), Vector2i.ZERO), floor_from)

func _draw() -> void:
	var texture := _sheet.texture()
	for index in _into.size():
		_drawer.draw(self, texture, _into[index], _from[index])
