class_name TrailingBack
extends RefCounted
## **Which way a long vehicle faces on its route**: its middle goes along the route, and its back wheels, `LongTurn.BACK` px of
## ground behind it, follow it as something pulled does, rolling where they point. So its back cuts inside its front round a
## corner, and it comes out straight where the route was laid for it (`LongTurn`). A shorter vehicle faces the piece of the
## route it is on.
##
## A function of the route and of how far along it the vehicle is, so nothing of it is kept or taken back: what it works out
## of a route it holds only until that changes.

## Within how many radians it faces along a piece it counts as straight on it.
const _STRAIGHT := PI / 360.0

var _ground: UnshortenedGround
## The route `_off` was worked out for, by how many places it has and where it begins and ends.
var _of := []
## By how much it faces off each piece of the route as it comes onto it, in radians on the ground.
var _off := PackedFloat32Array()

## Handed the ground as the vehicles' pictures show it (`GroundRule.drawn()`).
func _init(ground: UnshortenedGround) -> void:
	_ground = ground

## Which way it is seen facing `on` px along the piece of `route` that ends at its place `piece`.
func facing(route: PackedVector2Array, piece: int, on: float) -> Vector2:
	var along := route[piece] - route[piece - 1]
	var off := _off_after(route, piece, on)
	if off == 0.0:
		return along.normalized()
	return _ground.seen(_ground.of_seen(along).rotated(off)).normalized()

## Whether it faces along that piece there.
func is_straight(route: PackedVector2Array, piece: int, on: float) -> bool:
	return _off_after(route, piece, on) == 0.0

func _off_after(route: PackedVector2Array, piece: int, on: float) -> float:
	_work_out(route)
	var off := _off[piece - 1]
	if off == 0.0:
		return 0.0
	return _pulled(off, on * _ground.of_seen((route[piece] - route[piece - 1]).normalized()).length())

## How far off its way what is `off` it still faces once it has been pulled `by` px of ground straight along it.
static func _pulled(off: float, by: float) -> float:
	var left := 2.0 * atan(tan(off * 0.5) * exp(-by / LongTurn.BACK))
	return left if absf(left) > _STRAIGHT else 0.0

func _work_out(route: PackedVector2Array) -> void:
	var asked := [route.size(), route[0], route[route.size() - 1]]
	if asked == _of:
		return
	_of = asked
	_off.clear()
	var faces := 0.0
	for i in range(1, route.size()):
		var way := _ground.of_seen(route[i] - route[i - 1])
		if way == Vector2.ZERO:
			_off.append(0.0)
			continue
		var off := wrapf(faces - way.angle(), -PI, PI) if i > 1 else 0.0
		# Turned round on the spot it faces the new way at once, as a shorter one does.
		if absf(off) <= _STRAIGHT or absf(off) > PI * 0.95:
			off = 0.0
		_off.append(off)
		faces = way.angle() + _pulled(off, way.length())
