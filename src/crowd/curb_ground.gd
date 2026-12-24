class_name CurbGround
extends RefCounted
## **The ground on both sides of a road that somebody of the crowd walks over**, for everybody who walks up the screen or
## for everybody who walks across it: how far off a curb is, the sidewalks he comes along and the lines they are walked on.
## `road` is which of the roads it is and `street` which street he walks along, counted as the lattice counts them.
##
## The first ones who wait stand **between the lines the crossed street's own sidewalk is walked on**: halfway from its
## curb lane to its middle, the next halfway from its middle to its wall lane. So whoever walks along that street passes them
## in his lane, and she in its middle, touching nobody (`tests/test_curb_places.gd`).

## The rows that stand at the corner.
const CORNER_ROWS := 2

var _map: CityMap
var _vertical: bool
var _walked: StreetSection
var _crossed: StreetSection
## How far from the curb the rows at the corner stand, in px.
var _rows := PackedFloat32Array()
## The two sidewalks he comes along: the first lane of the further one, both lanes of each, and the line each lane is walked
## on, from the street's low edge, in px.
var _far_side: int
var _sidewalks: Array[PackedInt32Array] = []
var _lines: Array[PackedFloat32Array] = []

func _init(map: CityMap, vertical: bool) -> void:
	_map = map
	_vertical = vertical
	_walked = map.lattice().streets(vertical)
	_crossed = map.lattice().cross_streets(vertical)
	var beside := _crossed.sidewalk_lanes()
	var low := _low_edge(0)
	var by_the_curb := low - CrowdLanes.walker_lane_centre(_crossed, 0, _crossed.curb_lanes()[0], beside)
	var by_the_wall := low - CrowdLanes.walker_lane_centre(_crossed, 0, beside[0], beside)
	for row in CORNER_ROWS:
		_rows.append(lerpf(by_the_curb, by_the_wall, (row + 0.5) / CORNER_ROWS))
	var lanes := _walked.sidewalk_lanes()
	_far_side = _walked.road_end()
	for first: int in [0, _far_side]:
		_sidewalks.append(PackedInt32Array([first, first + 1]))
		_lines.append(PackedFloat32Array([CrowdLanes.walker_lane_centre(_walked, 0, first, lanes) - _walked.start_px(0),
				CrowdLanes.walker_lane_centre(_walked, 0, first + 1, lanes) - _walked.start_px(0)]))

func _low_edge(road: int) -> float:
	return _crossed.middle_px(road) - _crossed.road_px() * 0.5

## The road he is on or comes to next, from `along`.
func road_from(along: float, direction: float) -> int:
	return GiveWay.box_index(_crossed, along, direction)

## The junction of that road with the street he walks along.
func junction(road: int, street: int) -> Vector2i:
	return Vector2i(street, road) if _vertical else Vector2i(road, street)

## How far ahead of somebody at `along` its curb is, in px: less than nothing once he is over it.
func distance_to_the_curb(road: int, along: float, direction: float) -> float:
	var low := _low_edge(road)
	return low - along if direction > 0.0 else along - low - _crossed.road_px()

func road_px() -> float:
	return _crossed.road_px()

func corner_px() -> float:
	return _crossed.sidewalk_px()

func row_px(row: int) -> float:
	return _rows[row]

## Whether his way in that lane leads over the road's paint: not where that street has no road there.
func leads_over_a_road(road: int, street: int, lane: int) -> bool:
	return Tile.is_road(_map.tile_at(_map.world_to_tile(CarTurn.world(_vertical, _crossed.middle_px(road),
			CrowdLanes.lane_centre(_walked, street, lane)))))

## The sidewalk `lane` is in: 0 the one at the low side of his street, 1 the other, -1 none.
func sidewalk_of(lane: int) -> int:
	return 0 if lane == 0 or lane == 1 else 1 if lane == _far_side or lane == _far_side + 1 else -1

func first_lane(sidewalk: int) -> int:
	return _sidewalks[sidewalk][0]

## The line a walker of the `file`th lane of that sidewalk walks on, across his street, in px.
func line(street: int, sidewalk: int, file: int) -> float:
	return _walked.start_px(street) + _lines[sidewalk][file]

## The ground of that sidewalk across his street, from its low edge to its high one, in px.
func band(street: int, sidewalk: int) -> Vector2:
	return Vector2.ONE * _walked.start_px(street) \
			+ Vector2(_walked.px_of(_sidewalks[sidewalk][0]), _walked.px_of(_sidewalks[sidewalk][1] + 1))
