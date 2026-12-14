extends RefCounted
## What a suite reads of a `ShadeArea`, off the triangles that are drawn: how often a spot is
## shaded and how much ground the patch covers. A helper, not a suite: the runner loads only
## `test_*.gd`.

## How many of the patch's triangles `at` lies in. More than one is a spot drawn darker than one
## shadow, so a check asks about a spot off every edge two triangles share.
static func times_shaded(area: ShadeArea, at: Vector2) -> int:
	var corners := area.triangles()
	var times := 0
	for i in range(0, corners.size(), 3):
		times += int(Geometry2D.point_is_inside_triangle(at, corners[i], corners[i + 1], corners[i + 2]))
	return times

## The ground the patch's triangles cover in px², a spot shaded twice counted twice.
static func drawn(area: ShadeArea) -> float:
	var corners := area.triangles()
	var all := 0.0
	for i in range(0, corners.size(), 3):
		all += absf((corners[i + 1] - corners[i]).cross(corners[i + 2] - corners[i])) * 0.5
	return all

## A patch of one rectangle.
static func of_rect(rect: Rect2) -> ShadeArea:
	var area := ShadeArea.new()
	area.lay(ShadeArea.corners(rect))
	return area
