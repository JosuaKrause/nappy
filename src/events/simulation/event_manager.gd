class_name EventManager
extends Node
## **A day's events, in whatever world she walks**: the one thing the run flow, the resistance, the
## city and the observers talk to about events. It starts a day (`start_day()`), steps its live
## instances once a physics tick in a fixed order (`_tick_the_events()`), answers what charges the
## baby at a point (`excitement_sources()`), sees what struck her (`check_hard_fails()`) and
## ends the day's charges. The work behind that face is handed to the parts that own it, each handed
## the one `EventWorld` they share:
##
## - `WalkEvents`: the walk's plans, and what it was planned against (the doors, the calm areas),
##   read through one object by everything that acts on them;
## - `EventStreaming`: the live instance each plan streams in as, the repeats, the masts, a
##   finished plan spent;
## - `EventSpawner`: every instance made (its scar, its body, the bang outside), what a finished row
##   leaves behind, the rows summoned on sight and the run's pelican bag;
## - `WarningBoard`: the screen-edge badges up for something not in the world yet, and the mark over
##   her head;
## - `ShotEvents`: the day's events where the opening shot's camera is and she is not, for show;
## - `SetOffWatch`: the places that set a row off, warned first, the masked man's;
## - `EventsAhead`: what the director puts in front of her while she walks;
## - `CheckpointController`: the district doors as she meets them, whose holds and releases come
##   back as intents this applies to the player it was handed (`_take_her_in()`, `_hold_her()`,
##   `_let_her_out()`).
##
## **Every world's events, the escape's building included.** It is handed the map of the world its
## events stand in (`WorldMap`) and starts every walk on it the one way (`start_day(spec)`): the
## spec chooses what plans it (`DayPlanner`) — a city's day, the escape's city on its two chains, the
## building's own placements (`BuildingPlan`). A world that is not the city has no city to plan a
## day over: no director sites anything ahead of her there, and a plan that comes again
## (`EventPlan.repeats()`) is brought back on its own clock.
##
## **Handed what it depends on, never fetching it**: what its events are set up in, built where its
## world is and handed as the manager is made (`EventManager.new()`, `EventSurroundings`: the map
## and whether it is the city's, the navigator, the lights, the run log, the atlas, the drawing and
## the frame timing); then the run, today's streets and the poster walls (`setup()`), once, since
## a manager is set up for one world and asserts so; the player (`use_player()`); the walk's spec
## (`use_the_spec()`).
##
## Lookup is a linear scan. Only what is inside `EVENT_STREAM_RADIUS` is live, a few dozen at most
## — that many distance checks per physics tick is nothing, and a spatial hash would be more code with more
## ways to be subtly wrong. Revisit if an act ever wants hundreds of sources at once.
##
## **This node owns no instance as a scene child.** Every `EventInstance` is added to the world it
## is drawn in (`EventSurroundings.world_drawn_in()`, `WorldContext.add_entity()`), under that
## world's y-sorted entity layer rather than under here, so `EventInstance._ready()` sets its own
## physics interpolation rather than inheriting the setting from this node.

## What every part works over: the world, the run, the player, what she can see and the live
## instances.
var world: EventWorld
## The crowd's checkpoint huts, for figures that queue at them (`door_holds()`).
var _door_holds := DoorHolds.new()
## The walk's plans, read through one object (`walk_events()`).
var _walk_events := WalkEvents.new()
## The live instances the walk's plans stream in as.
var _streaming: EventStreaming
## Every instance made, what a finished row leaves, the summons and the pelican bag.
var _spawner: EventSpawner
## The warnings up for something not in the world yet, and the mark over her head.
var _warnings: WarningBoard
## What the director puts in front of her while she walks.
var _ahead: EventsAhead
## What stands of the day where the opening shot's camera is and she is not (`ShotEvents`).
var _shot_events: ShotEvents
## The places that set a row off, the masked man's (`SetOffWatch`).
var _set_off: SetOffWatch
## **The district doors as she meets them** (`CheckpointController`): the holds, the releases, the
## walks under a raised boom and the guard a crossing sets on her, over this manager's own live
## instances.
var _checkpoints: CheckpointController
## **Hands in what a protest points at**, answering a world point or `Vector2.INF` for nothing: the
## resistance's (`ResistanceDirector.setup()`, its `_pointable_objective()`), asked on behalf of
## every instance made here, an instance made before it was handed included, since they share
## the one `EventSurroundings`. Never handed where there is no resistance, and a protest then
## points at nothing.
func use_protest_target(where: Callable) -> void:
	world.surroundings().pointing_protests_with(where)

## **Sets how close the player has to be for a planned event to exist**
## (`EventStreaming.stream_within()`). `INF` turns streaming off and puts the whole day in the world
## at once, every unit of the day's drawn at the walk's start, which is what the escape's building
## and a test rig with no player want.
func stream_within(radius: float) -> void:
	_streaming.stream_within(radius)

var _hard_failed := false

## Whether falling asleep owes her a return on this walk (`DaySpec.owes_her_a_return()`), as the run flow
## hands it in (`use_the_spec()`): a day's, `DaySpec`'s own default, until a spec is handed in.
var _owes_a_return := true
## What plans each walk `start_day()` starts, chosen by its spec (`DaySpec`): a day's, the escape
## city's or the building's (`DayPlanner`), handed the one world every part shares. A rig that hands
## a walk's placements in on purpose hands its own planner in its place.
var _planner: DayPlanner

## **Hands in what plans each walk** `start_day()` starts, in place of the day planner this makes: a rig
## that hands a walk's placements in on purpose (`GivenPlanner`).
func use_planner(planner: DayPlanner) -> void:
	_planner = planner
## The walk the last plan was stated against (`walk()`).
var _walk: RouteSource = null

## Authored scenes install a complete event plan; ambient directors cannot replace its actors.
var _recipe_plan := false
## The calm ground the walk's dawn spoiled (`spoiled_ground()`), taken with each walk's plan.
var _spoiled_ground: Array[Rect2i] = []

## Builds the parts, each handed the one world, and connects the doors' intents and crossings.
## `surroundings` is what its events are set up in, built where the world is
## (`SimulationBuilder`). `rows` is the run's catalogue, required: the checkpoint reads its door
## guard from it as it is made, and the world's events look their rows up in it.
func _init(rows: EventCatalogue, surroundings: EventSurroundings) -> void:
	world = EventWorld.new(surroundings.reading(rows))
	_warnings = WarningBoard.new(world)
	_planner = DayPlanner.new(world)
	_spawner = EventSpawner.new(world, _warnings)
	_streaming = EventStreaming.new(world, _spawner, _walk_events)
	_ahead = EventsAhead.new(world, _streaming, _spawner, _warnings, _walk_events)
	_ahead.use_sitings(SitingMaker.new(world, _walk_events))
	_shot_events = ShotEvents.new(world, _walk_events, _streaming, _spawner, _ahead)
	_set_off = SetOffWatch.new(world, _streaming, _warnings, _walk_events)
	_checkpoints = CheckpointController.new(world, _spawner.spawn, world.rows().door_guard(),
			world.rows().charger_timing().warning())
	_encounters = EncounterWatch.new(world.reports())
	_sources = EventSources.new(world, _checkpoints)
	_checkpoints.door_crossed.connect(func(at: Vector2, axis: Vector2, inspected: bool) -> void:
			door_crossed.emit(at, axis, inspected))
	_checkpoints.takes_her_in.connect(_take_her_in)
	_checkpoints.holds_her.connect(_hold_her)
	_checkpoints.lets_her_out.connect(_let_her_out)

