extends RefCounted
## `RuledLocationGround`'s two settings, the judge as the unit draw and the scripted rows each
## make it: with `roomiest` false it takes the first tile no rule refuses, cramped or not, and with
## it true the first with room all round, else the roomiest; and with `keeps_routes_on_the_run` a
## route is built inside its location's run (`Location.run()`), with it false on no bound. And a
## location's weight is its own ground's alone, a row's weight on a kind of ground left to the bag.
## And a costly wall is weighed where the judge has no corridor (the escape's walk has none, so no
## gap between its strands to weigh). And tiles a caller brings (`offer_on()`, a beat her walk
## lays) are asked in the order handed. And a row every tile of a location refuses by the ground
## alone is not asked there again, whatever plans it is judged among. And an offer is taken a step at a
## time, one tile's judging a step: it answers what the whole offer answers, builds each candidate
## once and in order whatever is asked between two steps, announces its list to the rules again
## only where another ask has announced its own, and tells the ground-alone memo once, at its end.
##
## Run with stand-ins for what it is handed: the fit (`_Fit`, whose tiles a check sets and which
## records each build and its bound), the day's rules (`_Rules`, the room of each tile set by
## hand) and, for a location's weight, the map (`_Map`, every street an ordinary one, `_PrecinctMap`,
## every street a precinct, and `_AlleyMap`, a square of alleys with sack piles); the
## location is real (`Location`, state), on a street made by hand on the lattice's numbers, and so
## is the walk's ground the weight asks (`RowGround`, its weights and its reading of a wall handed
## to it, plain data).

func run(t: TestRunner) -> void:
	_test_the_first_allowed_tile_or_the_roomiest(t)
	_test_a_route_is_built_inside_its_run(t)
	_test_a_locations_weight_is_its_grounds_alone(t)
	_test_a_costly_wall_is_weighed_with_no_corridor(t)
	_test_a_locations_weight_is_the_same_whichever_row_asks_first(t)
	_test_rows_with_one_weight_key_weigh_every_location_alike(t)
	_test_tiles_brought_are_asked_in_the_order_handed(t)
	_test_a_row_only_the_ground_refuses_is_not_asked_again(t)
	_test_an_offer_is_taken_one_tiles_judging_a_step(t)
	_test_an_offer_stepped_answers_what_the_whole_offer_answers(t)
	_test_an_offer_takes_the_rules_ask_of_a_candidate_a_step_at_a_time(t)
	_test_an_offer_builds_each_candidate_once_whatever_is_asked_between_steps(t)
	_test_an_offer_announces_its_list_again_only_where_another_was_announced(t)
	_test_the_ground_alone_memo_is_told_at_the_end_of_an_offer(t)

const ROOMY := INF
const CRAMPED := 100.0
const CRAMPEDER := 50.0
const NONE: Array[EventPlan] = []

class _Fit extends LocationFit:
	var offered: Array[Vector2i] = []
	## The tiles built on, in the order built, the row each was built for, and the bound each was
	## handed.
	var built: Array[Vector2i] = []
	var built_for: Array[String] = []
	## What each build drew from the stream it was handed, in the order built.
	var drawn: Array[int] = []
	var bounds: Array[Rect2i] = []

	func _init() -> void:
		super(1, null, null, null)

	## Overrides LocationFit.tiles.
	func tiles(_def: EventDef, _location: Location) -> Array[Vector2i]:
		return offered.duplicate()

	## Overrides LocationFit.build.
	func build(def: EventDef, tile: Vector2i, rng: RandomNumberGenerator,
			within := Rect2i()) -> EventPlan:
		drawn.append(rng.randi())
		built.append(tile)
		built_for.append(def.id())
		bounds.append(within)
		return EventPlan.new(def, Vector2(tile) * Tuning.TILE_SIZE)

## A rules' ask that takes `steps` steps before it answers `answer`, as the line rule's does.
class _SlowAsk extends RoomAsk:
	var _steps_left: int
	var _answer: float

	func _init(steps: int, answer: float) -> void:
		super([] as Array[StreetRule], null, Vector2i.ZERO, [] as Array[EventPlan],
				[] as Array[EventPlan], Callable(), Callable())
		_steps_left = steps
		_answer = answer

	## Overrides RoomAsk.advance.
	func advance() -> void:
		_steps_left = maxi(_steps_left - 1, 0)

	## Overrides RoomAsk.is_done.
	func is_done() -> bool:
		return _steps_left <= 0

	## Overrides RoomAsk.room.
	func room() -> float:
		return _answer

	## Overrides RoomAsk.was_refused_by_the_ground_alone.
	func was_refused_by_the_ground_alone() -> bool:
		return false

