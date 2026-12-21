class_name CrowdPockets
extends RefCounted
## The carriageway today's seals have left a car able to drive into and not out of, and the stretches of sidewalk too
## short for a walker to walk that today's bodies have shut at both ends.
##
## A **pocket** is a connected piece of the roadway that no street leads out of — a junction with
## all four of its arms held, and whatever stub of lane is sealed in with it. A car put there has
## nowhere to go and no way of finding out: a turn is an arc that needs a junction box to fit in and
## there is no reverse gear, so it drives to one seal, cannot turn round against it, and stands
## nose-on for the rest of the day with the queue behind it. *(2026-09-12: "pedestrians with nowhere
## to go (all four sides of the intersection are blocked off) should just despawn (or never spawn in
## the first place) right now they're accumulating in one place and move back and forth or worth
## flicker … the same with cars".)*
##
## **Its carriageway half is a car's, and walkers have none, which is the point of the record.**
## *(2026-09-19: "the pacing back and forth I complained about was because walkers never actually
## tried walking to the edge. they saw that a road section was closed of and never entered it. this
## shouldn't happen. they should still go into the section until they cannot continue.")* A walker
## turns round in a stride wherever it stands, so sealed-in ground is ground it can walk the whole
## of: it goes down each stub to the barrier at the end of it, about-faces there, and walks the next
## one — which is a person exploring a blocked-off block and not a person with nowhere to go. What
## produced the pacing was the lookahead giving a street up from a junction away, and
## `LaneStrategy.acts_within` is where that was fixed; emptying the ground of walkers
## was answering the symptom.
##
## **It is a property of the day's map rather than a search an agent runs.** The inputs are the ones
## the crowd already reads — `CityMap.held`, `closed_tile_set()` and which ground is driveable —
## and they are fixed for the day, so one flood answers for every car for the whole of it. A
## per-agent version of the same question is a flood fill per placement, six times over per recycle,
## several times a second.
##
## **The test for "no street leads out" is how many junctions the piece reaches.** A segment is
## precisely what carries an agent from one junction to the next, so a piece of lane that touches two
## of them has a street out of it by construction and a piece that touches at most one has none. That
## is deliberately the conservative reading: a longer stretch of city that today's seals have cut off
## whole — two junctions or more of it — is somewhere a car can still drive about, and emptying it
## would be taking the traffic off streets the player can see nothing wrong with.
##
## **The walkers' half is a stretch of one sidewalk, not a flood.** A body that leaves her no way by
## shuts its footway to the crowd's walkers (`Mover.WALKER_GROUND`), and two such bodies on one sidewalk
## of one street, a few tiles apart, shut the stretch between them at both ends with no junction in it.
## A walker on a stretch long enough to walk walks it as it walks any sealed-in ground, to the tile
## before each end and back. One of at most `WALKER_POCKET_TILES` has no walk in it: a walker turns
## round on entering the last open tile, so it has a tile or none to walk and about-faces as fast as
## its stride allows, which is the back and forth the player ruled out for a walker with nowhere to go
## (PLAYTEST-66, M119). So that stretch is a walker's pocket: no walker is started or re-entered on it,
## and one already there when the second body comes is recycled once she cannot see it
## (`WalkerStrategy.begin_frame()`), walking until then. Built from the walkers' ground the bodies wrote
## (`CityMap.walker_ground_tiles()`), so it costs a look along a few tiles beside each body rather than
## a walk of every sidewalk, and rebuilt when that ground or the day's closures and seals move.

## Per-tile answers, `1` where the tile is in a pocket, indexed `y * size.x + x` the way
## `CityMap.walk_field` indexes its own sweep and for the same reason: this is asked once per car
## per frame and a `Vector2i` key hashes a Variant to answer what an index answers.
var _cars := PackedByteArray()
var _size := Vector2i.ZERO
## The day-record version the answer above was built from, so `refresh()` is a single integer
## comparison on the frames — which is all of them but a handful — where nothing has moved. `-1` is
## "never built", which no version ever is.
var _built_from := -1
## Per-tile answers for walkers, `1` on every sidewalk lane tile of a walkers' pocket, indexed as `_cars` is; empty while
## there is none, which is nearly always, so a walker's question is one emptiness test (`holds_a_walker()`).
var _walkers := PackedByteArray()
## The day-record version and the walkers' ground version (`CityMap.obstruction_version()`) `_walkers` was built from.
var _walkers_built_from := Vector2i(-1, -1)
## The map's size in tiles `_walkers` was built for.
var _walkers_size := Vector2i.ZERO
## The longest stretch of sidewalk, in tiles along its street, that is a walkers' pocket when bodies shut it at both
## ends: one a walker crosses in a stride or two, on which it only about-faces (see the header).
const WALKER_POCKET_TILES := 2

