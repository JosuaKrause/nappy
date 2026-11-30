class_name MarbleDraw
extends RefCounted
## **One unit's draw: a marble is drawn first, then goes where it suits in the unit, and the unit
## draws again until its room is spoken for.** *(The player: "don't immediately tie a draw to a
## position. like if you always draw the top left first there will be a bias for that position.
## what you should do instead is do the draw and then depending on what it is place it in the
## street and draw more"; inbox #1466 in silky-lemur.)*
##
## - **Each marble is drawn from the unit's one bag** (`ViewBag`, of the unit's view,
##   `PlacementUnit.view()`), among the rows the unit may still take: **a row is left out of the
##   draw**, and stays in the bag, where the unit has drawn it already (at most one of a row in a
##   unit, in place of daily caps, since a cap binds whoever draws last), where what it takes of a
##   street (`EventDef.takes_of_a_street()`) does not fit the room left (`UnitRoom`: after a small
##   marble only small ones, the player's filter),
##   and where the unit's rows cannot be laid out with it under the day's rules
##   (`LocationGround.offer()`, today's placement rules deciding, as the player said: "which
##   events make which others invalid on the same street -- this is what your current rules
##   accomplish. the same applies still", inbox #1185 in gentle-owl). The empty
##   marble is always accepted and takes one location, so each row left out makes empty likelier:
##   across from a drawn event the draw is mostly empty.
## - **The unit's rows are laid out again each time one is added, and the last layout stands**
##   (`_Layout`): largest first (a section, then a location; ties in the order drawn), each row on the location that weighs it most and takes it
##   (`LocationGround.scale()`, ties in an order of the unit's stream), judged among the plans the
##   draw was handed and the rows laid before it. So no location has first pick, a larger row
##   drawn later still goes first, and whether the unit can hold a row beside what it has drawn is
##   known as the row comes up. No backtracking: a row the rules leave no place for among the
##   others leaves the *new* row out of the draw.
## - **A row's weight in the unit** is the largest the unit's open locations it may stand on weigh
##   it (`_weight()`), so a row whose ground is in one corner of a street is drawn as often as that
##   corner weighs it. Where it may stand is one answer for the weight and the layout
##   (`_may_hold()`): a row that takes a section stands in a section whose two sidewalk locations
##   are open, and anything else on a sidewalk location.
## - **Off the streets every marble takes one location**: a junction box, an alley's thirds, a
##   park's or a square's cells, every row the size of one.
##
## - **Where the walk draws a set number of marbles a unit** (`marbles_a_unit`,
##   `DaySpec.marbles_a_street()`), the unit draws that many and stops: with one, a row's stands
##   alone in it and an empty one leaves it with nothing; with two, a row and another, a row and an
##   empty one, or two empty ones. A row the bag's `accepts` refuses stays in the bag and the bag
##   offers the next marble inside the same draw, so a unit whose first row is refused draws again
##   among the marbles left.
##
## A row handed to her walk (`EventDef.is_handed_to_her_walk()`, the poster crew) or to the director
## (`hands_to_the_director`, the escape's trucks) is drawn and laid as any other and kept with no
## position, for her walk or the director to site (`_as_drawn()`), so the rows laid after it are
## judged without it. Every location of the unit left open, or holding a beat her
## walk stood on it, ends recorded as drawn.
##
## **`draw()` is `begin()`'s job run to its end**: the draw is made a piece at a time (a question of the
## bag, a row's layout, one candidate tile of the judge's offer, `LocationGround.begin_offer()`) so a
## caller that spends a count of candidate tiles a tick stops between any two pieces, and what it places is what the
## whole draw places, since there is one draw and the pieces are its steps.
##
## Handed the day's locations, which record each draw, the rows the bag's marbles name
## (`id -> EventDef`) and the day's ground. Model: no node.

## Where each share is laid in a layout, the largest first (`_largest_first()`).
const SIZE_ORDER := {
	EventDef.StreetShare.A_SECTION: 0,
	EventDef.StreetShare.A_LOCATION: 1,
}

var _locations: DayLocations
var _rows: Dictionary
var _ground: LocationGround
var _marbles_a_unit := 0
## `(row: EventDef) -> bool`: whether a drawn row is the director's to send ahead of her.
var _hands_to_the_director := Callable()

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

