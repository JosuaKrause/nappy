class_name ResistanceHappenings
extends RefCounted
## What the resistance's story puts in the street that is not a task: the neighbor leaving for
## work on the mornings before day 10, and the once-only happenings of days 10 to 13 that are not
## the scheduler's to plan. Owned and ticked by `ResistanceDirector`, which is the one node that
## already knows the day, the city and where she is.
##
## **Each happening arrives a different way, and each leaves something the run keeps**
## (`docs/TODO.md`, M181: "waiting at home, found gone, closing in front of her, coming on her
## way"): day 10's raid is **waiting at home** and the neighbor is gone from the next morning; day
## 11's market is **found gone**, a block ahead of her boarded up before she gets there, and it
## stays boarded; day 12's park **closes in front of her** once she has reached its swing, the
## police taping it off round its edge, and stays requisitioned; day 13's column **comes down the
## main road on her way**, and drives on and off again, leaving nothing behind.
##
## **Deterministic from the run seed and the day**, like every other placement: its own stream
## (`RunState.calendar().day_rng(day, "happenings")`), so nothing here moves a draw the director
## or the scheduler makes.

const COLUMN_BY := 100.0
## The column comes once she is this close to the main road's middle, across it — about a screen's
## half-width and a block — or at `COLUMN_BY` into the day whatever she is doing.
const COLUMN_WITHIN := 480.0
## **The once-only happenings of days 11 to 13** (`ResistanceHappenings`), each arriving a different
## way. Chosen, not measured, and open to overturn once the late days are timed (M184).
##
## Day 11's market is sited ahead of her on her route once she has walked as long as day 3's fire
## waits (`EventDirector.ON_HER_WAY_AFTER`); if nothing on her way has qualified by this far into
## the day, it goes where she is not looking, so the city has lost it whichever way she walked.
const MARKET_GONE_BY := 90.0

## How far beside her the neighbor comes out of the door, along the street: enough that the two
## figures do not stand in one another on the first frame, not so far that they read as strangers.
const NEIGHBOR_BESIDE_HER := 1.5 * Tuning.TILE_SIZE

## How far along her street either van of the raid stands from her door, in tiles: far enough
## apart that the doorstep between them is plainly open, near enough that both are at her building.
const RAID_VAN_OFFSET_TILES := 3
## The furthest from her door either stands, in tiles, where a street tree or a lamp takes its place: the last of her
## street's own tiles on the side where it is longer.
const RAID_VAN_FURTHEST_TILES := 7
## How far along her street the raid's patrol car paces either way from her door, in tiles.
const RAID_PATROL_REACH_TILES := 7

## The day the market is gone, and the day the neighbor's window is boarded on her own building's
## front (`CityFronts.board_neighbor_window()`) — the same morning, since both are "the next morning"
## for day 10's raid. The day the column comes down the main road. Day 12's park is
## `ResistanceSteps.swing_day()`'s, the day its task sends her to the swing.
const MARKET_DAY := 11
const COLUMN_DAY := 13
## How far from the swing park's edge she is when its cordon's ground is made current
## (`ParkCordonGround`, swept at the dawn): near enough that the day's units round the park have drawn
## as she came to them, so the ground is made over once for the obstruction the cordon is started
## under, far enough that the little that costs falls in a tick before the touch, with the walk across
## the park's edge to the swing still to go.
const PARK_GROUND_AHEAD := 5.0 * Tuning.TILE_SIZE

var _map: CityMap
## The run's catalogue (`setup()`).
var _rows: EventCatalogue = null
## The day's events (`EventManager`): what the neighbor, the raid and the column are spawned through,
## and what the market's stalls are taken away from. Null for none, a rig with no events.
var _events: EventManager
## Today's streets as dawn left them (`DayStreets`): the route tree a market or the column's stop is
## sited on. Null for none.
var _streets: DayStreets
## The fronts the story changes (`CityFronts`): the neighbor's window, her sealed door, a block
## boarded up during the day. Null for none.
var _fronts: CityFronts
## The world day 12's cordon draws in (`WorldContext`) and the art's pages it draws from
## (`AtlasLibrary`), handed on to the cordon. A null world draws nothing.
var _world: WorldContext
var _atlas: AtlasLibrary
## The map's navigator, handed in by `setup()`: what day 12's cordon officers walk by.
var _navigator: Navigator
var _day := 0
## The ground outside day 12's park, swept as the day starts (`_lay_the_park_ground_at_the_dawn()`),
## made over as she nears the park (`_prepare_the_park()`) and handed to the cordon
## (`take_the_park()`); null with no map.
var _park_ground: ParkCordonGround
## The swing park and its tile rect on the park's day (`ResistanceSteps.swing_day()`), whatever the
## run's steps say of the swing's task, until the park is taken; none (-1, -1) on any other day.
var _park_ahead := Vector2i(-1, -1)
var _park_ahead_rect := Rect2i()
## The reach the ground outside the park was last made current under, and how many times it had been
## shut more then (`_make_the_park_ground_current()`); none before the first.
var _park_ground_reach: DayReach = null
var _park_ground_times := 0
var _rng: RandomNumberGenerator
## The neighbor's morning figure, or null on a day that has none. Kept for the tests.
var morning_neighbor: EventInstance
## The raid at her building, once it has arrived: the vans and the patrol. Empty before then and on
## every other day.
var _raid: Array[EventInstance] = []
## Where the raid will stand, worked out at dawn so waiting for her to be out of sight costs a
## distance and a screen test a frame: the vans' points, and the patrol's beat.
var _raid_vans := PackedVector2Array()
var _raid_beat := PackedVector2Array()