## Rebuilds the answer if the day's holds or closures have moved since the last one, and does
## nothing at all otherwise. Called from `Crowd.start_day()` once the day's seals are planned, and
## once a frame after that, so that a seal placed under a crowd that is already standing there
## reaches the agents without anybody having to remember to ask.
##
## A held segment the crowd may cross anyway (`HeldStreets.is_crossable()`) is no wall of a pocket.
func refresh(map: CityMap) -> void:
	if map == null:
		return
	var walkers_from := Vector2i(map.day_record_version(), map.obstruction_version())
	if walkers_from != _walkers_built_from or map.size_in_tiles() != _walkers_size:
		_walkers_built_from = walkers_from
		_walkers_size = map.size_in_tiles()
		_walkers = _short_footways(map)
	if map.day_record_version() == _built_from and map.size_in_tiles() == _size:
		return
	_built_from = map.day_record_version()
	_size = map.size_in_tiles()
	_cars = _flood(map)

## Whether a tile is in a pocket. False for anything that is not carriageway a car travels at all —
## a pavement, a tile off the map — because "there is nowhere to go from here" is a statement about
## ground a car could have been placed on, and everywhere else already has an answer of its own.
func holds(tile: Vector2i) -> bool:
	if tile.x < 0 or tile.y < 0 or tile.x >= _size.x or tile.y >= _size.y:
		return false
	if _cars.is_empty():
		return false
	return _cars[tile.y * _size.x + tile.x] == 1

## Whether a tile is on a stretch of sidewalk too short to walk that today's bodies shut at both ends: a walker's pocket.
## False everywhere while there is none.
func holds_a_walker(tile: Vector2i) -> bool:
	if _walkers.is_empty():
		return false
	if tile.x < 0 or tile.y < 0 or tile.x >= _walkers_size.x or tile.y >= _walkers_size.y:
		return false
	return _walkers[tile.y * _walkers_size.x + tile.x] == 1

# ------------------------------------------------------------------- the flood ---

## Paint the carriageway, take away what today has shut, and label every connected piece that
## reaches at most one junction.
func _flood(map: CityMap) -> PackedByteArray:
	var width := map.size_in_tiles().x
	var cells := width * map.size_in_tiles().y
	var ground := PackedByteArray()
	ground.resize(cells)
	for y in map.size_in_tiles().y:
		var row := y * width
		for x in map.size_in_tiles().x:
			ground[row + x] = 1 if _is_a_lane(map, Vector2i(x, y)) else 0
	_shut_the_held_segments(map, ground, width)
	for tile: Vector2i in map.closed_tile_set():
		if map.in_bounds(tile):
			ground[tile.y * width + tile.x] = 0

	var pockets := PackedByteArray()
	pockets.resize(cells)
	var queue := PackedInt32Array()
	queue.resize(cells)
	for start in cells:
		if ground[start] != 1:
			continue
		var tail := 0
		var head := 0
		queue[tail] = start
		tail += 1
		ground[start] = 2
		var first := Vector2i(-1, -1)
		var leads_out := false
		while head < tail:
			var index := queue[head]
			head += 1
			# Floored through a float rather than integer-divided: `int / int` is a warning here and
			# a warning is an error in this project's parse.
			var y := floori(float(index) / float(width))
			var x := index - y * width
			var junction := map.lattice().junction_at(Vector2i(x, y))
			if junction.x >= 0:
				if first.x < 0:
					first = junction
				elif junction != first:
					leads_out = true
			# The row's own ends for left and right, the same fencepost `CityMap.walk_field` keeps:
			# the grid is one array, so a step off the left edge lands on the row above.
			if x > 0 and ground[index - 1] == 1:
				ground[index - 1] = 2
				queue[tail] = index - 1
				tail += 1
			if x < width - 1 and ground[index + 1] == 1:
				ground[index + 1] = 2
				queue[tail] = index + 1
				tail += 1
			if index >= width and ground[index - width] == 1:
				ground[index - width] = 2
				queue[tail] = index - width
				tail += 1
			if index + width < cells and ground[index + width] == 1:
				ground[index + width] = 2
				queue[tail] = index + width
				tail += 1
		if leads_out:
			continue
		for i in tail:
			pockets[queue[i]] = 1
	return pockets

