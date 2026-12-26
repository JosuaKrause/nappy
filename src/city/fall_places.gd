class_name FallPlaces
extends RefCounted
## **Where a wall can fall into a street, street by street** (`WallFall`), as the houses that stand say it (`CityFronts.falls()`): a
## house settles its windows, its door and its roof only once it stands. What shuts a street with a fallen wall is handed them
## (`SealPlanner.plan_day()`). Empty where no house stands.

var _by_street: Dictionary[Vector3i, Array] = {}

## Adds a wall that can fall into the street `key` (`StreetNetwork.Segment.key()`).
func add(key: Vector3i, fall: WallFall) -> void:
	if not _by_street.has(key):
		_by_street[key] = [] as Array[WallFall]
	_by_street[key].append(fall)

## **The walls that can fall into the street `key`, in the order they are tried**: one side of the street after the other, so that
## the side with few places comes first as often as the one with many, and `pick` says which is first and where on it to begin.
func on(key: Vector3i, pick: int) -> Array[WallFall]:
	var by_side: Dictionary[WallFall.Wall, Array] = {}
	for fall: WallFall in _by_street.get(key, []):
		if not by_side.has(fall.side()):
			by_side[fall.side()] = [] as Array[WallFall]
		by_side[fall.side()].append(fall)
	var sides := by_side.keys()
	sides.sort()
	var found: Array[WallFall] = []
	for n in sides.size():
		var here: Array = by_side[sides[posmod(pick + n, sides.size())]]
		for at in here.size():
			found.append(here[posmod(pick / 2 + at, here.size())])
	return found

## The wall whose heap is `heap` (`WallFall.heap()`) and has its middle at `at`, or null: the houses on the two sides of a street may
## both have a wall that would lie at the same middle.
func whose_heap_is_at(at: Vector2, heap: StringName) -> WallFall:
	for falls: Array in _by_street.values():
		for fall: WallFall in falls:
			if fall.heap() == heap and fall.middle().is_equal_approx(at):
				return fall
	return null
