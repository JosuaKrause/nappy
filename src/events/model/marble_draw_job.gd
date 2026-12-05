class_name MarbleDrawJob
extends SteppedWork
## **One unit's draw under way** (`MarbleDraw.begin()`): the draw `MarbleDraw` describes, as work that
## can stop after any question to the judge and be asked how far it has come. The whole draw is this
## job finished in one call (`MarbleDraw.draw()`), so there is one implementation of the draw and
## "whole" is a way of running it.
##
## **A step is up to and including one question to the judge** (`LocationGround.begin_offer()`'s
## offer taking a step): the first step also does the work before the first question, each step the
## work between its question and the next (the bag, the unit's room, the layout's bookkeeping),
## and the step that answers the last question ends the job. **A job writes nothing until
## `record()`**: working on it changes no location, no unit and no plan of the walk, only its own
## state and the judge's exact memos, so a unit whose draw is worked out is undrawn to everything
## else (`PlacementUnit.is_drawn()`, `Location.is_open()`).
##
## **What it was begun among is checked, not trusted** (`was_begun_among()`): the plans the draw is
## judged among, each at the version it had, and the unit's open locations. A job whose unit would
## now read something else was begun on a day that no longer holds, and is not used.
##
## Handed the unit, a bag of its own, the plans it is judged among, and `MarbleDraw`'s settings (the
## day's locations, the rows the bag's marbles name, the judge, the marbles a unit, which rows go to
## the director). Model: no node.

## Where each share is laid in a layout, the largest first (`_largest_first()`).
const SIZE_ORDER := {
	EventDef.StreetShare.A_SECTION: 0,
	EventDef.StreetShare.A_LOCATION: 1,
}

## One row of a layout: the row, what it takes of its unit, the location it stands in and its
## event as the location holds it.
class _Placing extends RefCounted:
	var _row: EventDef
	var _share: EventDef.StreetShare
	var _location: Location
	var _plan: EventPlan

	func _init(row: EventDef, share: EventDef.StreetShare, location: Location,
			plan: EventPlan) -> void:
		_row = row
		_share = share
		_location = location
		_plan = plan

	func row() -> EventDef:
		return _row

	func share() -> EventDef.StreetShare:
		return _share

	func location() -> Location:
		return _location

	func plan() -> EventPlan:
		return _plan

var _locations: DayLocations
var _rows: Dictionary
var _ground: LocationGround
var _marbles_a_unit := 0
## `(row: EventDef) -> bool`: whether a drawn row is the director's to send ahead of her.
var _hands_to_the_director := Callable()

## **The most rows a unit owes the director**: a street draws trucks until a row it can stand fits,
## and a bag of nothing else would draw them for ever. Under the default bag it binds: about one
## street a plan (23 of 712 draws over the probe's 24 seeds) owes the six, and the trucks it refuses
## stay in the bag for the streets after it.
const OWED_A_UNIT_AT_MOST := 6

var _unit: PlacementUnit
var _bag: ViewBag
var _street := true
## The plans it was begun among, and the `EventPlan.line_version()` each had.
var _among: Array[EventPlan] = []
var _versions: Array[int] = []
## The unit's open locations as found, in the unit's order (what `was_begun_among()` compares).
var _found_open: Array[Location] = []
## The same in the order of the unit's own stream (`_open_of()`).
var _open: Array[Location] = []
var _room: UnitRoom
## Row -> location -> its weight, asked once a draw (`_scale()`); marble -> its weight in the unit.
var _scales := {}
var _weights := {}
## What a row taking a share may stand in with nothing laid yet: share -> the open locations
## `_may_hold()` lets it, in the order of `_open` (`_holders()`).
var _holders_of := {}
## Share -> the ground's weight key of a row (`LocationGround.weight_key()`) -> the weight of the rows
## of that key that take the share, asked of the first (`_weight()`).
var _weights_alike := {}
## The rows drawn, the layout they stand in (where `_drawn` stood), and the marbles made.
var _drawn: Array[EventDef] = []
var _laid: Array[_Placing] = []
## The rows owed to the director, drawn as often as the bag offers them: laid nowhere in the unit.
var _owed: Array[_Placing] = []
var _made := 0
## Whether the draw is worked out, whether it is recorded, and what it records.
var _done := false
var _recorded := false
var _placed: Array[EventPlan] = []

