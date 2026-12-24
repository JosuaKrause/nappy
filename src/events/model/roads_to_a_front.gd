class_name RoadsToAFront
extends RefCounted
## **Where a car called to a building's front has a road**, on a map whose pedestrian streets (precincts) have none:
## how much road the front's own street has (`is_short_of_road()`), and the places the car may stop (`stops_for()`), at
## the front's kerb where the street has a road there, else on the road where a pedestrian street ends. The car is the
## fire engine and the front the burning building's: the walk's ground asks which fronts burn first
## (`RowGround.tiles_for()`), the siting which of the others an engine can still come to (`SitedGround.takes()`) and the
## spawner where to send it (`EventSpawner`).
##
## Handed the map; what it works out of a street it keeps, so it is made anew where the streets may have changed (each
## walk's ground makes its own).

## **How much unbroken road a front's street needs, on one side of it at least, but for the length of the engine**, in px,
## for the engine to have a place on that side wherever she sees the fire from (`room()`). It is created out of her sight,
## level with her or further up the road. The most of the road that takes is with her as far up it as the fire still shows
## at the edge of her screen: the whole width of the view (640) to its other edge, what the engine's shadow reaches past
## the engine, the road its warning wants open beyond, for as far as her view can come in the badge's second
## (`PendingWarning.reach_with_the_growth()`, 275 and what the lead may grow by, the longest a run may ask for, and a tile),
## and the steps it is looked for in and kept off the paving by (`RoadToAStop.short_of_paving()`). **The engine takes its
## length twice by half**: past the edge of her view, and at the road's end. One side is enough, since the engine takes the
## side that has a place; toward a side cut off nearer she only has none there. `tests/test_roads_to_a_front.gd` stands her
## at every place she sees such a fire from, and fails where the length is too short or too long.
const ROOM_BUT_FOR_ITS_LENGTH := 975.0 + Tuning.CAMERA_LEAD_GROWS_ACROSS_MOST
## What is left between the car's end and the paving or the junction box it stops short of, in px: a quarter of a tile.
const CLEAR := Tuning.TILE_SIZE * 0.25

## A place along a road a car may stop at, and the ways the road runs from it: come down one of them it stops in the lane
## it drives in, so never against the traffic.
class Stop extends RefCounted:
	var _by_way: Dictionary[Vector2, Vector2]

	## Handed where it stops, by the unit way up the road it comes down.
	func _init(by_way: Dictionary[Vector2, Vector2]) -> void:
		_by_way = by_way

	## Where a car stops that comes down the road from `way_out`.
	func at(way_out: Vector2) -> Vector2:
		return _by_way[way_out]

	## The unit ways up the road from the stop, any of which the car may come down.
	func ways_out() -> Array[Vector2]:
		return _by_way.keys()

## One street across the screen, tile by tile: where its road ends each way from there.
class _Street extends RefCounted:
	## x -> the first tile of the row to the west, and to the east, that is no road, the tile itself where it is none.
	var west := PackedInt32Array()
	var east := PackedInt32Array()

var _map: CityMap
## The row of a street's road -> its `_Street`.
var _streets := {}
## The row of a street's road -> whether it meets paving anywhere (`_meets_paving()`).
var _paved_rows := {}

## The ground of the car that is called: the engine's.
var _vehicle := VehicleFootprint.of(&"fire_truck")

func _init(map: CityMap) -> void:
	_map = map

## How much road that is for the engine, in px.
func room() -> float:
	return ROOM_BUT_FOR_ITS_LENGTH + 2.0 * _vehicle.half_length(false)

## **Whether paving leaves `front`'s own street too little road for the engine**: a pedestrian street's paving ends its
## road within `room()` on one side or on both, the front's own stretch being paved included, and neither side has that much
## of road. A street with no paving that near is never short, however soon the map or a park ends it: the engine comes
## round the next crossing there (`RoadToAStop.round_the_next_crossing()`).
func is_short_of_road(front: Vector2i) -> bool:
	var road := _road_tile(front)
	if road.x < 0 or not _meets_paving(road.y):
		return false
	var left := _road_left(road)
	if left.x >= room() or left.y >= room():
		return false
	var street := _street(road.y)
	return _is_paved(Vector2i(street.west[road.x], road.y)) or _is_paved(Vector2i(street.east[road.x], road.y))

