extends RefCounted
## **Where she steps out is clear of every lethal row, on the first frame of every day**: no row that
## ends the day stands inside `EventScheduler.clearance_around_her()` (its whole outer radius plus
## half a tile, the radius its "!!" is raised over her at) of the spot a day puts her down on
## (`CityMap.stepping_out_position()`), so no warning shows on her first frame and a player who
## stands still is not charged. **And clear of every body**: one that the day moves across its sidewalk from the tile it
## was put on (`SidewalkStance`) stands its own half width and hers from that spot, wherever it ends up.
##
## **Four cases, each for a stated reason.**
## - **A drawn street of each kind**, on the game's streets and on the player's, holds the room for a body where it
##   stands: the spot she is put down on is moved away from a delivery van's tile until the day offers the tile, and the
##   distance is read from the middle of the van (`BodyStance`), never from the tile or from the clearance.
## - **A hand-drawn map** (`StreetMap`) holds the rule for the charging dog by construction: her door
##   laid under a street, the dog's ground refused to nothing the doorstep rule keeps (it stands a
##   tile outside the home street's rect) and still inside its clearance, so the case does not rest
##   on a seed a generator change can move. It builds the dawn's context (`DawnContext`) and the
##   fit it hands the phases (`LocationFit`) together, since the guarantee is that the first hands
##   the second her start.
## - **A generated city's day 13** holds that every phase that stands a lethal row keeps the
##   clearance, not only the units' draw: her start is put down on the spot a row of the day stands
##   on (`GameDawn.she_starts_at()`) and the day planned again, so a phase that is not handed her
##   start puts the row back where it was and the case fails. The generated city is for the reason
##   the guarantee needs: the day's phases (the firefight's, the roadblock phase's) place over the
##   ground, routes and locations only a generated city holds.
## - **A real city and the game's own day start** hold the wider scan: whether a lethal row stands
##   near her start is a question about what the dawn and the units drawn round her door placed on
##   a generated city, the closures and seals of the day included. Each seed is a run (`DayStarts`):
##   the city of the run, and every day of it started by the real `DayDirector` and read on its
##   first frame, with nothing ticking, the way `tests/full_run_rig.gd` starts them. The seeds are
##   runs whose early days stood a charging dog (the dog that waits where it is put until she comes
##   close; placed on the map from day 4, days 1 to 3 place none) near her start: 5024's day 5
##   stood one inside its notice radius, 1234567's day 4 did before later city changes moved it,
##   and 5009's day 4 stands one just outside its clearance. Every day to the last is read.

const MapCache := preload("res://tests/city_map_cache.gd")

const SEEDS: Array[int] = [5024, 1234567, 5009]
## The city and the stream the generated day 13 is planned on, and the day itself, the day of the
## firefight and the roadblocks.
const PHASE_CITY_SEED := 4
const PHASE_STREAM_SEED := 1313
const PHASE_DAY := 13
## The rows the day 13 case moves her start onto: each is a row of a different dawn phase.
const PHASE_ROWS: Array[String] = ["firefight", "roadblock"]

var _seed := 0
var _t: TestRunner
## How many day starts were read, and how many lethal rows they stood between them.
var _days_read := 0
var _lethal_rows_read := 0

func run(t: TestRunner) -> void:
	_test_a_van_is_offered_no_tile_it_would_reach_her_from(t)
	_test_a_dog_outside_the_doorstep_rule_is_kept_clear_of_where_she_steps_out(t)
	_test_every_phase_that_stands_a_lethal_row_keeps_clear_of_where_she_is_put_down(t)
	await _test_no_day_starts_with_a_lethal_row_inside_its_clearance(t)

# ---------------------------------------------------------------- hand-drawn ---

## How many directions round a van's tile she is put down in, and how far apart the spots are in each, in px.
const DIRECTIONS := 8
const SPOTS_APART := 1.0