## How long today has run, and how much of it she has spent walking rather than standing — a
## happening sited on her way waits for her to have chosen a way, as day 3's fire does, on the same
## clock (`EventDirector.site_what_is_on_her_way()`: seconds of going somewhere, `EventDirector.is_under_way()`).
var _elapsed := 0.0
var _walked := 0.0
## The way she is going, read off her own velocity while she moves.
var _heading := Vector2.ZERO
## Counts down to the next look for the market's block — once a second, not every frame.
var _look_in := 0.0
## Whether today still owes the market.
var _market_owed := false
## Where the hands of the officers who put up the park's barrier are in their pictures, read by whoever holds
## their page and handed on to the cordon; null until handed.
var _hand_places: HandPlaces = null
## The atlas pages `day` draws and no other: the raid's vans, on the day they come, and the policemen carrying the
## barrier's poles, on the day of the park. `main` holds them for that day, taken at its boot, at a resumed day's brief or at the end of the day
## before, and lets them go at the end of that day, so none is read while she walks; the day's events hold them too
## (`EventManager.hold_the_days_pages()`), whoever builds the city.
static func pages_of(day: int) -> Array[StringName]:
	var pages: Array[StringName] = []
	if day == ResistanceSteps.NEIGHBOR_DAY:
		pages.append(VehicleKit.of(&"riot_van").page())
	if day == ResistanceSteps.swing_day():
		pages.append(CarriedPoles.ATLAS_GROUP)
	return pages

## Every page some day draws alone (`pages_of()`): what `main` lets go of on the others.
static func every_days_pages() -> Array[StringName]:
	var pages: Array[StringName] = []
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		pages.append_array(pages_of(day))
	return pages

## Day 12's park closing: the police cordon round it, from the touch of its swing for the rest of
## the day, or null. Kept for the tests.
var cordon: ParkCordon = null

## Where these happenings write their own account for the run log, handed on to the park's cordon;
## the director's, set before `setup()`.
var trace := RunTrace.new()

## Hands the happenings the trace their account is written to (and, on to the park's cordon, theirs).
func use_trace(sink: RunTrace) -> void:
	trace = sink

## The signals the park's cordon reports on (`EventBus`'s script), so the bus handed on has a class.
const _BUS := preload("res://src/autoload/event_bus.gd")
## The bus the park's cordon says she is shut in on, the director's (`use_bus()`), handed on as the
## cordon is built; none, and it tells nobody.
var _bus: _BUS

## Hands the happenings the bus their park cordon reports on.
func use_bus(bus: _BUS) -> void:
	_bus = bus

## Whether today still owes the column.
var _column_owed := false

## Where the raid may put what it brings (`SpawnSiting`), or null.
var _spawn_siting: SpawnSiting
## Builds a plan at a tile (`PlanBuilder`), the day's events' own (`EventManager.plan_builder()`),
## from `setup()`; null for a rig with no events.
var _builder: PlanBuilder

## The run the happenings belong to (`RunState`): the day's stream they draw from, the scars they
## leave and the blocks they change. Handed in with the rest (`setup()`).
var _run: RunState

## Hands the happenings the map they place on, the run they belong to, the day's events, today's
## streets, the fronts they change, the world and atlas the cordon draws with — each the director's
## own, and any but the map and the run null for none, as a bare-map rig hands them — the navigator
## what they send walks by — the director's own, or one over the map (`Navigator.new(map)`) for a rig
## that hands none — and the siting the raid is held to (`spawn_siting`), or none, where nothing the
## raid puts down or the cordon's officers walk in as is ever held back for being in view.
## `rows` is the run's catalogue, every row it sends, guards a mark with or reads a reach off.
func setup(rows: EventCatalogue, map: CityMap, run: RunState, events: EventManager,
		streets: DayStreets, fronts: CityFronts, world: WorldContext, atlas: AtlasLibrary,
		navigator: Navigator = null, spawn_siting: SpawnSiting = null) -> void:
	_rows = rows
	_map = map
	_run = run
	_events = events
	_streets = streets
	_fronts = fronts
	_world = world
	_atlas = atlas
	# The plan builder is the day's events' own, or none for a rig with no events.
	_builder = events.plan_builder() if events else null
	_navigator = navigator if navigator else (Navigator.new(map) if map else null)
	_spawn_siting = spawn_siting
	if not _park_ground and map:
		_park_ground = ParkCordonGround.new(map)