class _Rules extends StreetInvalidation:
	## Tile -> its room, `-INF` for one a rule refuses.
	var rooms := {}
	## The tiles whose refusal is the ground's alone, which no plan judged among changes.
	var by_the_ground_alone := {}
	## The tiles asked, in the order asked, and how many lists were announced.
	var asked: Array[Vector2i] = []
	var announcements := 0
	## How many steps the rules' ask of a candidate takes (0: answered at once).
	var steps_a_room := 0

	func _init() -> void:
		super(null, null, [] as Array[Rect2], PackedVector2Array(), null)

	## Overrides StreetInvalidation.begin_room.
	func begin_room(_candidate: EventPlan, _role: GameEnums.BlockerRole, tile: Vector2i,
			_placed: Array[EventPlan], _around: Array[EventPlan]) -> RoomAsk:
		asked.append(tile)
		if steps_a_room > 0:
			return _SlowAsk.new(steps_a_room, float(rooms[tile]))
		return RoomAsk.answered(float(rooms[tile]), by_the_ground_alone.has(tile))

	## Overrides StreetInvalidation.reads_among.
	func reads_among(around: Array[EventPlan]) -> void:
		announcements += 1
		super(around)

class _Map extends CityMap:
	func _init() -> void:
		super(Lattices.game())

	## Overrides CityMap.street_kind_at.
	func street_kind_at(_vertical: bool, _tile: Vector2i) -> GameEnums.StreetKind:
		return GameEnums.StreetKind.ORDINARY

## A map every street of which is a precinct.
class _PrecinctMap extends CityMap:
	func _init() -> void:
		super(Lattices.game())

	## Overrides CityMap.street_kind_at.
	func street_kind_at(_vertical: bool, _tile: Vector2i) -> GameEnums.StreetKind:
		return GameEnums.StreetKind.PEDESTRIAN

## A map of alley tiles alone, `ALLEYS` square: every tile of it is one a sack may stand on
## (`GarbageSacks.alley_pile_tiles()`), and its city seed is fixed, so which tiles hold a pile is the same
## on every run. No street of it is a precinct.
class _AlleyMap extends CityMap:
	const ALLEYS := 16

	func _init() -> void:
		super(Lattices.game())

	## Overrides WorldMap.size_in_tiles.
	func size_in_tiles() -> Vector2i:
		return Vector2i(ALLEYS, ALLEYS)

	## Overrides CityMap.tile_types.
	func tile_types() -> PackedByteArray:
		var types := PackedByteArray()
		types.resize(ALLEYS * ALLEYS)
		types.fill(GameEnums.TileType.ALLEY)
		return types

	## Overrides CityMap.tile_at.
	func tile_at(_tile: Vector2i) -> GameEnums.TileType:
		return GameEnums.TileType.ALLEY

	## Overrides CityMap.city_seed.
	func city_seed() -> int:
		return 11

	## Overrides CityMap.street_kind_at.
	func street_kind_at(_vertical: bool, _tile: Vector2i) -> GameEnums.StreetKind:
		return GameEnums.StreetKind.ORDINARY

## A corridor every street of which is a gap between two strands of the routes.
class _GapCorridor extends Corridor:
	## Overrides Corridor.is_in_a_gap.
	func is_in_a_gap(_tile: Vector2i) -> bool:
		return true

static func _location() -> Location:
	var segment := StreetNetwork.Segment.new(Lattices.game(), Vector2i(1, 1), true)
	var tiles := Rect2i(segment.tile_rect().position, Vector2i(3, 2))
	return Location.new(segment, 0, tiles, Vector2(tiles.position) * Tuning.TILE_SIZE,
			PlacementView.View.ON_THE_ROUTE, true, Location.Kind.SIDEWALK)

## A section of the carriageway, the street's whole width, as `StreetLocations` lays one: where a
## row that takes a section stands.
static func _section() -> Location:
	var segment := StreetNetwork.Segment.new(Lattices.game(), Vector2i(1, 1), true)
	var rect := segment.tile_rect()
	var tiles := Rect2i(rect.position, Vector2i(3, rect.size.y))
	return Location.new(segment, 0, tiles, Vector2(tiles.get_center()) * Tuning.TILE_SIZE,
			PlacementView.View.ON_THE_ROUTE, true, Location.Kind.SECTION)

static func _judge(fit: _Fit, rules: _Rules, roomiest: bool,
		on_the_run := false) -> RuledLocationGround:
	var standing: Array[EventPlan] = []
	return RuledLocationGround.new(1, 7, null, standing, null, fit, rules, null, roomiest,
			on_the_run)

