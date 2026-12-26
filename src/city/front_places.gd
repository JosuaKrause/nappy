class_name FrontPlaces
extends RefCounted
## **Places along the fronts of the houses that stand**, each by the point of its front's ground line below its middle:
## the windows a dumpster's chute can hang from (`CityFronts.upper_windows()`), or the doors people go in by
## (`CityFronts.house_doors()`). A house settles its windows and its door only once it stands, so its front says them, and
## the seals of a day are handed them (`SealPlanner.plan_day()`). Empty where no house stands.

## How far a front's foot may lie from a line and still stand on it, in px.
const _SAME_LINE := 3.0

var _feet: Array[Vector2] = []

## Adds a place whose middle is over `foot`, a point of its front's ground line.
func add(foot: Vector2) -> void:
	_feet.append(foot)

## The world x of every place whose front stands on the line of `at` and whose middle is within `reach` px of it along
## that line, the nearest first and the western one of two as near.
func near(at: Vector2, reach: float) -> Array[float]:
	var found: Array[float] = []
	for foot in _feet:
		if absf(foot.y - at.y) <= _SAME_LINE and absf(foot.x - at.x) <= reach:
			found.append(foot.x)
	found.sort_custom(func(a: float, b: float) -> bool:
		return a < b if is_equal_approx(absf(a - at.x), absf(b - at.x)) else absf(a - at.x) < absf(b - at.x))
	return found