## Hands the happenings the table of the officers' hands, read before the day begins, for the park's cordon.
func use_hand_places(places: HandPlaces) -> void:
	_hand_places = places

## Hands the happenings the ground outside day 12's park to work out ahead and hand the cordon,
## where they would make their own (`setup()`).
func use_park_ground(ground: ParkCordonGround) -> void:
	_park_ground = ground

## Starts the day's happenings: on the mornings before `ResistanceSteps.NEIGHBOR_DAY` the neighbor walks out of
## her building beside her and off along her street.
##
## `with_its_events` false starts the day with none of them owed — no neighbor, raid, market,
## column or boarded window — for a scene recipe's task (`ResistanceDirector.start_recipe_task()`),
## which installs only what it selects. What the task itself asks of this day still answers: day
## 12's park is taken when its swing is reached (`take_the_park()`).
func start_day(day: int, with_its_events := true) -> void:
	_day = day
	if _events:
		_events.hold_the_days_pages(pages_of(day))
	_rng = _run.calendar().day_rng(day, "happenings")
	morning_neighbor = null
	_raid.clear()
	_raid_vans = PackedVector2Array()
	_raid_beat = PackedVector2Array()
	_elapsed = 0.0
	_walked = 0.0
	_heading = Vector2.ZERO
	_look_in = 0.0
	if cordon:
		cordon.clear()
	cordon = null
	_look_for_the_park_ahead(day)
	_market_owed = with_its_events and day == MARKET_DAY
	_column_owed = with_its_events and day == COLUMN_DAY
	if not with_its_events:
		return
	if day < ResistanceSteps.NEIGHBOR_DAY:
		morning_neighbor = _send_the_neighbor_to_work()
	if day == ResistanceSteps.NEIGHBOR_DAY:
		_plan_the_raid()
	# The neighbor's boarded window, from this morning on for the rest of the run
	# (`CityFronts.board_neighbor_window()` is idempotent, so calling it again on a later day costs
	# nothing once it is set).
	if day >= MARKET_DAY and _fronts:
		_fronts.board_neighbor_window()

## Once a tick the walk stepped, from the director (`ResistanceDirector.tick()`): brings in
## whatever the day is waiting to bring in. `her` is her
## position, `Vector2.INF` with no player, and `velocity` hers.
func tick(delta: float, her: Vector2, velocity: Vector2) -> void:
	_elapsed += delta
	if her != Vector2.INF and EventDirector.is_under_way(_map, velocity):
		_heading = velocity.normalized()
		_walked += delta
	if not _raid_vans.is_empty() and _raid.is_empty():
		_maybe_raid(her)
	if _market_owed:
		_maybe_the_market(delta, her)
	if cordon:
		cordon.tick(delta, her)
	elif _park_ahead.x >= 0:
		_prepare_the_park(her)
	if _column_owed:
		_maybe_the_column(her)

# ------------------------------------------------------------ day 12: the park ---

## Notes the park day's swing task will take, on the day that has one, and gives up the ground
## worked out for an earlier day.
func _look_for_the_park_ahead(day: int) -> void:
	_park_ahead = Vector2i(-1, -1)
	_park_ground_reach = null
	if _park_ground:
		_park_ground.forget()
	if _map and day == ResistanceSteps.swing_day():
		_park_ahead = CityGenerator.swing_park(_map)
		if _park_ahead.x >= 0:
			_park_ahead_rect = ClosurePlanner.calm_area_rect(_map, _park_ahead)
			_lay_the_park_ground_at_the_dawn()

## **Works out the ground outside the swing's park as the day starts**, under the obstruction the
## dawn left (`DayReach.shut()`) and with the park's own ground shut, which the asks that follow
## (`_prepare_the_park()`, the cordon's first tick) make over for what a unit drawn since shut
## (`ParkCordonGround`): the sweep of the city is made where no tick of the walk waits on it. None
## where the events have no reach (a rig with no walk).
func _lay_the_park_ground_at_the_dawn() -> void:
	var reach := _events.walk_events().reach() if _events else null
	if reach:
		_make_the_park_ground_current(reach)

