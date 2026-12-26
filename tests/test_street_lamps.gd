extends RefCounted
## **Whether the city's street lamps are lit and how strong their light is** (`StreetLamps`): from which share
## of the day's light, how the strength grows to dusk, that the power puts them out, and that it says so only
## on a change. It is handed the light and the power as the city and the blackout hand them; what hears it is a
## list this suite keeps.

## Every strength said since `_lamps()` made the switch, in order.
var _said: Array[float] = []

func run(t: TestRunner) -> void:
	_test_they_come_on_below_their_share_of_the_light(t)
	_test_the_light_grows_as_the_day_goes(t)
	_test_without_power_no_lamp_is_lit(t)
	_test_without_power_from_the_start_they_never_come_on(t)

## Every change of the power said since then.
var _power_said: Array[bool] = []

func _lamps() -> StreetLamps:
	_said.clear()
	_power_said.clear()
	var lamps := StreetLamps.new()
	lamps.glowing.connect(_note)
	lamps.powered.connect(func(on: bool) -> void: _power_said.append(on))
	return lamps

func _note(strength: float) -> void:
	_said.append(strength)

## The strength last said, 0 before anything is.
func _now() -> float:
	return 0.0 if _said.is_empty() else _said[-1]

## Dawn and the middle of the day are dark; just under the share they come on, faint; a new dawn puts them out.
func _test_they_come_on_below_their_share_of_the_light(t: TestRunner) -> void:
	var lamps := _lamps()
	lamps.use_daylight(1.0)
	lamps.use_daylight(StreetLamps.LIT_BELOW_DAYLIGHT)
	t.check(_said.is_empty(), "with the share or more of the light left no lamp comes on (%s)" % [_said])
	lamps.use_daylight(StreetLamps.LIT_BELOW_DAYLIGHT - 0.001)
	t.check(_now() > 0.0 and _now() < 0.5, "just under it they do, their light faint (%.2f)" % _now())
	lamps.use_daylight(1.0)
	t.check(_now() == 0.0, "and the next dawn puts them out (%.2f)" % _now())

## From on to dusk the strength only grows, to full, in steps too small to see; the city says the light on
## every tick of a day, and only a step is passed on.
func _test_the_light_grows_as_the_day_goes(t: TestRunner) -> void:
	var lamps := _lamps()
	var ticks := 3150
	for tick in ticks:
		lamps.use_daylight(1.0 - float(tick) / float(ticks - 1))
	t.check(_said.size() > 8 and _said.size() <= StreetLamps.GLOW_STEPS,
			"a whole day's ticks say few strengths (%d)" % _said.size())
	var grows := true
	var largest := 0.0
	for i in range(1, _said.size()):
		grows = grows and _said[i] > _said[i - 1]
		largest = maxf(largest, _said[i] - _said[i - 1])
	t.check(grows and _now() == 1.0, "each above the last, up to full at dusk (%.2f)" % _now())
	t.check(largest <= 1.5 / StreetLamps.GLOW_STEPS, "and none a jump (%.3f)" % largest)

func _test_without_power_no_lamp_is_lit(t: TestRunner) -> void:
	var lamps := _lamps()
	lamps.use_daylight(0.0)
	lamps.switch_power(false)
	t.check(_said.size() == 2 and _now() == 0.0, "the power off puts lit lamps out (%s)" % [_said])
	lamps.use_daylight(1.0)
	lamps.use_daylight(0.0)
	t.check(_said.size() == 2, "and no light brings them on without it (%s)" % [_said])
	lamps.switch_power(true)
	t.check(_now() == 1.0, "the power back lights them again (%.2f)" % _now())

## The escape's order: its city's power is off before the day's light is ever said to be gone.
func _test_without_power_from_the_start_they_never_come_on(t: TestRunner) -> void:
	var lamps := _lamps()
	lamps.switch_power(false)
	lamps.use_daylight(0.0)
	t.check(_said.is_empty(), "switched off first, the night lights nothing (%s)" % [_said])
	lamps.switch_power(false)
	t.check(_power_said == [false], "and a lamp that burns by day too hears that once (%s)" % [_power_said])
