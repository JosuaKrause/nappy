class_name WayOn
extends RefCounted
## **The next leg of a route that is worked out as it goes** *(inbox #1460 in silky-lemur: "the route only matters
## *after* it was spawned", "and then only if the player follows them around", "so the route can be
## ad-hoc")*: from where a row the director sent ahead of her stands, the way it goes on, or nothing
## where it has none.
##
## **A row of the road drives on from junction box to junction box** (`_down_the_road()`): straight
## through the next box where the street beyond it is a through road (`ThroughRoads`), and otherwise
## round the corner in that box onto the crossing street, the turn that leads away from her first.
## It never takes a street it could not go on from, so it never comes to a precinct's paving, a
## closed street, a street a calm zone absorbed or the map's edge, and it never turns round; and of
## the ways out of a box it takes the first whose street beyond the box it could drive on through
## the box after (`_down_the_road()`), so a body put down across a street since the through roads
## were worked out (the escape's seals across the streets off its walk, which stand only as they
## stream in, since its walk records no body at dawn) turns it at the box before rather than sending
## it up to the body. **A row on foot walks straight on** down the street
## it is on (`_on_foot()`), and has no way on where it cannot.
##
## **One reading says how a car drives a stretch of road, or that it may not** (`driven()`), asked of
## every leg here and of the first leg the director lays (`EventDirector.leg_in_the_lane()`): round
## anything standing in its own lane by the street's other lane, where that lane is free past it,
## and then asked whole of the ground (`_drives_clear()`). **One longer than a road is wide (`LongTurn`) goes round nothing**:
## no road has the room for it to change its lane and back beside a hole, so it takes the way out of a box that leads past
## none, or has no way.
##
## No stream is drawn from: a leg is a function of where the row stands, where she is and the map.
## Made once a walk, over the walk's through roads, and handed to the director
## (`EventDirector.use_way_on()`), which tells it the day's rule.

## The least a leg on foot may be, in tiles: under it the row has no way on.
const LEAST_TILES := 2
## How many straight pieces a quarter turn is driven as. A car points along the piece it is on, so over the far lane
## its nose swings out past the arc's own by what one piece turns: in three the middle of its nose reaches a px past
## the far curb, and in four it stays on the road.
const TURN_PIECES := 4
## The kinds of tile `_line_of_tiles_is()` asks about.
const DRIVES_OVER := 0
const STOOD_ON := 1
## How finely `_drives_clear()` asks the ground along a leg, in px.
const ASKED_EVERY := Tuning.TILE_SIZE * 0.5
## How far off its lane's line a long vehicle may be and count as on it, in px.
const _ON_ITS_LINE := 2.0
## In how many parts of its length a long vehicle's ground is asked in a turn: each under a tile long.
const _ASKED_ALONG_IT := 10
## **How far along its street a car takes to cross into the other lane, and back again**, in px,
## when it drives round something standing in its own (`driven()`): a tile, so the car is wholly in
## the other lane by the near edge of the first tile it could not drive and back in its own a tile
## past the last, and a crater a lane wide costs a car three tiles of the other lane.
const SWERVE := float(Tuning.TILE_SIZE)

var _map: CityMap
var _navigator: Navigator
var _roads: ThroughRoads
## `(leg: PackedVector2Array, row: EventDef) -> bool`: whether the day lets the row take the leg
## (`EventDirector.clear_to_go_on()`), or invalid for none to ask.
var _may_take := Callable()
## **What a sweep has been asked so far** (`begin_a_sweep()`): the legs `_down_the_road()` gave, by
## what they depend on. Empty outside a sweep.
var _asked := {}
var _sweeping := false
## What a sweep has found of single tiles: whether a car may drive one (`_drives_over()`) and
## whether the row may stand on one (`_stands_on()`), by tile and the layers it is stopped by.
var _driven_over := {}
var _stood_on := {}
## The stretch of each line of tiles a sweep has found whole (`_line_of_tiles_is()`), by the kind of
## tile, the line's axis and its index and the layers the row is stopped by: the first and last tile
## index.
var _found_whole := {}
## Whether `Navigator.keeps_whole()` held the stretch of a path from a turn on, by row and stretch
## (`_is_kept_whole_in_a_sweep()`).
var _kept_whole := {}
## The road tiles each turn of a long vehicle comes over (`_tiles_turned_over()`), by its ground and the turn. Kept past a
## sweep: the streets do not change.
var _turned_over := {}