## **Brings the ground outside the swing's park up to date once she is near it**, under the day's
## obstruction as it stands (`DayReach.shut()`, the answer the director hands `take_the_park()`), so the
## cordon's first tick, the tick after she reads the swing, finds it current. Ground a unit drawn since
## shut is made over from the dawn's sweep; it is the ground the cordon would make itself, and changes
## nothing the day does, only which tick pays for it. None where the events have no reach (a rig with
## no walk).
func _prepare_the_park(her: Vector2) -> void:
	if her == Vector2.INF or not _events:
		return
	var reach := _events.walk_events().reach()
	if not reach or not _map.tile_rect_to_world(_park_ahead_rect).grow(PARK_GROUND_AHEAD).has_point(her):
		return
	_make_the_park_ground_current(reach)

## Makes the ground outside the park current under the obstruction `reach` has now, unless nothing has
## shut more ground since it last was: a question of two integers each tick she is near the park.
func _make_the_park_ground_current(reach: DayReach) -> void:
	if reach == _park_ground_reach and reach.times_shut_more() == _park_ground_times:
		return
	_park_ground.outside(_park_ahead_rect, reach.shut())
	_park_ground_reach = reach
	_park_ground_times = reach.times_shut_more()

# ------------------------------------------------------------------ the raid ---

## Where day 10's raid stands at her building: **vans in the street at her building with a patrol,
## and the doorstep stays reachable** (PLAYTEST-122). Two `night_raid` vans on the far sidewalk of
## her own street, `RAID_VAN_OFFSET_TILES` either side of her door (`raid_vans_on()`), and a patrol car pacing the
## carriageway between them. The far sidewalk rather than hers, because a van's body closes the
## sidewalk it stands on (`SidewalkStance`), and on her own side two of them would leave the
## door reachable only across the traffic; on the far side her own sidewalk runs past the door
## open both ways, and the vans are across the street from it, facing it.
func _plan_the_raid() -> void:
	if not _map:
		return
	var door := _map.world_to_tile(_map.doorstep_world_position())
	var street := _map.lattice().across()
	var corridor := door.y - street.offset_at(door.y)
	_raid_vans = raid_vans_on(_map, _rows.by_id("night_raid"))
	var lane := corridor + street.road_start()
	var from := Vector2i(door.x - RAID_PATROL_REACH_TILES, lane)
	var to := Vector2i(door.x + RAID_PATROL_REACH_TILES, lane)
	if _map.is_walkable(from) and _map.is_walkable(to):
		_raid_beat = PackedVector2Array([_map.tile_to_world(from), _map.tile_to_world(to)])

## **Where the two vans of `van`'s row stand across the street from her door on `map`**: `RAID_VAN_OFFSET_TILES` either
## side of it, or, where a van there would stand over a street tree's pit or a lamp's foot
## (`FixtureGroundRule.stands_over_a_foot()`), on the two open sidewalk tiles that take the pair the fewest tiles from
## there and leave the two clear of each other. One where the sidewalk has room for one alone, none where it has none.
static func raid_vans_on(map: CityMap, van: EventDef) -> PackedVector2Array:
	var door := map.world_to_tile(map.doorstep_world_position())
	var street := map.lattice().across()
	var far_side := door.y - street.offset_at(door.y) + street.road_end()
	var fixtures := FixtureGroundRule.new(map)
	var may: Array[EventPlan] = []
	for along in range(-RAID_VAN_FURTHEST_TILES, RAID_VAN_FURTHEST_TILES + 1):
		var tile := Vector2i(door.x + along, far_side)
		if map.tile_at(tile) != GameEnums.TileType.SIDEWALK or map.is_closed(tile):
			continue
		var plan := EventPlan.new(van, map.tile_to_world(tile))
		PlanBuilder.park_along(map, plan)
		if not fixtures.stands_over_a_foot(van, plan.placed_at(), plan.faces()):
			may.append(plan)
	var wanted := func(plan: EventPlan, side: int) -> int:
		return absi(map.world_to_tile(plan.placed_at()).x - door.x - side * RAID_VAN_OFFSET_TILES)
	var least := 0
	var stand := PackedVector2Array()
	for left in may:
		for right in may:
			var steps: int = wanted.call(left, -1) + wanted.call(right, 1)
			if left.placed_at().x < right.placed_at().x and (stand.is_empty() or steps < least) \
					and not left.shares_ground_with(right):
				stand = PackedVector2Array([left.placed_at(), right.placed_at()])
				least = steps
	if stand.is_empty() and not may.is_empty():
		stand.append(may[0].placed_at())
	return stand

