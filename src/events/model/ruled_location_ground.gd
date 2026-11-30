class_name RuledLocationGround
extends LocationGround
## **The day's ground as the dawn draw asks it** (`LocationGround`): a row's event at a location,
## left out where the day's rules invalidate it, and the location's own weight.
##
## - **The event** stands on a tile of the location the row fits (`LocationFit`), tried in an order
##   of the location's own stream, and is asked of the day's rules (`StreetInvalidation`) against
##   the plans it is handed and what the day stands. **Which tile, is a setting** (a mode is a
##   configuration): the unit draw takes the first tile no rule refuses, so nothing ranks a tile
##   by rows on other streets (`roomiest` false); the scripted rows take the first
##   tile with room all round, else the roomiest a rule leaves valid (`roomiest` true), else none.
##   With `roomiest` false the two spacings that never bend still hold, since
##   `StreetInvalidation.room()` refuses them: nothing within
##   `EventScheduler.EVENT_SPACING_ANY` of anything it is judged among, and nothing inside a lethal
##   row's field, either way round.
## - **A route is built inside its location's run where the setting says**
##   (`keeps_routes_on_the_run`, the unit draw's): a moving row's route stops at the far edge of
##   the junction boxes at its own street's ends (`Location.run()`), so everything that could come
##   near it stands in a unit its draw sees (inbox #1460 in silky-lemur). The drawn rows that move are the pacing
##   beats, the man shouting and the chatting mother, and the alley mouse: a beat of 8 tiles from a
##   tile near a street's end would run through the junction box and on past it, and is cut at the
##   box's far edge.
## - **The weight** (the player's "yes" to a weight per location, inbox #1185 in gentle-owl): a
##   precinct street as many times over as the walk's ground offers a precinct tile
##   (`RowGround.Weights.precinct()`, four), the street between two strands of the routes as many
##   times over for a costly wall as the ground offers a gap (`RowGround.Weights.gap()`, six), and
##   five times over for a row drawn to sack piles (the mouse) in an alley beside one
##   (`_PILE_EXTRA_COPIES` and one): the location's own ground alone. A row's weight on a kind of
##   ground is in the bag's fill already (`EventDef.weight_on()`, `UnitFills`) and is not counted
##   again here. And a row drawn to sack piles (`EventDef.is_drawn_to_sack_piles()`) is offered the
##   location's tiles beside a pile first (`_beside_a_pile_first()`), so it stands by the sacks
##   where the location reaches them.
##
## Handed the day, the day's seed, the map, the bodies the day stands (the seals and the region
## wall's, `DayEvents.standing()`), the walk's corridor, the fit (`LocationFit`), the day's rules,
## the walk's ground, whose weights and whose reading of a wall it asks (`RowGround.weights()`,
## `RowGround.is_a_wall_by_cost()`), and its two settings. It keeps no plan: what a candidate is
## judged among comes with each `offer()`. Model: no node.

## The preference of a row that `is_drawn_to_sack_piles()` (the alley mouse): an alley location beside a
## garbage-sack pile (`GarbageSacks.alley_pile_tiles()`, within `_PILE_ADJACENCY` tiles) weighs the row
## `_PILE_EXTRA_COPIES` and one times over (`scale()`), and the row it draws is offered its tiles
## beside the pile first.
const _PILE_ADJACENCY := 1
const _PILE_EXTRA_COPIES := 4

var _day := 0
var _base := 0
var _map: CityMap
var _standing: Array[EventPlan] = []
var _corridor: Corridor
var _fit: LocationFit
var _rules: StreetInvalidation
var _ground: RowGround
var _roomiest := true
var _keeps_routes_on_the_run := false
var _piles := {}
## Row -> the locations it stands nowhere in whatever else is placed: every tile it fits there was
## refused by the ground alone (`StreetInvalidation.last_refusal_reads_no_plan()`), which no plan
## judged among changes, so `offer()` answers null for the pair without building a candidate. Exact
## because the ground-only rules read only what the day's rules were built over (the calm rects as
## `CalmAreas.unused_ground()` answered at the dawn, the doors, the corridor and the map after the
## dawn's closures), and the stream a pair is built on is its own (`_stream_of()`), so skipping the
## ask moves no other draw.
var _nowhere := {}
## The list of plans the rules last read (`_reads()`).
var _read_last: Array[EventPlan] = []

## `ground` is the walk's ground (`RowGround`), the one `fit` is made over. The settings:
## `roomiest`, where no tile has room all round, take the roomiest a rule leaves valid (else the
## first tile no rule refuses); `keeps_routes_on_the_run`, a route is built inside its location's
## run (`Location.run()`).
func _init(day: int, base: int, map: CityMap, standing: Array[EventPlan], corridor: Corridor,
		fit: LocationFit, rules: StreetInvalidation, ground: RowGround, roomiest := true,
		keeps_routes_on_the_run := false) -> void:
	_day = day
	_base = base
	_map = map
	_standing = standing.duplicate()
	_corridor = corridor
	_fit = fit
	_rules = rules
	_ground = ground
	_roomiest = roomiest
	_keeps_routes_on_the_run = keeps_routes_on_the_run
	for tile in GarbageSacks.alley_pile_tiles(map, day):
		_piles[tile] = true