# The layout under way for the marble that is up, `_lay_active` while there is one: the rows
# largest first, which of them is being placed, the rows placed so far, the ground they use, the
# plans judged among, and the ranking of the locations for the row being placed with the place in it.
var _lay_active := false
var _lay_def: EventDef = null
var _lay_rows: Array[EventDef] = []
var _lay_at := 0
var _lay_trial: Array[_Placing] = []
var _lay_used := {}
var _lay_judged: Array[EventPlan] = []
var _lay_ranked: Array = []
var _lay_rank := 0
## The offer under way, the question the judge is being asked, or null.
var _offer: LocationOffer = null

## A draw of `unit` from `bag`, judged among `among` (copied), under the settings the rest are
## (`MarbleDraw`).
func _init(unit: PlacementUnit, bag: ViewBag, among: Array[EventPlan], locations: DayLocations,
		rows: Dictionary, ground: LocationGround, marbles_a_unit: int,
		hands_to_the_director: Callable) -> void:
	_unit = unit
	_bag = bag
	_locations = locations
	_rows = rows
	_ground = ground
	_marbles_a_unit = marbles_a_unit
	_hands_to_the_director = hands_to_the_director
	_street = unit.kind() == PlacementGround.Kind.STREET
	_among = among.duplicate()
	for plan in _among:
		_versions.append(plan.line_version())
	_found_open = _open_in_order(unit)
	_open = _in_the_order_of_its_stream(_found_open, unit)
	_room = UnitRoom.of(unit)

## Overrides SteppedWork.advance.
func advance() -> void:
	if _done:
		return
	_go_on()
	if _done:
		return
	_ask()
	_go_on()

## Overrides SteppedWork.is_done.
func is_done() -> bool:
	return _done

## The unit whose draw it is.
func unit() -> PlacementUnit:
	return _unit

## **What it will record**: the placed rows in the order drawn, the rows owed to the director after
## them, and a row handed to her walk among the placed ones unplaced. Only once the draw is worked out.
func placed() -> Array[EventPlan]:
	assert(_done, "MarbleDrawJob.placed(): the draw is not worked out")
	return _placed.duplicate()

## **Records the draw, once**, and answers what it placed (`placed()`): every location of the unit
## that is left open is recorded as drawn, and so is one holding a beat her walk stood on it (what
## stands there is left, so given back it reads drawn-empty); one else not open (unavailable, taken
## or drawn) is left as it is.
func record() -> Array[EventPlan]:
	assert(_done and not _recorded, "MarbleDrawJob.record(): once, and worked out")
	_recorded = true
	for placing in _laid:
		_locations.record(placing.location(), placing.plan())
	# A location holding a beat her walk stood on it is drawn too, so given back it reads
	# drawn-empty; what stands on it is left (`Location.record()` of nothing only sets the mark).
	for location in _unit.locations():
		if location.is_open() or location.beat() != null:
			_locations.record(location, null)
	return _placed.duplicate()

## **Whether this draw would read exactly what `among` is now**: the same plans in the same order,
## each at the version it had when the job began, and the unit's open locations as it found them.
## The one test for "may this draw still be used".
func was_begun_among(among: Array[EventPlan]) -> bool:
	if among.size() != _among.size():
		return false
	for i in among.size():
		if among[i] != _among[i] or among[i].line_version() != _versions[i]:
			return false
	return _open_in_order(_unit) == _found_open

# ------------------------------------------------------------------ the draw ---