## **The places the engine may stop for the front at `at`**, the one it is sent to first: the road across from it, in the
## lane it comes down (`_in_its_lanes()`), moved along just far enough that no part of the car is
## over paving. Where the front's street is short of road (`is_short_of_road()`), after it, nearest to the front first,
## the road's end at either crossing beside the front, on each street that runs up to it: outside the junction box and
## its crosswalks, in the lane that drives toward them, no further than `within` from the front. None where no road
## comes that near.
func stops_for(at: Vector2, within: float) -> Array[Stop]:
	var stops: Array[Stop] = []
	var front := _map.world_to_tile(at)
	var inward := _map.pavement_inward(front)
	if inward == Vector2i.ZERO:
		return stops
	var along := Vector2(inward.y, inward.x)
	if inward.y == 0:
		stops.append(_in_its_lanes(_map.kerb_across_from(at), along))
		return stops
	var kerb := _kerb_off_the_paving(at, front, _vehicle.half_length(false) + CLEAR)
	if kerb != Vector2.INF:
		stops.append(_in_its_lanes(kerb, along))
	if is_short_of_road(front):
		stops.append_array(_road_ends_near(at, front, within))
	return stops

## The stop on the road beside `kerb`, a place on it: whichever way along `along` the engine comes, in the lane that drives
## that way.
func _in_its_lanes(kerb: Vector2, along: Vector2) -> Stop:
	var vertical := along.y != 0.0
	var street := _map.lattice().streets(vertical)
	var index := street.index_at_px(kerb.x if vertical else kerb.y)
	var by_way: Dictionary[Vector2, Vector2] = {}
	for way_out: Vector2 in [along, -along]:
		var line := CrowdLanes.lane_centre(street, index, CrowdLanes.road_lane(street, -(way_out.x + way_out.y)))
		by_way[way_out] = Vector2(line, kerb.y) if vertical else Vector2(kerb.x, line)
	return Stop.new(by_way)

## The kerb across from the front at `at`, moved along its street until `reach` px of road lie to either side of it
## before any paving, or `Vector2.INF` where the street is paved there or its road is shorter than that.
func _kerb_off_the_paving(at: Vector2, front: Vector2i, reach: float) -> Vector2:
	var road := _road_tile(front)
	var kerb := _map.kerb_across_from(at)
	var street := _street(road.y)
	if street.west[road.x] == road.x:
		return Vector2.INF if _is_paved(road) else kerb
	var left := _road_left(road)
	var paved_west := _is_paved(Vector2i(street.west[road.x], road.y))
	var paved_east := _is_paved(Vector2i(street.east[road.x], road.y))
	var moved := 0.0
	if paved_west and left.x < reach:
		moved = reach - left.x
	if paved_east and left.y - moved < reach:
		if moved > 0.0 or (paved_west and left.x - (reach - left.y) < reach):
			return Vector2.INF
		moved = left.y - reach
	return kerb + Vector2(moved, 0.0)

