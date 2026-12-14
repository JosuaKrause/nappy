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
## **An offer takes its steps one tile's judging at a time** (`begin_offer()`, `_Offer`): the tiles
## are laid out in an order of the location's own stream when it begins, and each candidate is built
## once, in order, and asked of the day's rules a rule at a time (`RoomAsk`), so a caller that can
## stop between two steps (the unit draw, working ahead of its turn) is never held for more than one
## rule's answer, or a piece of the line rule's. The whole offer is
## the same object taken to its end (`offer()`, `offer_on()`).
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

## The facts of a row `scale()` weighs a location by, the bits of `_facts_of()` and so of `weight_key()`.
const _WEIGHED_BY_THE_GAP := 1
const _DRAWN_TO_PILES := 2

## **One offer under way** (`RuledLocationGround.begin_offer()`): the candidates of the tiles it was
## handed, in that order, one tile's judging a step. A step builds the next candidate on the offer's
## own stream (so each is built once, in order, whatever was asked between two steps) and asks the
## day's rules of it; the offer ends where a candidate is taken (the first with room all round, or
## with `roomiest` off the first no rule refuses), or on the last tile with the roomiest a rule left
## valid, else none. Where it ends with none and the ground alone refused every candidate, it tells
## the ground (`_when_nowhere`).
class _Offer extends LocationOffer:
	var _def: EventDef
	var _role: GameEnums.BlockerRole
	var _fit: LocationFit
	var _rules: StreetInvalidation
	var _tiles: Array[Vector2i]
	var _rng: RandomNumberGenerator
	var _among: Array[EventPlan]
	## What the rules read it among: `_among` and what the day stands besides.
	var _reach_context: Array[EventPlan]
	var _run: Rect2i
	var _roomiest: bool
	var _when_nowhere: Callable
	## The next tile to build a candidate on, and the rules' ask of the candidate being judged.
	var _at := 0
	var _ask: RoomAsk = null
	var _candidate: EventPlan = null
	var _best: EventPlan = null
	var _best_room := -INF
	var _ground_alone_refused := true
	var _over := false

	func _init(def: EventDef, role: GameEnums.BlockerRole, fit: LocationFit,
			rules: StreetInvalidation, tiles: Array[Vector2i], rng: RandomNumberGenerator,
			among: Array[EventPlan], reach_context: Array[EventPlan], run: Rect2i, roomiest: bool,
			when_nowhere: Callable) -> void:
		_def = def
		_role = role
		_fit = fit
		_rules = rules
		_tiles = tiles
		_rng = rng
		_among = among
		_reach_context = reach_context
		_run = run
		_roomiest = roomiest
		_when_nowhere = when_nowhere

	## Overrides LocationOffer.advance.
	##
	## One step of the rules' ask of one candidate at most (`RoomAsk`: a rule's answer): where none
	## is under way the next tile a candidate can be built on is built and asked.
	func advance() -> void:
		if _over:
			return
		if not _rules.is_reading_among(_reach_context):
			_rules.reads_among(_reach_context)
		if _ask == null and not _begin_the_next_ask():
			_end(_best)
			return
		_ask.advance()
		if not _ask.is_done():
			return
		var room := _ask.room()
		if room == -INF:
			if not _ask.was_refused_by_the_ground_alone():
				_ground_alone_refused = false
		elif room == INF or not _roomiest:
			_end(_candidate)
			return
		elif room > _best_room:
			_best_room = room
			_best = _candidate
		_ask = null
		_candidate = null
		if _at >= _tiles.size():
			_end(_best)

	## Builds a candidate on the next tile one can be built on and begins the rules' ask of it.
	## False where no tile is left.
	func _begin_the_next_ask() -> bool:
		while _at < _tiles.size():
			var tile := _tiles[_at]
			_at += 1
			_candidate = _fit.build(_def, tile, _rng, _run)
			if _candidate:
				_ask = _rules.begin_room(_candidate, _role, tile, _among, _reach_context)
				return true
		return false

	## Overrides LocationOffer.is_done.
	func is_done() -> bool:
		return _over

	## The offer is over with `plan`.
	func _end(plan: EventPlan) -> void:
		_plan = plan
		_over = true
		if plan == null and _ground_alone_refused and _when_nowhere.is_valid():
			_when_nowhere.call()