## **What she comes home to**: the raid arrives once she has left, is `Tuning.OUT_OF_SIGHT` from
## her door and none of it would be on screen — each van's and the patrol car's whole drawing, at
## both ends of the car's beat (`SpawnSiting.Rule.DRAWING_OFF_THE_VIEW`) — *nothing is seen to
## appear* — so it is
## waiting at home rather than arriving in front of her. Cold, whatever the run's heat: a heated
## `night_raid` lets its men out after her at `EventDef.HEAT_HUNTS_LEVEL`
## (`HuntSpec.letting_out()`), and men sent after her from her own door would make the doorstep
## the one place she is hunted, which is the opposite of what the raid was decided as.
func _maybe_raid(her: Vector2) -> void:
	if not _events or her == Vector2.INF:
		return
	var door := _map.doorstep_world_position()
	if her.distance_to(door) < Tuning.OUT_OF_SIGHT:
		return
	var van := _rows.by_id("night_raid")
	var row := _rows.by_id("police_patrol")
	if _spawn_siting:
		var van_box := _spawn_siting.ask_of_drawing(EventFootprints.footprint_of(van))
		for at in _raid_vans:
			if not _spawn_siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, van_box, at):
				return
		var car_box := _spawn_siting.ask_of_drawing(EventFootprints.footprint_of(row))
		for at in _raid_beat:
			if not _spawn_siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, car_box, at):
				return
	for at in _raid_vans:
		_raid.append(_events.spawn_extra(van, at))
	if _raid_beat.size() == 2:
		var pacing := row.redraft()
		pacing.route(row.route().pacing())
		pacing.vehicle(VehicleSpec.driving().called_to_a_scene())
		var patrol := pacing.build()
		_raid.append(_events.spawn_extra(patrol, _raid_beat[0], _raid_beat))
	# What she comes home to besides the raid itself: her own street door, sealed, out of her
	# sight the same as the vans (PLAYTEST-131: "when returning to find the raid the door
	# texture should also have changed. and then the change stays"). Live today; the scar is
	# what every later day and a reloaded save read it from (`City._sync_home_door()`).
	if _fronts:
		_fronts.seal_home_door()
	_run.add_scar(City.SEALED_DOOR_SCAR, door)
	trace.note("contact", "the raid is at her building: %d vans and a patrol" % _raid_vans.size())

# ---------------------------------------------------------- day 11: the market ---

## **Day 11: the market is gone, and she finds it gone.** A commercial block ahead of her on the
## route she is walking, out of sight, is boarded up there and then — its storefronts shuttered
## (`CityFronts.present_block()`) and the market stalls at its frontage taken away with it
## (`EventManager.take_away_within()`) — so the street she was walking toward is dark by the time
## she reaches it. Sited as day 3's fire is (`docs/DECISIONS.md`, M179): after she has walked long
## enough to have chosen a way, on the branch of the day's route tree she is on
## (`RouteTree.cells_ahead()`), the block whose frontage she reaches first, and
## never one within `Tuning.OUT_OF_SIGHT` of her, so nothing is seen to change.
##
## **Permanent because it is the block's own arc.** Only a block whose arc is waiting to board up
## is a candidate, and it takes that step today rather than on its own later day
## (`CityState.advance_now()`), so it is boarded for the rest of the run and a lost day gives it
## back with the dawn's photograph. If nothing on her way has qualified by `MARKET_GONE_BY`,
## the candidate nearest her that she cannot see goes instead: the city loses its market whichever
## way she walked. A city whose arcs board nothing after day 11 has no market to lose, and says so
## in the run log.
func _maybe_the_market(delta: float, her: Vector2) -> void:
	if her == Vector2.INF or not _streets or not _map:
		return
	if _walked < EventDirector.ON_HER_WAY_AFTER and _elapsed < MARKET_GONE_BY:
		return
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = EventDirector.ON_HER_WAY_LOOK
	var candidates := _market_candidates(_map, _run.attempt_spend().block_arcs())
	if candidates.is_empty():
		_market_owed = false
		trace.note("contact", "no block is waiting to board up, so there is no market to lose")
		return
	var block := _market_ahead_of(her, candidates)
	if block.x < 0 and _elapsed >= MARKET_GONE_BY:
		block = _market_out_of_her_sight(her, candidates)
	if block.x >= 0:
		board_up(block)

## Every block that is commercial today and whose arc is waiting to board up next, in the
## lattice's own order — the blocks day 11's market can be.
static func _market_candidates(map: CityMap, state: CityState) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if not map or not state:
		return found
	for y in Tuning.CITY_BLOCKS.y:
		for x in Tuning.CITY_BLOCKS.x:
			var block := Vector2i(x, y)
			if not map.has_plan_for(block):
				continue
			if state.purpose_of(map.plans_by_block(), block) == GameEnums.BlockPurpose.COMMERCIAL \
					and state.next_purpose(map.plans_by_block(), block) \
							== GameEnums.BlockPurpose.BOARDED_UP:
				found.append(block)
	return found