## The road's ends at the two crossings beside the front, on the streets up to them, nearest first.
func _road_ends_near(at: Vector2, front: Vector2i, within: float) -> Array[Stop]:
	var up := _map.lattice().up()
	var across := _map.lattice().across()
	var own := across.index_at(front.y)
	var west := up.index_at(front.x)
	var found: Array[Stop] = []
	var reach_up := _vehicle.half_length(true) + CLEAR
	var reach_across := _vehicle.half_length(false) + CLEAR
	for side: int in [-1, 1]:
		var crossing := west if side < 0 else west + 1
		for heading: float in [-1.0, 1.0]:
			var edge := across.start_px(own) if heading < 0.0 else across.end_px(own)
			var x := CrowdLanes.lane_centre(up, crossing, CrowdLanes.road_lane(up, -heading))
			_add_an_end(found, Vector2(x, edge + heading * reach_up), Vector2(0.0, heading), reach_up, at, within)
		var beyond := up.start_px(crossing) if side < 0 else up.end_px(crossing)
		var y := CrowdLanes.lane_centre(across, own, CrowdLanes.road_lane(across, -float(side)))
		_add_an_end(found, Vector2(beyond + float(side) * reach_across, y), Vector2(float(side), 0.0), reach_across, at, within)
	var ground := _map.ground_rule().reach()
	found.sort_custom(func(one: Stop, other: Stop) -> bool:
			return ground.length(one.at(one.ways_out()[0]) - at) < ground.length(other.at(other.ways_out()[0]) - at))
	return found

## Adds the stop at `where`, its road running `heading` from it, where a car reaching `reach` about it stands on open
## road all along and it is within `within` of the front at `at`.
func _add_an_end(found: Array[Stop], where: Vector2, heading: Vector2, reach: float, at: Vector2, within: float) -> void:
	if _map.ground_rule().reach().length(where - at) > within:
		return
	for share: float in [-0.9, 0.0, 1.0]:
		var tile := _map.world_to_tile(where + heading * reach * share)
		if not _is_road(tile) or _map.is_closed(tile):
			return
	found.append(Stop.new({heading: where} as Dictionary[Vector2, Vector2]))

## The tile of the road across from the sidewalk tile `front` in the first row of its street's road, or `(-1, -1)` for
## a tile on no street across the screen.
func _road_tile(front: Vector2i) -> Vector2i:
	var offset := _map.corridor_offsets(front).y
	if offset < 0:
		return Vector2i(-1, -1)
	return front + Vector2i(0, _map.lattice().across().road_start() - offset)

## How much road lies west (`x`) and east (`y`) of the middle of `road`, in px, before something that is none.
func _road_left(road: Vector2i) -> Vector2:
	var street := _street(road.y)
	if street.west[road.x] == road.x:
		return Vector2.ZERO
	var grid := _map.grid()
	var middle := grid.middle_of(road).x
	return Vector2(middle - grid.start_of(Vector2i(street.west[road.x] + 1, road.y)).x,
			grid.start_of(Vector2i(street.east[road.x], road.y)).x - middle)

## Whether the street across the screen whose road's first row is `row` meets a pedestrian street anywhere, asked once a
## street of the middle of each of its blocks and boxes: a precinct paves the whole of either.
func _meets_paving(row: int) -> bool:
	if not _paved_rows.has(row):
		var up := _map.lattice().up()
		var meets := false
		for index in up.index_at(_map.size_in_tiles().x - 1) + 1:
			meets = meets or _is_paved(Vector2i(up.start_of(index) + up.road_start(), row)) \
					or _is_paved(Vector2i(up.block_middle(index), row))
		_paved_rows[row] = meets
	return _paved_rows[row]

func _street(row: int) -> _Street:
	if not _streets.has(row):
		var street := _Street.new()
		var wide := _map.size_in_tiles().x
		street.west.resize(wide)
		street.east.resize(wide)
		var end := -1
		for x in wide:
			if not _is_road(Vector2i(x, row)):
				end = x
			street.west[x] = end
		end = wide
		for x in range(wide - 1, -1, -1):
			if not _is_road(Vector2i(x, row)):
				end = x
			street.east[x] = end
		_streets[row] = street
	var kept: _Street = _streets[row]
	return kept

func _is_road(tile: Vector2i) -> bool:
	return _map.in_bounds(tile) and (_map.is_carriageway(tile) or _map.is_crossing(tile)) \
			and _map.is_driveable_at(false, tile)

func _is_paved(tile: Vector2i) -> bool:
	return _map.in_bounds(tile) and not _map.is_driveable_at(false, tile)