## The tile `plan` stands on.
static func _tile_of(plan: EventPlan) -> Vector2i:
	return Vector2i(plan.placed_at() / Tuning.TILE_SIZE)

func _test_the_first_allowed_tile_or_the_roomiest(t: TestRunner) -> void:
	var cafe := Shipped.rows().by_id("cafe_tables")
	var refused := Vector2i(20, 14)
	var cramped := Vector2i(21, 14)
	var crampeder := Vector2i(22, 14)
	var rules := _Rules.new()
	rules.rooms = {refused: -INF, cramped: CRAMPED, crampeder: CRAMPEDER}
	var fit := _Fit.new()
	fit.offered = [refused, cramped, crampeder] as Array[Vector2i]
	var first := _judge(fit, rules, false).offer(cafe, _location(), NONE)
	var first_allowed := Vector2i(-1, -1)
	for tile in fit.built:
		if tile != refused:
			first_allowed = tile
			break
	t.check(first != null and _tile_of(first) == first_allowed and fit.built.back() == first_allowed,
			"with roomiest off, the first tile tried that no rule refuses is taken, cramped or not, "
			+ "and no tile after it is tried (%s of %s)" % [first_allowed, fit.built])
	fit.built.clear()
	var roomiest := _judge(fit, rules, true).offer(cafe, _location(), NONE)
	t.check(roomiest != null and _tile_of(roomiest) == cramped and fit.built.size() == 3,
			"with it on, every tile is tried and the roomiest a rule leaves valid is taken")
	rules.rooms[crampeder] = ROOMY
	fit.built.clear()
	roomiest = _judge(fit, rules, true).offer(cafe, _location(), NONE)
	t.check(roomiest != null and _tile_of(roomiest) == crampeder,
			"and a tile with room all round is taken over any cramped one")
	rules.rooms = {refused: -INF, cramped: -INF, crampeder: -INF}
	t.check(_judge(fit, rules, false).offer(cafe, _location(), NONE) == null
			and _judge(fit, rules, true).offer(cafe, _location(), NONE) == null,
			"either way, a location every tile of which a rule refuses takes nothing")

func _test_a_route_is_built_inside_its_run(t: TestRunner) -> void:
	var walker := Shipped.rows().by_id("dog_walker")
	var only := Vector2i(21, 14)
	var rules := _Rules.new()
	rules.rooms = {only: ROOMY}
	var fit := _Fit.new()
	fit.offered = [only] as Array[Vector2i]
	var location := _location()
	_judge(fit, rules, false, true).offer(walker, location, NONE)
	t.check(fit.bounds == ([location.run()] as Array[Rect2i]) and location.run().has_area(),
			"on the run, a route is built inside its location's run (%s)" % location.run())
	fit.bounds.clear()
	_judge(fit, rules, true, false).offer(walker, location, NONE)
	t.check(fit.bounds == ([Rect2i()] as Array[Rect2i]), "and off it, on no bound")

## **A location's weight is its own ground's alone** (`scale()`): a row weighed at a half on a
## street (`EventDraft.weighed_on()`) scales at one on an ordinary sidewalk location, since its weight
## on a kind of ground is in the bag's fill already (`UnitFills`) and is not counted again here.
func _test_a_locations_weight_is_its_grounds_alone(t: TestRunner) -> void:
	var draft := EventDraft.new("light", Lattices.game())
	draft.plays(EventDef.Role.SCENERY)
	draft.ground([GameEnums.TileType.SIDEWALK] as Array[int])
	draft.weighed_on(PlacementGround.Kind.STREET, 0.5)
	var row := draft.build()
	var ground := RowGround.new(null, null, true, RowGround.Weights.new(),
			func(_def: EventDef) -> bool: return false)
	var standing: Array[EventPlan] = []
	var judge := RuledLocationGround.new(1, 7, _Map.new(), standing, null, _Fit.new(), _Rules.new(),
			ground, false, true)
	t.check(judge.scale(row, _location()) == 1.0,
			"a row weighed at a half on a street scales at one on an ordinary sidewalk (%.2f)"
			% judge.scale(row, _location()))

