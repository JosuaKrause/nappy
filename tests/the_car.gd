class_name TheCar
extends RefCounted
## **How long and how wide a car of the crowd is seen, heading along a way**, for a suite that stands one or stands her
## beside one: the footprint the game drives it by (`VehicleFootprint`), asked by a heading. A helper, not a suite.

## From its middle to its bumper.
static func half_length(heading: Vector2) -> float:
	return footprint().half_extents(heading).x

## From its line to its side.
static func half_width(heading: Vector2) -> float:
	return footprint().half_extents(heading).y

## The least gap of a queue, middle to middle.
static func least_gap(heading: Vector2) -> float:
	return footprint().least_gap(absf(heading.y) > absf(heading.x))

static func footprint() -> VehicleFootprint:
	return VehicleFootprint.of(VehicleFootprint.CROWD_CAR)
