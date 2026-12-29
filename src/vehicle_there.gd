class_name VehicleThere
extends RefCounted
## **A vehicle at a place, facing a heading, and her**: which part of it she is against, how soon she could be against it, where
## she walks past it, how far it drives straight on before it is against her, and when it is past. What a way is asked by, stretch
## by stretch (`DrivenWay.Piece.there()`), and `VehicleTouch.there()` for whoever asks of one place.
##
## **Its ground as seen, its half and its angle are worked out as it is made**, and nothing of her is kept, so the same one is
## asked of her again and again. It knows neither the stretch it is on nor the way: what a stretch is asked further along takes
## `on`, the px further along the heading, and its ground is the same there.
##
## Only the ground counts, hers whole (`HerGround`), so somebody a vehicle's picture hides, as a house does, does not touch it.
## **The back is the rear end alone**: a part of her is at the back while its middle is behind the vehicle's rear end,
## and beside the vehicle anywhere further forward, level with a rear wheel included.
##
## `local` in here is a place seen from its middle, along its heading and across it.
##
## What is asked of her where she walks to takes her place and her stroller's, two of `where_she_walks()`'s; they are where she
## is unless told.

## What `over()` answers for a stretch that never is.
const NOWHERE := Vector2(0.0, -1.0)
## How much further off than touching she has to be to count as clear of it without a closer look, in px: her place after ten
## steps is ten sums, each rounded as a place in the city is, so she can be a hundredth of a px from where one sum has her.
const CLEAR_BY := 0.05

var _vehicle: VehicleFootprint
var _at: Vector2
var _heading: Vector2
var _angle: float
## Its ground from its middle to its front and its side, and the part of it inside its rounding.
var _half: Vector2
var _core: Vector2
var _rounding: float

func _init(vehicle: VehicleFootprint, at: Vector2, heading: Vector2) -> void:
	_vehicle = vehicle
	_at = at
	_heading = heading
	_angle = heading.angle()
	_core = vehicle.core_extents(heading)
	_rounding = vehicle.rounding()
	_half = _core + Vector2(_rounding, _rounding)

## How long its ground is from its middle to its bumper, and how wide from its line to its side.
func half_extents() -> Vector2:
	return _half

## How far apart its ground and hers are, less than nothing where they overlap.
func gap(her: HerGround) -> float:
	var least := _gap_to((her.middle() - _at).rotated(-_angle), Tuning.PLAYER_BODY_RADIUS)
	return minf(least, _gap_to((her.stroller() - _at).rotated(-_angle), her.stroller_radius())) if her.has_stroller() else least

## Which side of it she touches; its front or side where one part of her touches that and another its back.
func side_touched(her: HerGround, middle := her.middle(), stroller := her.stroller()) -> VehicleTouch.Touched:
	var side := _side_against((middle - _at).rotated(-_angle), Tuning.PLAYER_BODY_RADIUS)
	return _side_with(side, _at, stroller, her)

## `side`, which her body touches, or the one her stroller at `stroller` does with its middle at `at`, whichever counts for
## more: they are in that order (`VehicleTouch.Touched`).
func _side_with(side: VehicleTouch.Touched, at: Vector2, stroller: Vector2, her: HerGround) -> VehicleTouch.Touched:
	if side == VehicleTouch.Touched.FRONT_OR_SIDE or not her.has_stroller():
		return side
	return maxi(side, _side_against((stroller - at).rotated(-_angle), her.stroller_radius())) as VehicleTouch.Touched

func _side_against(local: Vector2, radius: float) -> VehicleTouch.Touched:
	if _gap_to(local, radius) > VehicleTouch.TOUCHES_WITHIN:
		return VehicleTouch.Touched.NONE
	return VehicleTouch.Touched.BACK if _is_behind(local) else VehicleTouch.Touched.FRONT_OR_SIDE