## Takes the one reference on each of the baked pages every `EventInstance` draws from — the drawn things of the
## catalogue and the crater (`EventPictures.ATLAS_GROUP`), the men drawn from a
## model (`ModelledFigure.ATLAS_GROUP`) and the dogs (`ModelledFigure.DOGS_ATLAS_GROUP`), the fire in a house's front (`KitFire.ATLAS_GROUP`), and the vehicles at
## real size, the roadblocks, the checkpoint's booths and boom and what else has a page of its own
## (`EventPictures.VEHICLE_PAGES`) — for the manager's own life rather than one per family per instant: a page that came and went with the last instance
## of a family would be a blocking read from disk in a played frame the next time one streamed in
## (PLAYTEST-109). In a booted game the count is on pages `main.RESIDENT_GROUPS` already holds; the
## pair is what proves they are there while a day's events draw from them.
## `_enter_tree()`/`_exit_tree()` rather than `_ready()`, so a manager that leaves the tree and
## comes back keeps the count right.
func _enter_tree() -> void:
	var atlas := world.surroundings().atlas()
	atlas.acquire(EventPictures.ATLAS_GROUP)
	atlas.acquire(ModelledFigure.ATLAS_GROUP)
	atlas.acquire(ModelledFigure.DOGS_ATLAS_GROUP)
	atlas.acquire(KitFire.ATLAS_GROUP)
	for page in EventPictures.VEHICLE_PAGES + _the_days_pages:
		atlas.acquire(page)

func _exit_tree() -> void:
	var atlas := world.surroundings().atlas()
	for page in EventPictures.VEHICLE_PAGES + _the_days_pages:
		atlas.release(page)
	atlas.release(KitFire.ATLAS_GROUP)
	atlas.release(ModelledFigure.DOGS_ATLAS_GROUP)
	atlas.release(ModelledFigure.ATLAS_GROUP)
	atlas.release(EventPictures.ATLAS_GROUP)

## The pages today draws and other days do not (`hold_the_days_pages()`).
var _the_days_pages: Array[StringName] = []

## **Holds `pages`, what today's events draw and other days' do not, in place of the last day's**, from whoever sends
## those events (`ResistanceHappenings.start_day()`, the raid's vans), for as long as the manager holds its own. In a
## booted game `main` holds them already and nothing is read here.
func hold_the_days_pages(pages: Array[StringName]) -> void:
	var before := _the_days_pages
	_the_days_pages = pages
	if not is_inside_tree():
		return
	var atlas := world.surroundings().atlas()
	for page in pages:
		atlas.acquire(page)
	for page in before:
		atlas.release(page)

## **Lets go of the warnings when the manager goes**, so the parts go with it. A warning still up
## holds the callbacks that put its row in the world or owe it again (`PendingWarning.arrive`,
## the retry `when_withdrawn()` hands it), and those hold the part that raised it (`EventsAhead`, `EventSpawner`), which
## holds the board the warning is on: a ring of references nothing else breaks, which would keep
## the parts, the world and its map alive past the manager.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_warnings.clear()
		_ahead.clear()

## **Hands the manager the parts of its world that are not what its events are set up in**: the run
## its events belong to, today's streets (`DayStreets`), the city's own, which a day is planned
## against and a siting reads its region off, and the poster walls a crew pastes on
## (`PosterWalls`). The map, the navigator and the lights it works over are asked of what its
## events are set up in (`EventSurroundings`). Where that is the city's map
## (`EventSurroundings.in_the_city()`) the city's plan builder is made here, once, over it
## (`EventWorld.plan_builder()`), and so is where something sent at her may start
## (`spawn_siting()`); a world that is not the city has none, no director siting anything ahead
## of her, and what runs there is the walk it is handed (`start_day()`).
## A rig that builds no city hands what it has and null for the rest: a day it starts is planned
## against the streets it hands, so it hands streets whose day it began (`DayStreets.begin_day()`).
##
## **A manager is set up once, for one world**: nothing is undone by a second call, so one is
## refused in a debug run.
func setup(run: RunState, streets: DayStreets = null, poster_walls: PosterWalls = null) -> void:
	assert(not _set_up, "a manager is set up for one world")
	_set_up = true
	world.use_run(run)
	world.use_streets(streets)
	world.use_poster_walls(poster_walls)
	var map := world.city_map()
	if map == null:
		return
	world.work_out_mast_sites(map)
	world.use_plan_builder(PlanBuilder.new(map, EventInstance.mover_for,
			StreetInvalidation.room_around, PlacementPictures.new()))
	var director := EventDirector.new(world.rows(), map, world.navigator())
	_spawn_siting = SpawnSiting.new(map, world.navigator(), visible_view,
			streets.siting_region if streets else Callable())
	_ahead.use_director(director, _spawn_siting)

## **Where something sent at her may start in the city** (`SpawnSiting`): made once, in `setup()`,
## over the map against the navigator, this manager's own view of her and the day's region, and
## handed to the director here and to the resistance by whoever builds both. Null in a world that
## is not the city.
func spawn_siting() -> SpawnSiting:
	return _spawn_siting

## The siting `spawn_siting()` answers, made by `setup()`; null in a world that is not the city.
var _spawn_siting: SpawnSiting
## Whether she wants to cross at a crosswalk (`use_crosswalk_wish()`), null in a world with no crowd.
var _wish: CrosswalkWish = null
## Whether `setup()` has been called: a manager is set up for one world.
var _set_up := false

## The event bus script, so the bus handed in has a class.
const _BUS := preload("res://src/autoload/event_bus.gd")

## **Hands the manager the bus its events report on, and it hears the baby fall asleep on**
## (`return_phase_started`, for the return leg's patrols: `_owe_the_return()`), or null for none.
## Whoever stands the manager hands it once, as it makes it (`SimulationBuilder`). Every part says
## what happened through the world's one `EventReports`, so the bus reaches all of them, a live
## event already in the world included, and nothing has to be handed before `setup()`. A manager
## handed none reports to nobody and is never told she is on her way home.
func use_bus(bus: _BUS) -> void:
	world.reports().use_bus(bus)
	if bus and not bus.return_phase_started.is_connected(_owe_the_return):
		bus.return_phase_started.connect(_owe_the_return)

## **Hands the manager the player**, whose position every instance is told each tick, whose sight
## the events are placed out of and whose catch ends the day; null for none in the world. The run
## flow hands her in whenever she is put into a world (`main._put_her_in()`).
func use_player(player: Node2D) -> void:
	world.use_player(player)

## **Hands the manager whether she wants to cross at a crosswalk** (`Crowd.crosswalk_wish()`), which the events' cars
## give way by as the crowd's do. Handed once, by whoever stands the two (`SimulationBuilder`).
func use_crosswalk_wish(wish: CrosswalkWish) -> void:
	_wish = wish

## **Hands the manager what the on-screen controls cover** (`TouchControls.covering()`), which the
## day's view reads the scheme from each frame (`VisibleView.use_cover()`); null for none, the tap
## scheme's whole view. Handed in by `main` from the UI that owns the controls.
func use_controls(covering: ScreenCover) -> void:
	world.visible_view().use_cover(covering)

## `--force <id> [seconds]`: the one row the director hands out from the next day on, every
## `interval` seconds, or "" for the ordinary day. See `EventDirector.force()`.
func force(row: String, interval: float) -> void:
	_ahead.force(row, interval)

