class_name PasserBy
extends RefCounted
## **A passer-by the crowd gave up to the man who took them**: where they stood and the coat they
## wore, what the event draws held in the walker's place (`PassersBy.take()`). A value, made once by
## the crowd and never changed.

var _place := Vector2.ZERO
var _coat := Color.WHITE

## The passer-by who stood at `place` in `coat`.
static func standing_at(place: Vector2, coat: Color) -> PasserBy:
	var made := PasserBy.new()
	made._place = place
	made._coat = coat
	return made

## Where they stood when they were taken.
func place() -> Vector2:
	return _place

## The color of their coat.
func coat() -> Color:
	return _coat
