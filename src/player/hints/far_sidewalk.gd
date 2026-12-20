class_name FarSidewalk
extends RefCounted
## **The street across a point of her way**: her own sidewalk's lanes, the far sidewalk's lanes beyond the
## carriageway, how much room a body leaves beside her line, and whether crossing is an answer (the far
## sidewalk open and a crosswalk within ten tiles). Drawn out of `CrossStreetWatcher`, which the
## thought of a thing to avoid (`SeenThings`) shares it with: the same street, read once for both.
##
## Her way runs down the middle of her sidewalk's two lanes, so a lane is one tile each side of it, and the
## street is sidewalk, carriageway, sidewalk (`StreetSection`). A point of the way on no sidewalk
## (a junction box's crosswalk, a road) has no lanes: the point itself stands in for the lane.

## A lane's width: a tile.
const LANE := float(Tuning.TILE_SIZE)
## Her own width: the room her own sidewalk must leave beside a solid body.
const ROOM := 2.0 * Tuning.PLAYER_BODY_RADIUS
## The room the far sidewalk must leave beside a solid body to be open: a body's reach (`solid_reach()`) is where
## her *centre* comes to rest against it, so it holds her radius already, and what is left to the curb needs
## hold only the other radius for her centre to pass.
const FAR_ROOM := Tuning.PLAYER_BODY_RADIUS
## How far one sample of a pass beside a thing reaches along the street, in pixels (`pass_net_beside()`).
const PASS_STEP := 8.0

## How far, in the components of a unit heading, the across part may fall short of the along part for the heading
## still to count as across: 0.01, about 0.4 degrees short of the diagonal. On a diagonal the two are equal
## exactly with the keyboard and only to within float noise after `Stroller._turn_toward()` turns her, so a strict
## comparison would decide a diagonal by rounding.
const ACROSS_SLACK := 0.01

var _map: CityMap
var _on_way := Vector2.ZERO
var _axis := Vector2.RIGHT
var _across := Vector2.DOWN
var _edge_plus := 0.0
var _edge_minus := 0.0
var _her_lanes: Array[Vector2] = []
var _far_lanes: Array[Vector2] = []
var _on_a_sidewalk := false

## The street at `on_way`, a point down the middle of her sidewalk, which runs `direction`.
func _init(map: CityMap, on_way: Vector2, direction: Vector2) -> void:
	_map = map
	_on_way = on_way
	_axis = Vector2(signf(direction.x), 0.0) if absf(direction.x) > absf(direction.y) \
			else Vector2(0.0, signf(direction.y))
	if _axis == Vector2.ZERO:
		_axis = Vector2.RIGHT
	_across = _axis.orthogonal()
	var step := _across * LANE
	var plus := _tiles_run(on_way, step, true, 1)
	var minus := _tiles_run(on_way, -step, true, 1)
	_on_a_sidewalk = plus + minus > 0
	if not _on_a_sidewalk:
		return
	_edge_plus = LANE * float(plus)
	_edge_minus = LANE * float(minus)
	for k in plus:
		_her_lanes.append(on_way + step * (float(k) + 0.5))
	for k in minus:
		_her_lanes.append(on_way - step * (float(k) + 0.5))
	var section := map.lattice().streets(_axis.y != 0.0)
	for toward: float in [1.0, -1.0]:
		var run := plus if toward > 0.0 else minus
		var carriageway := _tiles_run(on_way + step * toward * float(run), step * toward, false,
				section.road())
		if carriageway == 0:
			continue
		var past := on_way + step * toward * float(run + carriageway)
		for k in _tiles_run(past, step * toward, true, map.lattice().sidewalk()):
			_far_lanes.append(past + step * toward * (float(k) + 0.5))
		break

## Whether the point of her way is on a street's sidewalk with lanes either side.
func is_on_a_sidewalk() -> bool:
	return _on_a_sidewalk

## Whether the street has a far sidewalk across its carriageway.
func has_a_far_side() -> bool:
	return not _far_lanes.is_empty()

## **The screen step across the street toward its far sidewalk**: one of the four directions, the street's own
## fact, read from where the lanes lie and never from the way she faces; zero where the street has no far side.
func way_across() -> Vector2i:
	if _far_lanes.is_empty():
		return Vector2i.ZERO
	return Vector2i(_across * _toward_the_far_side())

## How far `point` is across her line, toward one side of the street, negative on the other side.
func _across_of(point: Vector2) -> float:
	return (point - _on_way).dot(_across)

## The middle of the lane of her sidewalk furthest from `point`: the lane a careful pass walks; the point
## of her way itself on no sidewalk.
func farthest_lane_from(point: Vector2) -> Vector2:
	var far := _on_way
	var most := -1.0
	for lane in _her_lanes:
		if point.distance_to(lane) > most:
			most = point.distance_to(lane)
			far = lane
	return far

## The middle of the lane of her sidewalk furthest from `point`, taken along the street to abreast of `point`: the lane
## of `farthest_lane_from()` where a thing that has walked on along the street stands now, not where it was sorted.
func farthest_lane_abreast_of(point: Vector2) -> Vector2:
	var lane := farthest_lane_from(point)
	return lane + _axis * (along_of(point) - along_of(lane))

