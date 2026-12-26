class_name JunctionBoxes
extends RefCounted
## **Where the junction boxes lie along a street**, in world px. `crossing` in every function here is
## how the streets that cross it are laid out (`StreetLattice.cross_streets()`): along a street, box
## `index` is where street `index` of those runs across it, and a coordinate inside it is in it
## (`holding()`, the corridor `CrowdLanes.corridor_at()` reads off the same section). It is the one
## place that arithmetic is written for a car sent from box to box: the convoy the director sites
## (`EventDirector`) and the way a sent car goes on (`WayOn`) both ask it.
##
## Pure arithmetic over the section it is handed: it holds no state, so a test asks it as the game
## does.

## The middle of box `index` along a street, in px.
static func centre(crossing: StreetSection, index: int) -> float:
	return crossing.middle_px(index)

## The box `along` (a coordinate along a street) lies in, or -1 between two boxes.
static func holding(crossing: StreetSection, along: float) -> int:
	return CrowdLanes.corridor_at(crossing, along)

## The box `along` lies in, or the first one past it driving or walking toward the high end where
## `forward` and toward the low end where not.
static func ahead(crossing: StreetSection, along: float, forward: bool) -> int:
	var inside := holding(crossing, along)
	if inside >= 0:
		return inside
	return _below(crossing, along) + (1 if forward else 0)

## The first box wholly past `along` that way: the next one after the box it lies in, or
## `ahead()` between two boxes.
static func past(crossing: StreetSection, along: float, forward: bool) -> int:
	var inside := holding(crossing, along)
	if inside >= 0:
		return inside + (1 if forward else -1)
	return ahead(crossing, along, forward)

## The box `along` lies in, or the last one it has left that way: the box a car driving there
## leaves straight out of, or last left.
static func behind(crossing: StreetSection, along: float, forward: bool) -> int:
	var inside := holding(crossing, along)
	if inside >= 0:
		return inside
	return _below(crossing, along) + (0 if forward else 1)

## Where a car driving toward the high end where `forward` comes into box `index`.
static func entry(crossing: StreetSection, index: int, forward: bool) -> float:
	return crossing.start_px(index) if forward else crossing.end_px(index)

## Where it leaves box `index`.
static func exit(crossing: StreetSection, index: int, forward: bool) -> float:
	return crossing.end_px(index) if forward else crossing.start_px(index)

## A pixel short of where it comes into box `index`: the last coordinate before it, from which
## the box it comes to (`ahead()`, `behind()` and on) is `index` itself.
static func short_of(crossing: StreetSection, index: int, forward: bool) -> float:
	return entry(crossing, index, forward) + (-1.0 if forward else 1.0)

## The box at or below `along` (the one it lies in, or the last one toward the low end).
static func _below(crossing: StreetSection, along: float) -> int:
	return crossing.index_at_px(along)
