class_name CarStrike
extends RefCounted
## Where a driving car kills: the box in front of it, from its centre forward.
##
## The rectangle is `Tuning.CAR_STRIKE_HALF_LENGTH` long and `CAR_STRIKE_HALF_WIDTH` either side of
## its axis. Behind the car's centre the car is driving away from her, and a car slower than
## `CAR_STRIKE_MIN_SPEED` kills nobody, so the answer is a pure function of the car's centre, its
## heading and its speed, and of where she stands. `Crowd._strike()` asks it for the collision and
## the day's end; it is a static function so the box can be asked about without a car on the street.

## **How far either side of a car's line its horn's band reaches**, twice the strike's half width: the box a car sounds
## its horn by (`CarStrategy.sounds_its_horn_at()`), the strike's own length in front of its centre and this wide, so
## somebody about to step into its path hears it before she is in it.
const HORN_HALF_WIDTH := Tuning.CAR_STRIKE_HALF_WIDTH * 2.0

## Whether a car at `centre`, pointing along `heading` at `speed`, strikes somebody standing at `here`.
static func hits(centre: Vector2, heading: Vector2, speed: float, here: Vector2) -> bool:
	if speed < Tuning.CAR_STRIKE_MIN_SPEED:
		return false
	return covers(centre, heading, here, Tuning.CAR_STRIKE_HALF_WIDTH)

## Whether the box in front of a car at `centre`, pointing along `heading`, `half_width` either side of its line,
## covers somebody standing at `here`: the strike's (`hits()`) at `Tuning.CAR_STRIKE_HALF_WIDTH`, the horn's band at
## `HORN_HALF_WIDTH`.
static func covers(centre: Vector2, heading: Vector2, here: Vector2, half_width: float) -> bool:
	var offset := here - centre
	# Only from the car's centre forward: behind it the car is driving away from her.
	var along := offset.dot(heading)
	if along < 0.0 or along > Tuning.CAR_STRIKE_HALF_LENGTH:
		return false
	return absf(offset.dot(Vector2(-heading.y, heading.x))) <= half_width

## **How far a car driving straight on goes before its box `half_width` either side of its line (`covers()`) first
## covers somebody `ahead` px in front of its centre and `across` px to the side of its line**, or `INF` for never:
## `ahead - CAR_STRIKE_HALF_LENGTH`, and nothing for somebody inside the box already, for somebody within `half_width`
## of the line and not behind its centre. The box only slides along the line, so this is `covers()` asked at every
## point of a straight way, worked out rather than asked (`tests/test_car_strike.gd` holds the two together). What a
## car's way to her is on a straight (`CarStrategy._way_to()`), and on the straight a turn lands it on
## (`CarTurn.covered_after()`).
static func straight_on_until(ahead: float, across: float, half_width: float) -> float:
	if ahead < 0.0 or absf(across) > half_width:
		return INF
	return maxf(0.0, ahead - Tuning.CAR_STRIKE_HALF_LENGTH)
