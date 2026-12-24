class_name RoadblockPieces
extends RefCounted
## **Which pieces of the kit a roadblock's body is laid out of, and where** (`on()`): worked out once from how the body
## stands (`BodyStance`), so the picture covers the ground the body closes. The one that closes its street is sidewalk, road
## and sidewalk; the open one its own sidewalk and the road with no sign; the wall between two districts the three as bodies of
## their own, and an alley mouth's one.

## One piece, its middle `along()` px down the line it stands on from the body's own middle.
class Laid extends RefCounted:
	var _piece: BarrierKit.Piece
	var _along: float
	var _length: float
	var _has_men_beside_it: bool

	func _init(piece: BarrierKit.Piece, along: float, length: float, has_men_beside_it := false) -> void:
		_piece = piece
		_along = along
		_length = length
		_has_men_beside_it = has_men_beside_it

	func piece() -> BarrierKit.Piece:
		return _piece

	func along() -> float:
		return _along

	## How much of the line it covers.
	func length() -> float:
		return _length

	## Whether its row's men stand beside its own middle: a sidewalk's piece that is a body of its own.
	func has_men_beside_it() -> bool:
		return _has_men_beside_it


## The pieces of the body that stands as `stance` says, the upper or left one first.
static func on(stance: BodyStance) -> Array[Laid]:
	# A row of barriers that lies down the screen bars a street running across it.
	var street := stance.row().lattice().streets(not stance.lies_vertically())
	var road := street.road_px()
	var sidewalk := (street.width_px() - road) * 0.5
	var laid: Array[Laid] = []
	match stance.row().body().spans():
		BodySpec.Span.WHOLE_STREET:
			laid.append(Laid.new(BarrierKit.Piece.SIDEWALK, -(road + sidewalk) * 0.5, sidewalk))
			laid.append(Laid.new(BarrierKit.Piece.ROAD, 0.0, road))
			laid.append(Laid.new(BarrierKit.Piece.SIDEWALK_BEYOND, (road + sidewalk) * 0.5, sidewalk))
		BodySpec.Span.KERB_AND_ROAD:
			if _stands_beyond_the_middle(stance):
				laid.append(Laid.new(BarrierKit.Piece.ROAD_OPEN, -sidewalk * 0.5, road))
				laid.append(Laid.new(BarrierKit.Piece.SIDEWALK_BEYOND, road * 0.5, sidewalk))
			else:
				laid.append(Laid.new(BarrierKit.Piece.SIDEWALK, -road * 0.5, sidewalk))
				laid.append(Laid.new(BarrierKit.Piece.ROAD_OPEN, sidewalk * 0.5, road))
		BodySpec.Span.ROAD:
			laid.append(Laid.new(BarrierKit.Piece.ROAD, 0.0, road))
		_:
			laid.append(_of_a_mouth(stance, sidewalk))
	return laid


## The one piece of a body that covers no more than a sidewalk or an alley's mouth.
static func _of_a_mouth(stance: BodyStance, sidewalk: float) -> Laid:
	var lattice := stance.row().lattice()
	var offsets := lattice.offsets_at(lattice.grid().tile_at(stance.center()))
	var across := offsets.y if stance.lies_vertically() else offsets.x
	if across < 0:
		return Laid.new(BarrierKit.Piece.ALLEY, 0.0, stance.row().body().drawn_width())
	var beyond := across >= lattice.streets(not stance.lies_vertically()).road_start()
	return Laid.new(BarrierKit.Piece.SIDEWALK_BEYOND if beyond else BarrierKit.Piece.SIDEWALK, 0.0, sidewalk, true)


## Whether the sidewalk an open roadblock shuts is the lower or the right one of its street.
static func _stands_beyond_the_middle(stance: BodyStance) -> bool:
	var off := stance.center() - stance.row().lattice().street_middle_beside(stance.center())
	return (off.y if stance.lies_vertically() else off.x) > 0.0
