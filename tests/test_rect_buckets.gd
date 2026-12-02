extends RefCounted
## `RectBuckets`: which of a fixed list of rects a box can meet, checked against asking every rect.
## One case on rects laid on and across the cell edges, so a rect that spans several cells and a box
## that only touches one of them are both in it.

func run(t: TestRunner) -> void:
	_test_every_rect_a_box_meets_is_near_it(t)
	_test_a_far_box_is_asked_of_few(t)

## The rects: a column of tall ones on the cell edge, a long one across several cells, small ones
## inside a cell and one exactly on a corner of four.
func _rects() -> Array[Rect2]:
	var side := RectBuckets.CELL
	var rects: Array[Rect2] = [
		Rect2(side - 8.0, 0.0, 16.0, side * 3.0),
		Rect2(0.0, side * 2.0 - 4.0, side * 4.0, 8.0),
		Rect2(40.0, 40.0, 30.0, 30.0),
		Rect2(side * 3.0 - 10.0, side * 3.0 - 10.0, 20.0, 20.0),
		Rect2(side * 5.0, side * 5.0, 12.0, 12.0),
	]
	return rects

func _test_every_rect_a_box_meets_is_near_it(t: TestRunner) -> void:
	var rects := _rects()
	var buckets := RectBuckets.new(rects)
	var side := RectBuckets.CELL
	var asked := 0
	var met := 0
	var missed := 0
	var unordered := 0
	for y in range(-1, 14):
		for x in range(-1, 14):
			for size: Vector2 in [Vector2.ZERO, Vector2(side * 0.5, 30.0), Vector2(side * 1.5, side * 1.5)]:
				var box := Rect2(Vector2(x, y) * side * 0.5, size)
				var near := buckets.near(box)
				asked += 1
				for index in rects.size():
					if rects[index].intersects(box, true):
						met += 1
						if not near.has(index):
							missed += 1
				for i in range(1, near.size()):
					if near[i] <= near[i - 1]:
						unordered += 1
	t.check(met > 100, "the sweep has boxes that meet rects (%d meetings in %d boxes)" % [met, asked])
	t.check(missed == 0, "no rect a box meets is left out of what is near it (%d missed)" % missed)
	t.check(unordered == 0, "what is near a box is listed once each, in ascending order")

func _test_a_far_box_is_asked_of_few(t: TestRunner) -> void:
	var buckets := RectBuckets.new(_rects())
	var side := RectBuckets.CELL
	t.check(buckets.near(Rect2(Vector2(side * 9.0, side * 9.0), Vector2(20.0, 20.0))).is_empty(),
			"a box far from every rect has none near it")
	var near := buckets.near(Rect2(Vector2(50.0, 50.0), Vector2.ZERO))
	t.check(near.has(2) and not near.has(4),
			"a point inside the small rect has it near and not the rect five cells away")
