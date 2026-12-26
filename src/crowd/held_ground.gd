class_name HeldGround
extends RefCounted
## The ground a hold keeps the crowd's cars off (`CarEntryHold`): an area of the city, in world
## pixels, and every place a car could drive to it from within so many px of road.
##
## **How far a car is from the area is measured along the streets**, as far across as it is and then
## as far up or down, since a street runs one way or the other and a car has no shorter way. Measured
## as the area grown by the drive on every side, the ground would take in the far corners as well, half
## as much ground again as the shot begins, whose cars cannot arrive in time: on day 1's opening shot
## (`OpeningShot`) that is the street the view travels, a block or two aside from her home, emptied of
## its cars before the view comes to it. A turn is no shorter either: its arc cuts the corner, and a
## car takes it at `Tuning.CAR_TURN_SPEED`, slower than it saves.

var _area: Rect2
var _drive: float

## `area`, and the places within `drive` px of road from it.
func _init(area: Rect2, drive := 0.0) -> void:
	_area = area
	_drive = drive

## Whether a car standing at `at` is on it.
func covers(at: Vector2) -> bool:
	var across := maxf(maxf(_area.position.x - at.x, at.x - _area.end.x), 0.0)
	var along := maxf(maxf(_area.position.y - at.y, at.y - _area.end.y), 0.0)
	return across + along <= _drive
