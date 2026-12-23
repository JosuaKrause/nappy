class_name VehicleLamps
extends RefCounted
## **Which lamps of a vehicle on a call shine at a moment, and how brightly** (inbox #2681): the lamps
## of one row come on one after the other, each at full from its first moment to the end of its turn, and
## what a lamp still gives after its turn is its row's own: the police car's fade out over the rest of the
## round and are dark just before they come on again (inbox #2698), the fire engine's glow for two turns.
##
## It holds no time: whoever draws asks for a moment on the vehicle's own clock, which stands while the
## game is paused. **No lamp comes on more than three times a second**, for people whom flashing harms:
## the shortest round here is half a second.
##
## A mark that blinks over a thing means a danger that has not begun; these are lamps on a roof, in the
## vehicle's own picture, and say only that it is on a call (`EventInstance.is_on_a_call()`).

## One row of lamps that take turns: their names in order, a name for each turn, the seconds a turn lasts,
## and how brightly a lamp shines after its turn, one entry for each step, `steps` of them to a turn.
class Row:
	extends RefCounted
	var _turns: Array[StringName]
	var _seconds: float
	var _steps: int
	var _after: Array[float]

	func _init(turns: Array[StringName], seconds: float, after: Array[float] = [], steps := 1) -> void:
		_turns = turns
		_seconds = seconds
		_after = after
		_steps = steps

	## Which of its steps it is at `seconds`, counted from the first of its first turn.
	func step_at(seconds: float) -> int:
		return posmod(floori(seconds * _steps / _seconds + 0.0001), steps())

	## How many steps it takes until it is as it was.
	func steps() -> int:
		return _turns.size() * _steps

	## Adds the lamps that shine at `seconds` to `shining`, the faintest first.
	func shine(seconds: float, shining: Dictionary[StringName, float]) -> void:
		var step := step_at(seconds)
		var turn := floori(float(step) / _steps)
		var into := step % _steps
		for ago in range(ceili(float(_after.size()) / _steps), 0, -1):
			var since := (ago - 1) * _steps + into
			if since < _after.size() and _after[since] > 0.0:
				shining[_turns[posmod(turn - ago, _turns.size())]] = _after[since]
		shining[_turns[turn]] = 1.0

	func names() -> Array[StringName]:
		return _turns

## How brightly a lamp of the fire engine's roof shines on each of the two turns after its own.
const _SHORT_GLOW: Array[float] = [0.4, 0.15]
## Into how many steps the police car's fade parts a turn.
const _FADE_STEPS := 2

var _rows: Array[Row]

func _init(rows: Array[Row]) -> void:
	_rows = rows

## An even fade over `count` steps, dark on the last of them.
static func _fading(count: int) -> Array[float]:
	var after: Array[float] = []
	for step in count:
		after.append(1.0 - float(step + 1) / count)
	return after

## The police car: the five lamps of its bar from the tip outward, one tenth of a second each, the
## outermost two blue in one round while their neighbors are white, and white in the next while those are
## red, each fading over the four turns until it comes on again; and the two in its grille, left and right
## by turns.
static func police_car() -> VehicleLamps:
	var bar := Row.new([&"bar_3_red", &"bar_2_white", &"bar_4_white", &"bar_1_blue", &"bar_5_blue",
			&"bar_3_red", &"bar_2_red", &"bar_4_red", &"bar_1_white", &"bar_5_white"], 0.1,
			_fading(4 * _FADE_STEPS), _FADE_STEPS)
	return VehicleLamps.new([bar, Row.new([&"grille_left", &"grille_right"], 0.35)])

## The fire engine: the two lamps on each front corner of its roof, numbered as one looks at its front
## from left to right, the white inner ones one after the other and then the red outer ones, an eighth of a
## second each; the two in the middle by turns; the two over its headlights by turns; and at its back, on
## both sides at once, the red outer ones and the blue inner ones by turns.
static func fire_engine() -> VehicleLamps:
	return VehicleLamps.new([Row.new([&"3", &"2", &"4", &"1"], 0.125, _SHORT_GLOW),
			Row.new([&"m_left", &"m_right"], 0.25), Row.new([&"front_left", &"front_right"], 0.25),
			Row.new([&"rear_red", &"rear_blue"], 0.25)])

## The lamps of the vehicle `look` is, or null for one with none.
static func of(look: EventDef.Look) -> VehicleLamps:
	match look:
		EventDef.Look.POLICE_CAR:
			return police_car()
		EventDef.Look.FIRE_ENGINE:
			return fire_engine()
	return null

## How brightly each lamp that shines at `seconds` does, 1 for one on its turn, by its name, the
## faintest of a row first.
func shining_at(seconds: float) -> Dictionary[StringName, float]:
	var shining: Dictionary[StringName, float] = {}
	for row in _rows:
		row.shine(seconds, shining)
	return shining

## Which drawing of them `seconds` asks for, from 1: another number for every other set of lamps or
## brightness of one, so a picture is drawn again as one changes and not between.
func drawing_at(seconds: float) -> int:
	var drawing := 0
	for row in _rows:
		drawing = drawing * row.steps() + row.step_at(seconds)
	return drawing + 1

## Every lamp it has, for whoever lists the pictures.
func names() -> Array[StringName]:
	var all: Array[StringName] = []
	for row in _rows:
		for lamp in row.names():
			if lamp not in all:
				all.append(lamp)
	return all