## `locations` records each draw (`DayLocations.record()`); `rows` the rows the bag's marbles
## name (`id -> EventDef`); `ground` the judge; `marbles_a_unit`, how many marbles the unit
## draws before it stops, zero for as many as its room holds (the class comment);
## `hands_to_the_director`, `(row: EventDef) -> bool`, says which drawn rows the director sends (`DaySpec.hands_the_director()`), none by default.
func _init(locations: DayLocations, rows: Dictionary, ground: LocationGround,
		marbles_a_unit := 0, hands_to_the_director := Callable()) -> void:
	_locations = locations
	_rows = rows
	_ground = ground
	_marbles_a_unit = marbles_a_unit
	_hands_to_the_director = hands_to_the_director

## **Has the judge work out now what the first ask of each row works out** (`LocationGround.prepare()`),
## for every row the bag's marbles name: the first unit to ask for a row pays for its ground's scan,
## so a day that has not prepared its rows pays for each in the middle of a walk. Changes no draw.
func prepare() -> void:
	for id: String in _rows:
		var def: EventDef = _rows[id]
		_ground.prepare(def)

## **Draws `unit`'s marbles from `bag` and lays its rows out**, judged among `among`: answers the
## events placed, in the order drawn, a row handed to her walk among them with no position. Every
## location of the unit left open is recorded as drawn, and so is one holding a beat her walk stood
## on it (what stands there is left, so given back it reads drawn-empty); one else not open
## (unavailable, taken or drawn) is left as it is. `among` is left as handed.
func draw(unit: PlacementUnit, bag: ViewBag, among: Array[EventPlan]) -> Array[EventPlan]:
	return begin(unit, bag, among).finish()

## **The draw of `unit` as a job made over several ticks** (`draw()` is this job run to its end, so
## the two answer the same): what the unit's room is, which locations are open and the plans it is
## judged among are read now, as `draw()` reads them, and nothing is recorded until the job is done.
## `among` is kept as handed, so a caller hands a copy it does not change.
func begin(unit: PlacementUnit, bag: ViewBag, among: Array[EventPlan]) -> DrawJob:
	return Job.new(self, unit, bag, among)