## **A costly wall is weighed with no corridor**: a walk with no corridor has no gap between strands,
## so a wall by cost that does not end the day (the army truck, on the escape's day) weighs its
## location's own ground alone and the gap's weight is skipped; asked of a null corridor it was a
## call on nothing.
func _test_a_costly_wall_is_weighed_with_no_corridor(t: TestRunner) -> void:
	var truck := Shipped.rows().by_id("military_convoy")
	var day := DaySpec.CITY_DAY
	t.check(EventScheduler.role_for(truck, day) == GameEnums.BlockerRole.WALL and not truck.ends_the_day(),
			"the army truck is a wall that does not end the day on the escape's day")
	var ground := RowGround.new(null, null, true, RowGround.Weights.new(),
			func(_def: EventDef) -> bool: return true)
	var standing: Array[EventPlan] = []
	var judge := RuledLocationGround.new(day, 7, _Map.new(), standing, null, _Fit.new(), _Rules.new(),
			ground, false, false)
	var section := _section()
	t.check(judge.scale(truck, section) == 1.0,
			"at a section of the carriageway, where the truck stands, it weighs the location's own "
			+ "ground alone, the gap's weight skipped (%.2f)" % judge.scale(truck, section))

## **A location's weight is the same whichever row asks first**: what the location alone puts into
## it (the precinct's copies, whether it is a gap street) and what the row alone asks of it (whether
## a gap street weighs it) are each worked out once, so a row that asks first leaves a mark on the
## other's answer if either is kept under the wrong key. On a street of precincts in a gap a wall by
## cost weighs the precinct's copies and the gap's, a row that is none the precinct's alone, and a
## location with no street the weight of one, whoever asked before.
func _test_a_locations_weight_is_the_same_whichever_row_asks_first(t: TestRunner) -> void:
	var truck := Shipped.rows().by_id("military_convoy")
	var cafe := Shipped.rows().by_id("cafe_tables")
	var day := DaySpec.CITY_DAY
	var weights := RowGround.Weights.of(4, 1, 1, 6, 1)
	var by_cost := func(def: EventDef) -> bool: return def == truck
	var ground := RowGround.new(null, null, true, weights, by_cost)
	var standing: Array[EventPlan] = []
	var judge := RuledLocationGround.new(day, 7, _PrecinctMap.new(), standing, _GapCorridor.new(),
			_Fit.new(), _Rules.new(), ground, false, false)
	var section := _section()
	var street_less := Location.new(null, 0, section.tiles(), section.centre(),
			PlacementView.View.ON_THE_ROUTE, true, Location.Kind.OPEN)
	t.check(EventScheduler.role_for(truck, day) == GameEnums.BlockerRole.WALL and not truck.ends_the_day()
			and by_cost.call(truck) and not by_cost.call(cafe),
			"the army truck is a wall by cost that does not end the day and the cafe is not one")
	var truck_first := judge.scale(truck, section)
	var cafe_after := judge.scale(cafe, section)
	t.check(truck_first == 24.0 and cafe_after == 4.0,
			"a wall by cost weighs a precinct's copies and a gap's (%.1f), and the cafe asking after it "
			% truck_first + "the precinct's alone (%.1f)" % cafe_after)
	var other := RuledLocationGround.new(day, 7, _PrecinctMap.new(), standing, _GapCorridor.new(),
			_Fit.new(), _Rules.new(), ground, false, false)
	var cafe_first := other.scale(cafe, section)
	var truck_after := other.scale(truck, section)
	t.check(cafe_first == 4.0 and truck_after == 24.0,
			"and the same asked the other way round (%.1f, %.1f)" % [cafe_first, truck_after])
	t.check(other.scale(truck, street_less) == 1.0 and other.scale(cafe, street_less) == 1.0
			and judge.scale(truck, street_less) == 1.0,
			"a location with no street weighs one whichever row asks, the precinct and the gap are a street's")
	t.check(judge.scale(truck, section) == 24.0 and judge.scale(cafe, section) == 4.0,
			"and asked again the answers stand")

