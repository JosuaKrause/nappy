class_name HerGround
extends RefCounted
## **The ground she stands on**: her body's circle and, with a stroller, the stroller's in front of it. What a
## vehicle's ground is measured against (`VehicleTouch`, `VehicleThere`), so that whoever asks counts the same of her.

## How fast she turns with her stroller, in radians a second.
const TURNS_AT := 12.0

var _at: Vector2
var _pram_at: Vector2
var _pram_radius: float
## Worked out as it is made, since a question asks for them at every place it looks at: whether she has a stroller, how far its
## middle is from hers, which way she faces with it, and how far she reaches (`reach()`).
var _has_pram: bool
var _pram_off := 0.0
var _faces := Vector2.ZERO
var _reach := Tuning.PLAYER_BODY_RADIUS

## Her body at `at` (`Tuning.PLAYER_BODY_RADIUS` round it) and her stroller's at `pram_at`, `pram_radius` round it;
## `Vector2.INF` for no stroller.
func _init(at: Vector2, pram_at := Vector2.INF, pram_radius := 0.0) -> void:
	_at = at
	_pram_at = pram_at
	_pram_radius = pram_radius
	_has_pram = pram_at != Vector2.INF
	if _has_pram:
		_pram_off = at.distance_to(pram_at)
		_faces = at.direction_to(pram_at)
		_reach = maxf(Tuning.PLAYER_BODY_RADIUS, _pram_off + pram_radius)

## The circles of it, for who goes through them as a list, each its middle and its radius as `Vector3(x, y, radius)`.
func circles() -> Array[Vector3]:
	var found: Array[Vector3] = [Vector3(_at.x, _at.y, Tuning.PLAYER_BODY_RADIUS)]
	if _has_pram:
		found.append(Vector3(_pram_at.x, _pram_at.y, _pram_radius))
	return found

## Where her own middle is.
func middle() -> Vector2:
	return _at

## Whether her stroller stands in front of her.
func has_stroller() -> bool:
	return _has_pram

## Where its middle is, `Vector2.INF` for none.
func stroller() -> Vector2:
	return _pram_at

func stroller_radius() -> float:
	return _pram_radius

## How far from her middle her ground reaches in the direction she faces, her stroller's front: as far as any part of it
## can be turned.
func reach() -> float:
	return _reach

## Whether some of her ground is within `px` px of `of`, and `beyond` more.
func is_within(px: float, of: Vector2, beyond: float) -> bool:
	return of.distance_to(_at) <= px + Tuning.PLAYER_BODY_RADIUS + beyond \
			or _has_pram and of.distance_to(_pram_at) <= px + _pram_radius + beyond

## All the ground she can cover where she stands, however she turns her stroller.
func turned_every_way() -> HerGround:
	return HerGround.new(_at, _at, _reach)

## The same ground with her at `at`, facing as she does.
func moved_to(at: Vector2) -> HerGround:
	return HerGround.new(at, _pram_at + (at - _at) if _has_pram else Vector2.INF, _pram_radius)

## **The least seconds before any of her ground is `way` px from where her middle is now, toward `toward`**, whatever she
## does: she starts from the `going` she has, speeds up to a run (`Tuning.RUN_SPEED`) as quickly as she turns that way from
## it (`Tuning.quickness()`, which is most as she begins to turn, so a step aside is counted no slower than it is) and turns
## her stroller there as she goes (`TURNS_AT`). Nothing where some of it is that far already. So somebody who faces the
## way her stroller would touch in is there sooner than somebody who stands along it.
func seconds_to_reach(way: float, toward: Vector2, going := Vector2.ZERO) -> float:
	var turned := absf((_faces if _has_pram else toward).angle_to(toward))
	var pace := clampf(going.dot(toward), 0.0, Tuning.RUN_SPEED)
	var quickness := Tuning.quickness(going, toward)
	var reaches := maxf(Tuning.PLAYER_BODY_RADIUS, _pram_off * cos(turned) + _pram_radius) if _has_pram else Tuning.PLAYER_BODY_RADIUS
	if reaches >= way:
		return 0.0
	# What she covers only grows, and turning adds no more than the rest of her reach: between when she would be there facing
	# that way already and when her ground is there as she faces now.
	var soonest := _seconds_to_cover(way - _reach, pace, quickness)
	var latest := _seconds_to_cover(way - reaches, pace, quickness)
	var speeds_up_for := (Tuning.RUN_SPEED - pace) / quickness
	for _halving in HALVINGS:
		var between := (soonest + latest) * 0.5
		# How far her ground reaches by then: what her middle covers speeding up and then at a run, and the furthest of her
		# body and her stroller, which she has turned toward there by as much. Written out here, not asked for: this is
		# the innermost sum of what a car asks of her at every place of its way.
		var speeding := minf(between, speeds_up_for)
		reaches = pace * speeding + quickness * speeding * speeding * 0.5 + Tuning.RUN_SPEED * (between - speeding)
		if _has_pram:
			reaches += maxf(Tuning.PLAYER_BODY_RADIUS, _pram_off * cos(maxf(0.0, turned - TURNS_AT * between)) + _pram_radius)
		else:
			reaches += Tuning.PLAYER_BODY_RADIUS
		if reaches >= way:
			latest = between
		else:
			soonest = between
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