## Whether a tile is a piece of the roadway a car actually travels: the carriageway, and a junction
## box, since that is where one corridor's lanes meet the next one's.
##
## **Stated over the lane rather than over "a street tile"**, because a flood over all of a
## corridor's tiles would read the pavements as road a sealed-in car could drive away down, which is
## the one place on a street a car never goes. A precinct is paved end to end and is a wall to a car,
## so it is not lane either.
func _is_a_lane(map: CityMap, tile: Vector2i) -> bool:
	if not map.is_street(tile):
		return false
	if not map.is_driveable_at(true, tile):
		return false
	var offsets := map.corridor_offsets(tile)
	var across_x := offsets.x
	var across_y := offsets.y
	if across_x >= 0 and across_y >= 0:
		return true
	if across_x < 0 and across_y < 0:
		return false
	var offset := across_x if across_x >= 0 else across_y
	return map.lattice().streets(across_x >= 0).is_road(offset)

## Takes today's held segments out of the open ground — a hard seal's street, a region wall's, a
## closure's — except the ones the crowd is carved out of. Painted from the segments themselves
## rather than asked per tile: `held` holds a handful of keys and each one knows its own
## tile rect, where the per-tile question is a `StreetNetwork` lookup twenty-five thousand times over.
func _shut_the_held_segments(map: CityMap, ground: PackedByteArray, width: int) -> void:
	for key: Vector3i in map.held_streets().keys():
		if map.held_streets().is_crossable(key):
			continue
		var segment := map.street_network().by_key(key)
		if segment == null:
			continue
		var rect := segment.tile_rect()
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				if map.in_bounds(Vector2i(x, y)):
					ground[y * width + x] = 0

# ------------------------------------------------------------------ the walkers' half ---

## The walkers' pockets as per-tile answers, or an empty array where there is none: from each sidewalk tile of the
## walkers' ground whose footway is shut across, a look along its street each way for the next column shut across within
## `WALKER_POCKET_TILES` + 1 tiles, with no junction box on the way. The open columns between are the pocket.
func _short_footways(map: CityMap) -> PackedByteArray:
	var marks := PackedByteArray()
	var size := map.size_in_tiles()
	var walker := Mover.of(Mover.CLOSED | Mover.SOFT_SEALS | Mover.WALKER_GROUND)
	for tile: Vector2i in map.walker_ground_tiles():
		for vertical: bool in [true, false]:
			var footway := _footway_through(map, vertical, tile)
			if footway.is_empty() or not _shut_across(map, walker, vertical, tile, footway):
				continue
			for way: int in [-1, 1]:
				var open: Array[Vector2i] = []
				for k in range(1, WALKER_POCKET_TILES + 2):
					var column := tile + (Vector2i(0, way * k) if vertical else Vector2i(way * k, 0))
					if not map.in_bounds(column) or map.lattice().junction_at(column).x >= 0:
						break
					if _shut_across(map, walker, vertical, column, footway):
						if not open.is_empty():
							if marks.is_empty():
								marks.resize(size.x * size.y)
							for at in open:
								for lane in _footway_tiles(map, vertical, at, footway):
									marks[lane.y * size.x + lane.x] = 1
						break
					open.append(column)
	return marks

## The offsets across its street of the sidewalk lanes on the side of `tile`, on the street running up
## (`vertical`) or across through it; empty where `tile` is on no sidewalk lane of such a street, in a junction box, or on
## a precinct's paving, whose walkers have its whole width to pass by.
static func _footway_through(map: CityMap, vertical: bool, tile: Vector2i) -> Array[int]:
	var footway: Array[int] = []
	if map.lattice().junction_at(tile).x >= 0:
		return footway
	var street := map.lattice().streets(vertical)
	var across := tile.x if vertical else tile.y
	var offset := street.offset_at(across)
	if offset < 0 or not street.sidewalk_lanes().has(offset):
		return footway
	var along := tile.y if vertical else tile.x
	if CrowdLanes.walkable_offsets(map, vertical, street.index_at(across), along).size() \
			!= street.sidewalk_lanes().size():
		return footway
	for lane in street.sidewalk_lanes():
		if (lane < street.road_start()) == (offset < street.road_start()):
			footway.append(lane)
	return footway

## The tiles of `footway`'s lanes in the column of its street that `tile` is in.
static func _footway_tiles(map: CityMap, vertical: bool, tile: Vector2i, footway: Array[int]) -> Array[Vector2i]:
	var street := map.lattice().streets(vertical)
	var base := street.start_of(street.index_at(tile.x if vertical else tile.y))
	var tiles: Array[Vector2i] = []
	for lane in footway:
		tiles.append(Vector2i(base + lane, tile.y) if vertical else Vector2i(tile.x, base + lane))
	return tiles

## Whether no lane of `footway` in the column `tile` is in is open to a walker of the crowd (`walker`).
static func _shut_across(map: CityMap, walker: Mover, vertical: bool, tile: Vector2i, footway: Array[int]) -> bool:
	for lane in _footway_tiles(map, vertical, tile, footway):
		if map.passable(lane, walker) and map.is_street(lane):
			return false
	return true