## Forwards to `EventDirector.owe_the_return()` the moment the baby is asleep and the day turns to
## `RETURNING`, for the day she is walking.
##
## **A walk that owes no return is owed none** (`DaySpec.owes_her_a_return()`, false for the escape's
## sections, which have no walk home). `Baby.force_sleep()` emits this signal, and the escape
## force-sleeps her at the top of every section and every retry, so without the setting a walk that
## is outbound from its first frame to its last would be handed the return leg's own pressure at the
## moment it begins, and the director's pacing would tighten to `EventDirector.RETURN_PATROL_INTERVAL` for
## the rest of it.
func _owe_the_return() -> void:
	if not _owes_a_return or _recipe_plan:
		return
	_ahead.owe_the_return(world.day())

## **Starts a walk: clears whatever was here and plans `spec`'s** — a day, the escape's city or the
## escape's building — on `rng`, through the planner chosen by the spec (`DayPlanner`), and takes
## what it places as the walk's plan. `consumed_one_shots` is the one-shots the run has already spent,
## appended to in place as a day spends them. The one entry for every walk: what differs between a
## day and a section of the escape is the spec's.
##
## `focus` is where the player will be standing when the walk starts, so the events already
## around her are in the world on the first frame rather than appearing during it.
##
## **A day is keyed by its own number** (`DaySpec.day_number()`): its streams and the rows it
## sends. **The escape's sections keep the run's last day**, on whose streams their plans are
## drawn (`DaySpec.day_number()`'s own doc), and count her encounters under their own number. A
## day leaves the director what it owes her walk (`EventsAhead.start_day()`) and records its
## bodies for the crowd; a walk planned whole before she sets off owes the director no plan of
## the dawn's and hands it the walk's own setting of what it may send her
## (`EventsAhead.start_a_given_walk()`, `DaySpec.director_sends()`: its own trucks, for the
## escape's city), and a plan of it that comes again (`EventPlan.repeats()`) comes on its own
## clock (`EventStreaming.bring_back_what_repeats()`). The streaming, the successors, the scars,
## the detentions and the hard fails are the same for all three: an explosion leaves its crater
## through the same `aftermath.leaves_behind()` mechanism on the escape's streets as it would
## anywhere.
func start_day(spec: DaySpec, rng: RandomNumberGenerator, consumed_one_shots: Array[String],
		focus := Vector2.ZERO) -> void:
	_begin(spec)
	_streaming.use_the_spent_one_shots(consumed_one_shots)
	var plan := _planner.plan(spec, rng, consumed_one_shots)
	_take(spec, plan, focus, plan.belongs_to_a_day())

## **The first half of every walk's start**, before anything is planned: clears whatever was here
## (so the planning sees the map without yesterday's holds and bodies) and takes the walk's settings.
func _begin(spec: DaySpec) -> void:
	_recipe_plan = false
	_clear()
	set_physics_process(true)
	_hard_failed = false
	_struck_by = ""
	_striker = null
	use_the_spec(spec)

## **The second half, which every walk shares** (a day, a section of the escape, a scene's recipe):
## takes `plan`'s placements, draws the day's units round `focus` (a day's alone has a unit draw)
## and streams the events around `focus`. A day's plan, and a scene recipe's
## (`records_its_bodies`), records its bodies; a day's hands the director what the day owes her, and
## a walk planned whole hands it the plans it holds and what the spec lets it send, the escape's
## city nothing of an ordinary day's rows. `world.day()` is the plan's: the day's own number for a day,
## the run's last day for the escape's sections.
func _take(spec: DaySpec, plan: DayPlanner.Plan, focus: Vector2, records_its_bodies: bool) -> void:
	world.take_the_day(spec.day_number() if plan.belongs_to_a_day() else world.run().header().day())
	_encounters.count_under(spec.day_number())
	_walk = plan.walk()
	_spoiled_ground = plan.spoiled()
	# Where she can get to from home, worked out as the walk starts, from what it planned and the
	# map's closures and soft seals as they stand now, and told what each unit draws (`DayReach`).
	var reach := DayReach.of(world.city_map(), plan.placements()) if world.city_map() else null
	_walk_events.take(plan.placements(), plan.calm(), plan.doors(), reach, plan.locations(),
			plan.ground(), plan.unit_draw())
	# Every stationary solid body the walk has sited, where `records_its_bodies` (a day, a scene
	# recipe), recorded per tile so the crowd goes round it — see `CityMap.obstructed_tiles`. Taken
	# from the **plan** rather than from the live instances because a body is a body whether or not
	# the player has come near enough to stream it in, and the crowd is placed and steered across
	# the whole map. After the whole plan is assembled, so that everything the dawn places — its
	# rows, the seals, the wall and the door structure — is in it, and every held segment the record
	# refuses against is already on the map; a unit's draws are recorded as each unit draws
	# (`EventStreaming.add()`).
	if records_its_bodies:
		for placed in plan.placements():
			if placed.is_placed():
				_spawner.record_the_body(placed.get_instance_id(), placed.row(),
						placed.placed_at(), placed.faces())
	if plan.belongs_to_a_day():
		_ahead.start_day(world.day(), plan.walk() as RouteTree)
	else:
		_streaming.find_what_repeats()
		_ahead.start_a_given_walk(world.day(), plan.walk() as RouteTree)
	# What works out the route of a row the director sends ahead of her as it goes (`WayOn`): made
	# once a walk, after the walk's bodies are recorded, so the dawn's seals, the region wall and its
	# doors, or a scene recipe's rows, are in its through roads with the day's closures. A body put
	# down later is asked of the ground leg by leg.
	if world.city_map() and _ahead.director():
		_ahead.director().use_way_on(WayOn.new(world.city_map(), world.navigator(),
				ThroughRoads.over(world.city_map(), Mover.vehicle())))
	# The day's units round where she starts draw before anything streams in (`stream_around()`).
	stream_around(focus)

## The walk the plan `start_day()` started is stated against (`RouteSource`): the day's route tree,
## a scene recipe's (the one its rows were placed against; null for a rig's), the escape's two
## chains (`FinalePlanner.Plan`), or null in the building and before a walk starts.
func walk() -> RouteSource:
	return _walk

## Accepts only the builder's validated placements. Streaming, collisions, pursuits, event
## successors and warnings keep their production behavior; random siting is suppressed. `spec` is
## the walk the recipe stands for, handed in by the recipe's runtime — a day's, or the escape city's
## — and its settings are the walk's; `day` keys the walk's streams and counts its encounters.
## `calm` is the calm areas the recipe's rows were placed against (`calm_as_the_map_stands()`), so
## the walk sites against the same ones; a rig that places none hands none. `ground` is the
## ground the recipe's rows were placed on (`EventScheduler.row_ground()`), which the walk's
## events answer (`WalkEvents.ground()`) so what is sited while she walks asks it rather than
## making one; a rig that hands none, whether it places rows or not, has the walk make its own as
## a walk no dawn planned does. `tree` and `locations` are the route tree and the day's
## locations the recipe's rows were placed against, which what is sited while she walks (day
## 11's queued mast, a rigged route) and day 13's task are handed rather than growing and laying
## out their own; a rig that hands none has them made then.
##
## **The recipe's holds stay**: its builder holds what it placed (`SceneRecipeRuntime`), and nothing
## here rolls against them. Its plans are taken as a walk planned whole is (`start_day()`), with
## their bodies recorded as a day's are.
func start_recipe(plans: Array[EventPlan], spec: DaySpec, day: int,
		focus: Vector2, calm: CalmAreas = null, ground: RowGround = null,
		tree: RouteTree = null, locations: DayLocations = null) -> void:
	var plan := DayPlanner.Plan.new(plans, tree, PackedVector2Array(), false)
	if ground:
		plan.use_ground(ground)
	plan.use_locations(locations)
	# The recipe's walk is sited against the calm areas its rows were placed against, or, handed
	# none, those a day's would be as the map stands.
	if calm:
		plan.use_calm(calm)
	elif world.city_map():
		plan.use_calm(_planner.calm_as_the_map_stands())
	_begin(spec)
	# Its rows' bodies are recorded as a day's are, before its way on is made, so its through roads
	# have them (`_take()`).
	_take(spec, plan, focus, true)
	world.take_the_day(day)
	_encounters.count_under(day)
	_recipe_plan = true