## Handed the map, the navigator its rows move by, and the walk's through roads.
func _init(map: CityMap, navigator: Navigator, roads: ThroughRoads) -> void:
	_map = map
	_navigator = navigator
	_roads = roads

## **Opens a sweep**: a run of asks made while nothing the answers depend on changes (the map, the
## day's plans, what stands on the ground), in which the same leg asked again is answered from
## what was worked out the first time (`_down_the_road()`). The director's sweep of where her walk
## may take her (`EventDirector._holds_while_its_badge_is_up()`) asks the leg from the end of one
## leg's way out of a box over and over, from every place she may stand.
func begin_a_sweep() -> void:
	_sweeping = true
	_asked.clear()
	_driven_over.clear()
	_stood_on.clear()
	_found_whole.clear()
	_kept_whole.clear()

## Closes the sweep, forgetting what it was asked: the world moves on after it.
func end_a_sweep() -> void:
	_sweeping = false
	_asked.clear()
	_driven_over.clear()
	_stood_on.clear()
	_found_whole.clear()
	_kept_whole.clear()

## Hands in what answers for the day's placed plans and doors (`EventDirector.clear_to_go_on()`).
func use_the_days_rule(may_take: Callable) -> void:
	_may_take = may_take

## **The next leg for `row` standing at `at` and going `heading`, with her at `her`**: its points from
## `at` on, or empty where it has no way on. Each leg is asked of the day's rule, since a row still
## going on is live.
func next_leg(row: EventDef, at: Vector2, heading: Vector2, her: Vector2) -> PackedVector2Array:
	if row.keeps_to_the_carriageway():
		return _down_the_road(row, at, heading, her, _may_take)
	return _on_foot(row, at, heading, _may_take)

## **The leg for `row` standing at `at` and going `heading` that leaves the next junction box it
## comes to by `out`** (a unit: straight on, or one of the two turns), with her at `her`: as
## `next_leg()` for a row of the road, with the way out of the box given rather than taken in order,
## so the director can send its convoy round a corner toward her
## (`EventDirector._round_the_corner_toward()`); empty where the box is not left that way.
func leg_out_by(row: EventDef, at: Vector2, heading: Vector2, out: Vector2,
		her: Vector2) -> PackedVector2Array:
	return _down_the_road(row, at, heading, her, _may_take,
			Vector2i(roundi(out.x), roundi(out.y)))

## **The leg a row that is leaving goes on by**: as `next_leg()`, with nothing asked of the day, since
## a row that is leaving is over and emits nothing.
func leg_to_leave_by(row: EventDef, at: Vector2, heading: Vector2,
		her: Vector2) -> PackedVector2Array:
	if row.keeps_to_the_carriageway():
		return _down_the_road(row, at, heading, her, Callable())
	return _on_foot(row, at, heading, Callable())

## **`path` as `row` drives it, or empty where it may not.** Each straight stretch of it goes round
## whatever stands in its lane by the street's other lane, where that lane is free from a tile
## before it to a tile past it (`_round_the_holes()`), and the path that gives is asked whole of the
## ground (`_drives_clear()`). *(minty-lemur #785: the trucks come first among what she meets in the
## escape, and craters are already there when she walks toward them.)* An explosion's crater takes
## one lane of a street and leaves the other (`EventCatalogue._lane_crater()`), so a truck sent
## down her street comes past it rather than being refused for as long as it lies between them;
## something across both lanes still stops it.
##
## **A vehicle that turns as a long one does (`LongTurn.is_for()`, the army truck) is never taken round anything.** To change
## its lane within a tile it swings its nose over the sidewalk and its load over the hole, and a change gentle enough to keep
## it on the road is longer than the street. So a hole in its lane refuses it the way, and so does one its turn at a junction
## comes over (`_turns_clear()`).
func driven(row: EventDef, path: PackedVector2Array) -> PackedVector2Array:
	if path.size() < 2:
		return PackedVector2Array()
	if LongTurn.is_for(row.turns_on()):
		# To where its nose is as its middle comes to the end.
		var goes := _nearest_axis(path[-1] - path[-2])
		var to_its_nose := path.duplicate()
		to_its_nose.append(path[-1] + goes * row.turns_on().half_extents(goes).x)
		return path if _drives_clear(row, to_its_nose) and _turns_clear(row, path) else PackedVector2Array()
	var swerved := _round_the_holes(row, path)
	return swerved if _drives_clear(row, swerved) else PackedVector2Array()