## **Rows with one weight key weigh every location alike** (`weight_key()`): over every row of the
## catalogue, on streets that are precincts or ordinary, in a gap or not, on a day the walls of a
## costly kind are drawn, whichever of a key's rows is asked, a location weighs them the same, and the
## keys tell the rows apart that weigh a gap street differently.
func _test_rows_with_one_weight_key_weigh_every_location_alike(t: TestRunner) -> void:
	var day := DaySpec.CITY_DAY
	var weights := RowGround.Weights.of(4, 1, 1, 6, 1)
	var by_cost := func(def: EventDef) -> bool: return hash(def.id()) % 2 == 0
	var ground := RowGround.new(null, null, true, weights, by_cost)
	var section := _section()
	var street_less := Location.new(null, 0, section.tiles(), section.centre(),
			PlacementView.View.ON_THE_ROUTE, true, Location.Kind.OPEN)
	var locations: Array[Location] = [section, street_less]
	var maps: Array[CityMap] = [_Map.new(), _PrecinctMap.new()]
	var corridors: Array[Corridor] = [null, _GapCorridor.new()]
	var keys := {}
	var alike := true
	var compared := 0
	var standing: Array[EventPlan] = []
	# A map of alleys with sack piles on a day that has them, a location beside the first pile and one
	# beside none: the weight a pile gives is a pile's side of a location, so rows of one key must weigh
	# both alike.
	var run_day := Tuning.RUN_LENGTH_DAYS
	var city := _AlleyMap.new()
	var piles := GarbageSacks.alley_pile_tiles(city, run_day)
	t.check(piles.size() > 2 and piles.size() < _AlleyMap.ALLEYS * _AlleyMap.ALLEYS / 2,
			"the alley map has some sack piles on the last day and some tiles without (%d)" % piles.size())
	var pile := piles[0]
	var bare := Vector2i(-1, -1)
	for y in _AlleyMap.ALLEYS - 2:
		for x in _AlleyMap.ALLEYS - 2:
			var block := Rect2i(x, y, 3, 3).grow(1)
			var holds := false
			for other in piles:
				holds = holds or block.has_point(other)
			if not holds and bare.x < 0:
				bare = Vector2i(x, y)
	t.check(bare.x >= 0, "and a block of them with no pile within reach")
	var beside := Location.new(null, 0, Rect2i(pile - Vector2i.ONE, Vector2i(3, 3)),
			Vector2(pile) * Tuning.TILE_SIZE, PlacementView.View.ON_THE_ROUTE, true, Location.Kind.OPEN)
	var far := Location.new(null, 0, Rect2i(bare, Vector2i(3, 3)), Vector2(bare) * Tuning.TILE_SIZE,
			PlacementView.View.ON_THE_ROUTE, true, Location.Kind.OPEN)
	var pile_locations: Array[Location] = [section, beside, far]
	var cases := []
	for map in maps:
		for corridor in corridors:
			cases.append([RuledLocationGround.new(day, 7, map, standing, corridor, _Fit.new(),
					_Rules.new(), ground, false, false), locations])
	for corridor in corridors:
		cases.append([RuledLocationGround.new(run_day, 7, city, standing, corridor, _Fit.new(),
				_Rules.new(), ground, false, false), pile_locations])
	for one: Array in cases:
		var judge: RuledLocationGround = one[0]
		var where: Array[Location] = one[1]
		var first_of := {}
		for def in CatalogueRows.every():
			var key: Variant = judge.weight_key(def)
			keys[key] = true
			if not first_of.has(key):
				first_of[key] = def
				continue
			var first: EventDef = first_of[key]
			for location in where:
				compared += 1
				alike = alike and judge.scale(def, location) == judge.scale(first, location)
	var mouse := Shipped.rows().by_id("alley_mouse")
	var piled := RuledLocationGround.new(run_day, 7, city, standing, null, _Fit.new(), _Rules.new(),
			ground, false, false)
	t.check(piled.scale(mouse, beside) == 5.0 and piled.scale(mouse, far) == 1.0,
			"the mouse weighs a location beside a pile five times over and one far from it once (%.1f, %.1f)"
			% [piled.scale(mouse, beside), piled.scale(mouse, far)])
	t.check(compared > 100 and alike,
			"rows of one key weigh every location alike, over %d comparisons" % compared)
	t.check(keys.size() == 3,
			"and the keys tell apart a plain row, a wall the gap weighs and a row drawn to the piles (%d keys)"
			% keys.size())

## **Tiles a caller brings are asked in the order it hands them** (`offer_on()`, for a beat her walk
## lays): the first the rules leave valid answers whatever the rooms of the ones after it, no tile
## after it is tried, none is shuffled, and tiles every rule refuses answer null.
func _test_tiles_brought_are_asked_in_the_order_handed(t: TestRunner) -> void:
	var cafe := Shipped.rows().by_id("cafe_tables")
	var refused := Vector2i(20, 14)
	var cramped := Vector2i(21, 14)
	var roomy := Vector2i(22, 14)
	var rules := _Rules.new()
	rules.rooms = {refused: -INF, cramped: CRAMPED, roomy: ROOMY}
	var fit := _Fit.new()
	var handed: Array[Vector2i] = [refused, cramped, roomy]
	var asked := _judge(fit, rules, false).offer_on(cafe, _location(), handed, NONE)
	t.check(asked != null and _tile_of(asked) == cramped and fit.built == ([refused, cramped] as Array[Vector2i]),
			"the first tile no rule refuses answers, in the order handed, and none after it is tried (%s)"
			% [fit.built])
	var backwards: Array[Vector2i] = [roomy, cramped]
	fit.built.clear()
	var other := _judge(fit, rules, false).offer_on(cafe, _location(), backwards, NONE)
	t.check(other != null and _tile_of(other) == roomy and fit.built == ([roomy] as Array[Vector2i]),
			"and a different order answers a different tile")
	rules.rooms = {refused: -INF, cramped: -INF, roomy: -INF}
	t.check(_judge(fit, rules, false).offer_on(cafe, _location(), handed, NONE) == null,
			"tiles every rule refuses answer nothing")
	t.check(_judge(fit, rules, false).offer_on(cafe, _location(), [] as Array[Vector2i], NONE) == null,
			"and no tiles answer nothing")