## **Where she walks to within `VehicleTouch.SEES_HER_COME`**, going on at `going`, past the vehicle standing here, place by
## place: it stops her as a wall does, and she slides along its back round its corner. Her place and her stroller's for each step,
## one after the other, the second `Vector2.INF` for none; nothing for somebody who stands.
func where_she_walks(her: HerGround, going: Vector2) -> PackedVector2Array:
	var walked := PackedVector2Array()
	if not VehicleTouch.moves(going.length()):
		return walked
	var middle := her.middle()
	var stroller := her.stroller()
	var has_stroller := her.has_stroller()
	var comes_to_it := not is_out_of_reach(her, going.length() * VehicleTouch.SEES_HER_COME, 0.0)
	for _step in VehicleTouch.WALKS_IN_STEPS:
		var to := middle + going * (VehicleTouch.SEES_HER_COME / VehicleTouch.WALKS_IN_STEPS)
		if has_stroller:
			stroller += to - middle
		middle = to
		# Moved off its ground, straight out from the part of it she went into: first by her body, then by her stroller from where
		# that leaves it. Written out here, not asked for: it is looked at twice a step.
		for circle in (2 if has_stroller else 1) if comes_to_it else 0:
			var local := ((stroller if circle == 1 else middle) - _at).rotated(-_angle)
			var into := _gap_to(local, her.stroller_radius() if circle == 1 else Tuning.PLAYER_BODY_RADIUS)
			if into < 0.0:
				to = middle - _straight_out(local).rotated(_angle) * into
				if has_stroller:
					stroller += to - middle
				middle = to
		walked.append(middle)
		walked.append(stroller)
	return walked

## **Whether she is, and stays for `VehicleTouch.SEES_HER_COME` `going` as she does, clear of the band its sides sweep**, however
## far it drives straight on or back: all of her on one side of its line, now and then, and further from it than would touch
## (`CLEAR_BY`). Then no place of its way along this line meets her, nor does she walk into it. The side counts: one on either
## side of the band has walked through it.
func stays_clear_of_its_band(her: HerGround, going: Vector2) -> bool:
	var across := _heading.orthogonal()
	var goes := going.dot(across) * VehicleTouch.SEES_HER_COME
	var clear := _half.y + VehicleTouch.TOUCHES_WITHIN + CLEAR_BY
	return _stays_beside((her.middle() - _at).dot(across), goes, clear + Tuning.PLAYER_BODY_RADIUS) \
			and (not her.has_stroller() or _stays_beside((her.stroller() - _at).dot(across), goes, clear + her.stroller_radius()))

static func _stays_beside(off: float, goes: float, clear: float) -> bool:
	return minf(off, off + goes) > clear or maxf(off, off + goes) < -clear

## **How far it drives straight on before its front or side touches her**, or `INF` for never: nothing where it does already,
## never for somebody behind its rear end.
func straight_on_until(her: HerGround, middle := her.middle(), stroller := her.stroller()) -> float:
	var least := _straight_on_until(middle, Tuning.PLAYER_BODY_RADIUS)
	return minf(least, _straight_on_until(stroller, her.stroller_radius())) if her.has_stroller() else least

func _straight_on_until(circle: Vector2, radius: float) -> float:
	var local := (circle - _at).rotated(-_angle)
	var reach := _rounding + radius + VehicleTouch.TOUCHES_WITHIN
	var beside := maxf(0.0, absf(local.y) - _core.y)
	if beside > reach or _is_behind(local):
		return INF
	# Its ground sweeps a band as wide as itself, with the round of its nose's corners in front.
	var round_of_it := sqrt(reach * reach - beside * beside)
	return INF if local.x < -_core.x - round_of_it else maxf(0.0, local.x - _core.x - round_of_it)

## Whether every part of her is behind its rear end `on` px further on, which driving on takes away from her.
func is_past(her: HerGround, on := 0.0) -> bool:
	var at := _at + _heading * on
	return _is_behind((her.middle() - at).rotated(-_angle)) \
			and (not her.has_stroller() or _is_behind((her.stroller() - at).rotated(-_angle)))

## The least seconds before some of her ground touches its front or its side with it standing `on` px further on, she going at
## `going` now, whatever she does (`HerGround.seconds_to_reach()`): nothing where some of it does already, and `INF` where she
## touches its back alone. All of its ground lies beyond the line through its nearest place to her, so she is over that line
## before she touches any of it.
func seconds_until_touched(her: HerGround, going := Vector2.ZERO, on := 0.0) -> float:
	var at := _at + _heading * on
	var local := (her.middle() - at).rotated(-_angle)
	var to_it := at + local.clamp(-_core, _core).rotated(_angle) - her.middle()
	var way := to_it.length() - _rounding - VehicleTouch.TOUCHES_WITHIN
	# Which side is asked only of somebody it is no further from than she reaches: anybody else touches none.
	if way <= her.reach() + CLEAR_BY and _side_with(_side_against(local, Tuning.PLAYER_BODY_RADIUS), at, her.stroller(), her) \
			== VehicleTouch.Touched.BACK:
		return INF
	return her.seconds_to_reach(way, to_it.normalized(), going)