## **The day's calm areas as the map stands now** (`DayPlanner.calm_as_the_map_stands()`): what a
## scene recipe's rows are placed against, handed back to `start_recipe()` so its walk sites against
## the same ones.
func calm_as_the_map_stands() -> CalmAreas:
	return _planner.calm_as_the_map_stands()

## Everything in this world stops, because she is not in it any more: the escape's building once
## she has walked out of its service exit into the city. Every instance goes, its charge counted cut
## short, and nothing comes again until a walk is started here once more (`start_day()`).
func stand_down() -> void:
	_clear()
	set_physics_process(false)

## **The walk's own settings, out of the spec the run flow hands in**: whether falling asleep owes
## her a return (`DaySpec.owes_her_a_return()`), whose roadblocks stand and who stands at them
## (`EventSurroundings.on_the_walk_of()`), and the two `EventsAhead` takes from the spec
## itself (`use_the_walk_of()`): whether a torn poster sends a pursuer and whether what is sited
## after dawn keeps off the home's streets, which `EventsAhead` keeps as the rule it makes a ground
## under for a walk no dawn planned; a day's ground keeps the rule it was made under at dawn. Every
## walk hands its spec in as it starts (`start_day()`); a rig may hand another in mid-walk, which
## sets the rule of a ground made after it for a walk no dawn planned and leaves a day's ground, and
## so a day's later sitings, as dawn made it. Until one is handed in, a day's settings (`DaySpec`'s
## own defaults).
func use_the_spec(spec: DaySpec) -> void:
	_owes_a_return = spec.owes_her_a_return()
	world.surroundings().on_the_walk_of(spec)
	_ahead.use_the_walk_of(spec)

## **Every charge still running ends for its counter as cut short** (`EventInstance.
## report_the_charge_cut_short()`): asked by `DayDirector.finish_day()` as a day ends, before the
## day's own end is counted, and by `_clear()` for anything a section's end leaves running. A charge
## that caught her, or is over, has already ended and is not counted twice. Telemetry only.
func end_the_charges_still_running() -> void:
	for instance in world.instances():
		if is_instance_valid(instance):
			instance.report_the_charge_cut_short()

func _clear() -> void:
	# The last walk's word is nobody's now: an event streamed in before the new walk's first word
	# hears nowhere, not where she stood at the end of the last one.
	world.where_she_is().forget()
	end_the_charges_still_running()
	_shot_events.end()
	_ahead.clear()
	for instance in world.instances():
		instance.take_out()
	world.let_go_of_every_event()
	_streaming.clear()
	# Yesterday's bodies go with yesterday's events, the same once-a-day sweep `clear_day_holds()`
	# and `clear_day_soft_seals()` get — every owner in the record is a plan or an instance this
	# call has just thrown away.
	world.map().clear_day_obstructions()
	_checkpoints.clear()
	_spawner.clear()
	_warnings.clear()
	_set_off.clear()
	_encounters.end_day()

## The page's counter's encounters and bouts of running — see `EncounterWatch`. Telemetry only: it
## reads and decides nothing gameplay reads.
var _encounters: EncounterWatch

## Tells `_encounters` that `instance` has struck her, for the catch `_watch_the_encounters()` did
## not see: a door's release (`CheckpointController.check_detentions()`) sets her down within
## reach after the watch has run, and the day ends on that frame. Watched on the same terms as a
## tick.
func _tell_the_watch_of_the_catch(instance: EventInstance) -> void:
	if not world.player().is_in_group("player"):
		return
	_encounters.caught_by(instance, world.visible_view(), world.player().global_position)

## Asks `_encounters` about this frame, while a day is being played — the escape's city included,
## which is a day of its own — but not behind the title screen, which runs the city with her stood
## aside out of the `player` group.
func _watch_the_encounters(delta: float) -> void:
	if not world.player().is_in_group("player"):
		return
	var stroller := world.player() as Stroller
	var running := stroller != null and stroller.run_excess_ratio() > 0.0
	_encounters.tick(delta, world.instances(), world.visible_view(), world.player().global_position, running,
			_checkpoints.hold_that_would_begin)

## What she can see this frame — see `world.visible_view()`.
func visible_view() -> VisibleView:
	return world.visible_view()

## Whether a world point is in sight this frame: `VisibleView.sees()` on `world.visible_view()`.
func sees(world_position: Vector2) -> bool:
	return world.visible_view().sees(world_position)

## Tells `world.visible_view()` this tick's view and scheme (`VisibleView.look_from()`): the camera's
## view as it stood on the tick (`use_view_focus()`), `Tuning.VIEW_HALF_EXTENT` about the centre of the screen, which her look-ahead moves off
## her a little, and whether the on-screen controls are the joystick scheme, whose rings and buttons
## cover the view's bottom corners *(inbox #581, the player: "yes, everything should follow this
## (and treat it depending on the input mode)")*.
func _look_through_the_camera() -> void:
	if _view_focus:
		world.visible_view().look_from(_view_focus.where(), _view_focus.margin())
	else:
		world.visible_view().look_from(Stroller.view_centre_of(world.player()))

## Hands the manager where her view is centred (`ViewFocus`), read once a tick by
## `_look_through_the_camera()`: the game hands the place her camera held on the tick
## (`StrollerViewFocus`), which no drawn frame changes, so two runs of one day decide what she can
## see on the same ticks, and a thing is placed out of sight beyond the margin the focus answers.
## **The game always hands one** (`main`, wherever it hands the events her); without one the manager
## reads the body's own camera as it stands (`Stroller.view_centre_of()`) and no margin, which only a
## rig that hands no focus gets: the rigs' views are the picture's own, and the frame-timed reader
## stays out of the game.
func use_view_focus(focus: ViewFocus) -> void:
	_view_focus = focus

var _view_focus: ViewFocus = null

## What the run log and the page's counter call the event whose lethal reach ended today
## (`EventInstance.logged_name_at_a_loss()`: `pelican` for a pelican, the vehicle's id for a man a van let
## out whose vehicle names his catch (`abduction`, so the page's `lost-hard-fail-abduction`), the van's
## own strike's id for the unmarked van itself, otherwise its row's id), or "" when no
## event's reach has (a car, or nothing yet). Set by `check_hard_fails()` with the
## `hard_fail_triggered` it sends, read by `DayDirector.finish_day()` for `EventBus.day_ended`, and
## reset with `_hard_failed` when a day starts. Telemetry only.
func what_struck_her() -> String:
	return _struck_by

var _struck_by := ""
## The instance whose reach ended today, remembered beside `_struck_by` by `check_hard_fails()`
## and reset with it, so the one that struck her is known without asking any instance again: one
## that drives may no longer reach her a frame later, or a catch may already have changed its state.
var _striker: EventInstance = null