## The candidate whose frontage she reaches first along the branch she is walking, out of her
## sight, or `(-1, -1)`.
func _market_ahead_of(her: Vector2, candidates: Array[Vector2i]) -> Vector2i:
	var tree := _streets.route_tree()
	if not tree:
		return Vector2i(-1, -1)
	var ahead := tree.cells_ahead(her, _heading, INF)
	var best := Vector2i(-1, -1)
	var nearest := INF
	for block in candidates:
		var lot := _frontage_of(block)
		if _distance_to_rect(her, lot) < Tuning.OUT_OF_SIGHT:
			continue
		for cell: Vector2i in ahead:
			var walk := float(ahead[cell])
			if walk < nearest and lot.has_point(tree.cell_centre(cell)):
				nearest = walk
				best = block
	return best

## The candidate nearest her that she cannot see, or `(-1, -1)`.
func _market_out_of_her_sight(her: Vector2, candidates: Array[Vector2i]) -> Vector2i:
	var best := Vector2i(-1, -1)
	var nearest := INF
	for block in candidates:
		var distance := _distance_to_rect(her, _frontage_of(block))
		if distance >= Tuning.OUT_OF_SIGHT and distance < nearest:
			nearest = distance
			best = block
	return best

## Boards `block` up now and takes its market away: the arc's own next step, taken today, the
## buildings shown shuttered, and the stalls at its frontage gone from the day's plan.
func board_up(block: Vector2i) -> bool:
	var state := _run.attempt_spend().block_arcs()
	if not state or not state.advance_now(_map.plans_by_block(), block, _day,
			GameEnums.BlockPurpose.BOARDED_UP, GameEnums.BlockCause.SCHEDULED):
		return false
	_market_owed = false
	if _fronts:
		_fronts.present_block(block, state)
	var stalls := 0
	if _events:
		stalls = _events.take_away_within(_frontage_of(block), ["market_stall"] as Array[String])
	trace.note("contact", "the market at block %s is gone: boarded up, %d stall(s) taken away"
			% [block, stalls])
	return true

## A block's lot and the sidewalk round it, in world space: what a market on it stands in.
func _frontage_of(block: Vector2i) -> Rect2:
	return _map.tile_rect_to_world(_map.lot_rect(block).grow(_map.lattice().sidewalk()))

static func _distance_to_rect(point: Vector2, rect: Rect2) -> float:
	var nearest := Vector2(clampf(point.x, rect.position.x, rect.end.x),
			clampf(point.y, rect.position.y, rect.end.y))
	return point.distance_to(nearest)

# ------------------------------------------------------------ day 12: the park ---

## **Day 12: the park is taken, and it closes in front of her** once she has reached its swing —
## *"*then* the park starts to close which will force her to go to another park"* (PLAYTEST-119).
## Called by the director the instant the swing is reached. The park stops being forced open and
## takes its arc's requisition now (`CityState.take()`), so it is requisitioned for the rest of the
## run; the city stops counting it as calm (`CityMap.recompute_calm()`); and the police close it
## with a cordon (`ParkCordon`): officers walk in from out of her sight and tape its edge a stretch
## at a time, so the way out shrinks to a last gap — of the edges that still lead home, the one
## nearest where she stood — while others walk the park's people out through it. The ground stays
## grass. She leaves through the gap; if it is taped with her inside, she is shut in and the day
## ends. The day has kept a second clean park reachable for the baby (`docs/CITY.md`,
## "Guarantees"). `blocked` is the day's obstruction as the director's reachability answer has it
## (`EventScheduler.blocked_by()`'s set), which the cordon's last gap is checked under. Returns
## whether the park was taken.
func take_the_park(blocked: Dictionary = {}) -> bool:
	if not _map:
		return false
	var park := CityGenerator.swing_park(_map)
	var state := _run.attempt_spend().block_arcs()
	if park.x < 0 or not state or not state.take(_map.plans_by_block(), park, _day):
		return false
	_map.recompute_calm(state)
	if cordon:
		cordon.clear()
	var siting := _spawn_siting if _spawn_siting else SpawnSiting.new(_map, _navigator)
	cordon = ParkCordon.new(_rows, _map, _navigator, _events, _world, _atlas, park, siting,
			blocked)
	cordon.use_trace(trace)
	cordon.use_bus(_bus)
	cordon.use_ground(_park_ground)
	cordon.use_hands(_hand_places)
	_park_ahead = Vector2i(-1, -1)
	trace.note("contact", "the park at block %s is being taken: the police are sent to cordon it"
			% park)
	return true

