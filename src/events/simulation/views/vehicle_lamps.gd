class_name VehicleLamps
extends RefCounted
## **Which lamps of a vehicle on a call shine at a moment, and how brightly** (inbox #2681): the lamps
## of one row come on one after the other, each a hard switch from the one before, with no fade between
## two pictures. A lamp that has just gone off still glows, in steps (`_glow`).
##
## It holds no time: whoever draws asks for a moment on the vehicle's own clock, which stands while the
## game is paused. **No lamp comes on more than three times a second**, for people whom flashing harms:
## the shortest round here is half a second.
##
## A mark that blinks over a thing means a danger that has not begun; these are lamps on a roof, in the
## vehicle's own picture, and say only that it is on a call (`EventInstance.is_on_a_call()`).

## One row of lamps that take turns: their names in order, a name for each turn, and the seconds a turn
## lasts.
class Row:
	extends RefCounted
	var _turns: Array[StringName]
	var _seconds: float

	func _init(turns: Array[StringName], seconds: float) -> void:
		_turns = turns
		_seconds = seconds

	## Which of its turns it is at `seconds`.
	func turn_at(seconds: float) -> int:
		return posmod(floori(seconds / _seconds + 0.0001), _turns.size())

	## The lamp whose turn is `turn`, any number of turns before the first included.
	func lamp(turn: int) -> StringName:
		return _turns[posmod(turn, _turns.size())]

	func turns() -> int:
		return _turns.size()

## How brightly a lamp shines on its turn, and on each turn after it.
var _glow: Array[float]
var _rows: Array[Row]

func _init(rows: Array[Row], glow: Array[float]) -> void:
	_rows = rows
	_glow = glow

## The police car: the five lamps of its bar from the tip outward, one tenth of a second each, the
## outermost two blue in one round while their neighbors are white, and white in the next while those are
## red; and the two in its grille, left and right by turns.
static func police_car() -> VehicleLamps:
	var bar := Row.new([&"bar_3_red", &"bar_2_white", &"bar_4_white", &"bar_1_blue", &"bar_5_blue",
			&"bar_3_red", &"bar_2_red", &"bar_4_red", &"bar_1_white", &"bar_5_white"], 0.1)
	return VehicleLamps.new([bar, Row.new([&"grille_left", &"grille_right"], 0.35)], [1.0, 0.5, 0.2])

## The fire engine: the lamp on one front corner of its roof, then the one on the other.
static func fire_engine() -> VehicleLamps:
	return VehicleLamps.new([Row.new([&"left", &"right"], 0.25)], [1.0])

## The lamps of the vehicle `look` is, or null for one with none.
static func of(look: EventDef.Look) -> VehicleLamps:
	match look:
		EventDef.Look.POLICE_CAR:
			return police_car()
		EventDef.Look.FIRE_ENGINE:
			return fire_engine()
	return null

## How brightly each lamp that shines at `seconds` does, 1 for one on its turn, by its name, the
## faintest first. A row of two leaves no lamp glowing: its other lamp is off.
func shining_at(seconds: float) -> Dictionary[StringName, float]:
	var shining: Dictionary[StringName, float] = {}
	for row in _rows:
		var turn := row.turn_at(seconds)
		for ago in range(mini(_glow.size(), row.turns() - 1) - 1, -1, -1):
			shining[row.lamp(turn - ago)] = _glow[ago]
	return shining

## Which drawing of them `seconds` asks for, from 1: another number for every other set of lamps, so a
## picture is drawn again as one goes on or off and not between.
func drawing_at(seconds: float) -> int:
	var drawing := 0
	for row in _rows:
		drawing = drawing * row.turns() + row.turn_at(seconds)
	return drawing + 1

## Every lamp it has, for whoever lists the pictures.
func names() -> Array[StringName]:
	var all: Array[StringName] = []
	for row in _rows:
		for turn in row.turns():
			if row.lamp(turn) not in all:
				all.append(row.lamp(turn))
	return all
