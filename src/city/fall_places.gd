class_name FallPlaces
extends RefCounted
## **Where a wall can fall into a street, street by street** (`WallFall`), as the houses that stand say it (`CityFronts.falls()`): a
## house settles its windows, its door and its roof only once it stands. What shuts a street with a fallen wall is handed them
## (`SealPlanner.plan_day()`), and says here which of them it let fall (`let_fall()`), so that the house can be shown without it. One is
## made for each dawn. Empty where no house stands.

var _by_street: Dictionary[Vector3i, Array] = {}
var _fallen: Array[WallFall] = []

## Adds a wall that can fall into the street `key` (`StreetNetwork.Segment.key()`).
func add(key: Vector3i, fall: WallFall) -> void:
	if not _by_street.has(key):
		_by_street[key] = [] as Array[WallFall]
	_by_street[key].append(fall)

## **The walls that can fall into the street `key`, in the order they are tried**: one side of the street after the other, so that
## the side with few places comes first as often as the one with many, and `pick` says which is first and where on it to begin. None of
## a house that lost a wall today: it shows one gap, so no house loses two in one day.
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
			var fall: WallFall = here[posmod(pick / 2 + at, here.size())]
			if not _has_lost_a_wall(fall.lot_of_the_house()):
				found.append(fall)
	return found

## Lets `fall`, one of its own, fall today: its house stands without that wall from here on and offers no other (`on()`).
func let_fall(fall: WallFall) -> void:
	_fallen.append(fall)

## The walls that lie in the streets today, in the order they fell.
func fallen() -> Array[WallFall]:
	return _fallen

func _has_lost_a_wall(lot: Rect2i) -> bool:
	return _fallen.any(func(fall: WallFall) -> bool: return fall.lot_of_the_house() == lot)
