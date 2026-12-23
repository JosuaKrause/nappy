class_name HandPlaces
extends RefCounted
## Where the arm of an officer who puts up day 12's barrier is drawn and where its hand is, for each picture of it
## (`CarriedPoles`), in px from the ground he stands on. **The render writes them beside the pictures** (`TABLE`),
## so nothing types a place. `main` reads them once, with the officers' page, and they are handed down to
## `ParkCordon`, which hands them to its officers.

## Per state of the arm the corner its pictures are laid at (`at`), and for each picture of the walk, the
## standing one last, the middle of the hand (`hands`).
const TABLE := "res://assets/cordon_hands.json"

var _corners: Dictionary[String, Vector2] = {}
var _hands: Dictionary[String, PackedVector2Array] = {}

## The places the table at `path` gives; none, and an error said, where it cannot be read.
func _init(path := TABLE) -> void:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		push_error("Unreadable table of the officers' hands: %s" % path)
		return
	var data: Dictionary = parser.data
	var arms: Dictionary = data["arms"]
	for arm: String in arms:
		var entry: Dictionary = arms[arm]
		_corners[arm] = _point(entry["at"])
		var hands := PackedVector2Array()
		var rows: Array = entry["hands"]
		for row: Array in rows:
			hands.append(_point(row))
		_hands[arm] = hands

## Where the corner of the pictures of `arm` goes: a side, a way and a state, as the pictures are named.
func corner(arm: String) -> Vector2:
	return _corners[arm]

## Where the middle of the hand of `arm` is in the picture `number` of the walk.
func hand(arm: String, number: int) -> Vector2:
	return _hands[arm][number]

static func _point(pair: Array) -> Vector2:
	var x: float = pair[0]
	var y: float = pair[1]
	return Vector2(x, y)