## Runs what needs no question to the judge, until one is ready or the draw is worked out.
func _go_on() -> void:
	while not _done and not _lay_active:
		_next_marble()

## **Takes the next marble of the draw**: ends it where the room or the marbles a unit are spent,
## else draws one. An empty marble takes a location, a row the unit holds already or has no room
## for is refused unasked, and any other begins its layout, whose first question is ready.
func _next_marble() -> void:
	if not _room.is_open() or (_marbles_a_unit > 0 and _made >= _marbles_a_unit):
		_finish_up()
		return
	var marble := _bag.come_up(_weight_of)
	if marble == ViewBag.EMPTY:
		_room.take(EventDef.StreetShare.A_LOCATION)
		_made += 1
		return
	var def: EventDef = _rows[marble]
	if _is_the_directors(def):
		if _owed.size() >= OWED_A_UNIT_AT_MOST:
			_bag.refuse()
			return
		_begin_layout(def)
		return
	if _drawn.has(def) or not _room.fits(_share_of(def, _street)):
		_bag.refuse()
		return
	_begin_layout(def)

## The draw is worked out: `_placed` is what it records, the placed rows in the order drawn and the
## rows owed to the director after them.
func _finish_up() -> void:
	for def in _drawn:
		for placing in _laid:
			if placing.row() == def:
				_placed.append(placing.plan())
	for placing in _owed:
		_placed.append(placing.plan())
	_done = true

## **Begins the layout of `_drawn` and `def`**, largest first: the rows laid before `def` stand as
## they stood, since they are laid in the same order among the same plans and the judge is a
## function of what it is handed (`LocationGround`); `def` and the rows after it are laid again.
func _begin_layout(def: EventDef) -> void:
	var rows: Array[EventDef] = []
	if not _is_the_directors(def):
		rows.assign(_drawn)
	rows.append(def)
	_lay_def = def
	_lay_rows = _largest_first(rows, _street)
	_lay_at = _lay_rows.find(def)
	_lay_trial = []
	_lay_used = {}
	_lay_judged = _among.duplicate()
	for i in _lay_at:
		_lay_trial.append(_laid[i])
	for placing in _lay_trial:
		for location in _taken_by(placing, _unit):
			_lay_used[location] = true
		_lay_judged.append(placing.plan())
	_lay_active = true
	_begin_row()

## **Begins placing the row at `_lay_at`**: the locations it may stand on, heaviest first, ties in the
## order of `_open`. Where there is none the layout fails.
func _begin_row() -> void:
	var row := _lay_rows[_lay_at]
	var share := _share_of(row, _street)
	_lay_ranked = []
	for index in _open.size():
		var location := _open[index]
		if _may_hold(share, location, _unit, _open, _lay_used):
			_lay_ranked.append([_scale(row, location), index, location])
	_lay_ranked.sort_custom(func(a: Array, b: Array) -> bool:
		var weight_a: float = a[0]
		var weight_b: float = b[0]
		if weight_a != weight_b:
			return weight_a > weight_b
		var index_a: int = a[1]
		var index_b: int = b[1]
		return index_a < index_b)
	_lay_rank = 0
	if _lay_ranked.is_empty():
		_refuse_the_marble()

## **Takes one step of the question to the judge that is ready**: the offer of the row at the next
## location of its ranking. A step that does not end it leaves it under way.
func _ask() -> void:
	if _offer == null:
		var entry: Array = _lay_ranked[_lay_rank]
		var location: Location = entry[2]
		_offer = _ground.begin_offer(_lay_rows[_lay_at], location, _lay_judged)
	_offer.advance()
	if not _offer.is_done():
		return
	var plan := _offer.plan()
	_offer = null
	if plan:
		_laid_here(plan)
		return
	_lay_rank += 1
	if _lay_rank >= _lay_ranked.size():
		_refuse_the_marble()