## **Whether `row` may drive `path`**: every point of it, asked every half tile, is carriageway
## (`CityMap.is_carriageway()`, so no street a calm zone absorbed) that is no precinct's paving
## (`CityMap.is_driveable_at()`), the lane it drives along is shut by no body (`_lane_is_open()`), and nothing on
## it stops the row as it moves
## (`Navigator.keeps_whole()`: a solid, a closed street, the map's edge).
func _drives_clear(row: EventDef, path: PackedVector2Array) -> bool:
	if path.size() < 2:
		return false
	var asked := Vector2i(-1000000, -1000000)
	for i in range(1, path.size()):
		var piece := path[i] - path[i - 1]
		if piece.x == 0.0 or piece.y == 0.0:
			# A piece along an axis asks, every half tile, each tile from its first to its last.
			var along_x := piece.y == 0.0
			var from := _map.world_to_tile(path[i - 1])
			# The last ask is the piece's own sum, which can land a hair short of the point.
			var to := _map.world_to_tile(path[i - 1] + piece)
			var low := mini(from.x, to.x) if along_x else mini(from.y, to.y)
			var high := maxi(from.x, to.x) if along_x else maxi(from.y, to.y)
			if not _line_of_tiles_is(DRIVES_OVER, along_x, from.y if along_x else from.x,
					low, high, null) or not _line_of_tiles_is(STOOD_ON, along_x, from.y if along_x else from.x,
					low, high, Mover.in_a_lane(not along_x)):
				return false
			continue
		var asks := maxi(1, ceili(piece.length() / ASKED_EVERY))
		for k in asks + 1:
			var tile := _map.world_to_tile(path[i - 1] + piece * (float(k) / float(asks)))
			if tile == asked:
				continue
			asked = tile
			if not _drives_over(tile):
				return false
	var mv := EventInstance.mover_for(row)
	if _sweeping:
		return _is_kept_whole_in_a_sweep(row, path, mv)
	return _is_kept_whole(path, mv)

## Whether nothing stands on the road a long vehicle comes over in the turns of `path`, which is more than its middle's way:
## it swings out over the far lane, and its back cuts inside its front.
func _turns_clear(row: EventDef, path: PackedVector2Array) -> bool:
	var mover := EventInstance.mover_for(row)
	var i := 1
	while i < path.size():
		if _axis_of(path[i] - path[i - 1]) != Vector2.ZERO:
			i += 1
			continue
		var first := i - 1
		while i < path.size() and _axis_of(path[i] - path[i - 1]) == Vector2.ZERO:
			i += 1
		for tile in _tiles_turned_over(row.turns_on(), path.slice(first, i)):
			if not _stands_on(tile, mover):
				return false
	return true

## The road tiles a long vehicle on `ground` comes over on `turn`, the places its middle goes round a corner by, until it is
## straight again. A fact of the streets alone, so it is worked out once for each corner of them.
func _tiles_turned_over(ground: VehicleFootprint, turn: PackedVector2Array) -> Array[Vector2i]:
	var key := [ground.on_the_ground(), turn]
	if _turned_over.has(key):
		var known: Array[Vector2i] = _turned_over[key]
		return known
	# Straight along its street before the turn, and after it for as long as its back takes to follow.
	var comes := turn[1] - turn[0]
	var goes := turn[-1] - turn[-2]
	var whole := PackedVector2Array([turn[0] - _nearest_axis(comes)])
	whole.append_array(turn)
	whole.append(turn[-1] + _nearest_axis(goes) * ground.on_the_ground().x)
	var back := TrailingBack.new(_map.lattice().ground_rule().drawn())
	var tiles: Dictionary[Vector2i, bool] = {}
	for piece in range(1, whole.size()):
		var on := 0.0
		var long := whole[piece - 1].distance_to(whole[piece])
		while on < long:
			if piece == whole.size() - 1 and back.is_straight(whole, piece, on):
				break
			var at := whole[piece - 1].move_toward(whole[piece], on)
			var faces := back.facing(whole, piece, on)
			for u in _ASKED_ALONG_IT + 1:
				for v: float in [-1.0, 0.0, 1.0]:
					var tile := _map.world_to_tile(at + ground.place_in_it(faces, Vector2(2.0 * u / _ASKED_ALONG_IT - 1.0, v)))
					if _map.in_bounds(tile) and _map.is_carriageway(tile):
						tiles[tile] = true
			on += ASKED_EVERY
	var found: Array[Vector2i] = tiles.keys()
	_turned_over[key] = found
	return found

func _is_kept_whole(path: PackedVector2Array, mv: Mover) -> bool:
	return _navigator.keeps_whole(path, mv)

