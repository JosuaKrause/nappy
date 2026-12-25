class_name InViewRule
extends StreetRule
## **Nobody stands where a parked vehicle covers him**: a candidate with somebody who stands or sits in one place is
## refused where a vehicle standing already is drawn over him, and a candidate that is a standing vehicle is refused
## where it would be drawn over somebody standing already. Whoever has to be seen is covered not at all, and somebody
## who is only part of the place he stands at, up to the share his box allows (`DrawnBoxes.Drawn`). Whoever walks is
## not judged.
##
## **The candidate gives way, never what stands**: a person looks for another place, and so does a vehicle drawn after
## the person, since nothing placed is moved.
##
## A plan's boxes are read once for each version of it (`EventPlan.line_version()`). Model: no node.

var _map: CityMap
var _boxes: DrawnBoxes
## Plan -> `[version, vehicle, people]`, as last read.
var _read := {}

## The pictures' boxes of the list announced, gathered on the first ask among it: a day's list is some hundreds of
## plans, asked thousands of times, and only its vehicles and its people matter here.
var _announced_vehicles: Array[DrawnBoxes.Drawn] = []
var _announced_people: Array[DrawnBoxes.Drawn] = []
var _is_gathered := false

## Handed the map the plans stand on and what answers their pictures' boxes.
func _init(map: CityMap, boxes: DrawnBoxes) -> void:
	_map = map
	_boxes = boxes

## Overrides StreetRule._read_afresh.
func _read_afresh() -> void:
	_is_gathered = false

## Overrides StreetRule.read_ahead.
func read_ahead(plans: Array[EventPlan]) -> void:
	for plan in plans:
		if plan.is_placed():
			_of(plan)

## Overrides StreetRule.allows.
func allows(candidate: EventPlan, _tile: Vector2i,
		_placed: Array[EventPlan], around: Array[EventPlan]) -> bool:
	if not candidate.is_placed():
		return true
	var vehicle := _boxes.vehicle_of(candidate, _map)
	var people := _boxes.people_of(candidate, _map)
	if vehicle == null and people.is_empty():
		return true
	var vehicles: Array[DrawnBoxes.Drawn] = []
	var standing: Array[DrawnBoxes.Drawn] = []
	if is_announced(around):
		if not _is_gathered:
			_announced_vehicles.clear()
			_announced_people.clear()
			_gather(around, _announced_vehicles, _announced_people)
			_is_gathered = true
		vehicles = _announced_vehicles
		standing = _announced_people
	else:
		_gather(around, vehicles, standing)
	# A plan is a vehicle's or a person's and never both, so a candidate the list already holds hides nothing of itself.
	if vehicle != null:
		for person in standing:
			if person.is_hidden_by(vehicle):
				return false
	for person in people:
		for other in vehicles:
			if person.is_hidden_by(other):
				return false
	return true

## Adds to `vehicles` and `people` the boxes of every placed plan of `plans`.
func _gather(plans: Array[EventPlan], vehicles: Array[DrawnBoxes.Drawn], people: Array[DrawnBoxes.Drawn]) -> void:
	for plan in plans:
		if not plan.is_placed():
			continue
		var kept := _of(plan)
		var vehicle: DrawnBoxes.Drawn = kept[1]
		if vehicle != null:
			vehicles.append(vehicle)
		var standing: Array[DrawnBoxes.Drawn] = kept[2]
		people.append_array(standing)

## The boxes of `plan`, read again only where it has moved.
func _of(plan: EventPlan) -> Array:
	var kept: Array = _read.get(plan, [])
	if kept.is_empty() or int(kept[0]) != plan.line_version():
		kept = [plan.line_version(), _boxes.vehicle_of(plan, _map), _boxes.people_of(plan, _map)]
		_read[plan] = kept
	return kept
