class_name VehicleTouch
extends RefCounted
## **When a vehicle could touch her**, for every vehicle that drives, the traffic's cars and the events' alike: how soon
## she could be against its side where it goes past her, and when it is past. What a car that passes her at a crosswalk
## slows down by (`CarStrategy.pass_her_at_a_crosswalk()`, `EventCarDriving`).
##
## It is made of the vehicle's own ground (`GroundShape`, laid along its heading) and holds nothing else: no vehicle is
## named here, and no size is. Only the ground counts, hers whole (`HerGround`), so somebody a vehicle's picture hides,
## as a house does, does not touch it.
##
## **The back is the rear end alone**: a part of her is behind it while its middle is behind the vehicle's rear end, and
## beside the vehicle anywhere further forward, level with a rear wheel included.

## How near counts as touching, in px. Bodies come to rest a hair apart (the engine's safe margin, and
## `EventCarDriving.DRIVEN_CLEARANCE`), so a touch asked at nothing would never be one.
const TOUCHES_WITHIN := 1.0

var _rounding: float
## Its middle to its bumper.
var _half_length: float

func _init(shape: GroundShape) -> void:
	_rounding = shape.rounding_radius()
	_half_length = shape.spine_half_length() + _rounding

## Whether every part of her is behind its rear end, which driving on takes away from her.
func is_past(at: Vector2, heading: Vector2, her: HerGround) -> bool:
	for circle in her.circles():
		if not _is_behind(_seen_from(at, heading, circle)):
			return false
	return true

## The least seconds before some of her ground is where its side goes past, with her going at `going` now, whatever she
## does (`HerGround.seconds_to_reach()`): nothing where some of it is there already.
func seconds_until_beside(at: Vector2, heading: Vector2, her: HerGround, going := Vector2.ZERO) -> float:
	var across := (at - her.middle()).dot(heading.orthogonal())
	return her.seconds_to_reach(absf(across) - _rounding - TOUCHES_WITHIN, heading.orthogonal() * signf(across), going)

## The px between its side's way and her ground, whichever way she turns her stroller: nothing where some turn of hers
## would touch what it drives over.
func clear_beside(at: Vector2, heading: Vector2, her: HerGround) -> float:
	var across := absf((her.middle() - at).dot(heading.orthogonal()))
	return maxf(0.0, across - _rounding - her.reach() - TOUCHES_WITHIN)

## The px it drives before its nose is level with the nearest of her ground, whichever way she turns, or nothing where
## it is.
func road_until_beside(at: Vector2, heading: Vector2, her: HerGround) -> float:
	return maxf(0.0, (her.middle() - at).dot(heading) - _half_length - her.reach() - TOUCHES_WITHIN)

func _seen_from(at: Vector2, heading: Vector2, circle: Vector3) -> Vector2:
	return (Vector2(circle.x, circle.y) - at).rotated(-heading.angle())

func _is_behind(local: Vector2) -> bool:
	return local.x < -_half_length