## The middle of the lane of the far sidewalk furthest from `point`; `Vector2.INF` for no far side.
func farthest_far_lane_from(point: Vector2) -> Vector2:
	var far := Vector2.INF
	for lane in _far_lanes:
		if far == Vector2.INF or point.distance_to(lane) > point.distance_to(far):
			far = lane
	return far

## **The widest gap between a body and an edge of her sidewalk**, in pixels: the body centred at `body`
## with `half_width` about it. Her own width (`2 * Tuning.PLAYER_BODY_RADIUS`) is the least that leaves
## her room; zero where the point is on no sidewalk.
func room_beside(body: Vector2, half_width: float) -> float:
	if not _on_a_sidewalk:
		return 0.0
	var offset := _across_of(body)
	return maxf(_edge_plus - (offset + half_width), _edge_minus + (offset - half_width))

## Her sidewalk's stretch from the point of her way `px` along the street, as a world rectangle: the
## width of both lanes.
func her_stretch(px: float) -> Rect2:
	return _band(-_edge_minus, _edge_plus, 0.0, px)

## How far `point` is along the street from the point of her way, in pixels, negative behind it.
func along_of(point: Vector2) -> float:
	return (point - _on_way).dot(_axis)

## The far sidewalk's stretch from `from_px` to `to_px` along the street: the width of its lanes.
func _far_stretch(from_px: float, to_px: float) -> Rect2:
	if _far_lanes.is_empty():
		return Rect2()
	return _band(_far_edge(true), _far_edge(false), from_px, to_px)

## Whether crossing is an answer: a far sidewalk whose stretch from `from_px` to `to_px` along the street has
## every tile open and no body centred on it that leaves her no room (a checkpoint's hut, post or boom always
## shuts it), no thing in her sight whose noise a walk along it would leave her higher for (`_is_loud_on_the_far_stretch()`), and a
## crosswalk within ten tiles (`crossings`). The stretch is the one she would walk: the whole of her own sidewalk's
## for a body shutting it, abreast of a noise for a thing to avoid.
func is_a_way_across(events: EventManager, crossings: NearestCrossing, from_px: float, to_px: float) -> bool:
	if _far_lanes.is_empty():
		return false
	var stretch := _far_stretch(from_px, to_px)
	for thing in events.rows_in_sight():
		if _is_loud_on_the_far_stretch(thing, from_px, to_px):
			return false
	for body in events.bodies_centred_on(stretch):
		if body.inspects_her() or body.is_a_boom() or _far_room_beside(body.body_position(), body.solid_reach()) <= FAR_ROOM:
			return false
	for tile in _tiles_of(stretch):
		if not _map.is_open(tile):
			return false
	return crossings.is_near(_map.world_to_tile(_on_way))

## **Whether walking the far sidewalk's stretch from `from_px` to `to_px` past `thing` would raise her meter**
## (`pass_net_beside()` above zero), on the lane of that stretch farthest from it, the lane a careful walk takes. A
## cross thought then never sends her onto a sidewalk where a thing she can see would leave her higher than she began,
## whichever thing it is. **Each thing is judged alone**, not summed: the line between *fine, far* and a noise to avoid is
## drawn per thing (`SeenThings`), so two things each under it on one lane do not make the lane loud here.
## `SeenThings._crossing_answers()` draws the same line for the thing the thought is about.
func _is_loud_on_the_far_stretch(thing: EventInstance, from_px: float, to_px: float) -> bool:
	return pass_net_beside(thing, farthest_far_lane_from(thing.body_position()), from_px, to_px) > 0.0

## **The points a walk along `lane` (a point of it: `farthest_far_lane_from()` the thing, the lane a careful walk takes) nets
## her, from `from_px` to `to_px` along the street, while she is inside the reach of `thing`**, at `Tuning.WALK_SPEED`, awake: the field averaged over a whole beat
## (`EventInstance.mean_over_its_beat()` of `loudest_at()`) less the walking decay (`Tuning.EXCITEMENT_DECAY_WALKING`),
## summed over the lane's samples inside its reach, each a `PASS_STEP` of the walk. Positive is a rise in her meter
## over the pass, zero or less is a pass she comes out of no higher than she went in. It is the pass the cost table
## prices (`M174Pass.pass_net_averaged()`) with the thing held where it stands now: one pass is a few seconds, so
## where a pacing thing is during it is not asked.
func pass_net_beside(thing: EventInstance, lane: Vector2, from_px: float, to_px: float) -> float:
	var at := thing.body_position()
	if lane == Vector2.INF:
		return 0.0
	var along := along_of(at)
	var reach := thing.heard_within()
	var mean := thing.mean_over_its_beat()
	var net := 0.0
	var px := maxf(along - reach, from_px)
	var to := minf(along + reach, to_px)
	while px <= to:
		var field := thing.loudest_at(lane + _axis * (px - along_of(lane)))
		if field > 0.0:
			net += (field * mean - Tuning.EXCITEMENT_DECAY_WALKING) * PASS_STEP / Tuning.WALK_SPEED
		px += PASS_STEP
	return net

