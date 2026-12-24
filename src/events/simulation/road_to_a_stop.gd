class_name RoadToAStop
extends RefCounted
## **The road a car sent to a place of its own comes by**, the fire engine's to the kerb at the fire: its points from
## that stop outward, as far up as it may be created (`PendingWarning.on_its_route()`). Straight up the stop's own street
## (`straight()`), or up it to the next crossing and round the corner there (`round_the_next_crossing()`), which is
## where it comes from when its street is shut or ends further up. A car keeps to a road all the way
## (`short_of_paving()`).

## How finely `short_of_paving()` walks the road, in px: a quarter of a tile, so a paved tile is met.
const PAVING_STEP := Tuning.TILE_SIZE * 0.25

var _points := PackedVector2Array()

func _init(from_the_stop_outward: PackedVector2Array) -> void:
	_points = from_the_stop_outward

## The road up from `stop` for `reach` px, driven `travel` (unit) on the way to it.
static func straight(stop: Vector2, travel: Vector2, reach: float) -> RoadToAStop:
	return RoadToAStop.new(PackedVector2Array([stop, stop - travel * reach]))

## The road up from `stop` to the next crossing on `map`, driven `travel` (unit, along an axis) on the way to it, and
## there round the corner from the street that crosses, driven `along_it` (unit): down that street's own lane from the
## map's edge, through the box as every car that turns there (`WayOn.through()`), and on down the stop's lane, which is
## the one it comes out in. **Where `vehicle` is not round before the stop it stops where it is**, as a long one that turns over
## the far lane is only some way past the box, so long as that is no further on than `furthest`. Null where it is, or where there is no
## crossing that way.
static func round_the_next_crossing(map: CityMap, stop: Vector2, travel: Vector2, along_it: Vector2,
		vehicle: VehicleFootprint, furthest := stop) -> RoadToAStop:
	var lattice := map.lattice()
	var vertical := travel.y != 0.0
	var street := lattice.streets(vertical)
	var crossing := lattice.cross_streets(vertical)
	var up := GiveWay.box_index(crossing, stop.y if vertical else stop.x, -(travel.x + travel.y))
	var corridor := CrowdLanes.corridor_at(street, stop.x if vertical else stop.y)
	var size := map.world_size()
	if corridor < 0 or up < 0 or crossing.end_px(up) > (size.y if vertical else size.x) + 1.0:
		return null
	var line := CrowdLanes.lane_centre(crossing, up, CrowdLanes.road_lane(crossing, along_it.x + along_it.y))
	var edge := Tuning.TILE_SIZE * 0.5
	var far := Vector2(edge if along_it.x > 0.0 else size.x - edge, line) if vertical \
			else Vector2(line, edge if along_it.y > 0.0 else size.y - edge)
	var road := WayOn.through(map, far, Vector2i(along_it), Vector2i(corridor, up) if vertical else Vector2i(up, corridor),
			Vector2i(travel), vehicle)
	if road.is_empty():
		return null
	var out := road[road.size() - 1]
	if (furthest - out).dot(travel) < 0.0:
		return null
	if (stop - out).dot(travel) > 0.0:
		road.append(stop)
	road.reverse()
	return RoadToAStop.new(road)

## **This road as far as a car stays off a pedestrian street's paving on it** (`CityMap.is_driveable_at()`): itself where
## it meets none, else cut `half_length`, the car's reach about the point it is at, short of the first paved point up
## from its stop, so no part of a car created on it is ever over paving. A precinct crossing the street it comes down
## cuts it as one along it does, the box between them being paved. Null where nothing of it is left.
func short_of_paving(map: CityMap, half_length: float) -> RoadToAStop:
	var reach := length()
	var up := 0.0
	while up < reach + PAVING_STEP:
		if not map.is_driveable_at(false, map.world_to_tile(at(minf(up, reach)))):
			var left := up - PAVING_STEP - half_length
			if left <= 0.0:
				return null
			var kept := way_down(left)
			kept.reverse()
			return RoadToAStop.new(kept)
		up += PAVING_STEP
	return self

## Where it ends: the place it is a road to.
func stop() -> Vector2:
	return _points[0]

func length() -> float:
	var whole := 0.0
	for i in range(1, _points.size()):
		whole += _points[i - 1].distance_to(_points[i])
	return whole

## The point `up` px up the road from its stop.
func at(up: float) -> Vector2:
	var left := up
	for i in range(1, _points.size()):
		var leg := _points[i - 1].distance_to(_points[i])
		if left <= leg:
			return _points[i - 1].move_toward(_points[i], left)
		left -= leg
	return _points[_points.size() - 1]

## How far up the road is level with `her`: the point of it nearest her.
func level_with(her: Vector2) -> float:
	var nearest := INF
	var found := 0.0
	var before := 0.0
	for i in range(1, _points.size()):
		var on := Geometry2D.get_closest_point_to_segment(her, _points[i - 1], _points[i])
		if on.distance_squared_to(her) < nearest:
			nearest = on.distance_squared_to(her)
			found = before + _points[i - 1].distance_to(on)
		before += _points[i - 1].distance_to(_points[i])
	return found

## The way down it from the point `up` px up it to its stop, as a car drives it.
func way_down(up: float) -> PackedVector2Array:
	var way := PackedVector2Array([at(up)])
	var left := up
	var corners := PackedVector2Array()
	for i in range(1, _points.size()):
		corners.append(_points[i - 1])
		left -= _points[i - 1].distance_to(_points[i])
		if left <= 0.0:
			break
	corners.reverse()
	way.append_array(corners)
	return way
