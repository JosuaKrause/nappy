extends RefCounted
## `InViewRule`, on a fake of the pictures' boxes (`DrawnBoxes`): the boxes are the ones each case names, on plans of
## rows the rule never reads anything of. Nobody who has to be seen under a vehicle drawn after him, whichever of the
## two is the candidate; a share for somebody who is only part of a place; and nothing asked of a candidate with
## neither a vehicle's picture nor anybody in it.

## Boxes by plan, as each case hands them.
class _Boxes extends DrawnBoxes:
	var vehicles: Dictionary[EventPlan, DrawnBoxes.Drawn] = {}
	var people: Dictionary[EventPlan, DrawnBoxes.Drawn] = {}

	## Overrides DrawnBoxes.vehicle_of.
	func vehicle_of(plan: EventPlan, _map: WorldMap) -> DrawnBoxes.Drawn:
		return vehicles.get(plan)

	## Overrides DrawnBoxes.people_of.
	func people_of(plan: EventPlan, _map: WorldMap) -> Array[DrawnBoxes.Drawn]:
		var found: Array[DrawnBoxes.Drawn] = []
		if people.has(plan):
			found.append(people[plan])
		return found

var _map := CityMap.new(Lattices.game())
## Whether any case was answered otherwise among an announced list than asked cold.
var _disagreed := false

func run(t: TestRunner) -> void:
	# A man 20 by 40 on his feet at y 100, and a van's picture from y 90 down, drawn from y 130.
	var man := DrawnBoxes.Drawn.new(Rect2(90, 60, 20, 40), 100.0)
	var van := DrawnBoxes.Drawn.new(Rect2(70, 90, 60, 60), 130.0)
	t.check(not _allows(man, null, null, van), "a man is not put down where a vehicle standing below him covers him")
	t.check(not _allows(null, van, man, null), "nor a vehicle where it would cover a man standing already")
	var behind := DrawnBoxes.Drawn.new(Rect2(70, 90, 60, 60), 80.0)
	t.check(_allows(man, null, null, behind), "one drawn before him, further up the screen, covers nothing of him")
	var clear := DrawnBoxes.Drawn.new(Rect2(70, 101, 60, 60), 130.0)
	t.check(_allows(man, null, null, clear), "nor does one whose picture stops short of his")
	# The van covers 10 of his 40 px of height, a quarter of him.
	var part := DrawnBoxes.Drawn.new(Rect2(90, 60, 20, 40), 100.0, 0.5)
	t.check(_allows(part, null, null, van), "somebody who is part of a place may be covered up to his share")
	var much := DrawnBoxes.Drawn.new(Rect2(70, 70, 60, 80), 130.0)
	t.check(not _allows(part, null, null, much), "and no further")
	t.check(_allows(null, null, man, van), "a candidate with nobody in it and no vehicle is not judged")
	t.check(not _disagreed, "every case is answered the same whether or not the rule was told the list")

## Whether the rule lets a candidate with `person` and `vehicle` in it stand beside a plan with `standing_person` and
## `standing_vehicle` in it.
func _allows(person: DrawnBoxes.Drawn, vehicle: DrawnBoxes.Drawn, standing_person: DrawnBoxes.Drawn,
		standing_vehicle: DrawnBoxes.Drawn) -> bool:
	var row := Shipped.rows().by_id("busker")
	var candidate := EventPlan.new(row, Vector2(100, 100))
	var other := EventPlan.new(row, Vector2(100, 160))
	var boxes := _Boxes.new()
	if person != null:
		boxes.people[candidate] = person
	if vehicle != null:
		boxes.vehicles[candidate] = vehicle
	if standing_person != null:
		boxes.people[other] = standing_person
	if standing_vehicle != null:
		boxes.vehicles[other] = standing_vehicle
	var around: Array[EventPlan] = [other]
	var rule := InViewRule.new(_map, boxes)
	var asked_cold := rule.allows(candidate, Vector2i.ZERO, around, around)
	rule.reads_among(around)
	var asked_among := rule.allows(candidate, Vector2i.ZERO, around, around)
	if asked_cold != asked_among:
		_disagreed = true
	return asked_among
