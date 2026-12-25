class_name DrivenWay
extends RefCounted
## **The way a vehicle will drive from where it is now**, in the pieces it is made of: straight ones, each worked out in one
## go, and single places along an arc. Whoever drives lays it (`CarStrategy.its_way()`), and `WayPastHer` asks it; it knows
## no street, no crosswalk and no light.

## How far apart the places along an arc are laid, in px.
const PLACES_EVERY := 4.0

class Piece extends RefCounted:
	## What `over()` answers for a piece that never is.
	const NOWHERE := Vector2(0.0, -1.0)

	var _from: Vector2
	var _heading: Vector2
	var _length: float
	var _begins: float

	func _init(from: Vector2, heading: Vector2, length: float, begins: float) -> void:
		_from = from
		_heading = heading
		_length = length
		_begins = begins

	## How far along the whole way it begins, in px.
	func begins_after() -> float:
		return _begins

	func length() -> float:
		return _length

	func heading() -> Vector2:
		return _heading

	## Where the vehicle's middle is `on` px along this piece.
	func place(on: float) -> Vector2:
		return _from + _heading * on

	## Between which two places of this piece the vehicle's ground, `half` long and wide from its middle, is over `ground`,
	## in px along it; the second is below the first where it never is.
	func over(ground: Rect2, half: Vector2) -> Vector2:
		var along := _heading.abs()
		var reaches := Vector2(along.x * half.x + along.y * half.y, along.y * half.x + along.x * half.y)
		if _length == 0.0:
			return Vector2.ZERO if Rect2(ground.position - reaches, ground.size + reaches * 2.0).has_point(_from) else NOWHERE
		var enters := 0.0
		var leaves := _length
		for axis: int in 2:
			var low := ground.position[axis] - reaches[axis]
			var high := ground.end[axis] + reaches[axis]
			var step := _heading[axis]
			if absf(step) < 0.001:
				if _from[axis] <= low or _from[axis] >= high:
					return NOWHERE
				continue
			var one := (low - _from[axis]) / step
			var other := (high - _from[axis]) / step
			enters = maxf(enters, minf(one, other))
			leaves = minf(leaves, maxf(one, other))
		return Vector2(enters, leaves)

var _pieces: Array[Piece] = []
var _length := 0.0
## What the places along its arcs lie in.
var _arcs := Rect2()
## How far along it its first place of an arc is.
var _turns_after := INF
## The direction of the street it turns onto out of another, where it does.
var _turns_onto_up := false
var _turns_onto_across := false

## Straight on from `from` along `heading` for `length` px.
func goes_straight(from: Vector2, heading: Vector2, length: float) -> void:
	_pieces.append(Piece.new(from, heading, length, _length))
	_length += length

## One place of an arc, the next `PLACES_EVERY` further on.
func passes(at: Vector2, heading: Vector2) -> void:
	_turns_after = minf(_turns_after, _length)
	_arcs = _arcs.expand(at) if _arcs.position != Vector2.ZERO else Rect2(at, Vector2.ZERO)
	_pieces.append(Piece.new(at, heading, 0.0, _length))
	_length += PLACES_EVERY

## It comes onto a street that `runs_up` the screen, or across it, out of another street.
func turns_onto(runs_up: bool) -> void:
	_turns_onto_up = _turns_onto_up or runs_up
	_turns_onto_across = _turns_onto_across or not runs_up

func is_turning_onto(runs_up: bool) -> bool:
	return _turns_onto_up if runs_up else _turns_onto_across

## Whether a vehicle whose ground is `touch`'s touches `her` with its front or its side within its first `road` px, with
## her where she is.
func touches(touch: VehicleTouch, her: HerGround, road: float) -> bool:
	for piece in _pieces:
		var left := minf(piece.length(), road - piece.begins_after())
		if left < 0.0:
			return false
		if touch.straight_on_until(piece.place(0.0), piece.heading(), her) <= left:
			return true
	return false

## The pieces of it a vehicle reaching `half` px from its middle can be over `ground` on: the straight ones, and the places
## along its arcs where any of those comes near.
func pieces_near(ground: Rect2, half: float) -> Array[Piece]:
	if _arcs.position == Vector2.ZERO or _arcs.grow(half).intersects(ground):
		return _pieces
	return _pieces.filter(func(piece: Piece) -> bool: return piece.length() > 0.0)

## How far along it its first arc begins, in px, `INF` where it has none.
func turns_after() -> float:
	return _turns_after

## How long all of it is, in px.
func length() -> float:
	return _length

func pieces() -> Array[Piece]:
	return _pieces
