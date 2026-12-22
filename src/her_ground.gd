class_name HerGround
extends RefCounted
## **The ground she stands on**: her body's circle and, with a stroller, the stroller's in front of it. What a
## vehicle's ground is measured against (`VehicleTouch`), so that whoever asks counts the same of her.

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

## The same ground with her at `at`, facing as she does.
func moved_to(at: Vector2) -> HerGround:
	return HerGround.new(at, _pram_at + (at - _at) if _pram_at != Vector2.INF else Vector2.INF, _pram_radius)
