class_name ShadeArea
extends RefCounted
## A patch of shade on one surface: polygons that never overlap, so that filling all of them in one
## translucent dark darkens no spot twice, however many shadows were laid on it. What lies on a roof
## and what falls from one onto the street are each one of these (`RoofShadows`), drawn by
## `ShadowDrawer.shade()`.
##
## Two shadows that overlap are one shadow: `lay()` keeps of a new polygon only what is not shaded
## yet. No piece has a hole, since a filled polygon cannot show one: a cut that would leave one is
## made in two halves, each with a notch.

## The smallest piece kept, in px². A thinner sliver is what rounding leaves between two pieces that
## share an edge, shows nothing and cannot always be cut into triangles.
const LEAST_PIECE := 0.25
## How close two corners of a piece may stand, in px, before they are one.
const ONE_CORNER := 0.01

## The pieces, none overlapping another and none with a hole.
var _pieces: Array[PackedVector2Array] = []
## What `triangles()` answers, cut once: a patch is drawn again each time its canvas is.
var _triangles := PackedVector2Array()

## The four corners of `rect` as a polygon.
static func corners(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
			Vector2(rect.position.x, rect.end.y)])

## The whole of `tile`, as a polygon in world coordinates, where the map's grid (`grid`) lays it.
static func full_tile(tile: Vector2i, grid: TileGrid) -> PackedVector2Array:
	return corners(grid.rect_of(Rect2i(tile, Vector2i.ONE)))

## The shaded half of a corner `tile`, as a polygon in world coordinates, where the map's grid
## (`grid`) lays it.
static func corner_of_tile(tile: Vector2i, grid: TileGrid) -> PackedVector2Array:
	var origin := grid.start_of(tile)
	var size := grid.size_of(tile)
	# North-west, north-east, south-west: the half of the tile on the building's own side of
	# the north-east-to-south-west cut, which is why the whole top edge — the edge shared with
	# the building to the north — is one side of this triangle rather than split by it.
	return PackedVector2Array([origin, origin + Vector2(size.x, 0.0), origin + Vector2(0.0, size.y)])

func is_empty() -> bool:
	return _pieces.is_empty()

## The rectangle round every piece, or an empty one.
func bounds() -> Rect2:
	if _pieces.is_empty():
		return Rect2()
	var all := _box(_pieces[0])
	for piece in _pieces:
		all = all.merge(_box(piece))
	return all

## Shades `polygon` too: what of it is not shaded yet is added.
func lay(polygon: PackedVector2Array) -> void:
	var fresh: Array[PackedVector2Array] = [polygon]
	for piece in _pieces:
		fresh = _cut_all(fresh, piece)
		if fresh.is_empty():
			return
	for piece in fresh:
		_keep(piece)

## Shades everything `other` shades too.
func lay_area(other: ShadeArea) -> void:
	for piece in other._pieces:
		lay(piece)

## The part of this patch that lies in `rects`, none of which overlaps another.
func within(rects: Array[Rect2]) -> ShadeArea:
	var inside := ShadeArea.new()
	for piece in _pieces:
		var box := _box(piece)
		for rect in rects:
			if rect.encloses(box):
				inside._keep(piece)
				break
			if rect.intersects(box):
				for part in Geometry2D.intersect_polygons(piece, corners(rect)):
					inside._keep(part)
	return inside

## The part of this patch that lies outside every one of `polygons`.
func without(polygons: Array[PackedVector2Array]) -> ShadeArea:
	var left := _pieces
	for polygon in polygons:
		left = _cut_all(left, polygon)
	var outside := ShadeArea.new()
	for piece in left:
		outside._keep(piece)
	return outside

## This patch moved by `by`.
func moved(by: Vector2) -> ShadeArea:
	var there := ShadeArea.new()
	for piece in _pieces:
		there._pieces.append(Transform2D(0.0, by) * piece)
	return there

## The corners of the patch's triangles, three to a triangle, ready to be filled in one command.
func triangles() -> PackedVector2Array:
	if _triangles.is_empty():
		for piece in _pieces:
			for index in Geometry2D.triangulate_polygon(piece):
				_triangles.append(piece[index])
	return _triangles

## Adds a piece that is known to overlap none already here.
func _keep(piece: PackedVector2Array) -> void:
	var tidy := _tidied(piece)
	if tidy.size() >= 3 and size_of(tidy) >= LEAST_PIECE:
		_pieces.append(tidy)
		_triangles.clear()

static func _cut_all(from: Array[PackedVector2Array], by: PackedVector2Array) \
		-> Array[PackedVector2Array]:
	var left: Array[PackedVector2Array] = []
	var box := _box(by)
	for piece in from:
		if _box(piece).intersects(box):
			left.append_array(_cut(piece, by))
		else:
			left.append(piece)
	return left

## `piece` less `by`, in pieces with no hole. Where `by` lies wholly inside `piece` the cut is a
## ring, so `piece` is halved through the hole first and each half is left with a notch.
static func _cut(piece: PackedVector2Array, by: PackedVector2Array) -> Array[PackedVector2Array]:
	var left := Geometry2D.clip_polygons(piece, by)
	for part in left:
		# The engine answers a hole as a polygon wound the other way.
		if not Geometry2D.is_polygon_clockwise(part) or size_of(part) < LEAST_PIECE:
			continue
		var box := _box(piece).grow(1.0)
		var middle := _box(part).get_center().x
		var halves: Array[PackedVector2Array] = []
		for half: Rect2 in [Rect2(box.position, Vector2(middle - box.position.x, box.size.y)),
				Rect2(Vector2(middle, box.position.y), Vector2(box.end.x - middle, box.size.y))]:
			for cut_out in Geometry2D.intersect_polygons(piece, corners(half)):
				halves.append_array(_cut(cut_out, by))
		return halves
	return left.filter(func(part: PackedVector2Array) -> bool:
			return not Geometry2D.is_polygon_clockwise(part))

## `piece` without the corners that stand on the one before them, which no triangle can be cut from.
static func _tidied(piece: PackedVector2Array) -> PackedVector2Array:
	var kept := PackedVector2Array()
	for at in piece:
		if kept.is_empty() or kept[-1].distance_to(at) > ONE_CORNER:
			kept.append(at)
	while kept.size() > 1 and kept[0].distance_to(kept[-1]) <= ONE_CORNER:
		kept.remove_at(kept.size() - 1)
	return kept

static func _box(polygon: PackedVector2Array) -> Rect2:
	var box := Rect2(polygon[0], Vector2.ZERO)
	for at in polygon:
		box = box.expand(at)
	return box

## The ground `polygon` covers, in px².
static func size_of(polygon: PackedVector2Array) -> float:
	var twice := 0.0
	for i in polygon.size():
		twice += polygon[i - 1].cross(polygon[i])
	return absf(twice) * 0.5