## **Whether `Navigator.keeps_whole()` keeps `path` whole**, in a sweep. Its legs along an axis over
## ground the row may stand on are plainly open and need no asking (`_plainly_open()`). The rest of
## the path from the first leg off an axis (a turn's pieces and what follows) is asked of
## `keeps_whole()` itself, and answered once for the sweep: it answers as it would that stretch on
## its own, since each leg it keeps starts where the one before ended, and that point is ground the
## row may stand on.
func _is_kept_whole_in_a_sweep(row: EventDef, path: PackedVector2Array, mv: Mover) -> bool:
	var turn := 0
	while turn < path.size() - 1 and (path[turn + 1].x == path[turn].x \
			or path[turn + 1].y == path[turn].y):
		turn += 1
	var tile := _map.world_to_tile(path[turn])
	if turn > 0:
		if not _plainly_open(path.slice(0, turn + 1), mv):
			return _is_kept_whole(path, mv)
	elif not _map.in_bounds(tile) or not _stands_on(tile, mv):
		return _is_kept_whole(path, mv)
	if turn == path.size() - 1:
		return true
	var key := [row, path.slice(turn)]
	if not _kept_whole.has(key):
		_kept_whole[key] = _is_kept_whole(path.slice(turn), mv)
	return _kept_whole[key]

## Whether a lane of a street running up the screen where `vertical`, or across it, is open at `tile`, the tile it
## is named by there: no body standing in the street shuts it (`ShutLanes`), which on a road wider than its two
## lanes' tiles a body may do from the tile beside.
func _lane_is_open(vertical: bool, tile: Vector2i) -> bool:
	return _stands_on(tile, Mover.in_a_lane(vertical))

## Whether a car may drive over `tile`: it is on the map, carriageway (`CityMap.is_carriageway()`) and
## no precinct's paving (`CityMap.is_driveable_at()`). Asked once a tile in a sweep.
func _drives_over(tile: Vector2i) -> bool:
	if _sweeping and _driven_over.has(tile):
		return _driven_over[tile]
	var drives := _map.in_bounds(tile) and _map.is_carriageway(tile) \
			and _map.is_driveable_at(true, tile)
	if _sweeping:
		_driven_over[tile] = drives
	return drives

## Whether `mover` may stand on `tile`, a tile of the map (`CityMap.passable()`), which depends on
## the layers it is stopped by. Asked once a tile for each in a sweep.
func _stands_on(tile: Vector2i, mover: Mover) -> bool:
	var key := Vector3i(tile.x, tile.y, mover.layers_blocked())
	if _sweeping and _stood_on.has(key):
		return _stood_on[key]
	var stands := _map.passable(tile, mover)
	if _sweeping:
		_stood_on[key] = stands
	return stands

## **Whether a straight stretch of `path` is plainly open**: each of its legs runs along an axis over
## tiles of the map `mover` may stand on, a tile past each end besides, so `Navigator.keeps_whole()`
## keeps the leg whole whatever it asks beyond that (its swept step is open where every tile it
## crosses may be stood on, and it reaches less than a tile past the leg's end). A leg off an axis is not
## plainly open: a turn is asked of `keeps_whole()` itself.
func _plainly_open(path: PackedVector2Array, mover: Mover) -> bool:
	for i in range(1, path.size()):
		var piece := path[i] - path[i - 1]
		if piece.x != 0.0 and piece.y != 0.0:
			return false
		var along_x := piece.y == 0.0
		var from := _map.world_to_tile(path[i - 1])
		var to := _map.world_to_tile(path[i])
		var low := mini(from.x, to.x) if along_x else mini(from.y, to.y)
		var high := maxi(from.x, to.x) if along_x else maxi(from.y, to.y)
		if not _line_of_tiles_is(STOOD_ON, along_x, from.y if along_x else from.x,
				low - 1, high + 1, mover):
			return false
	return true