# ----------------------------------------------------------- day 13: the column ---

## **Day 13: a column on the main road, coming on her way** — the morning the army arrives, when
## the convoys start (`military_convoy`'s `first_day`). `Tuning.COLUMN_TRUCKS` army trucks, one
## behind the other `Tuning.COLUMN_SPACING` apart in one lane of the spine, sent down it toward the
## point level with her once she comes within `COLUMN_WITHIN` of the main road — or at
## `COLUMN_BY` into the day wherever she is, when it passes out of her sight. Each truck is
## the catalogue's own row with its own telegraph contract, and the column arrives the way
## everything from off screen does (`EventManager.warn_first()`): its badge goes up first, alone for
## at most `Tuning.WARNING_ALONE_MAX`, pointing up the main road, and the trucks are then created in
## their lane level with her and just out of sight (`PendingWarning.in_its_lane()`), their telegraph
## spent, and drive on past her.
##
## **It leaves nothing**: every truck drives on down the road and off the map, so nothing the column
## does closes a street (inbox #1183 in gentle-owl).
func _maybe_the_column(her: Vector2) -> void:
	if her == Vector2.INF or not _events or not _streets or _map.main_road_corridor() < 0:
		return
	var near := absf(her.x - _spine_x()) <= COLUMN_WITHIN
	if not (near and _walked >= EventDirector.ON_HER_WAY_AFTER) and _elapsed < COLUMN_BY:
		return
	# Still owed when the lane has no place off screen for it yet (she is at the road's very end):
	# asked again as she moves.
	_column_owed = _send_the_column(her) == null

## The main road's middle, across it.
func _spine_x() -> float:
	return _map.lattice().up().middle_px(_map.main_road_corridor())

## Puts up the column's warning, coming down the main road toward the point level with `her` from
## whichever end the day's stream picks, and returns it — or null when there is no main road or no
## row. The trucks arrive in the day's events once its telegraph is over
## (`_bring_the_column()`).
func _send_the_column(her: Vector2) -> PendingWarning:
	var def := _rows.by_id("military_convoy")
	if not def or _map.main_road_corridor() < 0:
		return null
	var going := 1.0 if _rng.randf() < 0.5 else -1.0
	var top := _road_top()
	var bottom := _road_bottom()
	# About as far up the lane as the front truck is created, just out of sight.
	var lead := SpawnSiting.lead_up_a_lane(EventFootprints.box_of(def))
	# From the end with room for its place behind her, when only one end has it; with neither, from
	# the end with more road behind her. The spine leaves the map by a tunnel and a bridge, so a lead
	# the map cannot hold starts at its edge.
	var fits := func(way: float) -> bool:
		var behind := her.y - top if way > 0.0 else bottom - her.y
		return behind >= lead
	if not fits.call(going):
		if fits.call(-going):
			going = -going
		else:
			var behind_here := her.y - top if going > 0.0 else bottom - her.y
			if behind_here < (bottom - top) - behind_here:
				going = -going
	var lane_x := _column_lane(going)
	var where := func(at: Vector2) -> Vector2:
		return PendingWarning.in_its_lane(def, at, Vector2(lane_x, 0.0), Vector2(0.0, going), top,
				bottom, _events.visible_view())
	var arrive := func(place: Vector2, _at: Vector2) -> bool:
		_bring_the_column(def, place, lane_x, going, top, bottom)
		return true
	var warning := _events.warn_first(def, her, where, arrive)
	if warning:
		# Her running up the road for the whole of it can leave the lane no place: then it is owed again.
		warning.when_withdrawn(func() -> void: _column_owed = true)
		trace.note("contact", "a column of %d trucks is coming down the main road %s" % [
			Tuning.COLUMN_TRUCKS, "south" if going > 0.0 else "north"])
	return warning

## The x of the main road's lane a column coming `going` (1 south, -1 north) drives in.
func _column_lane(going: float) -> float:
	var spine := _map.lattice().up()
	return CrowdLanes.lane_centre(spine, _map.main_road_corridor(),
			CrowdLanes.road_lane(spine, going))

## The first y a truck's centre may stand at on the main road, half a tile in from the map's edge.
func _road_top() -> float:
	return Tuning.TILE_SIZE * 0.5

## The last y a truck's centre may stand at on the main road, half a tile in from the map's edge.
func _road_bottom() -> float:
	return _map.world_size().y - Tuning.TILE_SIZE * 0.5

## Whether a column coming `going` (1 south, -1 north) with its front truck at `place` stands in
## the main road's lane, its front and its back both on the map.
func column_fits_at(place: Vector2, going: float) -> bool:
	if _map.main_road_corridor() < 0:
		return false
	var top := _road_top()
	var bottom := _road_bottom()
	var back := place.y - going * Tuning.COLUMN_SPACING * (Tuning.COLUMN_TRUCKS - 1)
	return is_equal_approx(place.x, _column_lane(going)) \
			and place.y >= top and place.y <= bottom and back >= top and back <= bottom

