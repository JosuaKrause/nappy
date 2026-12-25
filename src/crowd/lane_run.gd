class_name LaneRun
extends RefCounted
## **One lane of one street and the way it is gone along**: which axis the street runs on, its corridor, the
## lane's own offset across it and the direction, 1 toward the higher coordinates and -1 against them. What a
## place for a walker or a car is asked for on (`LanePlaces`) before there is anybody to stand there.

var _vertical: bool
var _corridor: int
var _offset: int
var _direction: float

func _init(vertical: bool, corridor_index: int, lane_offset: int, way: float) -> void:
	_vertical = vertical
	_corridor = corridor_index
	_offset = lane_offset
	_direction = way

func is_vertical() -> bool:
	return _vertical

func corridor() -> int:
	return _corridor

func offset() -> int:
	return _offset

func direction() -> float:
	return _direction

## The key the queue of whoever goes along it is kept under (`LaneMover.lane_key()`).
func key() -> int:
	return LaneMover.make_lane_key(_vertical, _corridor, _offset, _direction)

## The world point `along` px along its street and `across` px across it.
func point(along: float, across: float) -> Vector2:
	return Vector2(across, along) if _vertical else Vector2(along, across)

## The way it goes, a unit step.
func heading() -> Vector2:
	return point(_direction, 0.0)

## Every lane the cars drive in along one axis whose line lies between two px across it, both ways of each street.
static func of_the_cars(lattice: StreetLattice, vertical: bool, from: float, to: float) -> Array[LaneRun]:
	var found: Array[LaneRun] = []
	var street := lattice.streets(vertical)
	var blocks: int = Tuning.CITY_BLOCKS.x if vertical else Tuning.CITY_BLOCKS.y
	var last := mini(street.index_at_px(to), CrowdLanes.corridor_count(blocks) - 1)
	for index in range(maxi(street.index_at_px(from), 0), last + 1):
		for lane in street.road_lanes():
			var line := CrowdLanes.lane_centre(street, index, lane)
			if line >= from and line <= to:
				found.append(LaneRun.new(vertical, index, lane, CrowdLanes.road_direction(street, lane)))
	return found