## **Whether every tile of a line of tiles, from index `low` to `high` along `line`** (a row where
## `along_x`, else a column), is one `kind` of tile: one a car may drive over (`DRIVES_OVER`,
## `_drives_over()`) or one `mover` may stand on (`STOOD_ON`, `_stands_on()`, on the map). A sweep
## keeps the stretch of each line it has found whole, for the layers `mover` is stopped by, and asks
## only the tiles beyond it.
func _line_of_tiles_is(kind: int, along_x: bool, line: int, low: int, high: int,
		mover: Mover) -> bool:
	var key := Vector4i(kind, 1 if along_x else 0, line, mover.layers_blocked() if mover else 0)
	var known: Vector2i = _found_whole.get(key, Vector2i(1, 0)) if _sweeping else Vector2i(1, 0)
	var asked := Vector2i(low, high)
	if known.x <= known.y and low <= known.y + 1 and high >= known.x - 1:
		for k in range(low, mini(high, known.x - 1) + 1):
			if not _tile_is(kind, along_x, line, k, mover):
				return false
		for k in range(maxi(low, known.y + 1), high + 1):
			if not _tile_is(kind, along_x, line, k, mover):
				return false
		asked = Vector2i(mini(low, known.x), maxi(high, known.y))
	else:
		for k in range(low, high + 1):
			if not _tile_is(kind, along_x, line, k, mover):
				return false
	if _sweeping:
		_found_whole[key] = asked
	return true

func _tile_is(kind: int, along_x: bool, line: int, index: int, mover: Mover) -> bool:
	var tile := Vector2i(index, line) if along_x else Vector2i(line, index)
	if kind == DRIVES_OVER:
		return _drives_over(tile)
	return _map.in_bounds(tile) and _stands_on(tile, mover)

## The leg of a row of the road: from `at` to where it leaves the next junction box it comes to,
## straight through it or round the corner in it, or only by `only` where that is given
## (`leg_out_by()`).
##
## Along its street, a car inside a box drives straight out of it, so the stretch it is on or
## entering runs from box `from` the way it drives: the box it is in or last left
## (`JunctionBoxes.behind()`). Every leg ends where the car leaves a box, so the next leg starts at
## the start of the stretch this one chose. **Nothing is asked of that stretch but that the leg drives it clear**: the box it comes to
## is left by a through road, whose far box has another that is not the way back, so a car that has
## taken one never runs out of road, and asking that the stretch it is on be one too would only
## refuse a car driving off a stub into the through roads.
##
## **A way out is taken where the leg after it goes on too** (`looks_on`): the through roads are the
## map's and know nothing of a body put down since, so a street beyond the box with a seal across it
## is a through road that ends at the seal. Each way out is asked whether a leg from where it leaves
## the box exists (one leg further, not asking that one's own way on), and the first that has one is
## taken; where none has, the first that drives clear is, as before, and whoever asks for a leg it
## can go on from refuses it (`EventDirector.leg_in_the_lane()`).
func _down_the_road(row: EventDef, at: Vector2, heading: Vector2,
		her: Vector2, may_take: Callable, only := Vector2i.ZERO,
		looks_on := true) -> PackedVector2Array:
	var vertical := absf(heading.y) > absf(heading.x)
	var way := Vector2i(0, 1 if heading.y > 0.0 else -1) if vertical \
			else Vector2i(1 if heading.x > 0.0 else -1, 0)
	var along := at.y if vertical else at.x
	var lattice := _map.lattice()
	var crossing := lattice.cross_streets(vertical)
	var corridor := CrowdLanes.corridor_at(lattice.streets(vertical), at.x if vertical else at.y)
	if corridor < 0 or LongTurn.is_for(row.turns_on()) and not _is_straight_in_its_lane(at, heading, vertical, corridor):
		return PackedVector2Array()
	var forward := (way.y if vertical else way.x) > 0
	var from_index := JunctionBoxes.behind(crossing, along, forward)
	var from := Vector2i(corridor, from_index) if vertical else Vector2i(from_index, corridor)
	var box := from + way
	# Straight on first, then the two turns, the one that leads away from her first.
	var outs: Array[Vector2i] = [way]
	var turns: Array[Vector2i] = [Vector2i(way.y, way.x), Vector2i(-way.y, -way.x)]
	if her != Vector2.INF:
		var centre := Vector2(JunctionBoxes.centre(lattice.up(), box.x),
				JunctionBoxes.centre(lattice.across(), box.y))
		if Vector2(turns[0]).dot(her - centre) > Vector2(turns[1]).dot(her - centre):
			turns.reverse()
	outs.append_array(turns)
	if only != Vector2i.ZERO:
		outs = [only]
	# Her place decides only which turn is taken first, so a sweep's asks share an answer by `outs`.
	var key := [row, at, way, looks_on, outs, may_take.is_valid()]
	if _sweeping and _asked.has(key):
		return _asked[key]
	var dead_end := PackedVector2Array()
	for out in outs:
		if not _roads.goes_on(box, out):
			continue
		var leg := driven(row, through(_map, at, way, box, out, row.turns_on()))
		if leg.is_empty() or (may_take.is_valid() and not bool(may_take.call(leg, row))):
			continue
		if not looks_on or not _down_the_road(row, leg[leg.size() - 1], Vector2(out), her,
				may_take, Vector2i.ZERO, false).is_empty():
			return _remembered(key, leg)
		if dead_end.is_empty():
			dead_end = leg
	return _remembered(key, dead_end)

