class_name Overhangs
extends RefCounted
## **Where something of one world's frame hangs over whoever stands in the street**: the city edge's tunnel
## front, its bridge and its quay lanterns, each added as the city stands it (`WorldContext.overhangs()`). A mark
## over a thing there is drawn over them (`MarkNode`), since a warning that a stone front covers is no warning.
## Her own marks are on the warning layer wherever she stands and ask nothing here.

## How far aside from a thing's feet and how far above them a mark over it can reach, in px, with room to
## spare: what `near()` rules out a thing by before its mark is measured.
const _MARK_ASIDE := 48.0
const _MARK_UP := 224.0

var _areas: Array[Rect2] = []

## Adds `area`, in world px.
func add(area: Rect2) -> void:
	_areas.append(area)

## Whether any of `area` lies under one of them.
func covers(area: Rect2) -> bool:
	for over in _areas:
		if over.intersects(area):
			return true
	return false

## Whether a mark over something standing at `feet` could lie under one of them at all.
func near(feet: Vector2) -> bool:
	return covers(Rect2(feet.x - _MARK_ASIDE, feet.y - _MARK_UP, _MARK_ASIDE * 2.0, _MARK_UP))
