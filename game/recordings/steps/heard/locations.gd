extends DayLocations
## **The day's places, with what is asked of them noted.**

const Notes := preload("res://game/recordings/steps/heard/notes.gd")


## Overrides DayLocations.record.
func record(location: Location, plan: EventPlan) -> void:
	var key := Notes.ask(5, "record", Notes.location(location) + Notes.maybe_row(plan))
	super(location, plan)
	Notes.answer(5, key, [])


## Overrides DayLocations.take_for_her_walk.
func take_for_her_walk(location: Location, plan: EventPlan) -> void:
	var key := Notes.ask(5, "take_for_her_walk", Notes.location(location) + [Notes.row(plan.row())])
	super(location, plan)
	Notes.answer(5, key, [])


## Overrides DayLocations.give_back.
func give_back(location: Location, plan: EventPlan) -> void:
	var key := Notes.ask(5, "give_back", Notes.location(location) + [Notes.row(plan.row())])
	super(location, plan)
	Notes.answer(5, key, [])


## Overrides DayLocations.assign.
func assign(section: Location, plan: EventPlan) -> void:
	var key := Notes.ask(5, "assign", Notes.location(section) + [Notes.row(plan.row())])
	super(section, plan)
	Notes.answer(5, key, [])


## Overrides DayLocations.holding.
func holding(tile: Vector2i, type: int) -> Location:
	var key := Notes.ask(5, "holding", [tile.x, tile.y, type])
	var its := super(tile, type)
	Notes.answer(5, key, [0] if its == null else [1] + Notes.location(its))
	return its


## Overrides DayLocations.sections_in.
func sections_in(view: int) -> Array[Location]:
	var key := Notes.ask(5, "sections_in", [view])
	var its := super(view)
	var said := [its.size()]
	for section in its:
		said.append_array(Notes.location(section))
	Notes.answer(5, key, said)
	return its
