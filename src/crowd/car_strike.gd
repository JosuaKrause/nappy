class_name CarStrike
extends RefCounted
## Where a driving car of the crowd kills: the box in front of it, from its centre forward.
##
## The box is the front half of the ground the car stands on (`VehicleFootprint.front_covers()`), so it is as long and
## as wide as the car is seen at every heading. Behind the car's centre the car is driving away from her, and a car
## slower than `Tuning.CAR_STRIKE_MIN_SPEED` kills nobody, so the answer is a pure function of the car's centre, its
## heading and its speed, and of where she stands. `Crowd._strike()` asks it for the collision and
## the day's end; it is a static function so the box can be asked about without a car on the street.

## Whether a car at `centre`, pointing along `heading` at `speed`, strikes somebody standing at `here`.
static func hits(centre: Vector2, heading: Vector2, speed: float, here: Vector2) -> bool:
	return speed >= Tuning.CAR_STRIKE_MIN_SPEED and covers(centre, heading, here, 1.0)

## Whether the box in front of a car at `centre`, pointing along `heading`, `widths` times as wide as the car, covers
## somebody standing at `here`: the strike's (`hits()`) at 1, the horn's band at `CarStrategy.HORN_WIDTHS`.
static func covers(centre: Vector2, heading: Vector2, here: Vector2, widths: float) -> bool:
	var car := VehicleFootprint.of(VehicleFootprint.CROWD_CAR)
	return car.front_covers(centre, heading, here, widths)

## **How far a car driving straight on, up or down the screen where `vertical` and across it otherwise, goes before its
## box `widths` times its width (`covers()`) first covers somebody `ahead` px in front of its centre and `across` px to
## the side of its line**, or `INF` for never: `ahead` less half the car, and nothing for somebody inside the box
## already, for somebody within the box's half width of the line and not behind its centre. The box only slides along
## the line, so this is `covers()` asked at every point of a straight way, worked out rather than asked
## (`tests/test_car_strike.gd` holds the two together). What a car's way to her is on a straight
## (`CarStrategy._way_to()`), and on the straight a turn lands it on (`CarTurn.covered_after()`).
static func straight_on_until(vertical: bool, ahead: float, across: float, widths: float) -> float:
	var car := VehicleFootprint.of(VehicleFootprint.CROWD_CAR)
	if ahead < 0.0 or absf(across) > car.half_width(vertical) * widths:
		return INF
	return maxf(0.0, ahead - car.half_length(vertical))
