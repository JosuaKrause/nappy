extends RefCounted
## **Whether the city's street lamps are lit** (`StreetLamps`): from which share of the day's light, that
## the power puts them out, and that it says so only on a change. It is handed the light and the power as
## the city and the blackout hand them; what hears it is a list this suite keeps.

## Every change said since `_lamps()` made the switch, in order.
var _said: Array[bool] = []

func run(t: TestRunner) -> void:
	_test_they_come_on_below_their_share_of_the_light(t)
	_test_it_says_only_a_change(t)
	_test_without_power_no_lamp_is_lit(t)

func _lamps() -> StreetLamps:
	_said.clear()
	var lamps := StreetLamps.new()
	lamps.switched.connect(_note)
	return lamps

func _note(lit: bool) -> void:
	_said.append(lit)

## Dawn and the middle of the day are dark; just under the share they come on; a new dawn puts them out.
func _test_they_come_on_below_their_share_of_the_light(t: TestRunner) -> void:
	var lamps := _lamps()
	lamps.use_daylight(1.0)
	lamps.use_daylight(StreetLamps.LIT_BELOW_DAYLIGHT)
	t.check(_said.is_empty(), "with the share or more of the light left no lamp comes on (%s)" % [_said])
	lamps.use_daylight(StreetLamps.LIT_BELOW_DAYLIGHT - 0.001)
	t.check(_said == [true], "just under it they do (%s)" % [_said])
	lamps.use_daylight(0.0)
	lamps.use_daylight(1.0)
	t.check(_said == [true, false], "and the next dawn puts them out (%s)" % [_said])

## The city says the light on every tick, so only a change is passed on.
func _test_it_says_only_a_change(t: TestRunner) -> void:
	var lamps := _lamps()
	for step in 100:
		lamps.use_daylight(1.0 - step / 99.0)
	t.check(_said == [true], "a whole day's light says on once (%s)" % [_said])

func _test_without_power_no_lamp_is_lit(t: TestRunner) -> void:
	var lamps := _lamps()
	lamps.use_daylight(0.0)
	lamps.switch_power(false)
	t.check(_said == [true, false], "the power off puts lit lamps out (%s)" % [_said])
	lamps.use_daylight(1.0)
	lamps.use_daylight(0.0)
	t.check(_said.size() == 2, "and no light brings them on without it (%s)" % [_said])
	lamps.switch_power(true)
	t.check(_said == [true, false, true], "the power back lights them again (%s)" % [_said])
