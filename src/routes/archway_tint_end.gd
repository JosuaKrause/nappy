class_name ArchwayTintEnd
extends RefCounted
## **A trial** (inbox #2690 in azure-sparrow): the yellow curb of a route that ends in a courtyard
## partway along a street ends at the courtyard's archway instead of running on to the street's end.
## The player expects it may give the way away too plainly and judges it by playing. **This class is
## the whole of it**: `RouteTree.marks_the_kerb_at()` asks it, so taking the trial back is that one
## question and this file.
##
## **A street is marked as a whole everywhere else** (PLAYTEST-97), and here too unless every route
## on it has turned in at an archway: the yellow runs from the end of the street the route leaves
## toward home to the archway's far jamb, so that the opening itself has yellow before it, on both of
## the street's sidewalks. A way that walks past the jamb keeps the street whole, and two that
## turn in from the two ends each keep what they need. A cell is longer than the opening, so the
## cells a route turns in by reach a little past the far jamb: they are excused for that route alone,
## and another way through the same cell walks there.

## Segment key -> `Vector2i(from, past)`: the tiles along the street, x on an east-west one and y on
## a north-south one, that are left plain.
var _plain := {}
## Segment key -> the tile along the street just past the far jamb of an archway a route leaves
## toward the street's low end: the farthest of them.
var _needed_from_low := {}
## Segment key -> the first tile along the street of an archway a route leaves toward the street's
## high end: the farthest of them.
var _needed_from_high := {}

var _map: CityMap

## What `map`'s streets leave plain, for `ways`, every way the tree walks, each a chain of cells from
## its far end toward the doorstep (a branch's route from its area, the trunk, the spur), and
## `run_through`, every cell some way runs through rather than ends at.
static func of(map: CityMap, ways: Array[Array], run_through: Array[Vector2i]) -> ArchwayTintEnd:
	var found := ArchwayTintEnd.new()
	found._map = map
	var archways: Array[Rect2i] = []
	for block: Vector2i in map.blocks_with_layouts():
		archways.append_array(map.layout_of(block).passage_rects())
	# The cells some way walks other than to turn in at an archway by.
	var walked := {}
	for way in ways:
		var turned_in_by := found._read(way, archways)
		for cell: Vector2i in way:
			if not turned_in_by.has(cell):
				walked[cell] = true
	found._settle(run_through.filter(func(cell: Vector2i) -> bool: return walked.has(cell)))
	return found

## Whether `tile`, of the street `segment`, lies past where the yellow ends.
func leaves_plain(segment: StreetNetwork.Segment, tile: Vector2i) -> bool:
	if not _plain.has(segment.key()):
		return false
	var gap: Vector2i = _plain[segment.key()]
	var along := tile[_axis_of(segment)]
	return along >= gap.x and along < gap.y

## Takes in one way: where it starts in an archway and reaches the street that archway opens onto,
## which way along that street it leaves. Returns the cells it turns in by, as a set: the ones of that
## first run along the street that lie abreast of the archway.
func _read(route: Array, archways: Array[Rect2i]) -> Dictionary:
	var turned_in_by := {}
	if route.is_empty():
		return turned_in_by
	var start := _rect_of(route[0])
	var found := archways.filter(func(a: Rect2i) -> bool: return a.intersects(start))
	if found.is_empty():
		return turned_in_by
	var archway: Rect2i = found[0]
	var first := 0
	while first < route.size() and _street_under(route[first]) == null:
		first += 1
	if first == route.size():
		return turned_in_by
	var segment := _street_under(route[first])
	var past := first
	while past < route.size() and _is_on(route[past], segment):
		past += 1
	# A route whose last cell is still on this street says nothing about which way it leaves it, so
	# nothing is cut for it.
	if past == route.size():
		return turned_in_by
	var axis := _axis_of(segment)
	var key := segment.key()
	for i in range(first, past):
		var rect := _rect_of(route[i])
		if rect.position[axis] < archway.end[axis] and rect.end[axis] > archway.position[axis]:
			turned_in_by[route[i]] = true
	var next := _rect_of(route[past])
	# Twice the middles, so that both stay whole numbers.
	if next.position[axis] * 2 + next.size[axis] < archway.position[axis] * 2 + archway.size[axis]:
		var far_jamb := archway.end[axis]
		_needed_from_low[key] = maxi(far_jamb, _needed_from_low.get(key, far_jamb))
	else:
		var far_jamb := archway.position[axis]
		_needed_from_high[key] = mini(far_jamb, _needed_from_high.get(key, far_jamb))
	return turned_in_by

## The gap each street has between what its two ends need, closed again where `walked`, the cells a
## way runs through other than to turn in by, reach into it.
func _settle(walked: Array[Vector2i]) -> void:
	var keys := {}
	keys.merge(_needed_from_low)
	keys.merge(_needed_from_high)
	for key: Vector3i in keys:
		var segment := _map.street_network().by_key(key)
		var rect := segment.tile_rect()
		var axis := _axis_of(segment)
		var from: int = _needed_from_low.get(key, rect.position[axis])
		var past: int = _needed_from_high.get(key, rect.end[axis])
		if from < past:
			_plain[key] = Vector2i(from, past)
	for cell in walked:
		var segment := _street_under(cell)
		if segment == null or not _plain.has(segment.key()):
			continue
		var gap: Vector2i = _plain[segment.key()]
		var axis := _axis_of(segment)
		var rect := _rect_of(cell)
		if rect.end[axis] > gap.x and rect.position[axis] < gap.y:
			_plain.erase(segment.key())

func _rect_of(cell: Vector2i) -> Rect2i:
	return _map.route_cells().rect_of(cell)

## The street `cell` is on, or null for a junction's box and ground off the streets.
func _street_under(cell: Vector2i) -> StreetNetwork.Segment:
	return _map.street_network().segment_containing(_rect_of(cell).position)

func _is_on(cell: Vector2i, segment: StreetNetwork.Segment) -> bool:
	var street := _street_under(cell)
	return street != null and street.key() == segment.key()

## The axis a street runs along, as a `Vector2i`'s index.
static func _axis_of(segment: StreetNetwork.Segment) -> int:
	return 0 if segment.horizontal else 1