## **A delivery van never stands where its body reaches the spot she is put down on**: for a tile of each sidewalk of
## both kinds of street, and in every direction from it, the nearest spot from which the day still offers the tile
## (`EventScheduler.street_ground()`) is at least the van's 22px and her 14 from the middle of the van as it stands. A
## van stands up to 31px off the tile it was put on, so a room of half a tile round the tile does not hold it.
func _test_a_van_is_offered_no_tile_it_would_reach_her_from(t: TestRunner) -> void:
	for lattice: StreetLattice in [Lattices.game(), Lattices.the_players_streets()]:
		var map := SpanningStreets.map_of(lattice)
		var ground := EventScheduler.row_ground(map, null, false)
		var van := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice).by_id("delivery_van")
		var apart := van.obstructs_within() + Tuning.PLAYER_BODY_RADIUS
		for horizontal: bool in [false, true]:
			var segment := SpanningStreets.street_of(lattice, horizontal)
			var rect := segment.tile_rect()
			for curb in segment.section().curb_lanes():
				var tile := rect.position + (Vector2i(rect.size.x / 2, curb) if horizontal
						else Vector2i(curb, rect.size.y / 2))
				var at := map.tile_to_world(tile)
				var stands := BodyStance.of_plan(map, EventPlan.new(van, at)).center()
				var nearest := INF
				var spots := 0
				for direction in DIRECTIONS:
					var toward := Vector2.RIGHT.rotated(TAU * direction / DIRECTIONS)
					var away := 0.0
					while away < 200.0 and not EventScheduler.street_ground(map, ground, segment, van,
							at + toward * away).has(tile):
						away += SPOTS_APART
					if away > 0.0 and away < 200.0:
						spots += 1
						nearest = minf(nearest, (at + toward * away).distance_to(stands))
				t.check(spots == DIRECTIONS, "the tile is refused near her and offered further off, in every direction (%d)"
						% spots)
				t.check(nearest >= apart, ("a van on the %s sidewalk of a street running %s, %.0fpx wide, stands %.1fpx "
						+ "from where she is put down, at least its body and hers (%.0fpx)") % [
						"low" if curb < segment.section().road_start() else "high",
						"across" if horizontal else "up", segment.section().sidewalk_px(), nearest, apart])

## A sidewalk tile of a street, with sidewalk to its right and a building above it, inside the map:
## the foot of a block's wall, where a front door would open.
static func _a_door_site(map: CityMap) -> Vector2i:
	for tile in map.tiles_of_type(GameEnums.TileType.SIDEWALK):
		if tile.y > 3 and map.tile_at(tile + Vector2i.RIGHT) == GameEnums.TileType.SIDEWALK \
				and map.tile_at(tile + Vector2i.UP) == GameEnums.TileType.BUILDING \
				and map.street_network().segment_containing(tile) != null:
			return tile
	return Vector2i(-1, -1)

func _test_a_dog_outside_the_doorstep_rule_is_kept_clear_of_where_she_steps_out(
		t: TestRunner) -> void:
	var map := StreetMap.full()
	var door := _a_door_site(map)
	t.check(door != Vector2i(-1, -1), "the drawn streets have a block's wall with a sidewalk below it")
	if door == Vector2i(-1, -1):
		return
	map.lay_home(Rect2i(door.x, door.y - 2, 2, 2))
	var day := 5
	var dog := Shipped.rows().by_id("charging_dog").for_day(day)
	var context := DawnContext.new(Shipped.rows(), DaySpec.for_day(day), 7, map, RouteSource.new(),
			null, GamePlanBuilder.over(map), EventScheduler.row_ground)
	var start := context.ground_she_starts_on()
	var clearance := EventScheduler.clearance_around_her(dog)
	var doorstep := ClosurePlanner.home_street(map).tile_rect()
	var as_before := LocationFit.new(day, map, context.builder(), context.ground())
	var as_handed := LocationFit.new(day, map, context.builder(), context.ground(), start)
	var outside_the_old_rule := 0
	var inside_the_clearance := 0
	for location in DayLocations.lay_out(map, Corridor.of(null)).all():
		for tile in as_before.tiles(dog, location):
			if map.tile_to_world(tile).distance_to(start) <= clearance:
				outside_the_old_rule += 0 if doorstep.has_point(tile) else 1
		for tile in as_handed.tiles(dog, location):
			if map.tile_to_world(tile).distance_to(start) <= clearance:
				inside_the_clearance += 1
	t.check(start == map.stepping_out_position(), "the dawn puts her down where her door does")
	t.check(outside_the_old_rule > 0,
			"tiles outside the doorstep rule and inside the dog's clearance are its ground (%d)"
			% outside_the_old_rule)
	t.check(inside_the_clearance == 0,
			"and none of them is offered once the fit is handed where she steps out (%d)"
			% inside_the_clearance)