## **A row every tile of a location refuses by the ground alone is asked there once**: the refusal
## (the calm ground, the doors) is the same among any plans, so a second ask builds no candidate and
## answers null. A row refused there by a plan, or by the ground on one tile and a plan on another,
## is asked again, since other plans can leave it room; another location and another row are asked
## as ever; and a tile the rules allow answers however the ones before it were refused.
func _test_a_row_only_the_ground_refuses_is_not_asked_again(t: TestRunner) -> void:
	var cafe := Shipped.rows().by_id("cafe_tables")
	var stall := Shipped.rows().by_id("market_stall")
	var first := Vector2i(20, 14)
	var second := Vector2i(21, 14)
	var rules := _Rules.new()
	rules.rooms = {first: -INF, second: -INF}
	rules.by_the_ground_alone = {first: true, second: true}
	var fit := _Fit.new()
	fit.offered = [first, second] as Array[Vector2i]
	var judge := _judge(fit, rules, false)
	var location := _location()
	t.check(judge.offer(cafe, location, NONE) == null and fit.built.size() == 2,
			"a row the ground alone refuses on every tile of a location answers nothing")
	var beside: Array[EventPlan] = [EventPlan.new(stall, Vector2(3000, 3000))]
	t.check(judge.offer(cafe, location, beside) == null and fit.built.size() == 2,
			"and asked there again, among other plans, builds no candidate (%d built)" % fit.built.size())
	t.check(judge.offer(cafe, _section(), NONE) == null and fit.built.size() == 4,
			"another location of the day is asked as ever")
	t.check(judge.offer(stall, location, NONE) == null and fit.built.size() == 6,
			"and so is another row at the same location")
	rules.by_the_ground_alone = {first: true}
	var by_a_plan := _judge(fit, rules, false)
	t.check(by_a_plan.offer(cafe, location, NONE) == null and fit.built.size() == 8
			and by_a_plan.offer(cafe, location, beside) == null and fit.built.size() == 10,
			"a row a plan refuses on one tile is asked again, since another plan may leave it room")
	rules.rooms[second] = ROOMY
	rules.by_the_ground_alone = {first: true}
	var open := _judge(fit, rules, false).offer(cafe, location, NONE)
	t.check(open != null and _tile_of(open) == second,
			"a tile the rules allow answers, however the ones before it were refused")


## **An offer is taken one tile's judging a step** (`LocationOffer.advance()`): making one builds
## nothing, each step builds one candidate and asks the rules of it once, and the offer is over at the
## tile that is taken or the last one.
func _test_an_offer_is_taken_one_tiles_judging_a_step(t: TestRunner) -> void:
	var cafe := Shipped.rows().by_id("cafe_tables")
	var tiles: Array[Vector2i] = [Vector2i(20, 14), Vector2i(21, 14), Vector2i(22, 14)]
	var rules := _Rules.new()
	rules.rooms = {tiles[0]: CRAMPED, tiles[1]: -INF, tiles[2]: CRAMPEDER}
	var fit := _Fit.new()
	fit.offered = tiles.duplicate()
	var offer := _judge(fit, rules, true).begin_offer(cafe, _location(), NONE)
	t.check(not offer.is_done() and fit.built.is_empty() and rules.asked.is_empty(),
			"making an offer builds no candidate and asks the rules nothing")
	offer.advance()
	t.check(not offer.is_done() and fit.built.size() == 1 and rules.asked.size() == 1,
			"a step builds one candidate and asks the rules of it once")
	offer.advance()
	t.check(not offer.is_done() and fit.built.size() == 2 and rules.asked.size() == 2,
			"and the next step the next")
	offer.advance()
	t.check(offer.is_done() and fit.built.size() == 3 and rules.asked.size() == 3 and offer.plan() != null,
			"the offer is over on the last tile, with the roomiest the rules left valid")
	offer.advance()
	t.check(fit.built.size() == 3, "and a step of an offer that is over does nothing")
	rules.rooms = {tiles[0]: CRAMPED, tiles[1]: CRAMPEDER, tiles[2]: CRAMPEDER}
	fit.built.clear()
	rules.asked.clear()
	var first := _judge(fit, rules, false).begin_offer(cafe, _location(), NONE)
	first.advance()
	t.check(first.is_done() and first.plan() != null and rules.asked.size() == 1,
			"with roomiest off the offer is over at the first tile no rule refuses")

