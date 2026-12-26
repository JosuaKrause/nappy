class_name RectCut
extends RefCounted
## **Where a picture that repeats cuts a rectangle**: the parts a rectangle falls into when a picture of
## `period` px, laid again and again from `anchor`, is drawn into it. Each part lies inside one repeat of the
## picture, so it is drawn from one rectangle of the picture, and the parts together fill the rectangle with
## no gap and nothing laid twice. A rectangle inside one repeat is one part; one that crosses the picture's
## own edge on one axis is two, on both four (more where it is wider than the picture).
##
## Numbers only: it names no map and no picture.

## The parts of `rect`, west to east within a row and the rows north to south.
static func parts(rect: Rect2, period: Vector2, anchor := Vector2.ZERO) -> Array[Rect2]:
	var columns := _spans(rect.position.x, rect.end.x, period.x, anchor.x)
	var rows := _spans(rect.position.y, rect.end.y, period.y, anchor.y)
	var result: Array[Rect2] = []
	for row in rows:
		for column in columns:
			result.append(Rect2(column.x, row.x, column.y - column.x, row.y - row.x))
	return result

## Where in the picture, in its own px, the part starting at `place` begins: how far past the last repeat's
## start the place lies.
static func offset_of(place: Vector2, period: Vector2, anchor := Vector2.ZERO) -> Vector2:
	return Vector2(fposmod(place.x - anchor.x, period.x), fposmod(place.y - anchor.y, period.y))

## The runs, as (start, end) pairs, one axis of a rectangle from `low` to `high` is cut into by the repeats
## that start at `anchor` and every `period` after it.
static func _spans(low: float, high: float, period: float, anchor: float) -> PackedVector2Array:
	var spans := PackedVector2Array()
	var at := low
	while at < high:
		var next := minf(anchor + (floorf((at - anchor) / period) + 1.0) * period, high)
		if next <= at:
			break
		spans.append(Vector2(at, next))
		at = next
	return spans
