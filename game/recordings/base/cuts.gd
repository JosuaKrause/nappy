extends RefCounted
## What the old game's engine answers where two outlines are cut or joined: outlines of the kinds its shade, its roofs and
## its fire are made of, and some no caller has.

const Asking := preload("asking.gd")
const Inputs := Asking.Inputs
const Answers := Asking.Answers


## Lots of eight cases in which a rule counts that few cases meet, so that the small set holds it too: they were looked
## for by breaking one rule after the other in the new game's code. The test has the same list.
const RARE := {
	"one cut": [2029, 11610, 12498, 14845],
	"a swept outline": [1182, 11662, 12088, 16371],
	"nearly level outlines": [12491],
}


func ask_all(a: Asking) -> void:
	var questions: Dictionary[String, Callable] = {
		"one cut": func(i: Inputs, o: Answers) -> void:
			var one := _outline(i)
			_tell_all_three(o, one, _outline(i)),
		"cuts in a row": _cuts_in_a_row,
		"a swept outline": _swept,
		"strips of smoke": _strips,
		"nearly level outlines": _nearly_level,
	}
	for name in questions:
		a.ask(name, questions[name])
	for name: String in RARE:
		for lot: int in RARE[name]:
			a.ask("%s, lot %d" % [name, lot], questions[name], Asking.RARELY)


func _tell(o: Answers, outlines: Array[PackedVector2Array]) -> void:
	o.whole(outlines.size())
	for outline in outlines:
		o.places(outline)


func _tell_all_three(o: Answers, one: PackedVector2Array, other: PackedVector2Array) -> void:
	_tell(o, Geometry2D.clip_polygons(one, other))
	_tell(o, Geometry2D.intersect_polygons(one, other))
	_tell(o, Geometry2D.merge_polygons(one, other))


func _outline(i: Inputs) -> PackedVector2Array:
	match i.whole(0, 6):
		0: # Tiles.
			var at := 32.0 * Vector2(i.cell(-4, 4))
			return _box(at, at + 32.0 * Vector2(i.cell(1, 4)))
		1: # Half a tile.
			var at := 32.0 * Vector2(i.cell(-3, 3))
			return PackedVector2Array([at, at + Vector2(32.0, 0.0), at + Vector2(0.0, 32.0)])
		2:
			var at := _free(i)
			var size := _free(i).abs()
			return _box(at, at + size)
		3: # What a box throws along the light.
			var at := 0.25 * Vector2(i.cell(-400, 400))
			var corners := _box(at, at + 0.25 * Vector2(i.cell(4, 400)))
			var fall := Vector2(-0.65, 0.65) * i.between(1.0, 90.0)
			for corner in corners.duplicate():
				corners.append(corner + fall)
			corners = Geometry2D.convex_hull(corners)
			corners.remove_at(corners.size() - 1)
			return corners
		4:
			return _skyline(i)
		5: # The corners of a picture's outline, pressed flat.
			var flat := PackedVector2Array()
			for corner in _skyline(i):
				flat.append(Vector2(corner.x, 0.0) + Vector2(-0.65, 0.65) * -corner.y)
			return flat
	# Any corners at all: it may cross itself.
	var corners := PackedVector2Array()
	var on_a_grid := i.yes()
	for _nth in i.whole(2, 9):
		corners.append(16.0 * Vector2(i.cell(-5, 5)) if on_a_grid else _free(i))
	return corners


## A level foot and a dented top, the steps of it square or slanted, on quarters of a px or anywhere.
func _skyline(i: Inputs) -> PackedVector2Array:
	var square := i.yes()
	var on_quarters := i.yes()
	var x := 0.25 * i.whole(-300, 0)
	var foot := 0.25 * i.whole(-100, 200)
	var corners := PackedVector2Array([Vector2(x, foot)])
	for _nth in i.whole(1, 12):
		var up := 0.25 * i.whole(1, 300) if on_quarters else i.between(0.1, 75.0)
		corners.append(Vector2(x, foot - up))
		x += 0.25 * i.whole(1, 80) if on_quarters else i.between(0.1, 20.0)
		if square:
			corners.append(Vector2(x, foot - up))
	corners.append(Vector2(x, foot))
	if i.yes():
		corners.reverse()
	return corners


func _box(from: Vector2, to: Vector2) -> PackedVector2Array:
	return PackedVector2Array([from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)])


func _free(i: Inputs) -> Vector2:
	var x := i.between(-120.0, 120.0)
	return Vector2(x, i.between(-120.0, 120.0))


## As shade is laid: what one cut leaves goes into the next.
func _cuts_in_a_row(i: Inputs, o: Answers) -> void:
	var pieces: Array[PackedVector2Array] = [_outline(i), _outline(i)]
	for _nth in i.whole(2, 6):
		var by := _outline(i)
		var left: Array[PackedVector2Array] = []
		for piece in pieces:
			for part in Geometry2D.clip_polygons(piece, by):
				if not Geometry2D.is_polygon_clockwise(part) and left.size() < 12:
					left.append(part)
		pieces = left
		_tell(o, pieces)
		for piece in pieces:
			_tell(o, Geometry2D.intersect_polygons(piece, by))


## As a roof's shadow is swept: one side after the other of an outline, joined to what there is.
func _swept(i: Inputs, o: Answers) -> void:
	var front := _outline(i)
	var back := Vector2(0.0, -8.0 * i.between(0.4, 1.4))
	var swept := front
	for nth in front.size():
		var from := front[nth - 1]
		var side := PackedVector2Array([from, front[nth], front[nth] + back, from + back])
		var joined := Geometry2D.merge_polygons(swept, side)
		_tell(o, joined)
		if not joined.is_empty():
			swept = joined[0]


## As a column of smoke is cut: a leaning band against an upright strip of the same heights.
func _strips(i: Inputs, o: Answers) -> void:
	var top := i.between(-300.0, -60.0)
	var foot := i.between(-50.0, 40.0)
	var corners := PackedVector2Array()
	for y: float in [top, top, foot, foot]:
		corners.append(Vector2(i.between(-90.0, 90.0), y))
	var x := i.between(-90.0, 40.0)
	_tell(o, Geometry2D.intersect_polygons(corners, _box(Vector2(x, top), Vector2(x + 51.0, foot))))


## Long and next to flat, where rounding puts a crossing beside the lines that cross.
func _nearly_level(i: Inputs, o: Answers) -> void:
	var deep := 0.001 * i.whole(1, 400)
	var outlines: Array[PackedVector2Array] = []
	for _outline_nth in 2:
		var corners := PackedVector2Array()
		for _nth in i.whole(3, 7):
			var x := i.between(-900.0, 900.0)
			corners.append(Vector2(x, i.between(-deep, deep)))
		outlines.append(corners)
	_tell_all_three(o, outlines[0], outlines[1])
	# What is left shares sides with both.
	for part in Geometry2D.clip_polygons(outlines[0], outlines[1]):
		_tell_all_three(o, part, outlines[1])
		_tell_all_three(o, part, outlines[0])
