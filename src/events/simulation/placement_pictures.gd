class_name PlacementPictures
extends DrawnBoxes
## **The boxes of the pictures a day's placement asks about**, read off the sizes the pictures have: a standing
## vehicle's by what its picture holds where it stands (`EventVehicleLook.parked_picture_box()`), a crash by the run its cars are drawn over,
## a person who is the event's own by the size he is taken to be (`EventFootprints.box_of()`), a roadblock's guards at
## their posts, and somebody at a filled sidewalk by what his own pictures show
## (the atlas's trimmed rects). Stateless: nothing is drawn and no page is loaded.

## The share of the box of somebody who is only part of a place (a stall's seller, a restaurant's guest or waiter, a
## worker at a dig) that may lie under a vehicle: the place is what costs or warns, and it is judged by its own
## ground. Whoever costs or warns himself may not be covered at all.
const PART_OF_A_PLACE := 0.5

## How far past the box round a plan's place and body (`EventPlan.bounds()`) a picture of somebody there can reach,
## in px, above, below and to the sides: a margin over the farthest of them, a guard at his post.
const PEOPLE_PAST_THE_GROUND := 64.0

## The looks whose picture is somebody who stands or sits in one place, or has them in it: he is the event, or stands at
## the thing he sells from.
const WITH_SOMEBODY: Array[EventDef.Look] = [EventDef.Look.BUSKER, EventDef.Look.LEAF_BLOWER,
		EventDef.Look.POSTER_CREW, EventDef.Look.POSTER_CREW_SQUARE, EventDef.Look.FOOD_CART, EventDef.Look.ROBBER,
		EventDef.Look.CHARGING_DOG, EventDef.Look.PROTEST, EventDef.Look.FIREFIGHT]

## The looks with a guard posted beside their band.
const WITH_GUARDS: Array[EventDef.Look] = [EventDef.Look.ROADBLOCK, EventDef.Look.CLOSING_ROADBLOCK]

## Overrides DrawnBoxes.vehicle_of.
func vehicle_of(plan: EventPlan, map: WorldMap) -> DrawnBoxes.Drawn:
	var row := plan.row()
	var is_a_crash := row.look().picture() == EventDef.Look.CAR_ACCIDENT
	if not plan.stands_still() or (row.body().vehicles().is_empty() and not is_a_crash):
		return null
	var stance := BodyStance.of_plan(map, plan)
	if is_a_crash:
		# The run the crash shuts, sorted at its lower end: wider than its two cars, which are one picture. Nobody else
		# stands in that street.
		var run := EventFootprints.drawn_box_of(row, stance.lies_vertically())
		var covered := Rect2(stance.center() + run.position, run.size)
		return DrawnBoxes.Drawn.new(covered, covered.end.y)
	var box := Rect2()
	for vehicle in row.body().vehicles():
		var shown := EventVehicleLook.parked_picture_box(stance, VehicleKit.of(vehicle), plan.faces())
		box = shown if box.size == Vector2.ZERO else box.merge(shown)
	return DrawnBoxes.Drawn.new(Rect2(stance.center() + box.position, box.size), stance.center().y)

## Overrides DrawnBoxes.people_reach.
## The plan's ground and `PEOPLE_PAST_THE_GROUND` round it, read off the row with no picture and no stance.
func people_reach(plan: EventPlan, _map: WorldMap) -> Rect2:
	var row := plan.row()
	var look := row.look().picture()
	if not plan.stands_still() \
			or (row.body().fills_as() == &"" and look not in WITH_SOMEBODY and look not in WITH_GUARDS):
		return Rect2()
	return plan.bounds().grow(PEOPLE_PAST_THE_GROUND)

## Overrides DrawnBoxes.people_of.
func people_of(plan: EventPlan, map: WorldMap) -> Array[DrawnBoxes.Drawn]:
	var found: Array[DrawnBoxes.Drawn] = []
	var row := plan.row()
	if not plan.stands_still():
		return found
	var look := row.look().picture()
	if row.body().fills_as() != &"":
		var stance := BodyStance.of_plan(map, plan)
		for person in stance.filling_picture().people():
			found.append(DrawnBoxes.Drawn.new(_box_of_person(person, stance.center()), stance.center().y,
					PART_OF_A_PLACE))
		return found
	if look in WITH_GUARDS:
		# A guard stands at each post and sorts at his own feet.
		var stance := BodyStance.of_plan(map, plan)
		var size := EventPictures.MODELLED_FIGURE_STANDS_AS
		for side in row.look().guard_sides():
			var feet := stance.center() + EventFootprints.guard_post_offset(stance.lies_vertically(), side)
			found.append(DrawnBoxes.Drawn.new(Rect2(feet - Vector2(size.x * 0.5, size.y), size), feet.y))
		return found
	if look in WITH_SOMEBODY:
		var stance := BodyStance.of_plan(map, plan)
		var box := EventFootprints.drawn_box_of(row, stance.lies_vertically())
		found.append(DrawnBoxes.Drawn.new(Rect2(stance.center() + box.position, box.size), stance.center().y))
	return found

## The box of everything `person`'s pictures show, at a place whose ground's middle is `at`.
static func _box_of_person(person: PlacePerson, at: Vector2) -> Rect2:
	var table := AtlasTable.baked()
	var box := Rect2()
	for picture in person.pictures():
		var shown := Rect2(Vector2(table.part_at(StringName(picture))),
				Vector2(table.region_rect(StringName(picture)).size))
		box = shown if box.size == Vector2.ZERO else box.merge(shown)
	return Rect2(at - person.middle() + box.position, box.size)