# ------------------------------------------------------------------- phases ---

## Day 13 of the generated city planned on a fixed stream with her put down at `start`
## (`Vector2.INF`: where the day puts her).
func _plan_the_day(start: Vector2) -> Array[EventPlan]:
	var rng := RandomNumberGenerator.new()
	rng.seed = PHASE_STREAM_SEED
	var guarded := Shipped.rows().by_id(ResistanceSteps.guarded_row_on(PHASE_DAY))
	var dawn := GameDawn.of(DaySpec.for_day(PHASE_DAY), rng, MapCache.of(PHASE_CITY_SEED)) \
			.roadblock(guarded)
	if start != Vector2.INF:
		dawn.she_starts_at(start)
	return dawn.plan().placements()

func _test_every_phase_that_stands_a_lethal_row_keeps_clear_of_where_she_is_put_down(
		t: TestRunner) -> void:
	var base := _plan_the_day(Vector2.INF)
	for id in PHASE_ROWS:
		var stood: EventPlan = null
		for plan in base:
			if plan.is_placed() and plan.row_id() == id:
				stood = plan
				break
		t.check(stood != null, "day %d places a '%s' on the generated city" % [PHASE_DAY, id])
		if stood == null:
			continue
		var start := stood.placed_at()
		var clearance := EventScheduler.clearance_around_her(stood.row())
		var inside := 0
		var lethal_read := 0
		for plan in _plan_the_day(start):
			if not plan.is_placed() or not (plan.row().ends_the_day() or plan.row_id() == id):
				continue
			lethal_read += 1
			if plan.placed_at().distance_to(start) <= EventScheduler.clearance_around_her(plan.row()):
				inside += 1
		t.check(lethal_read > 0, "the day planned with her on the '%s' places rows to measure (%d)"
				% [id, lethal_read])
		t.check(inside == 0, ("no lethal row of the day stands inside its clearance of a start on "
				+ "the spot a '%s' stood (%d, clearance %d px)") % [id, inside, roundi(clearance)])

# --------------------------------------------------------------------- scan ---

func _test_no_day_starts_with_a_lethal_row_inside_its_clearance(t: TestRunner) -> void:
	_t = t
	for seed_value in SEEDS:
		_seed = seed_value
		await DayStarts.play(t, seed_value, Tuning.RUN_LENGTH_DAYS, _read_the_start)
	t.check(_days_read == SEEDS.size() * Tuning.RUN_LENGTH_DAYS,
			"every day of every seed was read (%d)" % _days_read)
	t.check(_lethal_rows_read > 0,
			"and the days placed lethal rows, so the scan asked something (%d)" % _lethal_rows_read)

## What day `day`'s first frame holds: every placed lethal row measured from where she steps out
## against the clearance its own reach asks.
func _read_the_start(day: int, city: City) -> void:
	_days_read += 1
	var start := city.map().stepping_out_position()
	for plan in RunCity.events(city).plans():
		if not plan.is_placed() or not plan.row().ends_the_day():
			continue
		_lethal_rows_read += 1
		var clearance := EventScheduler.clearance_around_her(plan.row())
		var distance := plan.placed_at().distance_to(start)
		_t.check(distance > clearance,
				"seed %d day %d: '%s' stands %d px from where she steps out, outside its %d px clearance"
				% [_seed, day, plan.row_id(), roundi(distance), roundi(clearance)])
