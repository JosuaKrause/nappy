class_name UpperWindows
extends RefCounted
## **The windows a dumpster's chute can hang from**, as the houses that stand show them: those of the first floor over
## the ground, but one over a way in or behind a fire escape. The standing fronts say them (`CityFronts.upper_windows()`),
## since a house settles its windows only once it stands, and the seals of a day are handed them (`SealPlanner.plan_day()`).
## Empty where no house stands, and then no chute hangs anywhere.

## How far a front's foot may lie from a line and still stand on it, in px.
const _SAME_LINE := 3.0

var _windows: Array[Vector2] = []

## Adds a window whose middle is over `foot`, a point of its front's ground line.
func add(foot: Vector2) -> void:
	_windows.append(foot)

func count() -> int:
	return _windows.size()

## The world x of every window whose front stands on the line of `at` and whose middle is within `reach` px of it along
## that line, the nearest first and the western one of two as near.
func near(at: Vector2, reach: float) -> Array[float]:
	var found: Array[float] = []
	for window in _windows:
		if absf(window.y - at.y) <= _SAME_LINE and absf(window.x - at.x) <= reach:
			found.append(window.x)
	found.sort_custom(func(a: float, b: float) -> bool:
		return a < b if is_equal_approx(absf(a - at.x), absf(b - at.x)) else absf(a - at.x) < absf(b - at.x))
	return found