## **The live instance behind a lost day's cause**, `cause` being what `LossCause` named it (an
## instance's logged name, hyphenated), or null when none stands in the world. On a day an event's
## reach ended, the instance that struck her (`check_hard_fails()` remembers it), or null once it
## is gone, never another of its row. Otherwise, a crying day, the one of that name that landed the
## most on the baby over the window (`ExcitementSource.landed()`, the share
## `DayDirector._landed_by_group()` sums), so a crying loss goes to the instance that did the most
## and never the nearest, which may have done little. Asked in the frame the day ends.
func the_instance_behind(cause: String) -> EventInstance:
	if _hard_failed:
		if is_instance_valid(_striker) and not _striker.is_gone():
			return _striker
		return null
	var behind: EventInstance = null
	var most := -1.0
	for instance in world.instances():
		if instance.is_gone() or instance.logged_name().replace("_", "-") != cause:
			continue
		var landed := instance.source().landed()
		if landed > most:
			behind = instance
			most = landed
	return behind

## She has crossed a district door — `CheckpointController.door_crossed`, forwarded, so a listener
## asks the day's events rather than the controller behind them (`ResistanceDirector`).
signal door_crossed(at: Vector2, axis: Vector2, inspected: bool)

## **Every solid body that stands on `stretch`**, a rectangle of the world such as a stretch of sidewalk: a live
## event that is solid now (`EventInstance.is_solid()`) and whose body (`body_position()`) stops her within the
## stretch (`EventInstance.solid_box()`), in the order the world holds them. The thought bubble that tells her to turn back asks them all, so
## that a body that does not close its street cannot hide one that does (`TurnBackWatcher`).
##
## **The bubble asks on every tick**, so the size a box is made of is kept by the body's stance and its row, and the box
## is asked first since it leaves few to ask the rest of.
func bodies_on(stretch: Rect2) -> Array[EventInstance]:
	var found: Array[EventInstance] = []
	for instance in world.instances():
		if not stretch.intersects(instance.solid_box()):
			continue
		if not instance.is_gone() and instance.is_solid():
			found.append(instance)
	return found

## **The district doors' bodies she may walk through that she can see this frame**: a checkpoint
## hut, which takes her in and lets her out on its far side (`EventInstance.inspects_her()`),
## in her view (`visible_view()`). The thought bubble that tells her she may walk through a hut asks
## it (`WalkThroughHutWatcher`).
func doors_in_sight() -> Array[EventInstance]:
	var seen: Array[EventInstance] = []
	for instance in world.instances():
		if not instance.is_gone() and instance.inspects_her() and sees(instance.global_position):
			seen.append(instance)
	return seen

## **The live events she can see some of this frame**: every one that is not gone or leaving and draws
## something in the world (`EventInstance.drawn_box()` has an area), any part of that box in her view
## (`VisibleView.sees_any()`). What a thought about a thing in sight is made from
## (`SeenThings`); whether a row is a thing to name at all is that class's to say.
func rows_in_sight() -> Array[EventInstance]:
	var seen: Array[EventInstance] = []
	var view := world.visible_view()
	for instance in world.instances():
		if instance.is_gone() or instance.is_on_its_way_out():
			continue
		var box := instance.drawn_rect()
		if box.has_area() and view.sees_any(box):
			seen.append(instance)
	return seen

## **Whether she can see what `instance` is this frame**, what a thought about it is held to: it is drawn, not over and
## not leaving, and the whole of its drawn box is in her view (`VisibleView.sees_all()`, the test a charger's warning is
## held to). A box longer than half the view (`Tuning.VIEW_HALF_EXTENT`, the car accident's across the screen) may never
## fit it, and is seen with half of it in view (`sees_half_of()`).
func sees_plainly(instance: EventInstance) -> bool:
	if not sees_half_of(instance) or instance.is_gone() or instance.is_on_its_way_out():
		return false
	var box := instance.drawn_rect()
	return world.visible_view().sees_all(box) or box.size.x > Tuning.VIEW_HALF_EXTENT.x \
			or box.size.y > Tuning.VIEW_HALF_EXTENT.y

## Whether `instance` is drawn (one inside a checkpoint's hut is not) and at least half of its drawn box is in her view
## this frame.
func sees_half_of(instance: EventInstance) -> bool:
	return instance.visible and world.visible_view().share_of(instance.drawn_rect()) >= 0.5

## **Every solid body whose centre stands on `stretch`**: `bodies_on()` without the reach, so a body
## beside the stretch, in an alley or at the curb, is not on it. What the cross-the-street thought asks
## of her own sidewalk (`CrossStreetWatcher`).
func bodies_centred_on(stretch: Rect2) -> Array[EventInstance]:
	var found: Array[EventInstance] = []
	for instance in world.instances():
		if not instance.is_gone() and instance.is_solid() and stretch.has_point(instance.body_position()):
			found.append(instance)
	return found

## How many events are in the world right now — *what is around the player* rather than what the
## day contains; see `planned_count()` for the other question.
func active_count() -> int:
	return world.instances().size()

func instances() -> Array[EventInstance]:
	return world.instances()

## **The live event of `plan`** while it is in the world, null otherwise: for a caller that names
## or commands it (a scene recipe's runtime sets it on her, keeps it coming or holds it). A caller
## that only asks something of a plan asks the plan (`EventPlan.is_in_the_world()`).
func event_of(plan: EventPlan) -> EventInstance:
	return _streaming.event_of(plan)

# ------------------------------------------------------------ WorldContext ---

## **These events as one set of things that charge the baby** (`EventSources`): the door's toll
## alone inside a held door, a region boundary's structures as their strongest, everything else
## summed. Handed to the world the events stand in (`WorldContext.use_excitement_sources()`),
## which hands it to the baby and the halo.
var _sources: EventSources

## What charges the baby in this world's events, handed to the world they stand in
## (`WorldContext.use_excitement_sources()`).
func excitement_sources() -> EventSources:
	return _sources

## The region door whose hold is running right now and whose trigger circle `world_position` lies
## inside, or null: `CheckpointController.door_holding_her_at()`. Inside a door, the door's toll is
## the only thing that charges (`EventSources.holds_her_alone()`).
func door_holding_her_at(world_position: Vector2) -> EventInstance:
	return _checkpoints.door_holding_her_at(world_position)

# ------------------------------------------------------------------ ticking ---

func _physics_process(delta: float) -> void:
	var timing := world.surroundings().timing()
	if timing.is_on():
		var outer := timing.enter(FrameTiming.EVENTS)
		_tick_the_events(delta)
		timing.leave(outer)
	else:
		_tick_the_events(delta)

## The manager's own tick, timed under `FrameTiming.EVENTS`.
func _tick_the_events(delta: float) -> void:
	_streaming.advance_the_broadcast(delta)
	step_the_repeats(delta)
	var she_is_here := world.has_player()
	if she_is_here:
		step_what_is_ahead(delta)
		_spawner.summon_what_has_been_sighted(delta, _walk_events.plans_that_call_in())
		_spawner.report_the_pelicans_in_view()
		_watch_the_encounters(delta)
		# A place she has reached sets its row off before the warnings run, so a row set off at once
		# comes on this tick.
		_set_off.watch(world.player().global_position)
		_warnings.run(delta, world.player().global_position)
	step_the_encounters(delta)
	_shot_events.step(delta)
	if she_is_here:
		_warnings.warn_about_the_ground_she_is_on()
	step_the_doors(delta)
	# Last, on the same tick as the step that caught her, and on every event's committed pose: each
	# step above has been proposed, checked and committed (`EventInstance.step()`).
	check_hard_fails()

## **The events that come and go, in the order the tick takes them**: the events that have finished
## are retired, then those that repeat are brought back on their clocks. The tick takes it right
## after the broadcast's clock moves, and a caller that ticks only some of the events by hand (a rig
## that steps one row's instances) calls it in the tick's place, so that row comes back as it does
## in play.
func step_the_repeats(delta: float) -> void:
	_streaming.retire_finished()
	_streaming.bring_back_what_repeats(delta)

