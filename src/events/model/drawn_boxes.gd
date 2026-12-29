class_name DrawnBoxes
extends RefCounted
## **What the day's placement asks about the pictures on the screen**: the box a standing vehicle's picture covers, and
## the boxes of the people who stand or sit in one place in a plan's picture, each in world px where the plan stands.
## The sizes are the pictures' own, which the model does not read, so the game hands the placement an implementation
## that does (`PlacementPictures`); a test hands it the boxes it means. This one knows of no picture.

## A box on the screen and how far down it its picture is drawn from: what stands further down the screen is drawn over
## what stands further up (the draw order is each node's own place).
class Drawn:
	extends RefCounted
	var _box: Rect2
	var _sorts_at: float
	var _may_be_covered: float

	## Handed its box, the place down the screen it is drawn at, and the share of the box that may lie under a vehicle.
	func _init(box: Rect2, sorts_at: float, may_be_covered := 0.0) -> void:
		_box = box
		_sorts_at = sorts_at
		_may_be_covered = may_be_covered

	func box() -> Rect2:
		return _box

	func sorts_at() -> float:
		return _sorts_at

	## **Whether `vehicle`'s picture hides more of this one than it may**: it is drawn after it, and lies over more of
	## its box than `may_be_covered` of it.
	func is_hidden_by(vehicle: Drawn) -> bool:
		if vehicle._sorts_at <= _sorts_at or not _box.intersects(vehicle._box):
			return false
		return _box.intersection(vehicle._box).get_area() > _box.get_area() * _may_be_covered

## The box the picture of `plan` covers where it is a vehicle standing still, null for every other plan.
func vehicle_of(_plan: EventPlan, _map: WorldMap) -> Drawn:
	return null

## **A box that holds every box `people_of()` would answer for `plan`**, with no area for a plan with nobody: what a
## judge asks first, so it reads a plan's people only where a vehicle reaches them. A reader whose `people_of()` costs
## answers this without it (`PlacementPictures`); this one reads them all.
func people_reach(plan: EventPlan, map: WorldMap) -> Rect2:
	var reach := Rect2()
	for person in people_of(plan, map):
		reach = person.box() if not reach.has_area() else reach.merge(person.box())
	return reach

## The boxes of the people who stand or sit in one place in `plan`'s picture, none for a plan with nobody.
func people_of(_plan: EventPlan, _map: WorldMap) -> Array[Drawn]:
	return []
