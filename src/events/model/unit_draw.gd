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
## **A walk that is drawn whole before she sets off** (`DaySpec.draws_before_she_sets_off()`) draws
## every unit at once instead (`draw_in_their_order()`), in the order the day's units are in, each
## judged among the dawn's plans and everything drawn before it: the order is total and the same on
## every plan of the same seed, so no rank is asked and no touching unit is pulled first.
##
## **A draw may be worked out ahead of its turn and kept** (`work_ahead_towards()`): the unit's
## `MarbleDrawJob`, stepped over earlier ticks, written nowhere, so the unit stays undrawn to all
## else. Units are still taken exactly when they were (`draw_one_towards()`, `draw()`): the clock
## decides only whether a draw was ready, never what it is or when it counts. **A kept draw is used
## only where its unit would read exactly what the draw read** (`MarbleDrawJob.was_begun_among()`: the
## plans it is judged among, each as it stood, and the unit's open locations): a beat laid in the
## unit or beside it, above all, makes the draw stale, and the unit draws afresh, with a fresh bag.
## A unit is worked on only after every touching unit of lower rank has drawn or been worked out,
## and reads those units' kept rows (`_among_of()`), the very plans they will record. One draw is
## worked on at a time.
##
## **A kept draw is read again cheaply** (`read_one_again()`): what a draw reads of the locations
## moves only where a beat her walk is laid or given back or a plan is assigned
## (`DayLocations.standing_writes()`), a draw's own recording leaving the rows a kept draw read
## as they were, so one number says whether any of it moved since a kept draw was last known to read
## what its unit reads. The list is read in full only where that number moved or a kept draw the unit
## read was dropped or redrawn (that erases the stamps of the units touching it, `_distrust_neighbours()`).
## A change neither finds is found at the draw's turn (`_draw_alone()`), which reads the list in
## full: the number only decides how soon a stale draw is worked out again, never whether it is
## used. No in-place change of a plan (`EventPlan.line_version()`) is known to happen during a walk
## without a counted write of a location (`WalkSiting` moves a beat between a counted give-back and
## a counted take), so the turn's full read is the only net for one. Model: no node.

var _units: DayUnits
var _drawing: MarbleDraw
var _bags: UnitBags
## What the day's locations count their standing writes in.
var _locations: DayLocations
var _dawn: Array[EventPlan] = []
## Unit name -> its draw worked out ahead or under way, not recorded.
var _kept := {}
## The unit whose draw is under way, or null: one at a time.
var _working: PlacementUnit = null
## Where `read_one_again()` is among the kept draws.
var _read_at := 0
## Unit name -> the day's standing writes when its kept draw was last known to read what its unit
## reads (`_still_reads()`).
var _stamps := {}
## Unit names whose draw, worked out or under way, was dropped for reading something else (`_drop()`)
## and not begun again, so a turn that finds none says why (`readiness()`).
var _dropped := {}

## `units` the day's units; `drawing` draws one unit (`MarbleDraw`); `bags` what answers a
## unit's bag (`UnitBags`: on a day, `UnitFills`); `dawn` the plans the dawn placed, copied, a
## plan it left with no place left out (the class comment says why); `locations` the day's, whose
## standing writes tell a kept draw it may still be good.
func _init(units: DayUnits, drawing: MarbleDraw, bags: UnitBags,
		dawn: Array[EventPlan], locations: DayLocations) -> void:
	_units = units
	_drawing = drawing
	_bags = bags
	_locations = locations
	for plan in dawn:
		if plan.is_placed():
			_dawn.append(plan)

## **How far beyond the stream radius a unit of the day's locations draws** (a street, a
## junction box, an alley, a park or a square; `UnitDraw`): the longer of the lattice's two periods
## (`StreetLattice.longest_period_px()`), 624px. A
## unit is wanted once any part of it is within `Tuning.EVENT_STREAM_RADIUS` plus this of her, and drawn a
## unit a tick (`EventsAhead.draw_what_comes_near()`), so a draw is paid for well before the
## streaming looks there. It is also how far round its place a placement made from her walk
## draws the units first (`EventsAhead.draw_the_ground_round()`; round every eighth tile of the way
## from home too, for a place the resistance sends her to beyond the ground already drawn round
## her, `WayConfirmation`): wider than the widest reach a placement rule asks (a lethal field of
## 270px), so no unit drawn later can conflict with what was sited there.
## The same distance is how far beyond that band a draw is worked out ahead of its turn
## (`EventsAhead`), so changing it moves the band and the work ahead together.
## It changes when a draw is paid, never what a day holds: every unit draws the same whatever order
## the units are drawn in.
static func draw_ahead(lattice: StreetLattice) -> float:
	return lattice.longest_period_px()

## The day's units the draw draws.
func units() -> DayUnits:
	return _units

