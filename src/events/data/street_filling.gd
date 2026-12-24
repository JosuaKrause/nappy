class_name StreetFilling
extends RefCounted
## **What lies or stands across a whole street, rendered from a model, one row a thing** (`of()`): the picture it is drawn from on
## a street running across the screen and on one running up, its long shadow, and where the middle of the street lies on both. The
## pictures are at 25 px to a metre and reach from house wall to house wall of the game's streets, 240 px on a street running across
## and 288 on one running up (`art/illustrated/street-fillings/`; `docs/GRAPHICS.md`, "What shuts a whole street").
##
## On a street running across, a thing goes on under the roof of the house below, which hides its last 16 px.
##
## Data, with no scene: the pictures are named and never loaded.

## The atlas group of the barriers of a closed street and its roadworks: the street's own kit, held for the whole run, since any
## day may close a street.
const _STREET_KIT := &"street_kit"
const _FOLDER := "illustrated/street-fillings/"


## One part of a picture that sorts among whoever walks by itself: what of the canvas it shows, and where on the ground it stands.
class Piece extends RefCounted:
	var _part: Rect2
	var _foot: float

	func _init(part_of_the_canvas: Rect2, foot_of_it: float) -> void:
		_part = part_of_the_canvas
		_foot = foot_of_it

	## The part of the canvas it shows, in its pixels; empty for the whole of it.
	func part() -> Rect2:
		return _part

	## How far below the middle of the street it stands, in px (`DrawLayer`, "Within a layer, depth is the feet").
	func foot() -> float:
		return _foot


## Its picture on one kind of street, with the point of each canvas that lies on the middle of the street.
class Picture extends RefCounted:
	var _named: StringName
	var _page: StringName
	var _middle: Vector2
	var _middle_of_the_shadow: Vector2
	var _pieces: Array[Piece]
	var _ground: Rect2

	func _init(named: String, page_of_it: StringName, on_the_picture: Vector2, on_the_shadow: Vector2, cut_into: Array[Piece],
			ground_of_it := Rect2()) -> void:
		_named = StringName(_FOLDER + named)
		_page = page_of_it
		_middle = on_the_picture
		_middle_of_the_shadow = on_the_shadow
		_pieces = cut_into
		_ground = ground_of_it

	func picture() -> StringName:
		return _named

	func shadow() -> StringName:
		return StringName(String(_named) + "_shadow")

	## The atlas group that holds both.
	func page() -> StringName:
		return _page

	## The point of its canvas, from the top left, that lies on the middle of the street.
	func middle() -> Vector2:
		return _middle

	## The same point of its shadow's canvas.
	func middle_of_the_shadow() -> Vector2:
		return _middle_of_the_shadow

	## The pieces it is stood in, the furthest first, each at its own foot. On a street running up it lies across the screen and
	## is one piece. On a street running across it goes away from the camera, wall to wall, and she comes up to it from the side:
	## every barrier's post, the sign and everything beside the trench is before or behind her by where it stands.
	func pieces() -> Array[Piece]:
		return _pieces

	## The ground it covers, in px from the middle of the street; empty for the barriers, whose body is the closure's own.
	func ground() -> Rect2:
		return _ground


## The row of barriers on a street running across, seen from its end: the lines of its canvas under the feet of each of the sixteen trestles,
## two to a barrier, from the upper wall down. A trestle's piece reaches from the feet of the one behind it to its own.
const _UNDER_THE_TRESTLES: Array[float] = [34.0, 54.0, 64.0, 84.0, 94.0, 114.0, 123.0, 144.0, 153.0, 174.0, 183.0, 203.0, 212.0, 233.0,
		242.0, 265.0]
## The line of the same canvas on the middle of the street, and how far below it the nearer post of the sign stands.
const _MIDDLE_OF_THE_ROW := 148.0
const _FOOT_OF_THE_SIGN := 16.0
## The lines the sign takes, from over its plate to under its feet.
const _LINES_OF_THE_SIGN := Vector2(98.0, 172.0)


