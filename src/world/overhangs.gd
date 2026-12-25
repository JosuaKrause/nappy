class_name Overhangs
extends RefCounted
## **Where something of one world's frame hangs over whoever stands in the street**: the city edge's tunnel
## front, its bridge and its quay lanterns, each added as the city stands it (`WorldContext.overhangs()`). A mark
## over a thing there is drawn over them (`MarkNode`), since a warning that a stone front covers is no warning.
## Her own marks are on the warning layer wherever she stands and ask nothing here.
##
## **A thing nobody can see yet carries no mark.** Part of what hangs there can hide whatever is under it whole, the
## full dark inside the tunnel, and a caret over a thing still wholly in it would point at bare rock (`hides()`): it
## comes with the first of the thing to be seen, its nose, whichever way it drives and however long it is.

## How far aside from a thing's feet and how far above them a mark over it can reach, in px, with room to
## spare: what `near()` rules out a thing by before its mark is measured.
const _MARK_ASIDE := 48.0
const _MARK_UP := 224.0

## Further south than any body reaches: whence the end of a thing nearest the camera is asked for.
const _FAR_SOUTH := 10000.0

var _areas: Array[Rect2] = []
## Where nothing under them can be seen.
var _dark: Array[Rect2] = []

## Adds `area`, in world px, with the ground in it where nothing that stands there can be seen, none for an empty one.
func add(area: Rect2, dark: Rect2 = Rect2()) -> void:
	_areas.append(area)
	if dark.has_area():
		_dark.append(dark)

## Whether nothing of a thing can be seen that stands on `shape` with its middle at `at`, lying along `axis`: the end of
## its ground nearest the camera is still where all is dark, and the rest of it lies further in. A thing with no shape
## stands on its one point.
func hides(shape: GroundShape, at: Vector2, axis: Vector2) -> bool:
	if _dark.is_empty():
		return false
	var nearest := at if shape == null else shape.nearest_to(at + Vector2(0.0, _FAR_SOUTH), at, axis)
	return _dark.any(func(dark: Rect2) -> bool: return dark.has_point(nearest))

## Whether any of `area` lies under one of them.
func covers(area: Rect2) -> bool:
	for over in _areas:
		if over.intersects(area):
			return true
	return false

## Whether a mark over something standing at `feet` could lie under one of them at all.
func near(feet: Vector2) -> bool:
	return covers(Rect2(feet.x - _MARK_ASIDE, feet.y - _MARK_UP, _MARK_ASIDE * 2.0, _MARK_UP))
