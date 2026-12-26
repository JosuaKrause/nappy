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
	var _parts: Array[Rect2]
	var _foot: float

	func _init(parts_of_the_canvas: Array[Rect2], foot_of_it: float) -> void:
		_parts = parts_of_the_canvas
		_foot = foot_of_it

	## The parts of the canvas it shows, in its pixels, none over another; an empty rectangle for the whole of it.
	func parts() -> Array[Rect2]:
		return _parts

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

	## The ground it covers with the middle of its street at `middle`.
	func ground_at(middle_of_the_street: Vector2) -> Rect2:
		return Rect2(_ground.position + middle_of_the_street, _ground.size)


## The row of barriers on a street running across, seen from its end: the lines of its canvas under the feet of each of the sixteen trestles,
## two to a barrier, from the upper wall down. A trestle's piece reaches from the feet of the one behind it to its own.
const _UNDER_THE_TRESTLES: Array[float] = [34.0, 54.0, 64.0, 84.0, 94.0, 114.0, 123.0, 144.0, 153.0, 174.0, 183.0, 203.0, 212.0, 233.0,
		242.0, 265.0]
## The line of the same canvas on the middle of the street, and how far below it the nearer post of the sign stands.
const _MIDDLE_OF_THE_ROW := 148.0
const _FOOT_OF_THE_SIGN := 16.0
## The lines the sign takes, from over its plate to under its feet.
const _LINES_OF_THE_SIGN := Vector2(98.0, 172.0)
## Where the edge of its plate and the tip of its foot reach in among the trestles: on the row at the right end and at the left one.
const _THE_SIGN_AMONG_THE_TRESTLES_NEAR: Array[Rect2] = [Rect2(27.0, 99.0, 4.0, 18.0), Rect2(27.0, 117.0, 3.0, 1.0), Rect2(27.0, 159.0, 3.0, 7.0)]
const _THE_SIGN_AMONG_THE_TRESTLES_FAR: Array[Rect2] = [Rect2(17.0, 99.0, 4.0, 18.0), Rect2(18.0, 117.0, 3.0, 1.0), Rect2(18.0, 159.0, 3.0, 7.0)]


static var _every: Dictionary[StringName, Picture] = {
	&"barrier_up_near": Picture.new("barrier_up_near", _STREET_KIT, Vector2(145.0, 73.0), Vector2(160.0, 21.0), _whole(8.0)),
	&"barrier_up_far": Picture.new("barrier_up_far", _STREET_KIT, Vector2(145.0, 50.0), Vector2(160.0, 8.0), _whole(8.0)),
	&"barrier_across_near": Picture.new("barrier_across_near", _STREET_KIT, Vector2(37.0, 148.0), Vector2(75.0, 118.0),
			_a_row(Vector2(27.0, 48.0), Vector2(0.0, 27.0), _THE_SIGN_AMONG_THE_TRESTLES_NEAR)),
	&"barrier_across_far": Picture.new("barrier_across_far", _STREET_KIT, Vector2(11.0, 148.0), Vector2(34.0, 118.0),
			_a_row(Vector2(0.0, 21.0), Vector2(21.0, 48.0), _THE_SIGN_AMONG_THE_TRESTLES_FAR)),
	&"roadworks_up": Picture.new("roadworks_up", _STREET_KIT, Vector2(145.0, 103.0), Vector2(145.0, 81.0), _whole(24.0),
			Rect2(-142.0, -78.0, 284.0, 124.0)),
	&"roadworks_across": Picture.new("roadworks_across", _STREET_KIT, Vector2(59.0, 124.0), Vector2(64.0, 122.0), _beside_the_trench(),
			Rect2(-56.0, -119.0, 182.0, 238.0)),
	&"crane_across": Picture.new("crane_across", &"crane", Vector2(125.0, 252.0), Vector2(154.0, 117.0), _the_crane_and_its_cones(),
			Rect2(-123.0, -115.0, 242.0, 230.0)),
}


## The barriers of a closed street at one of its ends, with the sign behind them on the shut side: `at_a` the upper or left end.
static func barrier(runs_up: bool, at_a: bool) -> Picture:
	return _every[StringName("barrier_%s_%s" % ["up" if runs_up else "across", "far" if at_a else "near"])]


## The road dug up from wall to wall.
static func roadworks(runs_up: bool) -> Picture:
	return _every[&"roadworks_up" if runs_up else &"roadworks_across"]


## The truck crane that lifts a water tank onto the house above, with what lies ready on either sidewalk. It stands on a street
## running across alone. The tank that hangs from it is a loop of its own (`CraneLoad`).
static func crane() -> Picture:
	return _every[&"crane_across"]


## A picture that lies across the screen, in one piece with its nearest foot `foot` below the middle of the street.
static func _whole(foot: float) -> Array[Piece]:
	return [Piece.new([Rect2()], foot)]