## Whether `point` stands across the street: within the far sidewalk's band, on the other side of the carriageway.
func stands_across(point: Vector2) -> bool:
	if _far_lanes.is_empty():
		return false
	var offset := _across_of(point)
	return offset >= _far_edge(true) and offset <= _far_edge(false)

## Whether `point` still stands on her side of the street: on her own sidewalk's lanes or the carriageway, short of the
## far sidewalk and not off the street's across extent (a thing that has turned a corner onto another street stands
## beyond it). False for no far side.
func is_on_her_side(point: Vector2) -> bool:
	if _far_lanes.is_empty():
		return false
	var toward := _toward_the_far_side()
	var offset := _across_of(point) * toward
	var away := (_edge_minus if toward > 0.0 else _edge_plus)
	return offset >= -away and offset < _far_near_edge()

## Whether `point` is between the two sidewalks of the street: across her line farther than her own sidewalk's edge on
## the far side's side and not as far as the far sidewalk's near edge.
func is_between_the_sidewalks(point: Vector2) -> bool:
	if _far_lanes.is_empty():
		return false
	var toward := _toward_the_far_side()
	var offset := _across_of(point) * toward
	var near := (_edge_plus if toward > 0.0 else _edge_minus)
	return offset >= near and offset <= _far_near_edge()

## Whether `direction` (a unit heading) is headed across the street toward its far sidewalk: the across part of it at
## least the along part, less `ACROSS_SLACK`, so that a diagonal counts.
func is_headed_across(direction: Vector2) -> bool:
	if _far_lanes.is_empty() or direction.is_zero_approx():
		return false
	return direction.dot(_across) * _toward_the_far_side() >= absf(direction.dot(_axis)) - ACROSS_SLACK

## Whether `direction` (a unit heading) is headed from the far sidewalk: the part of it against the way across at least
## the part along the street, less `ACROSS_SLACK`, the mirror of `is_headed_across()`'s rule, so that the far sidewalk
## lies behind the way she walks, more than 45 degrees turned from the street's line. A heading a few degrees off the
## street's line (a finger resting a little to one side of straight) is not.
func is_headed_from_the_far_side(direction: Vector2) -> bool:
	if _far_lanes.is_empty() or direction.is_zero_approx():
		return false
	return -direction.dot(_across) * _toward_the_far_side() >= absf(direction.dot(_axis)) - ACROSS_SLACK

## Which way across her line the far sidewalk lies, 1.0 or -1.0.
func _toward_the_far_side() -> float:
	return signf(_across_of(_far_lanes[0]))

## How far the far sidewalk's near edge is from her line, toward it.
func _far_near_edge() -> float:
	var near := INF
	for lane in _far_lanes:
		near = minf(near, absf(_across_of(lane)) - LANE * 0.5)
	return near

## The far sidewalk's near edge (`low`) or far edge across her line.
func _far_edge(low: bool) -> float:
	var found := INF if low else -INF
	for lane in _far_lanes:
		found = minf(found, _across_of(lane) - LANE * 0.5) if low else maxf(found, _across_of(lane) + LANE * 0.5)
	return found

## The widest gap between a body and an edge of the far sidewalk, as `room_beside()` is for her own.
func _far_room_beside(body: Vector2, half_width: float) -> float:
	var offset := _across_of(body)
	return maxf(_far_edge(false) - (offset + half_width), (offset - half_width) - _far_edge(true))

func _band(low: float, high: float, from_px: float, to_px: float) -> Rect2:
	var corner := _on_way + _across * low + _axis * from_px
	var far := _on_way + _across * high + _axis * to_px
	return Rect2(corner, Vector2.ZERO).expand(far)

func _tiles_of(rect: Rect2) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	var first := _map.world_to_tile(rect.position + Vector2.ONE)
	var last := _map.world_to_tile(rect.end - Vector2.ONE)
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			tiles.append(Vector2i(x, y))
	return tiles

## How many tiles follow each other from `from` along `step` (a tile's width on one axis), up to `cap`:
## sidewalk tiles, or for `sidewalk` false carriageway tiles. A street is two tiles of sidewalk, two of
## road and two of sidewalk, so the caps keep a count to one street: past a corner the tiles across her line
## are another street's. The first sample is half a tile along, since her line is the boundary of two
## tiles, which a tile lookup cannot place.
func _tiles_run(from: Vector2, step: Vector2, sidewalk: bool, cap: int) -> int:
	var count := 0
	var p := from + step * 0.5
	for _i in cap:
		var type := _map.tile_at(_map.world_to_tile(p))
		var wanted := type == GameEnums.TileType.SIDEWALK if sidewalk \
				else type == GameEnums.TileType.ROAD or type == GameEnums.TileType.CROSSING
		if not wanted:
			break
		count += 1
		p += step
	return count
