class_name WalkOver
extends RefCounted
## **One walker's way over a road**: which junction's crosswalk he is on or stands before, the line he walks on, and where on
## it he is. Handed to the ones who ask about it, the gap he looks for (`GapInTheTraffic`) and the cars that come to him
## (`PeopleOnTheRoad`), so that both sides reckon with the same way.

var _mover: LaneMover
var _runs_up: bool
var _road: int
var _junction: Vector2i
var _direction: float
## Seconds he has stood at the curb with no red light before him, and for how many ticks a car on his line holds him.
var _waited := 0.0
var _is_blocked_for := 0

func _init(mover: LaneMover, ground: CurbGround, road: int) -> void:
	_mover = mover
	_runs_up = not mover.lane().is_vertical()
	_road = road
	_junction = ground.junction(road, mover.lane().corridor_index())
	_direction = mover.lane().direction()

func junction() -> Vector2i:
	return _junction

## Whether the road he walks over runs up the screen, and which of those it is.
func road_runs_up() -> bool:
	return _runs_up

func road() -> int:
	return _road

## His place, and the way he goes over it from there.
func where_he_is() -> Vector2:
	return _mover.position

func goes_along() -> Vector2:
	return Vector2(_direction, 0.0) if _runs_up else Vector2(0.0, _direction)

## The line he walks on, along the road, in px.
func line() -> float:
	return _mover.lane().position_across()

## His own pace, and how fast he goes over it now, in px/s.
func pace() -> float:
	return _mover.speed()

func goes() -> float:
	var velocity := _mover.velocity()
	return maxf(0.0, (velocity.x if _runs_up else velocity.y) * _direction)

## How far `across` the road lies ahead of him, in px: less than nothing behind him.
func ahead_to(across: float) -> float:
	return (across - _mover.lane().position_along()) * _direction

func waits_for(seconds: float) -> void:
	_waited += seconds

func has_waited() -> float:
	return _waited

## A car stands on his line, or goes over it: he stands for so many ticks, unless it is said again.
func stand_before_a_car(ticks: int) -> void:
	_is_blocked_for = ticks
	_mover.end_the_plan()

func a_tick_goes_by() -> void:
	_is_blocked_for = maxi(0, _is_blocked_for - 1)

func stands_before_a_car() -> bool:
	return _is_blocked_for > 0