## Overrides LocationGround.offer.
func offer(def: EventDef, location: Location, among: Array[EventPlan]) -> EventPlan:
	var job := begin_offer(def, location, among)
	while not job.advance():
		pass
	return job.plan()

## Overrides LocationGround.begin_offer.
##
## The pieces are one candidate each (`_Offering`), so a row with many tiles to ask is not asked of
## them all in one go; `offer()` is this job run to its end, so the two answer the same.
func begin_offer(def: EventDef, location: Location, among: Array[EventPlan]) -> OfferJob:
	return _Offering.new(self, def, location, among, [] as Array[Vector2i], true)

## Overrides LocationGround.offer_on.
func offer_on(def: EventDef, location: Location, tiles: Array[Vector2i],
		among: Array[EventPlan]) -> EventPlan:
	if tiles.is_empty():
		return null
	var job := _Offering.new(self, def, location, among, tiles, false)
	while not job.advance():
		pass
	return job.plan()

## The stream a location's candidates for `def` are built on: seeded by the day, the location and the
## row alone, so the same row at the same location has the same route and facing whenever it is
## asked, and by whoever asks (the unit's draw, her walk's siting).
func _stream_of(def: EventDef, location: Location) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%s:%s" % [_base, location.tiles(), def.id()])
	return rng

## **The event `def` would be at `location`**: a candidate built on each of its tiles in the order
## handed, on the row's stream at the location, asked of the day's rules among `among` (and what
## the day stands); the first with room all round, or with `roomiest` off the first no rule
## refuses, else the roomiest a rule leaves valid, else null. **One tile is a piece**, and the
## rules read `among` again at each one, since another offer's pieces may have come between.
## Where `from_fit`, the tiles are the location's own for the row (`LocationFit.tiles()`, worked out
## by the first piece, in an order of the row's stream), and a row every tile of which the ground
## alone refuses is not asked there again (`_nowhere`).
class _Offering extends OfferJob:
	var _by: RuledLocationGround
	var _def: EventDef
	var _location: Location
	var _among: Array[EventPlan]
	var _from_fit := false
	var _fits: Array[Vector2i] = []
	var _rng: RandomNumberGenerator = null
	var _role := GameEnums.BlockerRole.NONE
	var _reach_context: Array[EventPlan] = []
	var _run := Rect2i()
	var _best: EventPlan = null
	var _best_room := -INF
	var _at := 0
	## Whether every candidate refused so far was refused by the ground alone.
	var _ground_alone_refused := true
	var _started := false
	var _plan: EventPlan = null
	var _done := false

	func _init(by: RuledLocationGround, def: EventDef, location: Location,
			among: Array[EventPlan], tiles: Array[Vector2i], from_fit: bool) -> void:
		_by = by
		_def = def
		_location = location
		_among = among
		_from_fit = from_fit
		_fits = tiles
		_done = from_fit and _by._is_nowhere(def, location)

	## Overrides OfferJob.advance.
	func advance() -> bool:
		if _done:
			return true
		if not _started:
			_started = true
			if _from_fit:
				_fits = _by._tiles_of(_def, _location)
				if _fits.is_empty():
					_done = true
					return true
			_rng = _by._stream_of(_def, _location)
			if _from_fit:
				for i in range(_fits.size() - 1, 0, -1):
					var j := _rng.randi_range(0, i)
					var kept := _fits[i]
					_fits[i] = _fits[j]
					_fits[j] = kept
				if _def.is_drawn_to_sack_piles():
					_fits = _by._beside_a_pile_first(_fits)
			_role = _by._role_of(_def)
			_reach_context = _by._judged_with_the_standing(_among)
			_run = _by._run_in(_location)
			return false
		if _at >= _fits.size():
			return _finish(_best)
		var tile := _fits[_at]
		_at += 1
		_by._reads(_reach_context)
		var candidate := _by._build(_def, tile, _rng, _run)
		if candidate:
			var room := _by._room(candidate, _role, tile, _among, _reach_context)
			if room == -INF:
				if not _by._last_refusal_reads_no_plan():
					_ground_alone_refused = false
			elif _by._is_good_enough(room):
				return _finish(candidate)
			elif room > _best_room:
				_best_room = room
				_best = candidate
		return false

	## Overrides OfferJob.plan.
	func plan() -> EventPlan:
		return _plan

	## Ends the offer with `found`; a row of the location's own tiles that came to nothing with every
	## candidate refused by the ground alone is remembered.
	func _finish(found: EventPlan) -> bool:
		_plan = found
		_done = true
		if _from_fit and found == null and _ground_alone_refused:
			_by._remember_nowhere(_def, _location)
		return true

