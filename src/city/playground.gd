class_name Playground
extends RefCounted
## **How one playground is laid out**: which pieces stand on it and where, and where the mat lies at the slide's end. Told by its
## ground alone, so what draws the floor, what stands the pieces, where day 12's task is and where the children play all ask the
## same answer.
##
## A set is the pieces that belong together, on a box of ground of their own (`_SETS`): all four in a large park, the swings
## alone in a small one. The largest set whose box the ground has room for is the one that stands, in the middle of it, since a
## large park's ground may be some px wider or deeper than the box where it lies on tiles that were a street's.
##
## The large one is laid as real ones are: the swings and the slide along the top, with free ground before and behind the
## swings and round the slide to its ladder, the sandbox in a corner, the seesaw apart, and open floor between them from side to
## side. Between two pieces there is her own way and more. The model of each is `ParkThings`'s, and so is the ground it covers.

## The pieces of a set and where the middle of each foot is from the box's northwest corner, in px.
const _SETS: Array[Dictionary] = [
	{"box": Vector2(256.0, 192.0), "pieces": {
		&"swing": Vector2(62.0, 52.0), &"slide": Vector2(196.0, 52.0),
		&"seesaw": Vector2(74.0, 150.0), &"sandbox": Vector2(204.0, 150.0)}},
	{"box": Vector2(96.0, 96.0), "pieces": {&"swing": Vector2(48.0, 46.0)}},
]
## The ground each piece covers, from the middle of its foot: what its model stands on (`places.json` beside its picture), of the
## seesaw all that its plank hangs over at the height of her knees, and of the slide its chute to the end.
const _FEET: Dictionary[StringName, Rect2] = {
	&"swing": Rect2(-40.0, -12.8, 80.0, 25.6), &"slide": Rect2(-34.0, -4.9, 70.4, 9.8),
	&"seesaw": Rect2(-36.0, -3.9, 72.0, 7.8), &"sandbox": Rect2(-40.0, -32.1, 80.0, 64.2),
}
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
		var foot: Rect2 = _FEET[_thing]
		return Rect2(_at + foot.position, foot.size)

var _pieces: Array[Piece] = []

## The playground on `ground`, in px of the city.
func _init(ground: Rect2) -> void:
	var laid: Dictionary = _SETS.back()
	for one in _SETS:
		var box: Vector2 = one["box"]
		if box.x <= ground.size.x and box.y <= ground.size.y:
			laid = one
			break
	var corner := (ground.get_center() - (laid["box"] as Vector2) * 0.5).floor()
	var standing: Dictionary = laid["pieces"]
	for thing: StringName in standing:
		_pieces.append(Piece.new(thing, corner + (standing[thing] as Vector2)))

func pieces() -> Array[Piece]:
	return _pieces

## The middle of the foot of `thing`, INF where this playground has none.
func place_of(thing: StringName) -> Vector2:
	for piece in _pieces:
		if piece.thing() == thing:
			return piece.at()
	return Vector2.INF

## The middle of the light mat at the slide's end, where feet land; INF where there is no slide.
func mat() -> Vector2:
	return place_of(&"slide") + _MAT