## The row at `_lay_at` stands where its ranking is, as `plan`: the next row is begun, and a layout
## with none left is the marble's, which is taken.
func _laid_here(plan: EventPlan) -> void:
	var row := _lay_rows[_lay_at]
	var entry: Array = _lay_ranked[_lay_rank]
	var location: Location = entry[2]
	var placing := _Placing.new(row, _share_of(row, _street), location, _as_drawn(plan))
	_lay_trial.append(placing)
	for taken in _taken_by(placing, _unit):
		_lay_used[taken] = true
	_lay_judged.append(placing.plan())
	_lay_at += 1
	if _lay_at < _lay_rows.size():
		_begin_row()
		return
	_take_the_marble()

## The layout holds every row: the marble that is up is taken, and the rows stand where the
## layout put them.
func _take_the_marble() -> void:
	_bag.take()
	if _is_the_directors(_lay_def):
		_owed.append(_lay_trial[0])
		_lay_active = false
		return
	_drawn.append(_lay_def)
	_laid.assign(_lay_trial)
	_room.take(_share_of(_lay_def, _street))
	_made += 1
	_lay_active = false

## **Whether the row is one the event director sends** (`hands_to_the_director`, the escape's trucks):
## such a marble is taken and owed, as many times as it comes up, laid nowhere in the street (alone
## among the plans handed in, to be judged, and held in `_owed` outside the layout) and not one of
## the street's marbles, so the street draws on until a row it can stand fits, or nothing the bag
## holds does.
func _is_the_directors(def: EventDef) -> bool:
	return _hands_to_the_director.is_valid() and _hands_to_the_director.call(def)

## No place is left for a row among the others: the marble that is up is refused, and the draw goes
## on at the next marble. No backtracking.
func _refuse_the_marble() -> void:
	_bag.refuse()
	_lay_active = false

# ------------------------------------------------------------------- weights ---

## `id`'s weight in the unit (`_weight()`), the same at every marble of the draw, so worked out once.
func _weight_of(id: String) -> float:
	if not _weights.has(id):
		var def: EventDef = _rows.get(id)
		_weights[id] = _weight(def) if def else 0.0
	var kept: float = _weights[id]
	return kept

## **`def`'s weight in the unit**: the largest of what the open locations it may stand on weigh it
## (`LocationGround.scale()`, over the locations `_may_hold()` lets it stand on with nothing laid
## yet), zero where there is none, so the bag never rolls it.
func _weight(def: EventDef) -> float:
	var share := _share_of(def, _street)
	if not _weights_alike.has(share):
		_weights_alike[share] = {}
	var alike: Dictionary = _weights_alike[share]
	var key: Variant = _ground.weight_key(def)
	if not alike.has(key):
		var best := 0.0
		for location in _holders(share):
			best = maxf(best, _scale(def, location))
		alike[key] = best
	var weight: float = alike[key]
	return weight

## The open locations a row taking `share` may stand in with nothing laid yet, in the order of
## `_open`: the same for every row that takes the share, so asked once a draw.
func _holders(share: EventDef.StreetShare) -> Array[Location]:
	if not _holders_of.has(share):
		var holders: Array[Location] = []
		for location in _open:
			if _may_hold(share, location, _unit, _open, {}):
				holders.append(location)
		_holders_of[share] = holders
	var kept: Array[Location] = _holders_of[share]
	return kept

## How many times over `location` weighs `def` (`LocationGround.scale()`), asked once a draw.
func _scale(def: EventDef, location: Location) -> float:
	if not _scales.has(def):
		_scales[def] = {}
	var of_row: Dictionary = _scales[def]
	if not of_row.has(location):
		of_row[location] = _ground.scale(def, location)
	var scale: float = of_row[location]
	return scale

# ------------------------------------------------------------------- the unit ---

