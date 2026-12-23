class_name RoomMover
extends RefCounted
## **One room of a house in which something moves**: what, behind which windows, and where in its loop it began, so that
## two rooms are not in step while the two windows of one room are. `WindowDeal` deals it with the rooms.

var _kind: RoomMoves.Kind
var _cells: Array[Vector2i]
var _looks: Array[WindowRooms.Look]
var _began: float
var _light: LightTurns

## `kind` behind the windows at `cells`, by bay and floor, which show `looks`; `rng` deals its beginning.
func _init(kind_of_it: RoomMoves.Kind, cells_of_it: Array[Vector2i], looks_of_it: Array[WindowRooms.Look],
		rng: RandomNumberGenerator) -> void:
	_kind = kind_of_it
	_cells = cells_of_it
	_looks = looks_of_it
	var turn := 0.0
	for look in looks_of_it:
		turn = maxf(turn, RoomMoves.turn_of(look.lit()))
	_began = rng.randf() * turn
	_light = LightTurns.new(rng.randi())

func kind() -> RoomMoves.Kind:
	return _kind

## What lies over the window at `cell` at `seconds` of the game's clock, its light by the day being on or off; null where
## the window is as the front has it. **A dark room is still**: only its light may go on.
func piece(cell: Vector2i, lit: bool, seconds: float) -> RoomMoves.Piece:
	var look := _looks[_cells.find(cell)]
	if _kind == RoomMoves.Kind.LIGHT:
		return RoomMoves.glass_of(look.dark() if lit else look.lit(), cell.y == 0) if _light.is_changed(lit, seconds) else null
	return RoomMoves.piece_at(look.lit(), cell.y == 0, seconds + _began) if lit else null
