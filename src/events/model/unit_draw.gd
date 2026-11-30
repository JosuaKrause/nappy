class_name UnitDraw
extends RefCounted
## **The day's units drawn one at a time, each after every touching unit of lower rank**
## (`PlacementUnit`, `DayUnits`): what makes a unit's draw the same whatever order the units are
## asked for in, and so whatever her path. *(The player, to the proposal of drawing a whole street
## at once, seeded by the day and the street, so a street holds the same events whatever her path:
## "agree on all design review points. let's do it", inbox #1268 in olive-ferret.)*
##
## A unit's draw reads four things, and nothing else: the map and the day as the dawn left them
## (through the judge it draws with), the dawn's plans (`dawn`, a list copied when the dawn made
## the draw), its own stream and rank, and the plans drawn by the units touching it. Before a unit
## draws, every undrawn touching unit of lower rank draws first, each after its own, so when it
## draws, the touching units drawn are exactly those of lower rank, whichever she came near first;
## by induction over the ranks, every unit's draw is a function of the dawn and the seed alone,
## which is what drawing every unit at dawn in rank order gives.
##
## **A draw reads a beat her walk laid in its unit or a touching one, and no other plan her walk
## sites.** A beat (day 3's fire, a poster crew, day 11's mast on her route, and day 6's man
## shouting and day 7's van a mark rigs just ahead of her; `WalkSiting`) takes a location on her
## way, of the nearest unit that has not drawn where the beat's siting offers one, and the location
## holds it (`Location.take_for_her_walk()`): the unit's room starts without the location, and it
## and the units touching it are judged among the beat, drawn or not (`PlacementUnit.beats()`).
## *(The player: "repeating
## the day has the exact same preconditions. if the player does something differently different
## things might happen. if the player were to do exactly the same everything would behave exactly
## the same. beats are marbles, yes"; inbox #1521 in breezy-magpie.)* So a unit a beat stands in or
## beside draws by her path, on purpose; a unit touching one whose draw that changed can differ with
## it, since a unit is judged among the draws of the touching units drawn before it; and every
## other unit draws by the dawn and the seed alone. A row
## of one unit reaches another's ground only where the two touch, so no other draw needs the beat.
## A plan the dawn or a unit left with no place is otherwise kept out of what a draw is judged
## among: the dawn's plans are copied without the ones that had no place, and a touching unit's row
## handed to her walk (`EventDef.is_handed_to_her_walk()`) is passed over, since where her walk puts
## it is a beat of the unit it lands in.
##
## Drawing one unit: one bag, the one the walk's bags answer for the unit (`UnitBags`): on a day a
## fresh bag of the fill of the unit's view (the most permissive of its locations',
## `PlacementUnit.view()`) and kind of ground (`UnitFills`), on the unit's stream (`ViewBag`), so
## what a far unit drew changes nothing here; the marbles drawn from it and laid out in the unit
## (`MarbleDraw.draw()`), a marble drawn before it has a place.
##
## **A unit's draw may be made over several ticks** (`step_towards()`, which `EventsAhead` takes
## for a unit beyond the stream radius, a fixed number of candidate tiles of work a tick, never a time, so
## which units have drawn at a tick is the same on every machine): the draw reads what it is judged
## among when it begins, and places what drawing the unit then would have. **Nothing is laid in or
## beside a unit whose draw is under way**: a beat her walk would lay in it or in a unit touching it
## finishes the draw first (`is_drawing_in_or_beside()`, `WalkSiting`), as the mast and the dusk fire
## do, and is then judged among everything, the draw's rows too; any other way of drawing the unit
## while its draw is under way finishes that draw instead of beginning another. At most one draw is
## under way, and a draw starts only once every touching unit of lower rank has drawn, as it does
## whole.
##
## **A walk that is drawn whole before she sets off** (`DaySpec.draws_before_she_sets_off()`) draws
## every unit at once instead (`draw_in_their_order()`), in the order the day's units are in, each
## judged among the dawn's plans and everything drawn before it: the order is total and the same on
## every plan of the same seed, so no rank is asked and no touching unit is pulled first. Model: no
## node.

var _units: DayUnits
var _drawing: MarbleDraw
var _bags: UnitBags
var _dawn: Array[EventPlan] = []
## The draw under way over several ticks (`step_towards()`), and the unit it draws. At most one.
var _job: DrawJob = null
var _job_unit: PlacementUnit = null

## `units` the day's units; `drawing` draws one unit (`MarbleDraw`); `bags` what answers a
## unit's bag (`UnitBags`: on a day, `UnitFills`); `dawn` the plans the dawn placed, copied, a
## plan it left with no place left out (the class comment says why).
func _init(units: DayUnits, drawing: MarbleDraw, bags: UnitBags,
		dawn: Array[EventPlan]) -> void:
	_units = units
	_drawing = drawing
	_bags = bags
	for plan in dawn:
		if plan.is_placed():
			_dawn.append(plan)

## The day's units the draw draws.
func units() -> DayUnits:
	return _units

## **The unit that may draw now on the way to drawing `unit`**: `unit` itself where no undrawn
## unit touching it has a lower rank, else the same question asked of the lowest-ranked such unit.
## Null where `unit` is drawn. Each step lowers the rank, so it ends, on a unit every touching unit
## of lower rank of which is drawn: the one condition a draw has.
func _next_towards(unit: PlacementUnit) -> PlacementUnit:
	if unit.is_drawn():
		return null
	var at := unit
	var lower := _lowest_waited_for(at)
	while lower != null:
		at = lower
		lower = _lowest_waited_for(at)
	return at

