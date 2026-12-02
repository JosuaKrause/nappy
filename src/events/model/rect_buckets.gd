class_name RectBuckets
extends RefCounted
## **Which of a fixed list of rects a box can meet**, without asking each: the rects are kept by the
## square cells of a grid they overlap, and a box is answered with the rects of the cells it overlaps
## (`near()`), a few where the list is a city's route junctions or walked sidewalks and a box is the
## ground round one plan. What it answers holds every rect that meets the box and some that do not,
## so a caller asks the exact question of those alone and gets the answer it would get asking every
## rect. Model: no node.

## The side of a cell, in pixels: a few tiles' worth of street, so a rect overlaps a handful of
## cells and a plan's box a handful too.
const CELL := 512.0

## Cell -> the indices of the rects overlapping it, in the order the list had them.
var _cells := {}

## Made over `rects`, which it does not keep: `near()` answers by their place in the list.
func _init(rects: Array[Rect2]) -> void:
	for index in rects.size():
		var rect := rects[index]
		var from := _cell_of(rect.position)
		var to := _cell_of(rect.end)
		for y in range(from.y, to.y + 1):
			for x in range(from.x, to.x + 1):
				var cell := Vector2i(x, y)
				if not _cells.has(cell):
					_cells[cell] = PackedInt32Array()
				var held: PackedInt32Array = _cells[cell]
				held.append(index)
				_cells[cell] = held

## **The indices, ascending, of the rects that may meet `box`**: every rect that does, a rect more
## where it shares a cell with the box and no more.
func near(box: Rect2) -> PackedInt32Array:
	var from := _cell_of(box.position)
	var to := _cell_of(box.end)
	var seen := {}
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var held: PackedInt32Array = _cells.get(Vector2i(x, y), PackedInt32Array())
			for index in held:
				seen[index] = true
	var found := PackedInt32Array()
	for index: int in seen:
		found.append(index)
	found.sort()
	return found

static func _cell_of(at: Vector2) -> Vector2i:
	return Vector2i(floori(at.x / CELL), floori(at.y / CELL))