## **A step of an offer is a step of its candidate's rules' ask**: a candidate whose ask takes three
## steps is built once, and the offer is not over until the third; the next candidate is built only
## once the ask of the first is over; and a candidate no rule refuses ends the offer in its own step.
func _test_an_offer_takes_the_rules_ask_of_a_candidate_a_step_at_a_time(t: TestRunner) -> void:
	var cafe := Shipped.rows().by_id("cafe_tables")
	var tiles: Array[Vector2i] = [Vector2i(20, 14), Vector2i(21, 14)]
	var rules := _Rules.new()
	rules.steps_a_room = 3
	rules.rooms = {tiles[0]: -INF, tiles[1]: ROOMY}
	var fit := _Fit.new()
	fit.offered = tiles.duplicate()
	var offer := _judge(fit, rules, true).begin_offer(cafe, _location(), NONE)
	offer.advance()
	offer.advance()
	t.check(fit.built.size() == 1 and rules.asked.size() == 1 and not offer.is_done(),
			"two steps of a three-step ask build one candidate, ask the rules of it once, and end nothing")
	offer.advance()
	t.check(fit.built.size() == 1 and not offer.is_done(),
			"the third step ends the first candidate's ask, which refused it: the offer goes on")
	offer.advance()
	t.check(fit.built.size() == 2 and rules.asked.size() == 2 and not offer.is_done(),
			"the next step builds the next candidate")
	offer.advance()
	offer.advance()
	t.check(offer.is_done() and offer.plan() != null and _tile_of(offer.plan()) == tiles[1],
			"and its ask's third step ends the offer with it")

## **A stepped offer answers what the whole offer answers**, whatever the rooms and under both
## settings: the offer is the one object, and `offer()` is it finished.
func _test_an_offer_stepped_answers_what_the_whole_offer_answers(t: TestRunner) -> void:
	var cafe := Shipped.rows().by_id("cafe_tables")
	var tiles: Array[Vector2i] = [Vector2i(20, 14), Vector2i(21, 14), Vector2i(22, 14),
			Vector2i(23, 14)]
	var tables: Array[Dictionary] = [
		{tiles[0]: -INF, tiles[1]: -INF, tiles[2]: -INF, tiles[3]: -INF},
		{tiles[0]: CRAMPED, tiles[1]: -INF, tiles[2]: CRAMPEDER, tiles[3]: CRAMPED},
		{tiles[0]: -INF, tiles[1]: CRAMPEDER, tiles[2]: ROOMY, tiles[3]: CRAMPED},
		{tiles[0]: ROOMY, tiles[1]: ROOMY, tiles[2]: ROOMY, tiles[3]: ROOMY},
		{tiles[0]: -INF, tiles[1]: -INF, tiles[2]: -INF, tiles[3]: CRAMPEDER},
	]
	var agree := true
	var seen := ""
	for table in tables:
		for roomiest: bool in [false, true]:
			var rules := _Rules.new()
			rules.rooms = table
			var fit := _Fit.new()
			fit.offered = tiles.duplicate()
			var whole := _judge(fit, rules, roomiest).offer(cafe, _location(), NONE)
			var built_whole := fit.built.duplicate()
			var drawn_whole := fit.drawn.duplicate()
			var other_fit := _Fit.new()
			other_fit.offered = tiles.duplicate()
			var stepped := _judge(other_fit, rules, roomiest).begin_offer(cafe, _location(), NONE)
			while not stepped.is_done():
				stepped.advance()
			var same := (whole == null) == (stepped.plan() == null) \
					and (whole == null or _tile_of(whole) == _tile_of(stepped.plan())) \
					and other_fit.built == built_whole and other_fit.drawn == drawn_whole
			agree = agree and same
			if not same:
				seen = "%s roomiest %s" % [table, roomiest]
	t.check(agree, "an offer taken a step at a time answers what the whole offer answers, builds "
			+ "the same candidates, under both settings (%s)" % seen)

