class_name ThoughtPicture
extends RefCounted
## **The picture a thought bubble shows of a thing**, as the parts the street draws it from: regions of the
## atlas pages, back to front, each with the rectangle it fills in the picture's own pixels, every part at its
## own size (`EventPictures.native_size()`). A value made once by whoever knows what the thing is drawn as
## (`EventPictures.thought_picture_of()`, and a watcher's barrier or door as its badge draws it) and read by
## `HintPictures`, which lays every part where it says.
##
## Three layouts, each the way the street lays the parts: a silhouette over one canvas, its body and its
## wheels over each other as the screen-edge badge lays them (`overlaid()`); a pack side by side, each at its
## own size, edge to edge on one ground line, as the closure's barrier stands its panels (`side_by_side()`);
## and a scene of parts each standing on its feet where the street stands it, a cafe table's sitter behind
## its table (`standing()`). No parts is no picture of its own: the hint then shows the one it always has.

var _names: Array[StringName] = []
var _rects: Array[Rect2] = []
## The box the parts fill, in the coordinates they were placed in: what `rect()` and `size()` are read
## against, so a part placed above or left of the first is still inside the picture.
var _box := Rect2()

## The parts `names` over one canvas the size of the first, back to front: a silhouette as the badge lays
## it (`EventPictures.silhouette_of()`). No parts for none.
static func overlaid(names: Array[StringName]) -> ThoughtPicture:
	var picture := ThoughtPicture.new()
	if names.is_empty():
		return picture
	var canvas := Rect2(Vector2.ZERO, EventPictures.native_size(String(names[0])))
	for name in names:
		picture._add(name, canvas)
	return picture

## The parts `names` side by side, left to right, each at its own size, edge to edge, their feet on one
## line.
static func side_by_side(names: Array[StringName]) -> ThoughtPicture:
	var picture := ThoughtPicture.new()
	var left := 0.0
	for name in names:
		var size := EventPictures.native_size(String(name))
		picture.standing(name, Vector2(left + size.x * 0.5, 0.0))
		left += size.x
	return picture

## Lays the part `name` over the parts so far, at its own size, its foot (the middle of its bottom edge,
## where `Sprites.draw_standing()` stands a picture) at `foot`. Answers the picture, so the parts read in
## the order they are laid.
func standing(name: StringName, foot: Vector2) -> ThoughtPicture:
	var size := EventPictures.native_size(String(name))
	_add(name, Rect2(foot - Vector2(size.x * 0.5, size.y), size))
	return self

## The regions of its parts, back to front.
func names() -> Array[StringName]:
	return _names

## The rectangle part `index` fills, in the picture's own pixels, its top-left corner the picture's.
func rect(index: int) -> Rect2:
	return Rect2(_rects[index].position - _box.position, _rects[index].size)

## The picture's whole size: the box every part fills.
func size() -> Vector2:
	return _box.size

## Whether it has no part, and so is no picture of its own.
func is_empty() -> bool:
	return _names.is_empty()

func _add(name: StringName, at: Rect2) -> void:
	_box = at if _names.is_empty() else _box.merge(at)
	_names.append(name)
	_rects.append(at)