## Whether what stands at `at` facing `heading` is on the line of its lane of that street and along it: a long vehicle something
## has stopped in the middle of its turn is not, and has no way on from there that keeps it on the road.
func _is_straight_in_its_lane(at: Vector2, heading: Vector2, vertical: bool, corridor: int) -> bool:
	var along := heading.y if vertical else heading.x
	var street := _map.lattice().streets(vertical)
	var line := CrowdLanes.lane_centre(street, corridor, CrowdLanes.road_lane(street, signf(along)))
	return absf(along) > 0.99 and absf((at.x if vertical else at.y) - line) < _ON_ITS_LINE

## `leg`, kept for the sweep in hand under `key` where there is one.
func _remembered(key: Array, leg: PackedVector2Array) -> PackedVector2Array:
	if _sweeping:
		_asked[key] = leg
	return leg

## **`path` with each straight stretch of it taken round what stands in its lane**: a stretch is the
## points that run on along one axis, and where one or more tiles of its lane stop `row`, it leaves
## its lane `SWERVE` before the first, runs past them in the street's other lane and comes back
## `SWERVE` past the last (`_swerves_on()`). Points of the stretch inside a swerve go; every other
## point stays. A stretch with nothing in its lane, and every piece that turns, is kept as it is.
func _round_the_holes(row: EventDef, path: PackedVector2Array) -> PackedVector2Array:
	var mover := EventInstance.mover_for(row)
	var out := PackedVector2Array([path[0]])
	var start := 0
	while start < path.size() - 1:
		var way := _axis_of(path[start + 1] - path[start])
		var end := start + 1
		if way != Vector2.ZERO:
			while end < path.size() - 1 and _axis_of(path[end + 1] - path[end]) == way:
				end += 1
			out.append_array(_stretch_round(path, start, end, way, mover))
		out.append(path[end])
		start = end
	return out

## The points strictly between `path[start]` and `path[end]`, a straight stretch driving `way`, as it
## is driven round what stands in its lane: its own points outside every swerve, and each swerve's
## four, in the order the stretch reaches them.
func _stretch_round(path: PackedVector2Array, start: int, end: int, way: Vector2,
		mover: Mover) -> PackedVector2Array:
	var from := path[start]
	var swerves := _swerves_on(from, path[end], way, mover)
	var along: Array[float] = []
	var points: Array[Vector2] = []
	for i in range(start + 1, end):
		var t := (path[i] - from).dot(way)
		var inside := false
		for swerve in swerves:
			inside = inside or (t > swerve.x - SWERVE and t < swerve.y + SWERVE)
		if not inside:
			along.append(t)
			points.append(path[i])
	var aside := _to_the_other_lane(from, way)
	for swerve in swerves:
		for t: float in [swerve.x - SWERVE, swerve.x, swerve.y, swerve.y + SWERVE]:
			along.append(t)
		points.append_array([from + way * (swerve.x - SWERVE), from + way * swerve.x + aside,
				from + way * swerve.y + aside, from + way * (swerve.y + SWERVE)])
	var order: Array[int] = []
	for i in along.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return along[a] < along[b])
	var laid := PackedVector2Array()
	for i in order:
		laid.append(points[i])
	return laid