## **One unit's marbles, drawn a piece at a time**: each `_advance()` asks the bag for the next
## marble it weighs or, while a marble's rows are being laid out, does one piece of that
## (`_Layout`, `_Placement`, down to one candidate tile of the judge's offer, `OfferJob`), so the
## unit's room and layout change as `draw()` always changed them, in the same order, and
## `step()` can stop between any two pieces, a piece being one `_advance()` and the budget counting the pieces that ask the judge. Reads the draw's own rows, judge and records, as a
## class nested in it does.
class Job extends DrawJob:
	var _by: MarbleDraw
	var _unit: PlacementUnit
	var _bag: ViewBag
	var _among: Array[EventPlan]
	var _room: UnitRoom
	var _street := false
	var _open: Array[Location] = []
	var _scales := {}
	var _drawn: Array[EventDef] = []
	var _laid: Array[_Placing] = []
	## Marble -> the layout of the unit with it, as its last layout answered.
	var _trials := {}
	## A row's weight is the same at every marble of the unit (what it reads, `_open` and the
	## locations' scales, is fixed for the draw), so each is worked out once.
	var _weights := {}
	var _made := 0
	## Whether the bag holds a draw that has asked some marbles and not finished.
	var _picking := false
	## The marble the bag asked and the layout of the unit with it, while it is laid out.
	var _asked := ""
	var _layout: _Layout = null
	var _placed: Array[EventPlan] = []
	var _done := false

	func _init(by: MarbleDraw, unit: PlacementUnit, bag: ViewBag, among: Array[EventPlan]) -> void:
		_by = by
		_unit = unit
		_bag = bag
		_among = among
		_room = UnitRoom.of(unit)
		_street = unit.kind() == PlacementGround.Kind.STREET
		_open = MarbleDraw._open_of(unit)

	## Overrides DrawJob.step.
	func step(tiles: int) -> bool:
		var left := maxi(tiles, 1)
		while not _done and left > 0:
			left -= _advance()
		return _done

	## Overrides DrawJob.finish.
	func finish() -> Array[EventPlan]:
		while not _done:
			_advance()
		return placed()

	## Overrides DrawJob.placed.
	func placed() -> Array[EventPlan]:
		return _placed.duplicate()

	## One piece: the bag's next marble, a piece of laying out the unit with it, or the unit's end
	## where its room is spoken for or its set number of marbles is drawn. Answers what it cost
	## in candidate tiles: one for a piece of laying out, where the judge is asked, none for the rest.
	func _advance() -> int:
		if _layout != null:
			_lay_out_a_bit_more()
			return 1
		if not _room.is_open():
			_end()
			return 0
		if not _picking:
			_bag.begin_draw()
			_picking = true
		var asked: Variant = _bag.next_to_ask(_weight)
		if asked == null:
			_marble_is_drawn(ViewBag.EMPTY)
			return 0
		var id: String = asked
		if id == ViewBag.EMPTY:
			_bag.take(id)
			_marble_is_drawn(id)
			return 0
		var def: EventDef = _by._rows[id]
		if _drawn.has(def) or not _room.fits(MarbleDraw._share_of(def, _street)):
			_bag.refuse(id)
			return 0
		_asked = id
		_layout = _Layout.new(_by, _laid, _drawn, def, _unit, _open, _among, _scales)
		return 0

	## A piece of the layout of the unit with the marble asked: the unit takes it where its rows can
	## be laid out with it, and the bag keeps it where they cannot.
	func _lay_out_a_bit_more() -> void:
		if not _layout.advance():
			return
		var trial := _layout.trial()
		_layout = null
		if trial.is_empty():
			_bag.refuse(_asked)
			return
		_trials[_asked] = trial
		_bag.take(_asked)
		_marble_is_drawn(_asked)

	## The marble the draw ended on is the unit's: the empty event takes a location, a row its
	## share and the layout it was laid out in.
	func _marble_is_drawn(marble: String) -> void:
		_picking = false
		if marble == ViewBag.EMPTY:
			_room.take(EventDef.StreetShare.A_LOCATION)
		else:
			var def: EventDef = _by._rows[marble]
			_drawn.append(def)
			var trial: Array[_Placing] = _trials[marble]
			_laid.assign(trial)
			_room.take(MarbleDraw._share_of(def, _street))
		_made += 1
		if _by._marbles_a_unit > 0 and _made >= _by._marbles_a_unit:
			_end()

	func _weight(id: String) -> float:
		if not _weights.has(id):
			var def: EventDef = _by._rows.get(id)
			_weights[id] = _by._weight(def, _unit, _open, _scales) if def else 0.0
		var kept: float = _weights[id]
		return kept

	## Records what was laid and every location of the unit left open, and answers.
	func _end() -> void:
		for placing in _laid:
			_by._locations.record(placing.location(), placing.plan())
		# A location holding a beat her walk stood on it is drawn too, so given back it reads
		# drawn-empty; what stands on it is left (`Location.record()` of nothing only sets the mark).
		for location in _unit.locations():
			if location.is_open() or location.beat() != null:
				_by._locations.record(location, null)
		for def in _drawn:
			for placing in _laid:
				if placing.row() == def:
					_placed.append(placing.plan())
		_done = true

## **Where every row of `drawn` and one more, `def`, stands**, laid largest first, one row after
## another (`_Placement`), or nowhere where one cannot stand. `laid` is where `drawn` stood: the
## rows laid before `def` stand as they stood, since they are laid in the same order among the
## same plans and the judge is a function of what it is handed (`LocationGround`); `def` and the
## rows after it are laid again.
class _Layout extends RefCounted:
	var _by: MarbleDraw
	var _unit: PlacementUnit
	var _open: Array[Location]
	var _scales: Dictionary
	var _rows: Array[EventDef] = []
	var _next := 0
	var _trial: Array[_Placing] = []
	var _used := {}
	var _judged: Array[EventPlan] = []
	var _placement: _Placement = null
	var _failed := false

	func _init(by: MarbleDraw, laid: Array[_Placing], drawn: Array[EventDef], def: EventDef,
			unit: PlacementUnit, open: Array[Location], among: Array[EventPlan],
			scales: Dictionary) -> void:
		_by = by
		_unit = unit
		_open = open
		_scales = scales
		var street := unit.kind() == PlacementGround.Kind.STREET
		var rows: Array[EventDef] = drawn.duplicate()
		rows.append(def)
		_rows = MarbleDraw._largest_first(rows, street)
		var from := _rows.find(def)
		_judged = among.duplicate()
		for i in from:
			_trial.append(laid[i])
		for placing in _trial:
			for location in MarbleDraw._taken_by(placing, unit):
				_used[location] = true
			_judged.append(placing.plan())
		_next = from

	## **One more piece of laying the rows out.** Answers whether the layout is done.
	func advance() -> bool:
		if _placement == null:
			_placement = _Placement.new(_by, _rows[_next], _unit, _open, _used, _judged, _scales)
		if not _placement.advance():
			return false
		var placing := _placement.placing()
		_placement = null
		if placing == null:
			_failed = true
			return true
		_trial.append(placing)
		for location in MarbleDraw._taken_by(placing, _unit):
			_used[location] = true
		_judged.append(placing.plan())
		_next += 1
		return _next >= _rows.size()

	## Where every row stands, or empty where one cannot stand.
	func trial() -> Array[_Placing]:
		if _failed:
			var none: Array[_Placing] = []
			return none
		return _trial

