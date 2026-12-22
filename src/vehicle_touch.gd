class_name VehicleTouch
extends RefCounted
## **Whether a vehicle touches her, and where, and when it could**, for every vehicle that drives, the traffic's cars and
## the events' alike: which part of it she is against now, how soon she could be against it where it stands or where it goes
## past her, and when it is past. What a car that passes her at a crosswalk
## slows down by (`CarStrategy.pass_her_at_a_crosswalk()`, `EventCarDriving`).
##
## It is made of the vehicle's own ground (`GroundShape`, laid along its heading) and holds nothing else: no vehicle is
## named here, and no size is. Only the ground counts, hers whole (`HerGround`), so somebody a vehicle's picture hides,
## as a house does, does not touch it.
##
## **The back is the rear end alone**: a part of her is at the back while its middle is behind the vehicle's rear end,
## and beside the vehicle anywhere further forward, level with a rear wheel included.

enum Touched { NONE, BACK, FRONT_OR_SIDE }

## How near counts as touching, in px. Bodies come to rest a hair apart (the engine's safe margin, and
## `EventCarDriving.DRIVEN_CLEARANCE`), so a touch asked at nothing would never be one.
const TOUCHES_WITHIN := 1.0

var _shape: GroundShape
## Half its spine, the radius round it, and the two together: its middle to its bumper.
var _spine: float
var _rounding: float
var _half_length: float

func _init(shape: GroundShape) -> void:
	_shape = shape
	_spine = shape.spine_half_length()
	_rounding = shape.rounding_radius()
	_half_length = _spine + _rounding

## How far apart its ground and hers are with it at `at` along `heading`, less than nothing where they overlap.
func gap(at: Vector2, heading: Vector2, her: HerGround) -> float:
	var least := INF
	for circle in her.circles():
		least = minf(least, _gap_to(_seen_from(at, heading, circle), circle.z))
	return least

## Which side of it she touches; its front or side where one part of her touches that and another its back.
func side_touched(at: Vector2, heading: Vector2, her: HerGround) -> Touched:
	var found := Touched.NONE
	for circle in her.circles():
		var local := _seen_from(at, heading, circle)
		if _gap_to(local, circle.z) > TOUCHES_WITHIN:
			continue
		if not _is_behind(local):
			return Touched.FRONT_OR_SIDE
		found = Touched.BACK
	return found

## **How far it drives straight on before its front or side comes within `within` px of her**, or `INF` for never:
## nothing where it is that near already, never for somebody behind its rear end. At `TOUCHES_WITHIN` it is how far it
## goes before it touches her, and further out the band of a horn.
func straight_on_until(at: Vector2, heading: Vector2, her: HerGround, within := TOUCHES_WITHIN) -> float:
	var least := INF
	for circle in her.circles():
		var local := _seen_from(at, heading, circle)
		var reach := _rounding + circle.z + within
		if absf(local.y) > reach or _is_behind(local):
			continue
		# Its ground sweeps a band as wide as itself, with the round of its nose in front.
		var round_of_it := sqrt(reach * reach - local.y * local.y)
		if local.x < -_spine - round_of_it:
			continue
		least = minf(least, maxf(0.0, local.x - _spine - round_of_it))
	return least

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

## The least seconds before some of her ground touches it standing at `at` along `heading`, with her going at `going` now,
## whatever she does (`HerGround.seconds_to_reach()`): nothing where some of it does already. All of its ground lies beyond
## the line through its nearest place to her, so she is over that line before she touches any of it.
func seconds_until_touched(at: Vector2, heading: Vector2, her: HerGround, going := Vector2.ZERO) -> float:
	var along := clampf((her.middle() - at).dot(heading), -_spine, _spine)
	var nearest := at + heading * along - her.middle()
	return her.seconds_to_reach(nearest.length() - _rounding - TOUCHES_WITHIN, nearest.normalized(), going)

## The px between its side's way and her ground, whichever way she turns her stroller: nothing where some turn of hers
## would touch what it drives over.
func clear_beside(at: Vector2, heading: Vector2, her: HerGround) -> float:
	var across := absf((her.middle() - at).dot(heading.orthogonal()))
	return maxf(0.0, across - _rounding - her.reach() - TOUCHES_WITHIN)

## The px it drives before its nose is level with the nearest of her ground, whichever way she turns, or nothing where
## it is.
func road_until_beside(at: Vector2, heading: Vector2, her: HerGround) -> float:
	return maxf(0.0, (her.middle() - at).dot(heading) - _half_length - her.reach() - TOUCHES_WITHIN)

## How long its ground is from its middle to its bumper, and how wide from its line to its side.
func half_extents() -> Vector2:
	return Vector2(_half_length, _rounding)

func _seen_from(at: Vector2, heading: Vector2, circle: Vector3) -> Vector2:
	return (Vector2(circle.x, circle.y) - at).rotated(-heading.angle())

func _gap_to(local: Vector2, radius: float) -> float:
	return _shape.distance_to_spine(local) - _rounding - radius

func _is_behind(local: Vector2) -> bool:
	return local.x < -_half_length