var _day := 0
var _base := 0
var _map: CityMap
## Location -> what the location alone puts into a row's weight (`scale()`): `[precinct, gap]`, the
## precinct's copies (1.0 where it is none) and whether the location is a gap street's. The map, the
## corridor and the piles are the day's, fixed for the ground.
var _location_weights := {}
## Location -> whether a sack pile is beside its tiles, asked of the locations a row drawn to the piles
## weighs.
var _beside_piles := {}
## Row -> whether a gap street weighs it `Weights.gap()` times over (`scale()`), asked of the row once.
var _gap_rows := {}
var _standing: Array[EventPlan] = []
var _corridor: Corridor
var _fit: LocationFit
var _rules: StreetInvalidation
var _ground: RowGround
var _roomiest := true
var _keeps_routes_on_the_run := false
var _piles := {}

## Row -> the locations it stands nowhere in whatever else is placed: every tile it fits there was
## refused by the ground alone (`RoomAsk.was_refused_by_the_ground_alone()`), which no plan
## judged among changes, so `begin_offer()` answers null for the pair without building a candidate. Exact
## because the ground-only rules read only what the day's rules were built over (the calm rects as
## `CalmAreas.unused_ground()` answered at the dawn, the doors, the corridor and the map after the
## dawn's closures; the quiet ground is told once and only adds a refusal, so a location remembered as
## refused stays refused), and the stream a pair is built on is its own (`_stream_of()`), so skipping the
## ask moves no other draw.
var _nowhere := {}

## What `offer_on()` was last asked among (`_kept_context_among()`): each plan's instance id and
## `line_version()` in order, and the list the rules were read among.
var _kept_signature := PackedInt64Array()
var _kept_context: Array[EventPlan] = []
var _has_kept_context := false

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