## **The doors' own step, in the order the tick takes it**: with her in the world, the guards' hands
## go up or down at the doors she is across, the doors' lines are watched for her crossing, and the
## holds she walks into are begun and released. The tick calls it after the encounters' step; a caller
## that wants only the doors (a suite that walks her across a door's line for minutes of play) calls
## it and nothing else of the tick, with `step_the_encounters()` before it where a hut's or a guard's
## own step is wanted.
func step_the_doors(delta: float) -> void:
	if not world.has_player():
		return
	_checkpoints.warn_at_the_doors()
	_checkpoints.watch_the_door_lines(delta)
	_checkpoints.check_detentions()

## Hands the director's unit draw the clock its working ahead is budgeted on and the process frame it is
## fenced by (`EventsAhead.use_clock()`): `() -> int` microseconds and `() -> int`, the engine's where none is
## handed. A suite hands its own so that it decides how many steps fit a frame.
func use_clock(now_usec: Callable, process_frame: Callable) -> void:
	_ahead.use_clock(now_usec, process_frame)

## **What the director puts in front of her, in the order the tick takes it**: the tick's whole
## stretch from her camera's view to what is owed, and nothing else of the tick, with her in the
## world (with none it returns at once). The view is set first, so everything after asks the
## same view of what she can see this frame. The day's units she comes near draw next, before
## anything is streamed in: every unit within the stream radius of her whole, so the streaming
## finds no row of it missing (`EventsAhead.draw_what_comes_near()`); a beat sited below takes a
## location of a unit that has not drawn where her way has one, and that unit draws round it
## (`WalkSiting.lay_ahead()`). What her walk sites comes before the streaming, so a plan sited
## this frame is in the world on the same frame it would have been had the day placed it at
## dawn; nothing is sited in a world with no director or in a scene recipe's walk. What is owed
## comes after it. The tick calls it, and a suite that walks her down a day's route and reads
## what the director met on the way calls it in the tick's place: a real tick there also meets
## what the walk is not about, measured in the run log: a district door's hold that put her down
## elsewhere, a chatting mother on her way in, and an extra row the director sent.
func step_what_is_ahead(delta: float) -> void:
	if not world.has_player():
		return
	_look_through_the_camera()
	var timing := world.surroundings().timing()
	if timing.is_on():
		var outer := timing.enter(FrameTiming.UNIT_DRAW)
		_ahead.draw_what_comes_near(world.player().global_position, _streaming.stream_radius())
		timing.leave(outer)
	else:
		_ahead.draw_what_comes_near(world.player().global_position, _streaming.stream_radius())
	if not _recipe_plan and _ahead.has_director():
		_ahead.site_what_is_on_her_way(delta)
	_streaming.stream_around(world.player().global_position)
	if not _recipe_plan and _ahead.has_director():
		_ahead.place_what_is_owed_ahead(delta)

## **The encounters' own step, in the order the tick takes it**: with her in the world, every
## instance is told where she is, then every live event takes its step (with or without her), then
## the officers owed are let out. The tick calls it between the warnings and the doors' watch, and
## `check_hard_fails()` after them; a caller that wants only the encounters (a test of a vehicle and
## its men) calls these two and nothing else of the tick.
func step_the_encounters(delta: float) -> void:
	var she_is_here := world.has_player()
	if she_is_here:
		_tell_them_where_she_is()
	# Then every live event takes its step, having been told where she is, with or without her.
	_step_them(delta)
	if she_is_here:
		_have_her_meet_them()
		_ahead.let_the_officers_out()

## **Every live event's step, once a physics tick, in the order they live in `world.instances()`**
## (`EventInstance.step()`). What the tick made before it (a successor, a repeat, a streamed or
## summoned row) takes its first step on the tick it is made; what is made during or after it (an
## officer, a door's guard, anything an event's own step sets off) takes its first on the next,
## since the step runs over a copy. One a hand holds (`EventInstance.is_held_by_hand()`) is left as it
## stands.
func _step_them(delta: float) -> void:
	for instance: EventInstance in world.instances().duplicate():
		if is_instance_valid(instance) and not instance.is_held_by_hand():
			instance.step(delta)

## **Whoever of them she walks into is moved apart from her** (`EventInstance.meet_her()`), and she is
## pushed her share as the crowd pushes her (`Crowd.BUMP_SHOVE_SPEED`). Nobody meets her while a door
## holds her inside.
func _have_her_meet_them() -> void:
	var her := world.player() as Stroller
	if her == null or world.where_she_is().is_held_at_a_door():
		return
	var push := Vector2.ZERO
	for instance in world.instances():
		push += instance.meet_her(her.global_position)
	if push != Vector2.ZERO:
		her.shove(push.normalized() * Crowd.BUMP_SHOVE_SPEED)

## **Tells where she is, once a tick** (`WhereSheIs.tell()`, `EventWorld.where_she_is()`), which
## every instance was handed when it was made and hears from then on.
##
## Here rather than in the instance for the same reason `Crowd` finds who stands ahead of a car
## (`LaneStrategy.be_told_of_her()`) rather than letting each car look: the player is found
## once a frame in one place, and an `EventInstance` has never had to know she exists. It is handed
## a point, and everything it does with the point is a distance.
##
## Everything hears it, not only the pursuers: *"am I out of sight yet"* is the same question asked
## by anything that is **leaving** — see `EventInstance._be_done`.
##
## Whether she is running is one of the facts, and **`world.player()` answers a `Node2D`
## deliberately**: the cast is here rather than in the world so that "an instance is handed a
## point" stays true of everything except the one row that has to know. A `Node2D` has no
## `run_excess_ratio`, so asking it of the untyped answer is a per-frame runtime error that aborts
## this whole callback and stops the day dead — and `check.sh` cannot see it, because nothing is
## wrong until it runs.
## **Then each instance is told which barrier structure is the one charging her**, here because
## this is already the once-a-frame visit to every instance that knows where she is.
## `EventSources` keeps only the strongest of the boundary kit, so a caret or a halo rim on one of
## the others would be promising a cost the meter is not taking (`ExcitementSource.set_outranked()`,
## which `is_outranked()` answers).
func _tell_them_where_she_is() -> void:
	var stroller := world.player() as Stroller
	var running: bool = stroller != null and stroller.run_excess_ratio() > 0.0
	var awake: bool = stroller == null or stroller.baby_is_awake()
	var strongest := _sources.strongest_barrier_at(world.player().global_position)
	# Inside a district door's hold, nothing but the door's toll reaches her
	# (`door_holding_her_at()`), so a man who would stop her waits for her outside
	# (`WhereSheIs.is_held_at_a_door()`).
	var held := door_holding_her_at(world.player().global_position) != null
	# Her pram's own body, on her circumference along her facing — what a car that drives keeps clear
	# of as well as her (`WhereSheIs.pram_at()`). None while she carries the baby.
	var pram := Vector2.INF
	if stroller != null and not stroller.is_carrying():
		pram = stroller.global_position + stroller.facing_direction() * Tuning.PLAYER_BODY_RADIUS
	world.where_she_is().tell(world.player().global_position, pram, world.visible_view(), running,
			awake, held, _wish, stroller.velocity if stroller != null else Vector2.ZERO)
	for instance in world.instances():
		instance.source().set_outranked(instance.counts_as_one_barrier() and instance != strongest)

