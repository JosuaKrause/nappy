class_name StreetLamps
extends RefCounted
## **Whether the city's street lamps are lit**, decided for all of them in one place. They are lit once
## less than `LIT_BELOW_DAYLIGHT` of the day's light is left and the city has power, so the last night's
## blackout puts them out with the windows and the traffic lights *(PLAYTEST-119: "yes all lights should
## go out")*. The city hands it the day's light (`City.set_daylight()`), the blackout the power
## (`Blackout`), and whatever draws a lamp hears `switched`.
##
## **A look and nothing more**: nothing reads it to decide what stands where, what a lamp costs her or
## what she sees, and a lit lamp lays no light on the ground.

## **The share of the day's light left below which the lamps are lit**: half, so they come on as the
## day's clock passes its middle, with 1:45 of the 3:30 of days 1 to 5 left and 1:30 of the 3:00 from day
## 6 on (`Tuning.day_length()`). The design names no share, so this is chosen, open to overturn: a day
## walked well is over before it (`Tuning.DAY_LENGTH_SECONDS`' own note), and a later share would leave
## the lamps unseen on most days.
const LIT_BELOW_DAYLIGHT := 0.5

## Said when the lamps come on or go out, with which. Only on a change.
signal switched(lit: bool)

var _daylight := 1.0
var _powered := true
var _lit := false

## How much of the day's light is left: 1.0 at dawn, 0.0 at dusk.
func use_daylight(fraction: float) -> void:
	_daylight = fraction
	_decide()

## Switches the city's power: with it off no lamp is lit, whatever the light.
func switch_power(on: bool) -> void:
	_powered = on
	_decide()

func _decide() -> void:
	var lit := _powered and _daylight < LIT_BELOW_DAYLIGHT
	if lit == _lit:
		return
	_lit = lit
	switched.emit(lit)