## **The unit that may draw now on the way to drawing `unit`**: `unit` itself where no undrawn
## unit touching it has a lower rank, else the same question asked of the lowest-ranked such unit.
## Null where `unit` is drawn. Each step lowers the rank, so it ends, on a unit every touching unit
## of lower rank of which is drawn: the one condition a draw has.
func next_towards(unit: PlacementUnit) -> PlacementUnit:
	if unit.is_drawn():
		return null
	var at := unit
	var lower := _lowest_waited_for(at)
	while lower != null:
		at = lower
		lower = _lowest_waited_for(at)
	return at

## **Draws one unit, the one `next_towards(unit)` names**, and answers what it placed, in the
## order drawn, a row handed to her walk among them unplaced. Empty where `unit` is drawn.
func draw_one_towards(unit: PlacementUnit) -> Array[EventPlan]:
	var next := next_towards(unit)
	if next == null:
		var none: Array[EventPlan] = []
		return none
	return _draw_alone(next)

## **Draws `unit` now**, after every unit it waits for: `draw_one_towards()` until `unit` is drawn.
## Answers everything placed, in the order drawn.
func draw(unit: PlacementUnit) -> Array[EventPlan]:
	var placed: Array[EventPlan] = []
	while not unit.is_drawn():
		placed.append_array(draw_one_towards(unit))
	return placed

## The lowest-ranked undrawn unit touching `unit` that draws before it, or null where none does.
func _lowest_waited_for(unit: PlacementUnit) -> PlacementUnit:
	for other in _units.touching(unit):
		if not other.is_drawn() and other.draws_before(unit):
			return other
	return null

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

## **Draws `unit` now**, every touching unit of lower rank drawn already: its kept draw where it would
## still read what the draw read (`_among_of()`), else a fresh draw from a fresh bag, finished and
## recorded. The kept draw is forgotten either way.
func _draw_alone(unit: PlacementUnit) -> Array[EventPlan]:
	var among := _among_of(unit)
	var job := _forget(unit)
	if job == null or not job.was_begun_among(among):
		if job != null:
			_distrust_neighbours(unit)
		job = _drawing.begin(unit, _bags.bag_for(unit), among)
	job.finish()
	var placed := job.record()
	unit.record_draw(placed)
	return placed

## **What `unit`'s draw is judged among**: the dawn's plans, the beats her walk laid in it and in
## every unit touching it, drawn or not, and what the touching units drew, a row one of them handed
## to her walk passed over, which stands where her walk laid it as a beat of the unit it landed in.
## Besides, for a touching unit that draws before `unit` and has not drawn but is worked out, the
## rows of its kept draw (`MarbleDrawJob.placed()`): the very plans it will record.
func _among_of(unit: PlacementUnit) -> Array[EventPlan]:
	var among: Array[EventPlan] = _dawn.duplicate()
	among.append_array(unit.beats())
	for other in _units.touching(unit):
		among.append_array(other.beats())
		var rows: Array[EventPlan] = []
		if other.is_drawn():
			rows = other.drawn()
		elif other.draws_before(unit) and is_worked_out(other):
			var kept: MarbleDrawJob = _kept[other.name()]
			rows = kept.placed()
		for plan in rows:
			if not plan.is_handed_to_her_walk():
				among.append(plan)
	return among

## Draws `unit` among `among`, from the bag the walk's bags answer for it, and records what it
## placed.
func _draw_among(unit: PlacementUnit, among: Array[EventPlan]) -> Array[EventPlan]:
	_forget(unit)
	var placed := _drawing.draw(unit, _bags.bag_for(unit), among)
	unit.record_draw(placed)
	return placed

## **Takes the kept draw of `unit` out of the day**, and answers it: null where there is none. The
## unit it was under way for is no longer worked on.
func _forget(unit: PlacementUnit) -> MarbleDrawJob:
	var job: MarbleDrawJob = _kept.get(unit.name())
	_kept.erase(unit.name())
	_stamps.erase(unit.name())
	if _working == unit:
		_working = null
	return job

# ------------------------------------------------------------ working ahead ---

## **Whether `unit`'s draw is worked out**, kept for its turn.
func is_worked_out(unit: PlacementUnit) -> bool:
	var job: MarbleDrawJob = _kept.get(unit.name())
	return job != null and job.is_done()

## **The rows `unit`'s turn would place as its draw is worked out now** (`MarbleDrawJob.placed()`), to be
## looked at and never changed: they are the very plans its turn records. None where it is not worked out.
func rows_worked_out(unit: PlacementUnit) -> Array[EventPlan]:
	var rows: Array[EventPlan] = []
	if is_worked_out(unit):
		var kept: MarbleDrawJob = _kept[unit.name()]
		rows = kept.placed()
	return rows

## What `unit`'s turn would find of its draw.
enum Readiness { READY, NOT_BEGUN, UNDER_WAY, STALE }