## **Where the straight stretch from `from` to `to`, driving `way`, leaves its lane**: one entry for
## each run of its lane's tiles that stop `mover`, runs closer than two swerves taken as one, as the
## distance along the stretch to the run's near edge (`x`) and far edge (`y`). A run is passed only
## where the stretch has `SWERVE` of its own before and after it and the street's other lane, beside
## the run and both swerves, is carriageway `mover` may stand on; any other run is left in the
## stretch, which `_drives_clear()` then refuses.
func _swerves_on(from: Vector2, to: Vector2, way: Vector2, mover: Mover) -> Array[Vector2]:
	var along := _map.grid().axis(way.y != 0.0)
	var step := Vector2i(roundi(way.x), roundi(way.y))
	var first := _map.world_to_tile(from)
	var span := _map.world_to_tile(to) - first
	var tiles := absi(span.x * step.x + span.y * step.y)
	var runs: Array[Vector2] = []
	for k in tiles + 1:
		var here := first + step * k
		if not _map.in_bounds(here) or (_stands_on(here, mover) and _lane_is_open(way.y != 0.0, here)):
			continue
		var middle := (_map.tile_to_world(here) - from).dot(way)
		var half := along.size_of(here.y if way.y != 0.0 else here.x) * 0.5
		if not runs.is_empty() and middle - half - runs[runs.size() - 1].y < 2.0 * SWERVE:
			runs[runs.size() - 1] = Vector2(runs[runs.size() - 1].x, middle + half)
		else:
			runs.append(Vector2(middle - half, middle + half))
	var length := from.distance_to(to)
	var swerves: Array[Vector2] = []
	var aside := _to_the_other_lane(from, way)
	for run in runs:
		if run.x - SWERVE < 0.0 or run.y + SWERVE > length:
			continue
		if aside != Vector2.ZERO \
				and _lane_free_beside(from, way, aside, run.x - SWERVE, run.y + SWERVE, mover):
			swerves.append(run)
	return swerves

## **The way from where a stretch at `from` driving `way` runs to the line of its street's other lane**: the
## street it is on is the one running along it, its own lane the one whose band it is in (`StreetLane.holds()`).
## Zero where it runs down no road.
func _to_the_other_lane(from: Vector2, way: Vector2) -> Vector2:
	var vertical := way.y != 0.0
	var street := _map.lattice().streets(vertical)
	var across := from.x if vertical else from.y
	var corridor := CrowdLanes.corridor_at(street, across)
	if corridor < 0:
		return Vector2.ZERO
	var at := across - street.start_px(corridor)
	var low := street.lane(street.road_lanes()[0])
	var high := street.lane(street.road_lanes()[1])
	if not low.holds(at) and not high.holds(at):
		return Vector2.ZERO
	var off := (high if low.holds(at) else low).line() - at
	return Vector2(off, 0.0) if vertical else Vector2(0.0, off)

## Whether the lane `aside` from a stretch starting at `from` and driving `way` is carriageway
## `mover` may stand on that no body shuts, every tile of it from `low` to `high` along the stretch.
func _lane_free_beside(from: Vector2, way: Vector2, aside: Vector2, low: float, high: float,
		mover: Mover) -> bool:
	var t := low
	while t <= high:
		var here := _map.world_to_tile(from + way * t + aside)
		if not _map.in_bounds(here) or not _map.is_carriageway(here) or not _map.passable(here, mover) \
				or not _lane_is_open(way.y != 0.0, here):
			return false
		t += float(Tuning.TILE_SIZE) * 0.5
	return true

## The unit axis `piece` runs nearest to.
static func _nearest_axis(piece: Vector2) -> Vector2:
	return Vector2(signf(piece.x), 0.0) if absf(piece.x) > absf(piece.y) else Vector2(0.0, signf(piece.y))

## The unit axis `piece` runs along, or zero where it runs along neither or is no length at all.
static func _axis_of(piece: Vector2) -> Vector2:
	if is_zero_approx(piece.x) == is_zero_approx(piece.y):
		return Vector2.ZERO
	return piece.normalized()