## **Whether a row taking `share` may stand in `location`**, `location` and the rest of the ground
## it would take open and not `used`: a section where the section and both its sidewalk locations
## are; a location where it is a sidewalk location; off the streets any open location. The weight asks it with nothing
## used, the layout with what the rows laid before hold, so a row is never weighed by a location
## the layout could not put it on.
static func _may_hold(share: EventDef.StreetShare, location: Location, unit: PlacementUnit,
		open: Array[Location], used: Dictionary) -> bool:
	if used.has(location) or not open.has(location):
		return false
	if unit.kind() != PlacementGround.Kind.STREET:
		return true
	if share == EventDef.StreetShare.A_LOCATION:
		return location.kind() == Location.Kind.SIDEWALK
	if location.kind() != Location.Kind.SECTION:
		return false
	for other in _ground_of(share, location, unit):
		if used.has(other) or not open.has(other):
			return false
	return true

## The locations of `unit` a row standing at `placing`'s location takes.
static func _taken_by(placing: _Placing, unit: PlacementUnit) -> Array[Location]:
	var taken: Array[Location] = [placing.location()]
	if unit.kind() == PlacementGround.Kind.STREET:
		taken.append_array(_ground_of(placing.share(), placing.location(), unit))
	return taken

## **The other locations of a street `unit` a row taking `share` at `location` takes**: a section
## its two sidewalk locations, a location none.
static func _ground_of(share: EventDef.StreetShare, location: Location,
		unit: PlacementUnit) -> Array[Location]:
	var ground: Array[Location] = []
	for other in unit.locations():
		if other == location:
			continue
		if share == EventDef.StreetShare.A_SECTION and other.kind() == Location.Kind.SIDEWALK \
				and location.shares_a_section_with(other):
			ground.append(other)
	return ground

## What `def` takes of its unit: what it takes of a street in a street, one location elsewhere.
static func _share_of(def: EventDef, street: bool) -> EventDef.StreetShare:
	return def.takes_of_a_street() if street else EventDef.StreetShare.A_LOCATION

## **`rows` largest first**: a section, then a location, ties in the order handed.
static func _largest_first(rows: Array[EventDef], street: bool) -> Array[EventDef]:
	var ranked: Array = []
	for index in rows.size():
		var size: int = SIZE_ORDER[_share_of(rows[index], street)]
		ranked.append([size, index])
	ranked.sort_custom(func(a: Array, b: Array) -> bool:
		var size_a: int = a[0]
		var size_b: int = b[0]
		if size_a != size_b:
			return size_a < size_b
		var index_a: int = a[1]
		var index_b: int = b[1]
		return index_a < index_b)
	var sorted: Array[EventDef] = []
	for entry: Array in ranked:
		var index: int = entry[1]
		sorted.append(rows[index])
	return sorted

## The unit's open locations, in the unit's order.
static func _open_in_order(unit: PlacementUnit) -> Array[Location]:
	var open: Array[Location] = []
	for location in unit.locations():
		if location.is_open():
			open.append(location)
	return open

## **`open` in an order of the unit's own stream** (Fisher-Yates on `PlacementUnit.stream()`), the
## order a tie between two locations weighing a row alike is broken in, so no location always has
## first pick.
static func _in_the_order_of_its_stream(found: Array[Location],
		unit: PlacementUnit) -> Array[Location]:
	var open: Array[Location] = found.duplicate()
	var rng := unit.stream()
	for i in range(open.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var kept := open[i]
		open[i] = open[j]
		open[j] = kept
	return open

## `plan` as its location holds it: a row handed to her walk (`EventDef.is_handed_to_her_walk()`,
## the poster crew) or to the director with no position (`EventScheduler.owed_to_her_walk()`), for
## her walk or the director to site; any other plan as drawn.
func _as_drawn(plan: EventPlan) -> EventPlan:
	var row := plan.row()
	if plan.is_handed_to_her_walk() \
			or (_hands_to_the_director.is_valid() and _hands_to_the_director.call(row)):
		return EventScheduler.owed_to_her_walk(plan)
	return plan
