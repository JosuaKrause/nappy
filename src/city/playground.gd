class_name Playground
extends RefCounted
## **How one playground is laid out**: which pieces stand on it and where, where the mat lies at the slide's end, where the
## children are and where the floor is open. Told by its ground alone and held by the park's layout (`ParkLayout.laid_out()`), so what
## draws the floor, what stands the pieces, where day 12's task is and who stands the children all ask the same answer.
##
## A set is the pieces that belong together, on a box of ground of their own (`_SETS`): all four in a large park, the swings
## alone in a small one. The largest set whose box the ground has room for is the one that stands, in the middle of it, since a
## large park's ground may be some px wider or deeper than the box where it lies on tiles that were a street's.
##
## The large one is laid as real ones are: the swings and the slide along the top, with free ground before and behind the
## swings and round the slide to its ladder, the sandbox in a corner, the seesaw apart, and open floor between them from side to
## side. Between two pieces there is her own way and more. The model of each is `ParkThings`'s, and so is the ground it covers.

## The pieces of a set and where the middle of each foot is from the box's northwest corner, in px; and where along each side of
## the box the floor is open between the pieces, so that a way in may lead there.
const _SETS: Array[Dictionary] = [
	{"box": Vector2(256.0, 192.0), "pieces": {
		&"swing": Vector2(62.0, 52.0), &"slide": Vector2(196.0, 52.0),
		&"seesaw": Vector2(74.0, 150.0), &"sandbox": Vector2(204.0, 150.0)},
		"open": {Vector2i.LEFT: 90.0, Vector2i.RIGHT: 90.0, Vector2i.UP: 118.0, Vector2i.DOWN: 137.0}},
	{"box": Vector2(96.0, 96.0), "pieces": {&"swing": Vector2(48.0, 46.0)},
		"open": {Vector2i.LEFT: 75.0, Vector2i.RIGHT: 75.0, Vector2i.UP: 48.0, Vector2i.DOWN: 48.0}},
]
## Where the children are: kneeling in the sandbox, the first two always there,
## and at the swings one on the western seat and one behind it, who pushes, each from the middle of the foot of what they are at.
const _IN_THE_SAND: Array[Array] = [[Vector2(-21.0, 8.0), &"east"], [Vector2(23.0, 10.0), &"west"], [Vector2(1.0, -15.0), &"south"]]
const _BEHIND_THE_SEAT := Vector2(-15.0, -18.0)
## Who swings is placed this far south of the ground under the seat, in px, so as to be drawn over the frame; the pictures lie
## that much further up.
const BEFORE_THE_FRAME := Vector2(0.0, 1.0)
## See `seat_at()`.
const _SEAT := Vector2(-15.0, 0.0) + BEFORE_THE_FRAME
## Where the middle of the mat is from the slide's own.
const _MAT := Vector2(-48.0, 1.0)

## One piece: its name in `ParkThings`, and the middle of its foot.
class Piece extends RefCounted:
	var _thing: StringName
	var _at: Vector2

	func _init(thing: StringName, at: Vector2) -> void:
		_thing = thing
		_at = at

	func thing() -> StringName:
		return _thing

	func at() -> Vector2:
		return _at

	## The ground it covers.
	func foot() -> Rect2:
		var foot: Rect2 = ParkThings.FEET[_thing]
		return Rect2(_at + foot.position, foot.size)

## See `swing_reach()`.
const _SWING_REACH := Vector2(60.0, 30.0)

## The room a child is given, in px across and up from its feet, as every other of a park's people has it (`ParkPeople.ROOM_FOR`).
const CHILDS_ROOM := Vector2(14.0, 26.0)

## What a child does at its place.
enum Play { IN_THE_SAND, SWINGS, PUSHES }

## A place a child is at: where, the way it faces, and what it does there.
class Spot extends RefCounted:
	var _at: Vector2
	var _way: StringName
	var _play: Play

	func _init(at: Vector2, way: StringName, does: Play) -> void:
		_at = at
		_way = way
		_play = does

	func at() -> Vector2:
		return _at

	func way() -> StringName:
		return _way

	func play() -> Play:
		return _play

	## The room kept for the child here.
	func room() -> Rect2:
		return Rect2(_at - CHILDS_ROOM * Vector2(0.5, 1.0), CHILDS_ROOM)

var _pieces: Array[Piece] = []
var _corner: Vector2
var _open: Dictionary

## The playground on `ground`, in px of the city.
func _init(ground: Rect2) -> void:
	var laid: Dictionary = _SETS.back()
	for one in _SETS:
		var box: Vector2 = one["box"]
		if box.x <= ground.size.x and box.y <= ground.size.y:
			laid = one
			break
	_corner = (ground.get_center() - (laid["box"] as Vector2) * 0.5).floor()
	_open = laid["open"]
	var standing: Dictionary = laid["pieces"]
	for thing: StringName in standing:
		_pieces.append(Piece.new(thing, _corner + (standing[thing] as Vector2)))

func pieces() -> Array[Piece]:
	return _pieces

## The middle of the foot of `thing`, INF where this playground has none.
func place_of(thing: StringName) -> Vector2:
	for piece in _pieces:
		if piece.thing() == thing:
			return piece.at()
	return Vector2.INF

## **The ground round the swings that day 12's task is touched on** (`ResistanceDirector._shape_the_touch()`): the half axes of an
## ellipse round the middle of their foot. It is so much larger than the foot that her body is on it wherever the swings stop her,
## at their ends and corners too, where her stroller, pushed before her, holds her 22 px off; and it
## ends short of the middle of a path beside the playground.
static func swing_reach() -> Vector2:
	return _SWING_REACH

## The middle of the light mat at the slide's end, where feet land; INF where there is no slide.
func mat() -> Vector2:
	return place_of(&"slide") + _MAT

## Where along the side `side` of the ground, a unit step outward, the floor is open between the pieces, in px of the city.
func open_at(side: Vector2i) -> float:
	var along: float = _open[side]
	return along + (_corner.x if side.x == 0 else _corner.y)

## Where children may kneel in the sandbox, those that come first to be filled first; none where there is no sandbox.
func children() -> Array[Spot]:
	var found: Array[Spot] = []
	var sandbox := place_of(&"sandbox")
	if not sandbox.is_finite():
		return found
	for spot in _IN_THE_SAND:
		var off: Vector2 = spot[0]
		var way: StringName = spot[1]
		found.append(Spot.new(sandbox + off, way, Play.IN_THE_SAND))
	return found

## Where the two at the swings are, who swings and who pushes, both facing the viewer as the swings do. Neither is there without
## the other.
func at_the_swings() -> Array[Spot]:
	var swings := place_of(&"swing")
	return [Spot.new(seat_at(swings), &"south", Play.SWINGS), Spot.new(swings + _BEHIND_THE_SEAT, &"south", Play.PUSHES)]

## Where who swings is placed on the swings whose foot has its middle at `swings`: under the western seat.
static func seat_at(swings: Vector2) -> Vector2:
	return swings + _SEAT
