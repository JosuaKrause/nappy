class_name WalkFieldRepair
extends RefCounted
## **A walk field made over when more ground shuts, without a second sweep of the city**: the field
## `CityMap.walk_field()` lays from a doorstep over some blocked tiles, and the same sweep over those
## tiles and some more, which is the field with the new tiles blocked and the distances of the
## tiles that walked through them lengthened (or lost, where nothing else leads there).
##
## **The answer is exactly what a fresh sweep over all the blocked tiles lays**, tile for tile, in
## the sweep's own values (`WorldMap.UNREACHED`, `WorldMap.BLOCKED`): a tile keeps its distance
## while a neighbour one step nearer is left to it, and only the tiles every such neighbour of
## which is shut or lengthened are walked again. The work follows what the new tiles cut off, not
## the size of the city.

## What a tile whose distance is being worked out again is marked with while it is.
const _PENDING := -3

## `field` (`CityMap.walk_field()`'s answer, `width` tiles a row) with the tiles at `shut` (flat
## indices `y * width + x`, on the map) blocked as well; the same as a sweep laid over every blocked
## tile at once. `field` itself is left as it is. **Empty when a tile of `shut` is a sweep's
## source** (distance 0): nothing then leads anywhere, and the caller sweeps afresh.
static func shut_more(field: PackedInt32Array, width: int, shut: PackedInt32Array) -> PackedInt32Array:
	var cells := field.size()
	var kept := field.duplicate()
	# The tiles that may have lost their way, by the distance they were laid at.
	var due: Array[PackedInt32Array] = []
	for index in shut:
		var distance := kept[index]
		if distance == 0:
			return PackedInt32Array()
		kept[index] = WorldMap.BLOCKED
		if distance > 0:
			_hand_on(kept, width, cells, index, distance, due)
	var pending := PackedInt32Array()
	var level := 0
	while level < due.size():
		for index in due[level]:
			# Shut, or already found to have lost its way, since it was handed on.
			if kept[index] != level or _has_a_way_in(kept, width, cells, index, level - 1):
				continue
			kept[index] = _PENDING
			pending.append(index)
			_hand_on(kept, width, cells, index, level, due)
		level += 1
	if pending.is_empty():
		return kept
	_lay_again(kept, width, cells, pending)
	return kept

## Hands the tiles one step further than `index` (laid at `distance`) to `due`, to be asked
## whether they still have a way in.
static func _hand_on(kept: PackedInt32Array, width: int, cells: int, index: int, distance: int,
		due: Array[PackedInt32Array]) -> void:
	while due.size() <= distance + 1:
		due.append(PackedInt32Array())
	for next in _beside(index, width, cells):
		if kept[next] == distance + 1:
			due[distance + 1].append(next)

## Whether a tile beside `index` is laid at `distance` and stands: a way in at that distance.
static func _has_a_way_in(kept: PackedInt32Array, width: int, cells: int, index: int,
		distance: int) -> bool:
	for next in _beside(index, width, cells):
		if kept[next] == distance:
			return true
	return false

## The distances of the tiles that lost their way (`pending`), worked out from the tiles that
## kept theirs: each starts from its best neighbour that kept its distance, and the nearest outward
## settles the rest, a tile reached no way left unreached.
static func _lay_again(kept: PackedInt32Array, width: int, cells: int,
		pending: PackedInt32Array) -> void:
	var starts := PackedInt32Array()
	starts.resize(pending.size())
	for i in pending.size():
		var best := -1
		for next in _beside(pending[i], width, cells):
			if kept[next] >= 0 and (best < 0 or kept[next] + 1 < best):
				best = kept[next] + 1
		starts[i] = best
	var due: Array[PackedInt32Array] = []
	for i in pending.size():
		if starts[i] < 0:
			continue
		kept[pending[i]] = starts[i]
		while due.size() <= starts[i]:
			due.append(PackedInt32Array())
		due[starts[i]].append(pending[i])
	var level := 0
	while level < due.size():
		for index in due[level]:
			if kept[index] != level:
				continue
			for next in _beside(index, width, cells):
				if kept[next] == _PENDING or kept[next] > level + 1:
					kept[next] = level + 1
					while due.size() <= level + 1:
						due.append(PackedInt32Array())
					due[level + 1].append(next)
		level += 1
	for index in pending:
		if kept[index] == _PENDING:
			kept[index] = WorldMap.UNREACHED

## The tiles a step from `index` on a grid `width` wide of `cells`: a step off the end of a row
## does not land on the next one.
static func _beside(index: int, width: int, cells: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	var x := index % width
	if x > 0:
		found.append(index - 1)
	if x < width - 1:
		found.append(index + 1)
	if index >= width:
		found.append(index - width)
	if index + width < cells:
		found.append(index + width)
	return found