## **Each tile's candidate is built once, in order, whatever is asked between two steps**: another
## offer of another row, an announcement of another list.
func _test_an_offer_builds_each_candidate_once_whatever_is_asked_between_steps(t: TestRunner) -> void:
	var cafe := Shipped.rows().by_id("cafe_tables")
	var stall := Shipped.rows().by_id("market_stall")
	var tiles: Array[Vector2i] = [Vector2i(20, 14), Vector2i(21, 14), Vector2i(22, 14)]
	var rules := _Rules.new()
	rules.rooms = {tiles[0]: -INF, tiles[1]: -INF, tiles[2]: -INF}
	var fit := _Fit.new()
	fit.offered = tiles.duplicate()
	var judge := _judge(fit, rules, true)
	judge.offer(cafe, _location(), NONE)
	var whole := fit.built.duplicate()
	var drawn_whole := fit.drawn.duplicate()
	fit.built.clear()
	fit.built_for.clear()
	fit.drawn.clear()
	var offer := judge.begin_offer(cafe, _location(), NONE)
	var other: Array[EventPlan] = [EventPlan.new(stall, Vector2(3000, 3000))]
	while not offer.is_done():
		offer.advance()
		judge.offer(stall, _section(), other)
		rules.reads_among(other)
	var of_the_cafe: Array[Vector2i] = []
	var drawn_of_the_cafe: Array[int] = []
	for i in fit.built.size():
		if fit.built_for[i] == cafe.id():
			of_the_cafe.append(fit.built[i])
			drawn_of_the_cafe.append(fit.drawn[i])
	t.check(drawn_of_the_cafe == drawn_whole,
			"and each is built on the offer's own stream at the point the whole offer builds it")
	t.check(of_the_cafe == whole and of_the_cafe.size() == 3,
			"each tile's candidate is built once and in the order the whole offer builds them, "
			+ "with other offers and announcements between the steps (%s against %s)"
			% [of_the_cafe, whole])

## **An offer tells the rules its list again only where another list was announced since**: the rules
## keep what they read of the announced list, and an offer that goes on after another ask has
## announced its own would otherwise read its plans again for each tile.
func _test_an_offer_announces_its_list_again_only_where_another_was_announced(t: TestRunner) -> void:
	var cafe := Shipped.rows().by_id("cafe_tables")
	var tiles: Array[Vector2i] = [Vector2i(20, 14), Vector2i(21, 14), Vector2i(22, 14)]
	var rules := _Rules.new()
	rules.rooms = {tiles[0]: -INF, tiles[1]: -INF, tiles[2]: -INF}
	var fit := _Fit.new()
	fit.offered = tiles.duplicate()
	var judge := _judge(fit, rules, true)
	var offer := judge.begin_offer(cafe, _location(), NONE)
	offer.finish()
	t.check(rules.announcements == 1,
			"an offer taken to its end with nothing asked between its steps announces its list once (%d)"
			% rules.announcements)
	rules.announcements = 0
	var interrupted := judge.begin_offer(cafe, _location(), NONE)
	var elsewhere: Array[EventPlan] = [EventPlan.new(Shipped.rows().by_id("market_stall"),
			Vector2(3000, 3000))]
	interrupted.advance()
	rules.reads_among(elsewhere)
	interrupted.advance()
	interrupted.advance()
	t.check(rules.announcements == 3,
			"and once more after another list was announced between two steps (its own, the other, "
			+ "its own again: %d announcements)" % rules.announcements)

## **The ground-alone memo is told at the end of an offer**, once, and only where the offer ended with
## none and the ground alone refused every candidate: an offer still under way has told nothing.
func _test_the_ground_alone_memo_is_told_at_the_end_of_an_offer(t: TestRunner) -> void:
	var cafe := Shipped.rows().by_id("cafe_tables")
	var first := Vector2i(20, 14)
	var second := Vector2i(21, 14)
	var rules := _Rules.new()
	rules.rooms = {first: -INF, second: -INF}
	rules.by_the_ground_alone = {first: true, second: true}
	var fit := _Fit.new()
	fit.offered = [first, second] as Array[Vector2i]
	var judge := _judge(fit, rules, false)
	var location := _location()
	var under_way := judge.begin_offer(cafe, location, NONE)
	under_way.advance()
	var asked_again := judge.begin_offer(cafe, location, NONE)
	t.check(not asked_again.is_done(),
			"an offer under way has told the ground nothing, so the pair is asked as ever")
	under_way.advance()
	t.check(under_way.is_done() and under_way.plan() == null, "the offer ends with none")
	var built_before := fit.built.size()
	var after := judge.begin_offer(cafe, location, NONE)
	t.check(after.is_done() and after.plan() == null and fit.built.size() == built_before,
			"and the pair is then answered at once, with no candidate built")
	rules.by_the_ground_alone = {first: true}
	var by_a_plan := _judge(fit, rules, false)
	by_a_plan.begin_offer(cafe, location, NONE).finish()
	t.check(not by_a_plan.begin_offer(cafe, location, NONE).is_done(),
			"an offer a plan refused a tile of tells nothing")
