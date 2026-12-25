class_name InViewRule
extends StreetRule
## **Nobody stands where a parked vehicle covers him**: a candidate with somebody who stands or sits in one place is
## refused where a vehicle standing already is drawn over him, and a candidate that is a standing vehicle is refused
## where it would be drawn over somebody standing already. Whoever costs or warns himself is covered not at all, and
## somebody who is only part of the place he stands at, up to the share his box allows (`DrawnBoxes.Drawn`). Whoever
## walks is not judged.
##
## **The candidate gives way, never what stands**: a person looks for another place, and so does a vehicle drawn after
## the person, since nothing placed is moved.
##
## **A day is asked this thousands of times over some hundreds of plans, so nothing is read that no vehicle reaches**:
## a plan's vehicle and the box its people are somewhere in (`DrawnBoxes.people_reach()`) are read once for each
## version of it (`EventPlan.line_version()`), and its people's own boxes only once a vehicle reaches that box. A
## candidate with neither vehicle nor people asks nothing of the plans. Model: no node.

## Where a plan with no vehicle, or with nobody, has its box: far off every map, so it meets nothing.
const NOWHERE := Rect2(-1.0e9, -1.0e9, 0.0, 0.0)

var _map: CityMap
var _boxes: DrawnBoxes
## Plan -> what is read of it (`Read`).
var _read := {}

## What is read of one plan: its vehicle's box, the box its people are in (`NOWHERE` for none of either) and, once a
## vehicle has reached the second, their own boxes.
class Read:
	extends RefCounted
	var version: int
	var vehicle: DrawnBoxes.Drawn
	var vehicle_box := NOWHERE
	var reach := NOWHERE
	var people: Array[DrawnBoxes.Drawn] = []
	var has_read_the_people := false

## Handed the map the plans stand on and what answers their pictures' boxes.
func _init(map: CityMap, boxes: DrawnBoxes) -> void:
	_map = map
	_boxes = boxes

## Overrides StreetRule.read_ahead.
func read_ahead(plans: Array[EventPlan]) -> void:
	for plan in plans:
		_of(plan)

## Overrides StreetRule.allows.
## The candidate's vehicle against the people standing, then its own people against the vehicles that reach them,
## their boxes read only where there is one.
func allows(candidate: EventPlan, _tile: Vector2i,
		_placed: Array[EventPlan], around: Array[EventPlan]) -> bool:
	if not candidate.is_placed():
		return true
	var vehicle := _boxes.vehicle_of(candidate, _map)
	if vehicle and _hides_somebody_standing(vehicle, around):
		return false
	var reach := _boxes.people_reach(candidate, _map)
	if not reach.has_area():
		return true
	var near := _vehicles_reaching(reach, around)
	if near.is_empty():
		return true
	for person in _boxes.people_of(candidate, _map):
		for parked in near:
			if person.is_hidden_by(parked):
				return false
	return true

## Whether `vehicle` is drawn over somebody of `around`. Its loop and `_vehicles_reaching()`'s are written out, a
## reading still current taken without a call, since they run over some hundreds of plans thousands of times a day.
func _hides_somebody_standing(vehicle: DrawnBoxes.Drawn, around: Array[EventPlan]) -> bool:
	var shown := vehicle.box()
	for plan in around:
		var read: Read = _read.get(plan)
		if not read or read.version != plan.line_version():
			read = _of(plan)
		if read.reach.intersects(shown):
			for person in _people_of(plan, read):
				if person.is_hidden_by(vehicle):
					return true
	return false

## The vehicles of `around` whose box meets `reach`.
func _vehicles_reaching(reach: Rect2, around: Array[EventPlan]) -> Array[DrawnBoxes.Drawn]:
	var found: Array[DrawnBoxes.Drawn] = []
	for plan in around:
		var read: Read = _read.get(plan)
		if not read or read.version != plan.line_version():
			read = _of(plan)
		if read.vehicle_box.intersects(reach):
			found.append(read.vehicle)
	return found

## What is read of `plan` as it stands, read again once it has changed: nothing for one with no place.
func _of(plan: EventPlan) -> Read:
	var read: Read = _read.get(plan)
	if read and read.version == plan.line_version():
		return read
	read = Read.new()
	read.version = plan.line_version()
	if plan.is_placed():
		read.vehicle = _boxes.vehicle_of(plan, _map)
		if read.vehicle:
			read.vehicle_box = read.vehicle.box()
		var reach := _boxes.people_reach(plan, _map)
		if reach.has_area():
			read.reach = reach
	_read[plan] = read
	return read

## `plan`'s people's boxes, read into `read` the first time they are asked.
func _people_of(plan: EventPlan, read: Read) -> Array[DrawnBoxes.Drawn]:
	if not read.has_read_the_people:
		read.people = _boxes.people_of(plan, _map)
		read.has_read_the_people = true
	return read.people