func check_hard_fails() -> void:
	if _hard_failed or not world.has_player():
		return
	for instance in world.instances():
		if instance.is_lethal_at(world.player().global_position):
			_hard_failed = true
			_struck_by = instance.logged_name_at_a_loss()
			_striker = instance
			_tell_the_watch_of_the_catch(instance)
			# The charge's own catch, counted whatever the day does (`EventInstance.report_the_catch()`).
			instance.report_the_catch()
			# Ahead of the hard fail, which ends the day and sends its loss.
			if instance.is_drawn_as_a_pelican():
				world.reports().tell_pelican_struck_her(instance)
			world.reports().tell_hard_fail_triggered(instance.loss_cause())
			return

## **Whether something sent at her from out of her sight is after her now**: it ends the day, came under a
## warning (`EventInstance.was_warned_of()`), is not over, and is near enough to be watched
## (`EventInstance.out_of_sight_beyond()`), so one still running down the stairs she has left through a
## door is not. The escape's masked man, for the door he chases her from
## (`InteriorScene.let_her_turn_back_while()`).
func is_chased() -> bool:
	if not world.has_player():
		return false
	var her := world.player().global_position
	for instance in world.instances():
		if instance.ends_the_day() and instance.was_warned_of() and not instance.is_gone() \
				and not instance.is_on_its_way_out() \
				and instance.global_position.distance_to(her) <= instance.out_of_sight_beyond():
			return true
	return false

# ------------------------------------------------------------ the doors' intents ---
# `CheckpointController` says what a door does to her and this carries it out on the player it was
# handed, on the same tick and in the order the controller says it (the signals are synchronous).

## **She goes in, out of sight, and the camera goes to the door** — on the tick the hold starts, so
## no drawn frame catches her outside.
func _take_her_in(door_at: Vector2) -> void:
	var body := world.player() as Stroller
	if body:
		body.hide_for_inspection()
		body.focus_camera_on(door_at)

## Her controls are locked for a hold's `seconds` (`Stroller.detain()`).
func _hold_her(seconds: float) -> void:
	var body := world.player() as Stroller
	if body:
		body.detain(seconds)

## **Moved, then shown, in that order and on this one tick**: `teleport_to()` puts her down and
## resets her interpolation, so the first frame drawn after this draws her at the door she is coming
## out of and nowhere else; the camera comes back here too, so its ease home starts from the hut
## toward where she actually is.
func _let_her_out(at: Vector2) -> void:
	var body := world.player() as Stroller
	if body:
		body.teleport_to(at)
		body.show_after_inspection()
		body.release_camera_focus()

# ------------------------------------------------------------------ the public face ---
# What the run flow, the resistance, the city and the observers ask of a day's events, answered by
# the part that owns it.

## Brings into the world everything within reach of `at` (`EventStreaming.stream_around()`),
## **every unit of the day's locations any part of which lies within the stream radius of `at`
## drawn first** (`EventsAhead.draw_the_ground_round()`), so the streaming finds each whole wherever
## a walk starts and wherever she is put down (her doorstep, a scene's start, the developer's
## `--spawn`).
func stream_around(at: Vector2) -> void:
	_ahead.draw_the_ground_round(at, _streaming.stream_radius())
	_streaming.stream_around(at)

## **Draws the day's units round where a walk starts**, out to `EventsAhead._start_draw_ahead()` beyond
## the stream radius (`EventsAhead.draw_round_her_start()`): `DayDirector` asks it of the place it puts
## her down, after the day is planned and before its clock runs, so no unit round her door draws on a
## frame of the clock. `start_day()` draws and streams the stream radius only.
func draw_round_her_start(at: Vector2) -> void:
	_ahead.draw_round_her_start(at, _streaming.stream_radius())

## The planned instance of the row `id` within a tile of `at`, put in the world and kept there
## (`EventStreaming.keep_live()`).
func keep_live(id: String, at: Vector2) -> EventInstance:
	return _streaming.keep_live(id, at)

## **Shows the day along `way` to a camera that is not hers** (`ShotEvents.begin()`), `camera_in` answering
## where it is some seconds from now: day 1's opening shot. For show alone, until `show_no_more()`.
func show_along(way: Array[Vector2], camera_in: Callable) -> void:
	_shot_events.begin(way, camera_in)

## The shot is over: what `show_along()` stood for it goes (`ShotEvents.end()`).
func show_no_more() -> void:
	_shot_events.end()

## Takes today's plans of the rows `ids` inside `rect` out of the day
## (`EventStreaming.take_away_within()`), the units over `rect` drawn first
## (`_draw_the_ground_over()`).
func take_away_within(rect: Rect2, ids: Array[String]) -> int:
	_draw_the_ground_over(rect)
	return _streaming.take_away_within(rect, ids)

## Takes today's plans inside `rect` not yet in the world out of the day, all but the ambient rows
## (`EventStreaming.take_away_the_unseen_within()`), the units over `rect` drawn first
## (`_draw_the_ground_over()`).
func take_away_the_unseen_within(rect: Rect2) -> int:
	_draw_the_ground_over(rect)
	return _streaming.take_away_the_unseen_within(rect)

## **Draws every undrawn unit of the day any part of which lies within `reach` of `at`**, each after
## every unit it waits for (`EventsAhead.draw_the_ground_round()`): what a place the resistance
## sends her to asks before it looks at ground. Answers whether it drew any unit.
func draw_the_ground_round(at: Vector2, reach: float) -> bool:
	return _ahead.draw_the_ground_round(at, reach)

## The units over `rect` drawn before an area is cleared of its rows (a frontage boarded up, a park
## cordoned off), so no unit draws a row there after it was cleared: round its centre, as far as
## half its diagonal.
func _draw_the_ground_over(rect: Rect2) -> void:
	_ahead.draw_the_ground_round(rect.get_center(), rect.size.length() * 0.5)

## Today's foot for a mast id (`EventStreaming.mast_foot()`).
func mast_foot(mast_id: String) -> Vector2:
	return _streaming.mast_foot(mast_id)

## Silences one mast for the rest of the day (`EventStreaming.silence_mast()`).
func silence_mast(mast_id: String) -> bool:
	return _streaming.silence_mast(mast_id)

## Silences every mast for the rest of the day (`EventStreaming.silence_all_masts()`).
func silence_all_masts() -> int:
	return _streaming.silence_all_masts()

## Switches the city's power, which the lamps of its checkpoints burn on: the last night's blackout (`Blackout`).
func switch_power(on: bool) -> void:
	world.surroundings().switch_power(on)

## How many sited events the day is carrying (`EventStreaming.planned_count()`).
func planned_count() -> int:
	return _streaming.planned_count()

## **The calm ground today's dawn spoiled**, each calm area's lot as tile rects
## (`DayPlanner.Plan.spoiled()`): the parks whose things standing in them are what they are busy with
## today, which the city stands none of the park's people in (`City.people_the_parks()`). Empty for a walk planned whole before
## she sets off, and before any walk.
func spoiled_ground() -> Array[Rect2i]:
	return _spoiled_ground

## **The ground the day's ambient groups standing in `within` stand on**, each plan's own answer
## (`EventPlan.flock_ground()`: its flock's spread and `EventPlan.AMBIENT_ROOM` for the animals' own pictures).
## The city stands the park's people clear of it (`City.people_the_parks()`), for the one park the
## opening shot shows.
func ambient_ground(within: Rect2) -> Array[Rect2]:
	var ground: Array[Rect2] = []
	for plan in _walk_events.plans():
		if plan.row().is_ambient() and within.has_point(plan.placed_at()):
			var stands_on := plan.flock_ground(EventPlan.AMBIENT_ROOM)
			if stands_on.has_area():
				ground.append(stands_on)
	return ground

