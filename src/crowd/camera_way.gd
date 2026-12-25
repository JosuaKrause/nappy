class_name CameraWay
extends RefCounted
## **A camera's own way across the city, known before it sets out**: what the crowd asks to have cars drive in its
## picture (`PanTimetable`), so that it knows nothing of the shot the camera belongs to. Every moment is counted in
## seconds from the way's beginning. This base stands at the map's corner for no time at all: an implementation
## overrides all four (`OpeningShot.way_past_the_cars()`; a check hands a straight line).

## The moment it is.
func now() -> float:
	return 0.0

## The moment from which no car is wanted in the picture.
func ends_at() -> float:
	return 0.0

## Where the middle of the picture is at a moment, in world px.
func point_at(_moment: float) -> Vector2:
	return Vector2.ZERO

## Whether the shot has room for a car that stands at `from` at the moment `since`, drives `velocity` px a second straight
## on and is wanted in the picture by `until`.
func lets_a_car_drive(_from: Vector2, _velocity: Vector2, _since: float, _until: float) -> bool:
	return true
