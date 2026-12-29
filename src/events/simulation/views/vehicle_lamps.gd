class_name VehicleLamps
extends RefCounted
## **Which lamps of a vehicle on a call shine at a moment, and how brightly** (inbox #2681): the lamps
## of one row come on one after the other, each at full from its first moment to the end of its turn, and
## what a lamp still gives after its turn is its row's own: the police car's fade out and are dark just
## before they come on again (inbox #2698), and so do the fire truck's (inbox #2752 in calm-gecko).
##
## It holds no time: whoever draws asks for a moment on the vehicle's own clock, which stands while the
## game is paused.
##
## **No lamp comes on more than three times a second**, which guidance on seizures from flashing, red flashing
## above all, holds safe whatever the size (WCAG 2.3.1): a lamp of the police car's bar comes on twice a second,
## the player's choice of one run of its lamps over two at once, and one of the fire truck's 1.25 times.
##
## A mark that blinks over a thing means a danger that has not begun; these are lamps in the vehicle's
## own picture, and say only that it is on a call (`EventInstance.is_on_a_call()`).

## One row of lamps that take turns: their names in order, a name for each turn, the seconds a turn lasts,
## and how brightly a lamp shines after its turn, one entry for each step, `steps` of them to a turn,
## the brightest first.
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
		return posmod(steps_begun(seconds), steps())

	## How many of its steps have begun by `seconds`.
	func steps_begun(seconds: float) -> int:
		return floori(seconds * _steps / _seconds + 0.0001)

	## How long one of its steps lasts, in seconds.
	func step_seconds() -> float:
		return _seconds / _steps

	## How many steps it takes until it is as it was: its round.
	func steps() -> int:
		return _turns.size() * _steps

	## Adds the lamps that shine at `seconds` to `shining`, the faintest first.
	func shine(seconds: float, shining: Dictionary[StringName, float]) -> void:
		var step := step_at(seconds)
		for since in range(_after.size() - 1, -1, -1):
			if _after[since] > 0.0 and since % _steps == step % _steps:
				shining[_lamp(floori(float(step) / _steps) - floori(float(since) / _steps) - 1)] = _after[since]
		shining[_lamp(floori(float(step) / _steps))] = 1.0

	## The lamp it lights on its `turn`, counted round its names.
	func _lamp(turn: int) -> StringName:
		return _turns[posmod(turn, _turns.size())]

## Into how many steps the fade of a lamp in a run parts a turn.
const _FADE_STEPS := 2
## How long a lamp of one of the fire truck's pairs is on, in seconds, and into how many steps its fade parts that.
const _PAIR_SECONDS := 0.3
const _PAIR_STEPS := 6

var _rows: Array[Row]

func _init(rows: Array[Row]) -> void:
	_rows = rows

## An even fade over `count` steps, dark on the last of them.
static func _fading(count: int) -> Array[float]:
	var after: Array[float] = []
	for step in count:
		after.append(1.0 - float(step + 1) / count)
	return after

## The police car: the five lamps of its bar from the tip outward, one tenth of a second each. In one round of
## the five the outermost two are blue and their neighbors white, in the next they are white and those red, so a
## lamp shows its two colors by turns. Each fades until its next turn, in the other color. And the two in its
## grille, left and right by turns.
static func _police_car() -> VehicleLamps:
	var turns: Array[StringName] = [
		&"bar_3_red", &"bar_2_white", &"bar_4_white", &"bar_1_blue", &"bar_5_blue",
		&"bar_3_red", &"bar_2_red", &"bar_4_red", &"bar_1_white", &"bar_5_white",
	]
	var places := 5
	# The steps from a lighting of a lamp to its next, less those of its turn.
	var dark_by := (places - 1) * _FADE_STEPS
	var bar := Row.new(turns, 0.1, _fading(dark_by), _FADE_STEPS)
	return VehicleLamps.new([bar, Row.new([&"grille_left", &"grille_right"], 0.35)])

## The fire truck: the eight lamps on the front corners of its roof, four on a side, numbered from left to right as one
## looks at its front, in one run in the player's order *(inbox #2681 in fluffy-chipmunk: "5>7>4>2>6>8>3>1>5"; one run
## of the two shown them, inbox #2752 in calm-gecko)*, a tenth of a second each, every lamp fading until its own next
## turn. Its three pairs go by turns, each fading over the other's: the two in the middle of the roof, the two over the
## headlights and, at the back on both sides at once, the red outer ones and the blue inner ones.
static func _fire_truck() -> VehicleLamps:
	var turns: Array[StringName] = [&"lamp_5", &"lamp_7", &"lamp_4", &"lamp_2", &"lamp_6", &"lamp_8", &"lamp_3",
			&"lamp_1"]
	var rows: Array[Row] = [Row.new(turns, 0.1, _fading((turns.size() - 1) * _FADE_STEPS), _FADE_STEPS)]
	for pair: Array[StringName] in [[&"lamp_m_left", &"lamp_m_right"] as Array[StringName],
			[&"lamp_front_left", &"lamp_front_right"] as Array[StringName],
			[&"lamp_rear_red", &"lamp_rear_blue"] as Array[StringName]]:
		rows.append(Row.new(pair, _PAIR_SECONDS, _fading(_PAIR_STEPS), _PAIR_STEPS))
	return VehicleLamps.new(rows)

## The lamps of the vehicle `look` is, or null for one with none.
static func of(look: EventDef.Look) -> VehicleLamps:
	match look:
		EventDef.Look.POLICE_CAR:
			return _police_car()
		EventDef.Look.FIRE_ENGINE:
			return _fire_truck()
	return null

## How brightly each lamp that shines at `seconds` does, 1 for one on its turn, by its name, the
## faintest of a row first.
func shining_at(seconds: float) -> Dictionary[StringName, float]:
	var shining: Dictionary[StringName, float] = {}
	for row in _rows:
		row.shine(seconds, shining)
	return shining

## Which drawing of them `seconds` asks for, from 1: another number for every other set of lamps or
## brightness of one, so a picture is drawn again as one changes and not between. Rows that step together count as one,
## whose round is the shortest that holds theirs whole.
func drawing_at(seconds: float) -> int:
	var drawing := 0
	var counted: Array[Row] = []
	for row in _rows:
		if counted.any(func(other: Row) -> bool: return is_equal_approx(other.step_seconds(), row.step_seconds())):
			continue
		var together := row.steps()
		for other in _rows:
			if is_equal_approx(other.step_seconds(), row.step_seconds()):
				together = _least_common_multiple(together, other.steps())
		counted.append(row)
		drawing = drawing * together + posmod(row.steps_begun(seconds), together)
	return drawing + 1

static func _least_common_multiple(one: int, other: int) -> int:
	var shared := one
	var rest := other
	while rest != 0:
		var left := shared % rest
		shared = rest
		rest = left
	return one * other / shared