## **`row` on the first location that takes it**, heaviest first, ties in the order of `open`:
## each location it may stand on, none of whose ground is `used`, asked of the judge among
## `judged` (`LocationGround.begin_offer()`), one location's offer a piece at a time. Nowhere
## where none takes it.
class _Placement extends RefCounted:
	var _by: MarbleDraw
	var _row: EventDef
	var _share: EventDef.StreetShare
	var _judged: Array[EventPlan]
	var _ranked: Array = []
	var _at := 0
	var _offer: OfferJob = null
	var _placing: _Placing = null

	func _init(by: MarbleDraw, row: EventDef, unit: PlacementUnit, open: Array[Location],
			used: Dictionary, judged: Array[EventPlan], scales: Dictionary) -> void:
		_by = by
		_row = row
		_judged = judged
		var street := unit.kind() == PlacementGround.Kind.STREET
		_share = MarbleDraw._share_of(row, street)
		for index in open.size():
			var location := open[index]
			if MarbleDraw._may_hold(_share, location, unit, open, used):
				_ranked.append([by._scale(row, location, scales), index, location])
		_ranked.sort_custom(func(a: Array, b: Array) -> bool:
			var weight_a: float = a[0]
			var weight_b: float = b[0]
			if weight_a != weight_b:
				return weight_a > weight_b
			var index_a: int = a[1]
			var index_b: int = b[1]
			return index_a < index_b)

	## **One more piece of the search for a location.** Answers whether it is over.
	func advance() -> bool:
		if _offer == null:
			if _at >= _ranked.size():
				return true
			var entry: Array = _ranked[_at]
			var location: Location = entry[2]
			_offer = _by._begin_offer(_row, location, _judged)
		if not _offer.advance():
			return false
		var plan := _offer.plan()
		_offer = null
		if plan:
			var entry: Array = _ranked[_at]
			var location: Location = entry[2]
			_placing = _Placing.new(_row, _share, location, _by._as_drawn(plan))
			return true
		_at += 1
		return false

	## Where the row stands, or null where it stands nowhere.
	func placing() -> _Placing:
		return _placing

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

## **`def`'s weight in the unit**: the largest of what the open locations it may stand on weigh it
## (`LocationGround.scale()`, over the locations `_may_hold()` lets it stand on with nothing laid
## yet), zero where there is none, so the bag never rolls it.
func _weight(def: EventDef, unit: PlacementUnit, open: Array[Location],
		scales: Dictionary) -> float:
	var share := _share_of(def, unit.kind() == PlacementGround.Kind.STREET)
	var best := 0.0
	for location in open:
		if _may_hold(share, location, unit, open, {}):
			best = maxf(best, _scale(def, location, scales))
	return best

## The judge's offer of `row` at `location` among `judged`, made a piece at a time.
func _begin_offer(row: EventDef, location: Location, judged: Array[EventPlan]) -> OfferJob:
	return _ground.begin_offer(row, location, judged)

## How many times over `location` weighs `def` (`LocationGround.scale()`), asked once a draw.
func _scale(def: EventDef, location: Location, scales: Dictionary) -> float:
	if not scales.has(def):
		scales[def] = {}
	var of_row: Dictionary = scales[def]
	if not of_row.has(location):
		of_row[location] = _ground.scale(def, location)
	var scale: float = of_row[location]
	return scale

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

## **The unit's open locations in an order of its own stream** (Fisher-Yates on
## `PlacementUnit.stream()`), the order a tie between two locations weighing a row alike is broken
## in, so no location always has first pick.
static func _open_of(unit: PlacementUnit) -> Array[Location]:
	var open: Array[Location] = []
	for location in unit.locations():
		if location.is_open():
			open.append(location)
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
