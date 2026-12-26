class_name DrivenWay
extends RefCounted
## **The way a vehicle will drive from where it is now**, in the pieces it is made of: straight ones, each worked out in one
## go, and single places along an arc. Whoever drives lays it for its vehicle (`CarStrategy.its_way()`), and `WayPastHer` asks it;
## it knows no street, no crosswalk and no light.

## How far apart the places along an arc are laid, in px.
const PLACES_EVERY := 4.0

## One piece of it: straight on from a place, or that place alone. It holds the vehicle and not the way, which holds it.
class Piece extends RefCounted:
	var _vehicle: VehicleFootprint
	var _from: Vector2
	var _heading: Vector2
	var _length: float
	var _begins: float
	var _there: VehicleThere = null

	func _init(vehicle: VehicleFootprint, from: Vector2, heading: Vector2, length: float, begins: float) -> void:
		_vehicle = vehicle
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

	## The vehicle where this piece begins, made when it is first asked for: nobody asks of most places of an arc.
	func there() -> VehicleThere:
		if _there == null:
			_there = VehicleThere.new(_vehicle, _from, _heading)
		return _there

## What drives it.
var _vehicle: VehicleFootprint
var _pieces: Array[Piece] = []
var _length := 0.0
## What the places along its arcs lie in.
var _arcs := Rect2()
## How far along it its first place of an arc is.
var _turns_after := INF
## The direction of the street it turns onto out of another, where it does.
var _turns_onto_up := false
var _turns_onto_across := false

func _init(vehicle: VehicleFootprint) -> void:
	_vehicle = vehicle

## The ground of what drives it.
func vehicle() -> VehicleFootprint:
	return _vehicle

## Straight on from `from` along `heading` for `length` px.
func goes_straight(from: Vector2, heading: Vector2, length: float) -> void:
	_pieces.append(Piece.new(_vehicle, from, heading, length, _length))
	_length += length

## One place of an arc, the next `PLACES_EVERY` further on.
func passes(at: Vector2, heading: Vector2) -> void:
	_turns_after = minf(_turns_after, _length)
	_arcs = _arcs.expand(at) if _arcs.position != Vector2.ZERO else Rect2(at, Vector2.ZERO)
	_pieces.append(Piece.new(_vehicle, at, heading, 0.0, _length))
	_length += PLACES_EVERY

## It comes onto a street that `runs_up` the screen, or across it, out of another street.
func turns_onto(runs_up: bool) -> void:
	_turns_onto_up = _turns_onto_up or runs_up
	_turns_onto_across = _turns_onto_across or not runs_up

func is_turning_onto(runs_up: bool) -> bool:
	return _turns_onto_up if runs_up else _turns_onto_across

## Whether the vehicle touches `her` with its front or its side within its first `road` px, with her where she is, or at
## `middle` with her stroller at `stroller` (`VehicleThere.where_she_walks()`).
func touches(her: HerGround, road: float, middle := her.middle(), stroller := her.stroller()) -> bool:
	for piece in _pieces:
		var left := minf(piece.length(), road - piece.begins_after())
		if left < 0.0:
			return false
		if piece.there().straight_on_until(her, middle, stroller) <= left:
			return true
	return false

## Whether `her` is, and stays for `VehicleTouch.SEES_HER_COME` `going` as she does, clear of the band each piece within its
## first `road` px sweeps (`VehicleThere.stays_clear_of_its_band()`): then it meets her nowhere on them. The pieces are the
## ones `touches()` asks, one that begins at the very end of the road included.
func stays_clear_of(her: HerGround, going: Vector2, road: float) -> bool:
	for piece in _pieces:
		if piece.begins_after() > road:
			return true
		if not piece.there().stays_clear_of_its_band(her, going):
			return false
	return true

## The pieces of it the vehicle can be over `ground` on: the straight ones, and the places along its arcs where any of those
## comes near.
func pieces_near(ground: Rect2) -> Array[Piece]:
	if _arcs.position == Vector2.ZERO or _arcs.grow(_vehicle.reach()).intersects(ground):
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