## Creates the column's trucks with the front one at `place`, coming `going` (1 south, -1 north)
## down the main road, and answers them, front first. `column_fits_at()` says whether the place
## holds the whole column.
func bring_the_column_at(place: Vector2, going: float) -> Array[EventInstance]:
	return _bring_the_column(_rows.by_id("military_convoy"), place,
			_column_lane(going), going, _road_top(), _road_bottom())

## Creates the column's trucks, front first, the front one at `place` and the rest behind it up the
## road, each on its own path down the lane to the end of the road; answers the ones it made.
func _bring_the_column(def: EventDef, place: Vector2, lane_x: float, going: float, top: float,
		bottom: float) -> Array[EventInstance]:
	var start_y := place.y
	var far_y := bottom if going > 0.0 else top
	var brought: Array[EventInstance] = []
	for i in Tuning.COLUMN_TRUCKS:
		var back := -going * Tuning.COLUMN_SPACING * i
		var from := Vector2(lane_x, clampf(start_y + back, top, bottom))
		var to := Vector2(lane_x, far_y)
		brought.append(_events.spawn_warned(def, PackedVector2Array([from, to])))
	trace.note("contact", "a column of %d trucks comes down the main road %s" % [
		Tuning.COLUMN_TRUCKS, "south" if going > 0.0 else "north"])
	return brought

## The neighbor, going to work: out of the same door as she leaves by, beside her, then the walkers' way
## to the power station's front door (`StationWay`), where he steps into the doorway and is gone
## (`EventInstance.go_in_at()`). He is never unloaded on the way (`spawn_extra()` is outside the
## streaming), so she can cross his path anywhere along it. **Nothing points at them** — no arrow, no
## field, no line of text — so the neighbor is a figure she may notice and never a task.
##
## **The way is laid at the dawn**, whose cost is part of the load, and **no guarantee of a way to the
## station is made for him**: a closure or a body shut on his way has him given a way again from where
## he stands, over the ground as it is then and at a bounded cost (`StationWay.way_from()`); where
## none reaches the door he walks as far as the way reaches and leaves as a route that ran out leaves
## (`EventInstance._be_done()`). He keeps off the carriageway wherever a sidewalk or crossing way
## exists, and he queues at a checkpoint's hut as a walker does (`EventDoorQueue`).
##
## **Which side of her door he comes out on** is the coin flip between the two directions along her
## street the happenings' stream has always drawn here, and **the units along that street draw as they
## always did**, as far as the street stays open to him. Both are kept because the placements that
## follow read them: a later draw of the stream (the market's, the column's) and the ground the day's
## other figures are placed over (`probes/director_placement_fingerprint.gd` prints the day's
## neighbor start differently without them). Nothing else of the street is read.
func _send_the_neighbor_to_work() -> EventInstance:
	if not _events or not _map or not _builder or not _map.has_power_station():
		return null
	var def := _rows.by_id("neighbor")
	if not def:
		return null
	var door := _map.doorstep_world_position()
	var tile := _map.world_to_tile(door)
	var east := _builder.room_along(tile, Vector2i.RIGHT)
	var west := _builder.room_along(tile, Vector2i.LEFT)
	var along := Vector2i.RIGHT if east >= west else Vector2i.LEFT
	if mini(east, west) >= _map.lattice().up().period() and _rng.randf() < 0.5:
		along = -along
	var mover := EventInstance.mover_for(def)
	for step in range(1, maxi(east, west) + 1):
		if (step - 1) % WayConfirmation.STEP == 0:
			_events.draw_the_ground_round(_map.tile_to_world(tile + along * step),
					UnitDraw.draw_ahead(_map.lattice()))
		if not _map.passable(tile + along * step, mover):
			break
	var start := door + Vector2(along) * NEIGHBOR_BESIDE_HER
	var station_way := StationWay.new(_map, EventInstance.mover_for(def))
	var way := station_way.lay_the_way(start)
	if way.size() < 2:
		return null
	var instance := _events.spawn_extra(def, start, way)
	instance.go_in_at(station_way, _events.door_holds())
	var walk := 0.0
	for k in way.size() - 1:
		walk += _map.ground_rule().travel().length(way[k + 1] - way[k])
	trace.note("contact", "the neighbor leaves for work, %d tiles of walk %s" % [
			roundi(walk / _map.mean_tile_of_walk()),
			"to the station door" if station_way.reaches_the_door() \
			else "ending short of the station door"])
	return instance