## The day's plan, for the readouts and the telemetry. Not for anything that acts on it.
func plans() -> Array[EventPlan]:
	return _walk_events.plans()

## Today's events by id, as the run log prints them. Counted rather than listed one per line: which
## of the catalogue's kinds are out is what makes a day, and where each instance stands is only
## interesting for the ones she actually walked into, which the `near` lines cover at the moment it
## matters. The *plan*, not what is live: what is live is a fact about where she is standing this
## frame. The plan as it stands: the dawn's, and what each unit drawn so far placed (at a day's
## start, the units round where she starts; `EventsAhead.draw_what_comes_near()`). `none` when
## nothing is planned.
func event_summary() -> String:
	var counts := {}
	for plan in plans():
		counts[plan.row_id()] = int(counts.get(plan.row_id(), 0)) + 1
	var parts: Array[String] = []
	for id: String in counts:
		parts.append("%s x%d" % [id, counts[id]] if counts[id] > 1 else id)
	parts.sort()
	return ", ".join(parts) if not parts.is_empty() else "none"

## **The walk's events, read through one object** (`WalkEvents`): what the resistance and every
## placement made while she walks are handed.
func walk_events() -> WalkEvents:
	return _walk_events

## **The city's plan builder** (`PlanBuilder`), the world's (`EventWorld.plan_builder()`): what the
## resistance and the happenings build a plan at a tile with. Null where the world is not the city.
func plan_builder() -> PlanBuilder:
	return world.plan_builder()

## Events the day owes the director to put in front of her and has not spent yet.
func owed_ahead() -> int:
	return _ahead.owed_ahead()

## **Hands in what makes every siting the director's walk asks for** (`SitingMaker`), in place
## of the maker `_init()` makes over this manager's world and walk: the game keeps its own, and a
## test hands in a fake that answers the siting a check set and records each ask.
func use_sitings(maker: SitingMaker) -> void:
	_ahead.use_sitings(maker)

## **Today's copy of the row `id` as her route's bag hands it out**
## (`EventDirector.route_row()`), or null with no director or for a row the bag holds none of. No
## game class asks it: a suite reads the director's state through it, since the game shows that
## copy only by putting it down on a walk.
func route_row(id: String) -> EventDef:
	if not _ahead.has_director():
		return null
	return _ahead.director().route_row(id)

## **The walk's way on** (`EventDirector.way_on()`: how a car the director sends drives on past
## its route), or null with no director. No game class asks it: a suite reads the director's
## state through it, since no run log line names a leg of a sent patrol's way.
func way_on() -> WayOn:
	if not _ahead.has_director():
		return null
	return _ahead.director().way_on()

## The warnings up for something not in the world yet — what `DangerEdge` draws a badge for
## alongside `instances()` (`WarningBoard.pending_warnings()`).
func pending_warnings() -> Array[PendingWarning]:
	return _warnings.pending_warnings()

## Puts up a warning for `def` with nothing in the world yet (`WarningBoard.warn_first()`).
func warn_first(def: EventDef, her: Vector2, where: Callable,
		arrive: Callable) -> PendingWarning:
	return _warnings.warn_first(def, her, where, arrive)

## Sends `def` at her from out of her sight, warned first, where `search` says he starts and
## `arrive` creates him (`WarningBoard.send_from_out_of_sight()`): a task's trap and day 13's task
## guard, as the resistance sends them. One no way at her is open for yet is asked again as she walks on.
func send_from_out_of_sight(def: EventDef, her: Vector2, siting: SpawnSiting, search: Callable,
		arrive: Callable) -> void:
	_warnings.send_from_out_of_sight(def, her, siting, search, arrive)

## Creates `def` on `path` for a row whose warning ran before it existed
## (`EventSpawner.spawn_warned()`).
func spawn_warned(def: EventDef, path: PackedVector2Array, pelican := false) -> EventInstance:
	return _spawner.spawn_warned(def, path, pelican)

## Adds an event outside the day's plan and outside the streaming, at a path the caller chose — the
## resistance's robbery, its neighbor, raid and column (`EventSpawner.spawn()`).
func spawn_extra(def: EventDef, at: Vector2, path := PackedVector2Array()) -> EventInstance:
	return _spawner.spawn(def, at, path)

## Retires one unplanned instance (`EventSpawner.retire()`).
func retire(instance: EventInstance) -> void:
	_spawner.retire(instance)

## Moves one unplanned instance with everything it is in the middle of
## (`EventSpawner.move_extra()`).
func move_extra(instance: EventInstance, at: Vector2) -> void:
	_spawner.move_extra(instance, at)

## One more mast for day 11's task (`EventsAhead.queue_a_mast()`).
func queue_a_mast(offered: Array[Vector2i]) -> EventPlan:
	return _ahead.queue_a_mast(offered)

## Day 13's task roadblock `plan` across a section of the day's locations, whatever it held spent
## (`EventsAhead.swap_in_a_section()`).
func swap_in_a_section(section: Location, plan: EventPlan) -> EventInstance:
	return _ahead.swap_in_a_section(section, plan)

## Does ahead the scans that rigging her route's bag for `ids` will ask
## (`EventsAhead.prepare_her_route_for()`).
func prepare_her_route_for(ids: Array[String]) -> void:
	_ahead.prepare_her_route_for(ids)

## Rigs her route's bag for a task, its place laid just ahead of her where `just_ahead`
## (`EventsAhead.rig_her_route()`).
func rig_her_route(ids: Array[String], size: int, just_ahead := false) -> Array:
	return _ahead.rig_her_route(ids, size, just_ahead)

## Lights the set piece she never met, at dusk on a won day
## (`EventsAhead.light_what_she_never_met()`).
func light_what_she_never_met(at: Vector2) -> bool:
	return _ahead.light_what_she_never_met(at)

## A torn poster drew the pursuit marble (`EventsAhead.send_a_pursuer()`).
func send_a_pursuer() -> void:
	_ahead.send_a_pursuer()

## A scene's route, from the bag its recipe rigs, with everything the director does while she walks
## switched back on (`EventsAhead.start_recipe_route()`).
func start_recipe_route(marbles: Array, pre_bag: Array, owed: int, first_after: float) -> int:
	_recipe_plan = false
	return _ahead.start_recipe_route(marbles, pre_bag, owed, first_after)

## The huts a figure sent through the street queues at (`DoorHolds`), the crowd's, handed in by the
## builder (`DoorHolds.use()`); none for a rig with no crowd.
func door_holds() -> DoorHolds:
	return _door_holds

## **The crowd's passers-by the men a van lets out ask for and take** (`PassersBy`): the one the world's
## events are all set up in, answered nobody until the builder hands in the crowd's own
## (`PassersBy.use()`); a rig with no crowd leaves it so.
func passers_by() -> PassersBy:
	return world.surroundings().passers_by()

## Hands in who is told the ground a body placed after dawn stands on, the crowd's call that
## recycles a car standing there (`EventStreaming.use_body_listener()`), and the ground a car of the events' is put down on
## (`EventSpawner.use_body_listener()`).
func use_body_listener(listener: Callable) -> void:
	_streaming.use_body_listener(listener)
	_spawner.use_body_listener(listener)

## Hands the streaming who is told every plan placed or moved after dawn (`EventStreaming.use_row_listener()`), and the
## spawner the same for what stands outside the plan (`EventSpawner.use_row_listener()`).
func use_row_listener(listener: Callable) -> void:
	_spawner.use_row_listener(listener)
	_streaming.use_row_listener(listener)
