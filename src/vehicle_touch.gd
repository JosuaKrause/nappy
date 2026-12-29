class_name VehicleTouch
extends RefCounted
## **What counts as a vehicle touching her**, for every vehicle that drives, the traffic's cars and the events' alike, and what
## is asked of the vehicle alone, wherever it is: how far its ground reaches, whether she is out of its reach, and how near a turn
## brings it. How it is with her at one place of it is `VehicleThere`'s (`there()`).
##
## It is made of the vehicle's own ground (`VehicleFootprint`, as seen along its heading) and holds nothing else: no vehicle is
## named here, and no size is.

enum Touched { NONE, BACK, FRONT_OR_SIDE }

## How near counts as touching, in px. Bodies come to rest a hair apart (the engine's safe margin, and
## `EventCarDriving.DRIVEN_CLEARANCE`), so a touch asked at nothing would never be one.
const TOUCHES_WITHIN := 1.0

## The speed, in px/s, from which a vehicle moves: any motion there is, less what a brake's last tick rounds to.
const MOVES_FROM := 1.0

## How long before she touches it a vehicle that stands has to see her come, in seconds: long enough for somebody walking
## into its side to see it move and stop.
const SEES_HER_COME := 0.6

## The steps `VehicleThere.where_she_walks()` walks her in, each shorter than she is wide.
const WALKS_IN_STEPS := 10

var _footprint: VehicleFootprint

func _init(footprint: VehicleFootprint) -> void:
	_footprint = footprint

## Whether a vehicle at `speed` moves.
static func moves(speed: float) -> bool:
	return speed >= MOVES_FROM

## It with its middle at `at`, facing `heading`.
func there(at: Vector2, heading: Vector2) -> VehicleThere:
	return VehicleThere.new(_footprint, at, heading)

## How far apart its ground and hers are with it at `at` along `heading`, less than nothing where they overlap, with its ground
## exactly as seen at a heading between up the screen and across it, corners and all (`VehicleFootprint.distance_to()`): dearer
## than `VehicleThere.gap()`, and asked where a turn takes it by somebody at the curb.
func gap_in_a_turn(at: Vector2, heading: Vector2, her: HerGround) -> float:
	var least := INF
	for circle in her.circles():
		least = minf(least, _footprint.distance_to(at, heading, Vector2(circle.x, circle.y)) - circle.z)
	return least

## Whether she is so far from it that no way of `way` px brings it within `within` px of her, whichever way it turns.
func is_out_of_reach(at: Vector2, her: HerGround, way: float, within: float) -> bool:
	return not her.is_within(way + _footprint.reach(), at, within)

## The furthest any of its ground is from its middle.
func reach() -> float:
	return _footprint.reach()