## The pieces of a row of barriers on a street running across: each trestle's, in the `columns` of the canvas (from, to), and the
## sign's, in the columns beside them and where it reaches in `among` them, so that the sign is in one piece whole.
static func _a_row(columns: Vector2, columns_of_the_sign: Vector2, among: Array[Rect2]) -> Array[Piece]:
	var pieces: Array[Piece] = []
	for trestle in one_under_the_other(columns, _UNDER_THE_TRESTLES, _MIDDLE_OF_THE_ROW):
		pieces.append(Piece.new(without(trestle.parts(), among), trestle.foot()))
	var of_the_sign: Array[Rect2] = [_part(columns_of_the_sign, _LINES_OF_THE_SIGN)]
	of_the_sign.append_array(among)
	pieces.append(Piece.new(of_the_sign, _FOOT_OF_THE_SIGN))
	return _furthest_first(pieces)


## The pieces of the road dug up on a street running across. **The trench and what lies flat over it stand at its far end**, so nobody
## who leans over its edge is under it. What stands up does so at its own feet: the cones before the trench, the ladder that looks out of
## it, and behind it the bag, the heap, the pieces of the road and the pipes. The pieces of the road lean on the heap and the sheets reach over the
## trench's edge, and there a cut goes through them: further in on the closed ground than anybody comes.
static func _beside_the_trench() -> Array[Piece]:
	const MIDDLE := 124.0
	const FAR_END := -119.0
	var pieces := one_under_the_other(Vector2(0.0, 16.0), [20.0, 47.0, 75.0, 106.0, 169.0, 199.0, 229.0], MIDDLE)
	pieces.append_array(one_under_the_other(Vector2(100.0, 193.0), [43.0, 115.0, 168.0], MIDDLE))
	pieces.append(Piece.new([_part(Vector2(110.0, 193.0), Vector2(168.0, 230.0))], 106.0))
	pieces.append(Piece.new([_part(Vector2(23.0, 43.0), Vector2(121.0, 165.0))], 20.0))
	pieces.append(Piece.new([_part(Vector2(16.0, 100.0), Vector2(0.0, 121.0)), _part(Vector2(16.0, 23.0), Vector2(121.0, 165.0)),
			_part(Vector2(43.0, 100.0), Vector2(121.0, 165.0)), _part(Vector2(16.0, 100.0), Vector2(165.0, 168.0)),
			_part(Vector2(16.0, 110.0), Vector2(168.0, 246.0))], FAR_END))
	return _furthest_first(pieces)


## The pieces of the crane. Nobody comes nearer to it than its street's barriers, so the truck and all that lies ready are one,
## sorted at the end nearest the camera. The cones at its two ends stand beside the barriers' signs, each at its own feet.
static func _the_crane_and_its_cones() -> Array[Piece]:
	const MIDDLE := 252.0
	const NEAR_END := 118.0
	const BESIDE_THE_LEFT_CONES := 12.0
	const BESIDE_THE_RIGHT_CONES := 233.0
	var pieces := one_under_the_other(Vector2(0.0, BESIDE_THE_LEFT_CONES), [215.0, 294.0, 364.0], MIDDLE)
	pieces.append_array(one_under_the_other(Vector2(BESIDE_THE_RIGHT_CONES, 246.0), [214.0, 292.0, 340.0], MIDDLE))
	pieces.append(Piece.new([_part(Vector2(BESIDE_THE_LEFT_CONES, BESIDE_THE_RIGHT_CONES), Vector2(0.0, 367.0))], NEAR_END))
	return _furthest_first(pieces)


## Things that stand one nearer than the other in the same `columns` of a canvas, each with its feet on a line of `lines_under`: a piece
## reaches from the feet of the one behind it to its own. `middle` is the line of the canvas on the middle of the street.
##
## **The one way a row that goes away from the camera is cut**, the barriers of a closed street and the barricades beside a burst
## water main (`StreetLoop`) alike, each by the feet of its own trestles.
static func one_under_the_other(columns: Vector2, lines_under: Array[float], middle: float) -> Array[Piece]:
	var pieces: Array[Piece] = []
	var top := 0.0
	for under in lines_under:
		pieces.append(Piece.new([_part(columns, Vector2(top, under))], under - middle))
		top = under
	return pieces


## What is left of `parts` with `taken` cut out of them: beside each rectangle taken out of one, and over and under it.
static func without(parts: Array[Rect2], taken: Array[Rect2]) -> Array[Rect2]:
	var left := parts
	for hole in taken:
		var kept: Array[Rect2] = []
		for part in left:
			var cut := part.intersection(hole)
			if not cut.has_area():
				kept.append(part)
				continue
			for rest: Rect2 in [_part(Vector2(part.position.x, part.end.x), Vector2(part.position.y, cut.position.y)),
					_part(Vector2(part.position.x, cut.position.x), Vector2(cut.position.y, cut.end.y)),
					_part(Vector2(cut.end.x, part.end.x), Vector2(cut.position.y, cut.end.y)),
					_part(Vector2(part.position.x, part.end.x), Vector2(cut.end.y, part.end.y))]:
				if rest.has_area():
					kept.append(rest)
		left = kept
	return left


## The part of a canvas in `columns` and `lines`, each from and to.
static func _part(columns: Vector2, lines: Vector2) -> Rect2:
	return Rect2(columns.x, lines.x, columns.y - columns.x, lines.y - lines.x)


static func _furthest_first(pieces: Array[Piece]) -> Array[Piece]:
	pieces.sort_custom(func(one: Piece, other: Piece) -> bool: return one.foot() < other.foot())
	return pieces