## The tiles of `location` `def` may stand on (`LocationFit.tiles()`).
func _tiles_of(def: EventDef, location: Location) -> Array[Vector2i]:
	return _fit.tiles(def, location)

## `def`'s candidate at `tile` (`LocationFit.build()`).
func _build(def: EventDef, tile: Vector2i, rng: RandomNumberGenerator, run: Rect2i) -> EventPlan:
	return _fit.build(def, tile, rng, run)

## The role the day gives `def`.
func _role_of(def: EventDef) -> GameEnums.BlockerRole:
	return EventScheduler.role_for(def, _day)

## `among` with what the day stands besides, a new list.
func _judged_with_the_standing(among: Array[EventPlan]) -> Array[EventPlan]:
	var context := among.duplicate()
	context.append_array(_standing)
	return context

## The rect a route built for a candidate at `location` stays inside, none where the walk keeps
## routes to no run.
func _run_in(location: Location) -> Rect2i:
	return location.run() if _keeps_routes_on_the_run else Rect2i()

## Whether a candidate with `room` is the one offered, the search over the tiles ending there: it
## has room all round, or the walk takes the first no rule refuses.
func _is_good_enough(room: float) -> bool:
	return room == INF or not _roomiest

## Whether `def` is known to have no tile at `location` that the ground alone leaves valid.
func _is_nowhere(def: EventDef, location: Location) -> bool:
	var nowhere: Dictionary = _nowhere.get(def, {})
	return nowhere.has(location)

## Remembers that `def` has no tile at `location` that the ground alone leaves valid.
func _remember_nowhere(def: EventDef, location: Location) -> void:
	var nowhere: Dictionary = _nowhere.get(def, {})
	nowhere[location] = true
	_nowhere[def] = nowhere

## **Has the rules read the plans a candidate is judged among** (`StreetInvalidation.reads_among()`),
## once for as long as no other ask has read since: the rules keep what they read (the route line's
## cache of what stands by each piece) and rebuilding it for every candidate tile is what a whole
## offer never did. A draw's pieces ask with one list of their own (`_Offering`), and another
## offer that runs between two of them reads another list, which the next piece reads over again.
func _reads(around: Array[EventPlan]) -> void:
	if is_same(_read_last, around):
		return
	_read_last = around
	_rules.reads_among(around)

## The day's rules' room for `candidate` (`StreetInvalidation.room()`).
func _room(candidate: EventPlan, role: GameEnums.BlockerRole, tile: Vector2i,
		placed: Array[EventPlan], around: Array[EventPlan]) -> float:
	return _rules.room(candidate, role, tile, placed, around)

## Whether the last candidate the rules refused was refused with no plan read.
func _last_refusal_reads_no_plan() -> bool:
	return _rules.last_refusal_reads_no_plan()

## Overrides LocationGround.prepare.
func prepare(def: EventDef) -> void:
	_fit.prepare(def)

## Overrides LocationGround.scale.
func scale(def: EventDef, location: Location) -> float:
	var times := 1.0
	var segment := location.segment()
	var middle := _map.world_to_tile(location.centre())
	if segment and (_map.street_kind_at(true, middle) == GameEnums.StreetKind.PEDESTRIAN
			or _map.street_kind_at(false, middle) == GameEnums.StreetKind.PEDESTRIAN):
		times *= float(_ground.weights().precinct())
	if segment and _ground.is_a_wall_by_cost(def) and not def.ends_the_day() \
			and EventScheduler.role_for(def, _day) == GameEnums.BlockerRole.WALL \
			and _corridor != null and _corridor.is_in_a_gap(middle):
		times *= float(_ground.weights().gap())
	if def.is_drawn_to_sack_piles() and _beside_a_pile(location.tiles()):
		times *= float(_PILE_EXTRA_COPIES + 1)
	return times

## `tiles` with those within `_PILE_ADJACENCY` of a sack pile first, each half in the order
## it was handed.
func _beside_a_pile_first(tiles: Array[Vector2i]) -> Array[Vector2i]:
	var beside: Array[Vector2i] = []
	var rest: Array[Vector2i] = []
	for tile in tiles:
		if _beside_a_pile(Rect2i(tile, Vector2i.ONE)):
			beside.append(tile)
		else:
			rest.append(tile)
	beside.append_array(rest)
	return beside

## Whether a sack pile stands within `_PILE_ADJACENCY` tiles of `tiles`.
func _beside_a_pile(tiles: Rect2i) -> bool:
	for y in range(tiles.position.y - _PILE_ADJACENCY,
			tiles.end.y + _PILE_ADJACENCY):
		for x in range(tiles.position.x - _PILE_ADJACENCY,
				tiles.end.x + _PILE_ADJACENCY):
			if _piles.has(Vector2i(x, y)):
				return true
	return false