## The same for the half of it in front of its middle alone, which is where it strikes: somebody behind it is not in front of
## it for touching its rear.
func seconds_until_in_front(her: HerGround, going := Vector2.ZERO, on := 0.0) -> float:
	var at := _at + _heading * on
	var local := (her.middle() - at).rotated(-_angle)
	var to_it := at + local.clamp(Vector2(0.0, -_core.y), _core).rotated(_angle) - her.middle()
	return her.seconds_to_reach(to_it.length() - _rounding - VehicleTouch.TOUCHES_WITHIN, to_it.normalized(), going)

## The px between its side's way and her ground, whichever way she turns her stroller: nothing where some turn of hers
## would touch what it drives over.
func clear_beside(her: HerGround) -> float:
	return maxf(0.0, absf((her.middle() - _at).dot(_heading.orthogonal())) - _half.y - her.reach() - VehicleTouch.TOUCHES_WITHIN)

## Whether she is so far from it that no way of `way` px brings it within `within` px of her, whichever way it turns.
func is_out_of_reach(her: HerGround, way: float, within: float) -> bool:
	return not her.is_within(way + _vehicle.reach(), _at, within)

## **Between which two places of the next `length` px straight on its ground is over `ground`**, in px from here; the second is
## below the first where it never is (`NOWHERE`).
func over(ground: Rect2, length: float) -> Vector2:
	var along := _heading.abs()
	var reaches := Vector2(along.x * _half.x + along.y * _half.y, along.y * _half.x + along.x * _half.y)
	if length == 0.0:
		return Vector2.ZERO if Rect2(ground.position - reaches, ground.size + reaches * 2.0).has_point(_at) else NOWHERE
	var enters := 0.0
	var leaves := length
	# From when to when it is over it across the screen, and the same up it, one after the other: every stretch is asked this
	# of every crosswalk, and a loop over the two axes reads each number by its axis.
	var low := ground.position.x - reaches.x
	var high := ground.end.x + reaches.x
	if absf(_heading.x) < 0.001:
		if _at.x <= low or _at.x >= high:
			return NOWHERE
	else:
		var one := (low - _at.x) / _heading.x
		var other := (high - _at.x) / _heading.x
		enters = maxf(enters, minf(one, other))
		leaves = minf(leaves, maxf(one, other))
	low = ground.position.y - reaches.y
	high = ground.end.y + reaches.y
	if absf(_heading.y) < 0.001:
		if _at.y <= low or _at.y >= high:
			return NOWHERE
	else:
		var one := (low - _at.y) / _heading.y
		var other := (high - _at.y) / _heading.y
		enters = maxf(enters, minf(one, other))
		leaves = minf(leaves, maxf(one, other))
	return Vector2(enters, leaves)

## From `local` to its ground less `radius`. Less than nothing inside it: from inside the core, by how far the nearest side of
## it is.
func _gap_to(local: Vector2, radius: float) -> float:
	var beyond := local.abs() - _core
	var outside := beyond.max(Vector2.ZERO).length()
	return (outside if outside > 0.0 else minf(0.0, maxf(beyond.x, beyond.y))) - _rounding - radius

## Which way is out of its ground from `local`: away from the nearest place of the core, or, inside it, to its nearest side.
func _straight_out(local: Vector2) -> Vector2:
	var away := local - local.clamp(-_core, _core)
	if away != Vector2.ZERO:
		return away.normalized()
	var left := _core - local.abs()
	return Vector2(0.0, 1.0 if local.y >= 0.0 else -1.0) if left.y <= left.x else Vector2(1.0 if local.x >= 0.0 else -1.0, 0.0)

func _is_behind(local: Vector2) -> bool:
	return local.x < -_core.x - _rounding
