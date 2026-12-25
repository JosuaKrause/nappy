class_name HerGround
extends RefCounted
## **The ground she stands on**: her body's circle and, with a stroller, the stroller's in front of it. What a
## vehicle's ground is measured against (`VehicleTouch`), so that whoever asks counts the same of her.

## How fast she turns with her stroller, in radians a second.
const TURNS_AT := 12.0

var _at: Vector2
var _pram_at: Vector2
var _pram_radius: float

## Her body at `at` (`Tuning.PLAYER_BODY_RADIUS` round it) and her stroller's at `pram_at`, `pram_radius` round it;
## `Vector2.INF` for no stroller.
func _init(at: Vector2, pram_at := Vector2.INF, pram_radius := 0.0) -> void:
	_at = at
	_pram_at = pram_at
	_pram_radius = pram_radius

## The circles of it, each its middle and its radius as `Vector3(x, y, radius)`.
func circles() -> Array[Vector3]:
	var found: Array[Vector3] = [Vector3(_at.x, _at.y, Tuning.PLAYER_BODY_RADIUS)]
	if _pram_at != Vector2.INF:
		found.append(Vector3(_pram_at.x, _pram_at.y, _pram_radius))
	return found

## Where her own middle is.
func middle() -> Vector2:
	return _at

## How far from her middle her ground reaches in the direction she faces, her stroller's front: as far as any part of it
## can be turned.
func reach() -> float:
	if _pram_at == Vector2.INF:
		return Tuning.PLAYER_BODY_RADIUS
	return maxf(Tuning.PLAYER_BODY_RADIUS, _at.distance_to(_pram_at) + _pram_radius)

## All the ground she can cover where she stands, however she turns her stroller.
func turned_every_way() -> HerGround:
	return HerGround.new(_at, _at, reach())

## The same ground with her at `at`, facing as she does.
func moved_to(at: Vector2) -> HerGround:
	return HerGround.new(at, _pram_at + (at - _at) if _pram_at != Vector2.INF else Vector2.INF, _pram_radius)

## **The least seconds before any of her ground is `way` px from where her middle is now, toward `toward`**, whatever she
## does: she starts from the `going` she has, speeds up to a run (`Tuning.RUN_SPEED`) as quickly as she turns that way from
## it (`Tuning.quickness()`, which is most as she begins to turn, so a step aside is counted no slower than it is) and turns
## her stroller there as she goes (`TURNS_AT`). Nothing where some of it is that far already. So somebody who faces the
## way her stroller would touch in is there sooner than somebody who stands along it.
func seconds_to_reach(way: float, toward: Vector2, going := Vector2.ZERO) -> float:
	var faces := toward if _pram_at == Vector2.INF else _at.direction_to(_pram_at)
	var turned := absf(faces.angle_to(toward))
	var pace := clampf(going.dot(toward), 0.0, Tuning.RUN_SPEED)
	var quickness := Tuning.quickness(going, toward)
	if _reaches_in(0.0, turned, pace, quickness) >= way:
		return 0.0
	# What she covers only grows, and turning adds no more than the rest of her reach: between when she would be there facing
	# that way already and when her ground is there as she faces now.
	var soonest := _seconds_to_cover(way - reach(), pace, quickness)
	var latest := _seconds_to_cover(way - _reaches_in(0.0, turned, pace, quickness), pace, quickness)
	for _halving in HALVINGS:
		var middle_of_it := (soonest + latest) * 0.5
		if _reaches_in(middle_of_it, turned, pace, quickness) >= way:
			latest = middle_of_it
		else:
			soonest = middle_of_it
	return soonest

## How often `seconds_to_reach()` halves the time it looks in, which is no longer than she takes for her stroller's length:
## to about two thousandths of a second.
const HALVINGS := 6

## How long her middle takes for `way` px, going at `pace` to begin with and speeding up to a run by `quickness`; nothing for
## a way behind her.
func _seconds_to_cover(way: float, pace: float, quickness: float) -> float:
	if way <= 0.0:
		return 0.0
	var speeding := (Tuning.RUN_SPEED - pace) / quickness
	var covered := (pace + Tuning.RUN_SPEED) * 0.5 * speeding
	if way >= covered:
		return speeding + (way - covered) / Tuning.RUN_SPEED
	return (sqrt(pace * pace + 2.0 * quickness * way) - pace) / quickness

## How far toward somewhere `turned` radians off the way she faces her ground reaches in `seconds`, from where her middle
## is now, going there at `pace` to begin with and speeding up by `quickness`.
func _reaches_in(seconds: float, turned: float, pace: float, quickness: float) -> float:
	var speeding := minf(seconds, (Tuning.RUN_SPEED - pace) / quickness)
	var covered := pace * speeding + quickness * speeding * speeding * 0.5 + Tuning.RUN_SPEED * (seconds - speeding)
	if _pram_at == Vector2.INF:
		return covered + Tuning.PLAYER_BODY_RADIUS
	var left := maxf(0.0, turned - TURNS_AT * seconds)
	return covered + maxf(Tuning.PLAYER_BODY_RADIUS, _at.distance_to(_pram_at) * cos(left) + _pram_radius)