## **Whether `unit`'s turn would begin a draw, and why**: `NOT_BEGUN` where there is no kept draw,
## `UNDER_WAY` where it is not worked out, `STALE` where it is worked out and `unit` would now read
## something else than it read (a beat laid in or beside it, a dawn plan her walk moved), or was
## dropped for that before its turn and not begun again, so that the turn draws whole again, and
## `READY` where the kept draw is used. Reads, writes nothing.
func readiness(unit: PlacementUnit) -> Readiness:
	var job: MarbleDrawJob = _kept.get(unit.name())
	if job == null:
		if _dropped.has(unit.name()):
			return Readiness.STALE
		return Readiness.NOT_BEGUN
	if not job.is_done():
		return Readiness.UNDER_WAY
	if not job.was_begun_among(_among_of(unit)):
		return Readiness.STALE
	return Readiness.READY

## **Works on the draw of the unit that could draw first on the way to `unit`** (as
## `next_towards()` names it, a unit worked out counting as one that need not be waited for), until
## it is worked out or `spent` (a callback, `() -> bool`, handed by the layer that reads a clock; the
## model reads none) answers true, asked once after each step: one step at least, and the step that
## ends past the budget is taken. Answers what `spent` said after the last step, so the caller goes
## on with the budget that is left only where it is false; false where there was nothing to work
## on (`unit` has drawn or is worked out). Where a draw is under way, it is the one worked on; where
## its unit would now read something else (a lower touching unit's draw was dropped, a beat was
## laid), it is dropped and the unit to begin is named again, so the lowest unit not worked out
## goes first and a draw is not begun among rows its lower neighbour will replace. Writes nothing of
## the day.
func work_ahead_towards(unit: PlacementUnit, spent: Callable) -> bool:
	if _working != null:
		var under_way: MarbleDrawJob = _kept[_working.name()]
		if not _still_reads(_working, under_way):
			_drop(_working)
	var job: MarbleDrawJob
	if _working == null:
		var next := _to_work_on_towards(unit)
		if next == null:
			return false
		job = _begin_working_on(next)
	else:
		job = _kept[_working.name()]
	var over := false
	while true:
		job.advance()
		over = spent.call()
		if job.is_done() or over:
			break
	if job.is_done():
		_working = null
	return over

## Begins the draw of `unit` from a fresh bag among what it reads now, and makes it the one worked
## on.
func _begin_working_on(unit: PlacementUnit) -> MarbleDrawJob:
	var job := _drawing.begin(unit, _bags.bag_for(unit), _among_of(unit))
	_kept[unit.name()] = job
	_stamps[unit.name()] = _locations.standing_writes()
	_dropped.erase(unit.name())
	_working = unit
	return job

## The unit to begin a draw of on the way to `unit`: `unit` itself where every undrawn touching unit
## of lower rank is worked out, else the same question asked of the lowest-ranked one that is not.
## Null where `unit` has drawn or is worked out.
func _to_work_on_towards(unit: PlacementUnit) -> PlacementUnit:
	if unit.is_drawn() or is_worked_out(unit):
		return null
	var at := unit
	var lower := _lowest_to_work_on_before(at)
	while lower != null:
		at = lower
		lower = _lowest_to_work_on_before(at)
	return at

## The lowest-ranked undrawn unit touching `unit` that draws before it and is not worked out.
func _lowest_to_work_on_before(unit: PlacementUnit) -> PlacementUnit:
	for other in _units.touching(unit):
		if not other.is_drawn() and other.draws_before(unit) and not is_worked_out(other):
			return other
	return null

## **Reads one kept, worked-out draw again**, round robin, and drops it where its unit would now
## read something else (a beat laid in the unit or beside it), so that a draw a beat made stale is
## worked out again before its turn and not found stale at it. Cheap where nothing moved
## (`_still_reads()`: one number, the list read in full only where it changed). Answers whether it
## dropped one.
func read_one_again() -> bool:
	if _kept.is_empty():
		return false
	_read_at = _read_at % _kept.size()
	var job: MarbleDrawJob = _kept.values()[_read_at]
	_read_at += 1
	if not job.is_done() or _still_reads(job.unit(), job):
		return false
	_drop(job.unit())
	return true

## **Whether `job`, the kept draw of `unit`, would read what `unit` reads now**: yes without reading
## the list where the day's standing writes are the number the draw was last known to read at, else
## by the job's own test (`MarbleDrawJob.was_begun_among()`), a draw found to read the same noting
## the number it was found at.
func _still_reads(unit: PlacementUnit, job: MarbleDrawJob) -> bool:
	var writes := _locations.standing_writes()
	var known: int = _stamps.get(unit.name(), -1)
	if writes == known:
		return true
	if not job.was_begun_among(_among_of(unit)):
		return false
	_stamps[unit.name()] = writes
	return true

## **Makes the units touching `unit` read their kept draws in full next**: a draw that read the rows of
## `unit`'s kept draw reads something else once that draw is dropped or drawn afresh, which no write of
## a location counts.
func _distrust_neighbours(unit: PlacementUnit) -> void:
	for other in _units.touching(unit):
		_stamps.erase(other.name())

## Takes the kept draw of `unit` out of the day for reading something else than its unit now reads,
## and remembers that it was dropped (`readiness()`).
func _drop(unit: PlacementUnit) -> void:
	_forget(unit)
	_distrust_neighbours(unit)
	_dropped[unit.name()] = true