## **Draws one unit, the one `_next_towards(unit)` names**, and answers what it placed, in the
## order drawn, a row handed to her walk among them unplaced. Empty where `unit` is drawn.
func _draw_one_towards(unit: PlacementUnit) -> Array[EventPlan]:
	var next := _next_towards(unit)
	if next == null:
		var none: Array[EventPlan] = []
		return none
	return _draw_alone(next)

## **Draws `unit` now**, after every unit it waits for: `_draw_one_towards()` until `unit` is drawn.
## Answers everything placed, in the order drawn.
func draw(unit: PlacementUnit) -> Array[EventPlan]:
	var placed: Array[EventPlan] = []
	while not unit.is_drawn():
		placed.append_array(_draw_one_towards(unit))
	return placed

## The lowest-ranked undrawn unit touching `unit` that draws before it, or null where none does.
func _lowest_waited_for(unit: PlacementUnit) -> PlacementUnit:
	for other in _units.touching(unit):
		if not other.is_drawn() and other.draws_before(unit):
			return other
	return null

## **Has the rows' ground worked out now** (`MarbleDraw.prepare()`), at the walk's start rather than
## in the draw of the first unit that asks for each row.
func prepare() -> void:
	_drawing.prepare()

## **Takes a draw that is made over several ticks one step further**: starts the draw of the unit
## `_next_towards(unit)` names where none is under way (at most one is, and `unit` is ignored while
## it is, and may be null then), and does `tiles` candidate tiles of its work (`DrawJob.step()`), at least
## one. Answers what the draw placed, in the order drawn, once it is done, and nothing before:
## `is_drawing()` says which. **A draw read what it is judged among when it began**
## (`_among_for()`), so what it places is what `_draw_one_towards()` placing the unit then would
## have placed; no beat is laid in or beside the unit meanwhile (`is_drawing_in_or_beside()`), and
## every other way of drawing the unit finishes it first (`_draw_alone()`).
func step_towards(unit: PlacementUnit, tiles: int) -> Array[EventPlan]:
	if _job == null:
		var next := _next_towards(unit) if unit != null else null
		if next == null:
			var none: Array[EventPlan] = []
			return none
		_job_unit = next
		_job = _drawing.begin(next, _bags.bag_for(next), _among_for(next))
	if not _job.step(tiles):
		var under_way: Array[EventPlan] = []
		return under_way
	return _end_the_job()

## Whether a draw is under way over several ticks (`step_towards()`).
func is_drawing() -> bool:
	return _job != null

## **Whether a draw is under way in the unit holding `location` or in a unit touching it**: the
## ground a draw reads, which a beat laid there now would not be among and the draw's rows would
## not be judged against. A beat that would stand there finishes the draw first
## (`finish_the_draw_under_way()`).
func is_drawing_in_or_beside(location: Location) -> bool:
	if _job_unit == null:
		return false
	if _job_unit.locations().has(location):
		return true
	for other in _units.touching(_job_unit):
		if other.locations().has(location):
			return true
	return false

## **Finishes the draw under way at once** and answers what it placed, in the order drawn; empty
## where none is.
func finish_the_draw_under_way() -> Array[EventPlan]:
	if _job == null:
		var none: Array[EventPlan] = []
		return none
	_job.finish()
	return _end_the_job()

## Records what the finished job placed and lets go of it.
func _end_the_job() -> Array[EventPlan]:
	var placed := _job.placed()
	var unit := _job_unit
	_job = null
	_job_unit = null
	unit.record_draw(placed)
	return placed

## **Draws every undrawn unit now, in the order the day's units are in** (`DayUnits.all()`), each
## judged among the dawn's plans and everything every unit before it in that order drew, a row
## handed to her walk passed over: the draw of a walk that is drawn whole before she sets off
## (`DaySpec.draws_before_she_sets_off()`). The order is total and the same on every plan of the
## same seed, so no rank is asked and no touching unit is pulled first, and a draw may be judged
## among every draw before it however far off, which a route that leaves its street needs
## (`DawnDraw`). Answers everything placed, in the order drawn.
func draw_in_their_order() -> Array[EventPlan]:
	var placed: Array[EventPlan] = []
	var before: Array[EventPlan] = _dawn.duplicate()
	for unit in _units.all():
		if not unit.is_drawn():
			placed.append_array(_draw_among(unit, before))
		for plan in unit.drawn():
			if not plan.is_handed_to_her_walk():
				before.append(plan)
	return placed

## Draws `unit`, every touching unit of lower rank drawn already: judged among the dawn's plans, the
## beats her walk laid in it and in every unit touching it, drawn or not, and what the touching
## units drew, a row one of them handed to her walk passed over, which stands where her walk laid it
## as a beat of the unit it landed in.
func _draw_alone(unit: PlacementUnit) -> Array[EventPlan]:
	if _job != null and _job_unit == unit:
		return finish_the_draw_under_way()
	return _draw_among(unit, _among_for(unit))

## **What `unit`'s draw is judged among, as the plans stand now**: the dawn's, the beats laid in it
## and in every unit touching it, and what each touching unit drawn placed, a row handed to her
## walk passed over. A new list, so the draw may keep it.
func _among_for(unit: PlacementUnit) -> Array[EventPlan]:
	var among: Array[EventPlan] = _dawn.duplicate()
	among.append_array(unit.beats())
	for other in _units.touching(unit):
		among.append_array(other.beats())
		if not other.is_drawn():
			continue
		for plan in other.drawn():
			if not plan.is_handed_to_her_walk():
				among.append(plan)
	return among

## Draws `unit` among `among`, from the bag the walk's bags answer for it, and records what it
## placed.
func _draw_among(unit: PlacementUnit, among: Array[EventPlan]) -> Array[EventPlan]:
	var placed := _drawing.draw(unit, _bags.bag_for(unit), among)
	unit.record_draw(placed)
	return placed
