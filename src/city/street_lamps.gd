class_name StreetLamps
extends RefCounted
## **Whether the city's street lamps are lit and how strong their light on the ground is**, decided for all
## of them in one place. They are lit once less than `LIT_BELOW_DAYLIGHT` of the day's light is left and the
## city has power, so the last night's blackout and the whole escape have them dark *(inbox #2655 in
## silky-bison: "duing escape they're gonna be off due to the power outage"; PLAYTEST-119, "yes all lights
## should go out")*. The
## ground light is faint as a lamp comes on and grows as the day's light goes. The city hands this the day's
## light (`City.set_daylight()`), the blackout the power (`Blackout`), and whatever draws a lamp hears
## `glowing`.
##
## **A look and nothing more, the same at every lamp**: nothing reads it to decide what stands where, what a
## lamp costs her or what she sees, and nothing about her, the baby or the meter reaches it.

## **The share of the day's light left below which the lamps are lit**: half, so they come on as the
## day's clock passes its middle, with 1:45 of the 3:30 of days 1 to 5 left and 1:30 of the 3:00 from day
## 6 on (`Tuning.day_length()`) *(inbox #2655 in silky-bison: "halfway is fine")*. A day won before then
## ends with them dark.
const LIT_BELOW_DAYLIGHT := 0.5
## **How strong the ground light is as a lamp comes on**, as a share of its strength at dusk, from which it
## grows evenly as the light goes. A pick, open to overturn.
const GLOW_AT_FIRST := 0.35
## The steps the strength changes in, between nothing and full: a step is a few levels of color, too little
## to see, and nothing is told anything between two of them.
const GLOW_STEPS := 32

## Said on a change, with the strength of the ground light from 0 to 1: **0 is a lamp that is out, and
## anything above it a lit one**.
signal glowing(strength: float)
## Said when the city's power goes or comes back, for a lamp that burns by day too: the ones inside the tunnel.
signal powered(on: bool)

var _daylight := 1.0
var _powered := true
var _strength := 0.0

## How much of the day's light is left: 1.0 at dawn, 0.0 at dusk.
func use_daylight(fraction: float) -> void:
	_daylight = fraction
	_decide()

## Switches the city's power: with it off no lamp is lit, whatever the light.
func switch_power(on: bool) -> void:
	if on != _powered:
		_powered = on
		powered.emit(on)
	_decide()

## How strong the light on the ground is now, as `glowing` last said it: for a lamp stood while they are lit.
func strength() -> float:
	return _strength

func _decide() -> void:
	var strength := 0.0
	if _powered and _daylight < LIT_BELOW_DAYLIGHT:
		var gone := 1.0 - maxf(_daylight, 0.0) / LIT_BELOW_DAYLIGHT
		strength = snappedf(lerpf(GLOW_AT_FIRST, 1.0, gone), 1.0 / GLOW_STEPS)
	if strength == _strength:
		return
	_strength = strength
	glowing.emit(strength)