## The points on `map` from `at`, driving `way`, to where a car leaves `box` by `out`: straight to the box's
## far edge in its own lane, or down its lane to where the turn into the lane that drives `out` begins, the
## turn in `TURN_PIECES` straight pieces, and on in the new lane to the box's edge on that side. Empty where the
## turn would begin behind it.
##
## **The turn is an arc as the crowd's cars take one** (`CarTurn.into_an_arm()`), laid for the `ground` its
## row turns on (`EventDef.turns_on()`): a circle on the ground between the two lanes, seen flat up the
## screen, whose nose's middle and tail's middle stay on the road it turns in. A corner of the body can pass the far
## curb by a few px, where a precinct's paving can start: it touches no one, since the strike asks for her on the
## carriageway. **One longer than a road is wide goes round as a long truck does** (`LongTurn`), and may be past the box's
## edge before it is straight in its new lane.
static func through(map: CityMap, at: Vector2, way: Vector2i, box: Vector2i,
		out: Vector2i, ground: VehicleFootprint) -> PackedVector2Array:
	var vertical := way.y != 0
	var lattice := map.lattice()
	if out == way:
		var edge := JunctionBoxes.exit(lattice.cross_streets(vertical),
				box.y if vertical else box.x, (way.x + way.y) > 0)
		return PackedVector2Array([at, Vector2(at.x, edge) if vertical else Vector2(edge, at.y)])
	var out_vertical := out.y != 0
	var out_street := lattice.streets(out_vertical)
	var turning := float(out.x + out.y)
	var joins := CrowdLanes.road_lane(out_street, turning)
	var lane := CrowdLanes.lane_centre(out_street, box.x if out_vertical else box.y, joins)
	var direction := float(way.x + way.y)
	if LongTurn.is_for(ground):
		var over := turning != lattice.streets(vertical).lane(CrowdLanes.road_lane(lattice.streets(vertical), direction)).curb_side()
		return _round_a_long_turn(at, way, out, LongTurn.new(lattice.ground_rule().drawn(), vertical, direction,
				at.x if vertical else at.y, lane, turning, over),
				JunctionBoxes.exit(lattice.cross_streets(out_vertical), box.y if out_vertical else box.x, turning > 0.0))
	var turn := CarTurn.into_an_arm(lattice, vertical, direction, box.x if vertical else box.y,
			at.x if vertical else at.y, box.y if vertical else box.x, joins, turning, box, ground)
	var begins := turn.entry_point_along()
	if (begins - (at.y if vertical else at.x)) * direction < 0.0:
		return PackedVector2Array()
	# The arc's two ends are written on the lanes' own lines, so the straight either side of it is straight to
	# the last digit.
	var leg := PackedVector2Array([at, Vector2(at.x, begins) if vertical else Vector2(begins, at.y)])
	for i in range(1, TURN_PIECES):
		leg.append(turn.point_at(turn.length() * float(i) / float(TURN_PIECES)))
	var ends := turn.point_at(turn.length())
	leg.append(Vector2(lane, ends.y) if out_vertical else Vector2(ends.x, lane))
	var edge_out := JunctionBoxes.exit(lattice.cross_streets(out_vertical),
			box.y if out_vertical else box.x, (out.x + out.y) > 0)
	leg.append(Vector2(lane, edge_out) if out_vertical else Vector2(edge_out, lane))
	return leg

## The same round `turn`, a long vehicle's: to where it leaves its lane, round it, and on to `edge`, the box's on that side,
## where it has not driven past that before it is straight in its new lane.
static func _round_a_long_turn(at: Vector2, way: Vector2i, out: Vector2i, turn: LongTurn, edge: float) -> PackedVector2Array:
	var round_it := turn.points()
	if (round_it[0] - at).dot(Vector2(way)) < 0.0:
		return PackedVector2Array()
	var leg := PackedVector2Array([at])
	leg.append_array(round_it)
	var last := round_it[round_it.size() - 1]
	var leaves := Vector2(last.x, edge) if out.y != 0 else Vector2(edge, last.y)
	if (leaves - last).dot(Vector2(out)) > 0.0:
		leg.append(leaves)
	return leg

## The leg of a row on foot: straight on down the street it is on, as far as it may walk
## (`CityMap.passable()` as it walks, `CityMap.is_street()`, the map's edge), at most a
## block and the junction box past it, the streets that cross the one it walks,
## cut by the navigator; none under `LEAST_TILES`. It never turns: a walker with no way on leaves,
## and may turn round as it does.
func _on_foot(row: EventDef, at: Vector2, heading: Vector2,
		may_take: Callable) -> PackedVector2Array:
	var way := Vector2i(0, 1 if heading.y > 0.0 else -1) if absf(heading.y) > absf(heading.x) \
			else Vector2i(1 if heading.x > 0.0 else -1, 0)
	var mover := EventInstance.mover_for(row)
	var tile := _map.world_to_tile(at)
	var tiles := 0
	var leg_tiles := _map.lattice().cross_streets(way.y != 0).period()
	for step in range(1, leg_tiles + 1):
		var next := tile + way * step
		if not _map.in_bounds(next) or not _map.is_street(next) or not _map.passable(next, mover):
			break
		tiles = step
	if tiles < LEAST_TILES:
		return PackedVector2Array()
	var along_y := way.y != 0
	var forward := way.y + way.x
	var grid := _map.grid()
	var leg := _navigator.trim(PackedVector2Array([at,
			at + Vector2(way) * absf(grid.span_from(at, along_y, forward * tiles))]), mover)
	if leg.size() < 2 or leg[0].distance_to(leg[1]) < absf(grid.span_from(at, along_y, forward * LEAST_TILES)):
		return PackedVector2Array()
	if may_take.is_valid() and not bool(may_take.call(leg, row)):
		return PackedVector2Array()
	return leg
