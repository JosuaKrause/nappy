class_name StreetSpread
extends RefCounted
## **Where the bodies of what stands across a street stand**, across the street's width and at the middle of
## the strip it is stood on: a hard seal's bodies in a row from house to house (`of_a_row()`), and a region
## wall's and a door's one body on each of the street's bands (`by_bands()`). Arithmetic
## only: it names no map and no row, and `SealPlanner` and `RegionPlanner` ask it.

## The index in `by_bands()`'s answer of the body that stands on the road: the low sidewalk's first, the
## high one's last.
const ROAD := 1

## **Where the bodies of a row of `body` stand across `world`**: whole vehicles one after the other with none on top of
## the next (`_end_to_end()`), and any other body as close as its circles touch (`_by_reach()`).
static func of_a_row(world: Rect2, horizontal: bool, body: BodySpec) -> Array[Vector2]:
	if body.loops_as() != &"":
		return _laid(world, horizontal, [(world.size.y if horizontal else world.size.x) * 0.5] as Array[float])
	var half := body.half_of_a_place_in_a_row(not horizontal)
	return _end_to_end(world, horizontal, half) if half > 0.0 else _by_reach(world, horizontal, body.obstructs_within())

## **The most bodies reaching `half` either way that fit across `world` with none over another**, each touching the next
## and the row in the middle, so that what is left over, less than one body's length, lies half at either wall. Shared out
## between them it would open a gap over the middle of a lane, which the crowd's walkers read as a way through. One that
## does not fit is centered.
static func _end_to_end(world: Rect2, horizontal: bool, half: float) -> Array[Vector2]:
	var width: float = world.size.y if horizontal else world.size.x
	var copies := maxi(1, floori(width / (2.0 * half)))
	var offsets: Array[float] = []
	for i in copies:
		offsets.append(width * 0.5 + (i - (copies - 1) * 0.5) * 2.0 * half)
	return _laid(world, horizontal, offsets)

## **The fewest bodies of `radius_in` whose circles still touch across `world`**, a street's cross-section
## (one tile deep, or a segment's whole run), which runs across the screen where `horizontal`: the
## geometry a single `obstructs_within()` cannot promise on its own, a hard seal's bodies edge to edge
## with no gap between them. Centred on `world`'s own along-axis midpoint.
##
## **The outer two stand flush with the edges, never past them.** A street's cross-section ends at
## the buildings either side, so a body centred half a share from the edge reaches past it by
## however much its radius is more than half a share: the barricade, at 62px, three to a 288px
## street, would stand 14px into the buildings, and its carts be drawn over the roofs. *(Inbox #785 in minty-lemur,
## 2026-10-18: "I saw wood on the roof for example")* So the first and last stand one radius in from
## their edges and the rest are spread evenly between them. The copy count is unchanged, so the
## neighbours stand closer rather than further apart and still touch. One body wider than the rect is
## centred: nothing lets it fit.
static func _by_reach(world: Rect2, horizontal: bool, radius_in: float) -> Array[Vector2]:
	var width: float = world.size.y if horizontal else world.size.x
	var radius := maxf(1.0, radius_in)
	var copies := 1 if 2.0 * radius >= width else ceili(width / (2.0 * radius))
	var offsets: Array[float] = []
	if copies == 1:
		offsets.append(width * 0.5)
	else:
		var spacing := (width - 2.0 * radius) / float(copies - 1)
		for i in copies:
			offsets.append(radius + spacing * i)
	return _laid(world, horizontal, offsets)

## **One body on the middle of each sidewalk and one on the middle of the road**, the low sidewalk's first
## and the road's `ROAD`, whatever the street's width, asked of the street's section
## (`StreetSection.sidewalk_middle_px()`, `width_px()`) and not counted by a body's radius: what a region wall's
## and a door's three bodies are placed by. On a street of 192px these are the three places a 32px radius
## spreads over (`_by_reach()`); the game's own streets of 240 and 288px have the same three, a body each on
## the ground it is for, where an even spread by radius lays four or five and puts a hut on the road.
static func by_bands(world: Rect2, horizontal: bool, street: StreetSection) -> Array[Vector2]:
	var offsets: Array[float] = [
		street.sidewalk_middle_px(0),
		street.width_px() * 0.5,
		street.sidewalk_middle_px(street.width() - 1),
	]
	return _laid(world, horizontal, offsets)

## A body at each of `offsets` across `world`, at its middle along the street.
static func _laid(world: Rect2, horizontal: bool, offsets: Array[float]) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	if horizontal:
		var along := world.position.x + world.size.x * 0.5
		for offset in offsets:
			positions.append(Vector2(along, world.position.y + offset))
	else:
		var along := world.position.y + world.size.y * 0.5
		for offset in offsets:
			positions.append(Vector2(world.position.x + offset, along))
	return positions
