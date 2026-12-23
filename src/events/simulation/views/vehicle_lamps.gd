class_name VehicleLamps
extends RefCounted
## **Which lamps of a vehicle on a call shine at a moment, and how brightly** (inbox #2681): the lamps
## of one row come on one after the other, each at full from its first moment to the end of its turn, and
## what a lamp still gives after its turn is its row's own: the police car's fade out and are dark just
## before they come on again (inbox #2698), the fire engine's glow for two turns. A row may have two runs
## going at once, half a round apart, as the police car's bar has.
##
## It holds no time: whoever draws asks for a moment on the vehicle's own clock, which stands while the
## game is paused.
##
## **A lamp of the police car's bar comes on four times a second**, the player's choice of the two runs
## over the one (inbox #2698), made knowing that guidance on seizures from flashing, red flashing above
## all, holds three times a second safe whatever the size, and open until they have seen it in a clip that
## plays evenly. The same guidance (WCAG 2.3.1) also holds safe a flash whose area is under a quarter of a
## ten-degree field of view, which all the lamps of a car together are far under
## (`tests/test_vehicle_lamps.gd`). No other lamp comes on more than three times a second.
##
## A mark that blinks over a thing means a danger that has not begun; these are lamps on a roof, in the
## vehicle's own picture, and say only that it is on a call (`EventInstance.is_on_a_call()`).

## One row of lamps that take turns: their names in order, a name for each turn, the seconds a turn lasts,
## and how brightly a lamp shines after its turn, one entry for each step, `steps` of them to a turn,
## the brightest first. A row of several `runs` has that many going at once, shifted evenly over the round:
## its names are one run's after the other's, each of the same length.
class Row:
	extends RefCounted
	var _turns: Array[StringName]
	var _seconds: float
	var _steps: int
	var _after: Array[float]
	var _runs: int

	func _init(turns: Array[StringName], seconds: float, after: Array[float] = [], steps := 1,
			runs := 1) -> void:
		_turns = turns
		_seconds = seconds
		_after = after
		_steps = steps
		_runs = runs

	## Which of its steps it is at `seconds`, counted from the first of its first turn.
	func step_at(seconds: float) -> int:
		return posmod(floori(seconds * _steps / _seconds + 0.0001), steps())

	## How many steps it takes until it is as it was: a round of one run, which every run shares.
	func steps() -> int:
		return _turns_a_run() * _steps

	## Adds the lamps that shine at `seconds` to `shining`, the faintest first, whichever run brings them.
	func shine(seconds: float, shining: Dictionary[StringName, float]) -> void:
		var step := step_at(seconds)
		for since in range(_after.size() - 1, -1, -1):
			if _after[since] <= 0.0:
				continue
			for run in _runs:
				var at := _step_of(run, step)
				if since % _steps == at % _steps:
					shining[_lamp(run, floori(float(at) / _steps) - floori(float(since) / _steps) - 1)] = _after[since]
		for run in _runs:
			shining[_lamp(run, floori(float(_step_of(run, step)) / _steps))] = 1.0

	func _turns_a_run() -> int:
		return floori(float(_turns.size()) / _runs)

	## Where in its round `run` is when the first is at `step`.
	func _step_of(run: int, step: int) -> int:
		return posmod(step - floori(float(run * steps()) / _runs), steps())

	## The lamp `run` lights on its `turn`, counted round its own names.
	func _lamp(run: int, turn: int) -> StringName:
		return _turns[run * _turns_a_run() + posmod(turn, _turns_a_run())]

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

## The police car: the five lamps of its bar from the tip outward, one tenth of a second each, in two runs
## at once, the second half a round behind the first. The first has the outermost two blue while their
## neighbors are white, the second has them white while those are red, so a lamp shows its two colors by
## turns. Each fades until it comes on again in the other run. And the two in its grille, left and right by
## turns.
static func _police_car() -> VehicleLamps:
	var turns: Array[StringName] = [
		&"bar_3_red", &"bar_2_white", &"bar_4_white", &"bar_1_blue", &"bar_5_blue",
		&"bar_3_red", &"bar_2_red", &"bar_4_red", &"bar_1_white", &"bar_5_white",
	]
	var places := 5
	var runs := 2
	# The steps from a lighting of a lamp to its next, less those of its turn.
	var dark_by := floori(float(places * _FADE_STEPS) / runs) - _FADE_STEPS
	var bar := Row.new(turns, 0.1, _fading(dark_by), _FADE_STEPS, runs)
	return VehicleLamps.new([bar, Row.new([&"grille_left", &"grille_right"], 0.35)])

## The fire engine: the two lamps on each front corner of its roof, numbered as one looks at its front
## from left to right, the white inner ones one after the other and then the red outer ones, an eighth of a
## second each; the two in the middle by turns; the two over its headlights by turns; and at its back, on
## both sides at once, the red outer ones and the blue inner ones by turns.
static func _fire_engine() -> VehicleLamps:
	return VehicleLamps.new([Row.new([&"3", &"2", &"4", &"1"], 0.125, _SHORT_GLOW),
			Row.new([&"m_left", &"m_right"], 0.25), Row.new([&"front_left", &"front_right"], 0.25),
			Row.new([&"rear_red", &"rear_blue"], 0.25)])

## The lamps of the vehicle `look` is, or null for one with none.
static func of(look: EventDef.Look) -> VehicleLamps:
	match look:
		EventDef.Look.POLICE_CAR:
			return _police_car()
		EventDef.Look.FIRE_ENGINE:
			return _fire_engine()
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
