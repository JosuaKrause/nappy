class_name CarriedPoles
extends RefCounted
## The pictures of a policeman carrying the barrier's poles round day 12's park (`CordonOfficer`): him with the
## bundle under one arm, and the other arm on its own, which is laid over him. **That arm lets the poles go and
## fetches the next one while his legs walk on**, so its picture is chosen apart from his, and both are rendered
## from the policeman's own model in the pictures of his walk (`docs/GRAPHICS.md`).
##
## He goes along a park's four sides, so there are four ways he faces, and the barrier goes up at his right or
## at his left. Where each picture of the arm goes and where its hand is stands in one table the render writes
## beside the pictures (`TABLE`), and nothing here types a place.

## The atlas page of the pictures, held on the day of the park alone (`ResistanceHappenings.pages_of()`).
const ATLAS_GROUP := &"cordon_men"
## The table of the arm's places, in px from the ground he stands on: per state of the arm the corner its
## pictures are laid at, and for each picture of the walk, the standing one last, the middle of the hand.
const TABLE := "res://assets/cordon_hands.json"

## The arm's moments, in the order it goes through them: out at his side with nothing in the hand, on its way
## to the bundle, at it, and out again with the next pole.
const STATES: Array[String] = ["empty000", "empty033", "empty067", "empty100", "held067", "held033", "held000"]
## Out at his side, with nothing in the hand and with a pole.
const EMPTY := 0
const HOLDING := 6
## The first state with the next pole in the hand.
const _FIRST_WITH_A_POLE := 4
## How much of the way out to his side the hand has gone in each state, 0 at the bundle to 1.
const _HOW_FAR_OUT: Array[float] = [1.0, 0.67, 0.33, 0.0, 0.33, 0.67, 1.0]

## The number of the standing picture in the table, after the walk's.
const STANDING := ModelledFigure.WALK_PICTURES

## Read once, on the first officer's way into the world.
static var _corners: Dictionary[String, Vector2] = {}
static var _hands: Dictionary[String, PackedVector2Array] = {}

var _side: String

## The pictures of one with the barrier going up at his right (`true`) or his left.
func _init(the_line_is_at_his_right: bool) -> void:
	_side = "right" if the_line_is_at_his_right else "left"
	if _hands.is_empty():
		_read_the_table()

## His picture facing `sector`, one of the four sides', in the picture `number` of his walk or `STANDING`.
func him(sector: int, number: int) -> StringName:
	return StringName("illustrated/policeman-carrying/%s_%s_%s" % [_side, GroundShadow.WAYS[sector], _suffix(number)])

## The picture of his arm in `state`, for the same two.
func arm(sector: int, state: int, number: int) -> StringName:
	return StringName("illustrated/policeman-carrying/%s_%s" % [_key(sector, state), _suffix(number)])

## Where the corner of `arm()`'s picture goes, from the ground he stands on.
func corner(sector: int, state: int) -> Vector2:
	return _corners[_key(sector, state)]

## Where the middle of the hand is, from the ground he stands on.
func hand(sector: int, state: int, number: int) -> Vector2:
	return _hands[_key(sector, state)][number]

## Whether there is a pole in the hand in `state`.
static func has_a_pole(state: int) -> bool:
	return state >= _FIRST_WITH_A_POLE

## How far out to his side the hand is in `state`, 0 to 1, which is how upright a pole in it is.
static func how_far_out(state: int) -> float:
	return _HOW_FAR_OUT[state]

## Whether what he holds is before him as he is seen: from behind, a hand on its way to the bundle.
static func is_hidden_by_him(sector: int, state: int) -> bool:
	return sector == EightDirection.nearest(Vector2.UP) and state != EMPTY and state != HOLDING

func _key(sector: int, state: int) -> String:
	return "%s_%s_%s" % [_side, GroundShadow.WAYS[sector], STATES[state]]

static func _suffix(number: int) -> String:
	return "stand" if number == STANDING else str(number)

static func _read_the_table() -> void:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(TABLE)) != OK:
		push_error("Unreadable table of the officers' hands: %s" % TABLE)
		return
	var data: Dictionary = parser.data
	var arms: Dictionary = data["arms"]
	for key: String in arms:
		var entry: Dictionary = arms[key]
		_corners[key] = _point(entry["at"])
		var hands := PackedVector2Array()
		var rows: Array = entry["hands"]
		for row: Array in rows:
			hands.append(_point(row))
		_hands[key] = hands

static func _point(pair: Array) -> Vector2:
	var x: float = pair[0]
	var y: float = pair[1]
	return Vector2(x, y)
