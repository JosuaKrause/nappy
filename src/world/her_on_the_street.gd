class_name HerOnTheStreet
extends RefCounted
## **What the traffic is told of her once a tick**: the ground she stands on, how she goes, the crosswalks near her as
## ground she may go over (`CrosswalkWish.crossings()`) and how long a horn is in her street. Made once a tick and handed to
## every car near her (`LaneStrategy.way_past()`), which first asks whether its way comes near any of it (`is_near()`): most
## cars' does not.

var _ground: HerGround
var _going: Vector2
var _crossings: Array[HerCrossing]
var _horn_seconds: float
var _near: Rect2
## `leans_over()` by crosswalk, for this tick: it is asked of each for every car near her.
var _leans_over: Dictionary[HerCrossing, Rect2] = {}

func _init(ground: HerGround, going: Vector2, near_her: Array[HerCrossing], horn_seconds: float) -> void:
	_ground = ground
	_going = going
	_crossings = near_her
	_horn_seconds = horn_seconds
	_near = Rect2(ground.middle(), Vector2.ZERO).grow(comes_to())
	for crossing in near_her:
		_leans_over[crossing] = crossing.ground().grow(ground.reach() + WayPastHer.STANDS_SHORT)
		_near = _near.merge(_leans_over[crossing])

func ground() -> HerGround:
	return _ground

func going() -> Vector2:
	return _going

func crossings() -> Array[HerCrossing]:
	return _crossings

func horn_seconds() -> float:
	return _horn_seconds

## How far from her middle any of her can be within `VehicleTouch.SEES_HER_COME`, touching included.
func comes_to() -> float:
	return _ground.reach() + VehicleTouch.TOUCHES_WITHIN + _going.length() * VehicleTouch.SEES_HER_COME

## The ground of `crossing` with what she leans over its edge, and how far short of it a vehicle stands for her.
func leans_over(crossing: HerCrossing) -> Rect2:
	return _leans_over[crossing]

## Whether anything of hers is on `way`, ground that holds all a vehicle will drive over.
func is_near(way: Rect2) -> bool:
	return _near.intersects(way)