static var _every: Dictionary[StringName, Picture] = {
	&"barrier_up_near": Picture.new("barrier_up_near", _STREET_KIT, Vector2(145.0, 73.0), Vector2(160.0, 21.0), _whole(8.0)),
	&"barrier_up_far": Picture.new("barrier_up_far", _STREET_KIT, Vector2(145.0, 50.0), Vector2(160.0, 8.0), _whole(8.0)),
	&"barrier_across_near": Picture.new("barrier_across_near", _STREET_KIT, Vector2(37.0, 148.0), Vector2(75.0, 118.0),
			_a_row(Vector2(27.0, 48.0), Vector2(0.0, 27.0))),
	&"barrier_across_far": Picture.new("barrier_across_far", _STREET_KIT, Vector2(11.0, 148.0), Vector2(34.0, 118.0),
			_a_row(Vector2(0.0, 21.0), Vector2(21.0, 48.0))),
	&"roadworks_up": Picture.new("roadworks_up", _STREET_KIT, Vector2(145.0, 103.0), Vector2(145.0, 81.0), _whole(24.0),
			Rect2(-142.0, -78.0, 284.0, 124.0)),
	&"roadworks_across": Picture.new("roadworks_across", _STREET_KIT, Vector2(59.0, 124.0), Vector2(64.0, 122.0), _beside_the_trench(),
			Rect2(-56.0, -119.0, 182.0, 238.0)),
}


## The barriers of a closed street at one of its ends, with the sign behind them on the shut side: `at_a` the upper or left end.
static func barrier(runs_up: bool, at_a: bool) -> Picture:
	return _every[StringName("barrier_%s_%s" % ["up" if runs_up else "across", "far" if at_a else "near"])]


## The road dug up from wall to wall.
static func roadworks(runs_up: bool) -> Picture:
	return _every[&"roadworks_up" if runs_up else &"roadworks_across"]


## A picture that lies across the screen, in one piece with its nearest foot `foot` below the middle of the street.
static func _whole(foot: float) -> Array[Piece]:
	return [Piece.new(Rect2(), foot)]


## The pieces of a row of barriers on a street running across: each trestle's, in the `columns` of the canvas (from, to), and the
## sign's, in the columns beside them.
static func _a_row(columns: Vector2, columns_of_the_sign: Vector2) -> Array[Piece]:
	var pieces := _one_under_the_other(columns, _UNDER_THE_TRESTLES, _MIDDLE_OF_THE_ROW)
	pieces.append(Piece.new(_part(columns_of_the_sign, _LINES_OF_THE_SIGN), _FOOT_OF_THE_SIGN))
	return _furthest_first(pieces)


## The pieces of the road dug up on a street running across. **The trench and what lies flat over it stand at its far end**, so nobody
## who leans over its edge is under it. What stands up does so at its own feet: the cones before the trench, the ladder that looks out of
## it, and behind it the bag, the heap, the pieces of the road and the pipes.
static func _beside_the_trench() -> Array[Piece]:
	const MIDDLE := 124.0
	const FAR_END := -119.0
	var pieces := _one_under_the_other(Vector2(0.0, 16.0), [20.0, 47.0, 75.0, 106.0, 169.0, 199.0, 229.0], MIDDLE)
	pieces.append_array(_one_under_the_other(Vector2(100.0, 193.0), [43.0, 113.0, 164.0, 230.0], MIDDLE))
	pieces.append(Piece.new(_part(Vector2(23.0, 43.0), Vector2(121.0, 165.0)), 20.0))
	for flat: Rect2 in [_part(Vector2(16.0, 100.0), Vector2(0.0, 121.0)), _part(Vector2(16.0, 23.0), Vector2(121.0, 165.0)),
			_part(Vector2(43.0, 100.0), Vector2(121.0, 165.0)), _part(Vector2(16.0, 100.0), Vector2(165.0, 246.0))]:
		pieces.append(Piece.new(flat, FAR_END))
	return _furthest_first(pieces)


## Things that stand one nearer than the other in the same `columns` of a canvas, each with its feet on a line of `lines_under`: a piece
## reaches from the feet of the one behind it to its own. `middle` is the line of the canvas on the middle of the street.
static func _one_under_the_other(columns: Vector2, lines_under: Array[float], middle: float) -> Array[Piece]:
	var pieces: Array[Piece] = []
	var top := 0.0
	for under in lines_under:
		pieces.append(Piece.new(_part(columns, Vector2(top, under)), under - middle))
		top = under
	return pieces


## The part of a canvas in `columns` and `lines`, each from and to.
static func _part(columns: Vector2, lines: Vector2) -> Rect2:
	return Rect2(columns.x, lines.x, columns.y - columns.x, lines.y - lines.x)


static func _furthest_first(pieces: Array[Piece]) -> Array[Piece]:
	pieces.sort_custom(func(one: Piece, other: Piece) -> bool: return one.foot() < other.foot())
	return pieces