## Overrides LocationGround.begin_offer.
##
## A pair the ground alone refuses (`_nowhere`) is answered at once, with no step to take; any other
## is an offer over the location's tiles in an order of its own stream, one tile's judging a step.
func begin_offer(def: EventDef, location: Location, among: Array[EventPlan]) -> LocationOffer:
	var nowhere: Dictionary = _nowhere.get(def, {})
	if nowhere.has(location):
		return LocationOffer.answered(null)
	var fits := _fit.tiles(def, location)
	if fits.is_empty():
		return LocationOffer.answered(null)
	var rng := _stream_of(def, location)
	for i in range(fits.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var kept := fits[i]
		fits[i] = fits[j]
		fits[j] = kept
	if def.is_drawn_to_sack_piles():
		fits = _beside_a_pile_first(fits)
	return _offer_over(def, location, fits, among, rng, _tell_nowhere.bind(def, location),
			_context_of(among))

## Overrides LocationGround.prepare.
func prepare() -> void:
	_rules.prepare()

## Overrides LocationGround.read_ahead.
func read_ahead(plans: Array[EventPlan]) -> void:
	_rules.read_ahead(plans)

## Overrides LocationGround.offer_on.
func offer_on(def: EventDef, location: Location, tiles: Array[Vector2i],
		among: Array[EventPlan]) -> EventPlan:
	if tiles.is_empty():
		return null
	var offer := _offer_over(def, location, tiles, among, _stream_of(def, location), Callable(),
			_kept_context_among(among))
	offer.finish()
	return offer.plan()

## **What the offers of one ask are read among** (`_Offer`'s `reach_context`): `among` and what the
## day stands besides, the one array handed again for as long as `among` is the list it was and every
## plan of it is the version it was (`EventPlan.line_version()`). The rules keep what they read of the
## list announced last (`StreetRule.reads_among()`) and take an array they were not told for another
## list, so a location offered after another among the same plans finds its readings made and the
## standing read is made once an ask rather than once a location. A plan that moved or was made again
## between two offers has a version of its own, so the list is another and is announced again. The
## order of the plans is part of the list: a rule reads it in order.
func _kept_context_among(among: Array[EventPlan]) -> Array[EventPlan]:
	if _is_kept_for(among):
		return _kept_context
	_kept_signature.resize(among.size() * 2)
	var at := 0
	for plan in among:
		_kept_signature[at] = plan.get_instance_id()
		_kept_signature[at + 1] = plan.line_version()
		at += 2
	_kept_context = among.duplicate()
	_kept_context.append_array(_standing)
	_has_kept_context = true
	return _kept_context

## Whether `among` holds the plans, in the order and at the versions, `_kept_context` was made of.
func _is_kept_for(among: Array[EventPlan]) -> bool:
	if not _has_kept_context or among.size() * 2 != _kept_signature.size():
		return false
	var at := 0
	for plan in among:
		if plan.get_instance_id() != _kept_signature[at] \
				or plan.line_version() != _kept_signature[at + 1]:
			return false
		at += 2
	return true

## `among` and what the day stands besides, as a list of its own: what a draw's offer is read among.
func _context_of(among: Array[EventPlan]) -> Array[EventPlan]:
	var context := among.duplicate()
	context.append_array(_standing)
	return context

## The stream a location's candidates for `def` are built on: seeded by the day, the location and the
## row alone, so the same row at the same location has the same route and facing whenever it is
## asked, and by whoever asks (the unit's draw, her walk's siting).
func _stream_of(def: EventDef, location: Location) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%s:%s" % [_base, location.tiles(), def.id()])
	return rng

## **The event `def` would be at `location`, as an offer to take the steps of**: a candidate built on
## each of `tiles` in the order handed, on `rng`, asked of the day's rules among `among` (and what the
## day stands); the first with room all round, or with `roomiest` off the first no rule refuses,
## else the roomiest a rule leaves valid, else none. `when_nowhere` (invalid for none) is called
## where it ends with none and the ground alone refused every candidate.
func _offer_over(def: EventDef, location: Location, tiles: Array[Vector2i],
		among: Array[EventPlan], rng: RandomNumberGenerator, when_nowhere: Callable,
		reach_context: Array[EventPlan]) -> _Offer:
	var run := location.run() if _keeps_routes_on_the_run else Rect2i()
	return _Offer.new(def, EventScheduler.role_for(def, _day), _fit, _rules, tiles, rng, among,
			reach_context, run, _roomiest, when_nowhere)

## Notes that `def` stands nowhere in `location` whatever else is placed (`_nowhere`).
func _tell_nowhere(def: EventDef, location: Location) -> void:
	var nowhere: Dictionary = _nowhere.get(def, {})
	nowhere[location] = true
	_nowhere[def] = nowhere

## Overrides LocationGround.scale.
##
## **A row reaches the weight only through its `weight_key()`**: the facts below are read off `_facts_of()`
## and nothing else of `def`, so a fact that weighs a location is a bit of the key.
func scale(def: EventDef, location: Location) -> float:
	var of_location := _weights_of(location)
	var facts := _facts_of(def)
	var times: float = of_location[0]
	if facts & _WEIGHED_BY_THE_GAP and of_location[1]:
		times *= float(_ground.weights().gap())
	if facts & _DRAWN_TO_PILES and _is_beside_a_pile(location):
		times *= float(_PILE_EXTRA_COPIES + 1)
	return times

## What `location` alone puts into a row's weight, worked out the first time it is asked: the
## precinct's copies of a street on a precinct and whether it is a street in a gap between two strands
## of the routes. Every row asks the same of a location.
func _weights_of(location: Location) -> Array:
	if not _location_weights.has(location):
		var precinct := 1.0
		var in_a_gap := false
		if location.segment():
			var middle := _map.world_to_tile(location.centre())
			if _map.street_kind_at(true, middle) == GameEnums.StreetKind.PEDESTRIAN \
					or _map.street_kind_at(false, middle) == GameEnums.StreetKind.PEDESTRIAN:
				precinct = float(_ground.weights().precinct())
			in_a_gap = _corridor != null and _corridor.is_in_a_gap(middle)
		_location_weights[location] = [precinct, in_a_gap]
	var kept: Array = _location_weights[location]
	return kept

## Whether a sack pile is beside the tiles of `location`, asked once.
func _is_beside_a_pile(location: Location) -> bool:
	if not _beside_piles.has(location):
		_beside_piles[location] = _beside_a_pile(location.tiles())
	var beside: bool = _beside_piles[location]
	return beside

## Overrides LocationGround.weight_key.
##
## A row weighs a location by the location (`_weights_of()`) and by the facts of the row `_facts_of()`
## names, which `scale()` reads of a row and nothing else: the key is those facts.
func weight_key(def: EventDef) -> Variant:
	return _facts_of(def)

## The facts of `def` that `scale()` weighs a location by, as bits: the one place a row's weight reads the
## row, so `weight_key()` and `scale()` cannot differ in what they read.
func _facts_of(def: EventDef) -> int:
	var facts := 0
	if _is_weighed_by_the_gap(def):
		facts |= _WEIGHED_BY_THE_GAP
	if def.is_drawn_to_sack_piles():
		facts |= _DRAWN_TO_PILES
	return facts

## Whether a street in a gap weighs `def` `Weights.gap()` times over: a wall by what it costs that
## does not end the day, placed as a wall. Asked of the row once.
func _is_weighed_by_the_gap(def: EventDef) -> bool:
	if not _gap_rows.has(def):
		_gap_rows[def] = _ground.is_a_wall_by_cost(def) and not def.ends_the_day() \
				and EventScheduler.role_for(def, _day) == GameEnums.BlockerRole.WALL
	var weighed: bool = _gap_rows[def]
	return weighed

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
