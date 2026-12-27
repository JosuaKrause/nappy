extends RefCounted
## **One run of a seed, taken through its days as `main` takes it, writing what each dawn makes.** The city, the
## resistance, the day's clock, her and the baby are made as `main` makes them, each day is started by the real
## `DayDirector` and ended as a day won, so the next dawn is made from what the run has done: the steps she touched,
## the calm ground she settled on, the one-shots it spent and the marks its events left.
##
## Each result is written where the next one reads it, not at the end of the day. Six stand-ins of the game's own
## classes are what look in, each doing what its class does and saying that it was asked: the tutorial's walks (asked
## once the ground is repainted), the day's streets (told the routes, the region, the fires and the closures, and asked
## for the fire streets before and after the seals), the day planner (which answers the day's plan), the bags of the
## day's units (asked as each unit starts its draw), the city's fronts (asked for the walls that can fall, and told which
## fell) and the listener told of each row put down (asked before the garbage makes way for it).
##
## **Every unit of a day is drawn at its start**, since the stream radius is without end, in the order a walk would take
## them in were she everywhere at once. What each unit draws is the same in whatever order (`UnitDraw`).
##
## **Nothing ticks.** The city and all that stands in it are processed by no frame, so what a run does is what its days'
## starts and ends do. Every event of a day is put in the world at its start (`EventManager.stream_within(INF)`), which
## is where a row that leaves a mark on the city leaves it: nobody walks here to come within reach of it.

const DawnFile := preload("dawn_file.gd")
const RowForm := preload("row_form.gd")

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STROLLER_SCENE := preload("res://scenes/player/stroller.tscn")


class Streets extends DayStreets:
	var on_begun := Callable()
	var on_fire_asked := Callable()

	## Overrides DayStreets.begin_day.
	func begin_day(tree: RouteTree, plan: RegionPlan, closures: Array[RoadClosure], tutorial: TutorialRoute = null,
			fires: FireStreets = null) -> void:
		super(tree, plan, closures, tutorial, fires)
		on_begun.call()

	## Overrides DayStreets.fire_streets.
	func fire_streets() -> FireStreets:
		on_fire_asked.call()
		return super()


class Walks extends TutorialWalks:
	var on_asked := Callable()

	## Overrides TutorialWalks.route_for.
	func route_for(walk: DaySpec.TutorialWalk) -> TutorialRoute:
		on_asked.call()
		return super(walk)


class Planner extends DayPlanner:
	var on_start := Callable()
	var on_planned := Callable()

	## Overrides DayPlanner.plan.
	func plan(spec: DaySpec, rng: RandomNumberGenerator, consumed: Array[String]) -> DayPlanner.Plan:
		on_start.call()
		var made := super(spec, rng, consumed)
		# The seed a day's units are drawn from (`DawnContext.day_seed()`).
		on_planned.call(made, rng.seed)
		return made


class Bags extends UnitBags:
	var inner: UnitBags
	var on_asked := Callable()

	## Overrides UnitBags.bag_for.
	func bag_for(unit: PlacementUnit) -> ViewBag:
		on_asked.call(unit)
		return inner.bag_for(unit)


class Fronts extends CityFronts:
	var on_falls := Callable()
	var on_fallen := Callable()

	## Overrides CityFronts.falls.
	func falls() -> FallPlaces:
		var found := super()
		on_falls.call(found)
		return found

	## Overrides CityFronts.show_the_fallen.
	func show_the_fallen(fallen: Array[WallFall]) -> void:
		on_fallen.call(fallen)
		super(fallen)


## The city that stands, answered as the day's world, she put down where `main` puts her: just out of her door.
class Standing extends DayWorldSource:
	var city: City
	var simulation: WorldSimulation
	var player: Stroller
	var baby: Baby

	## Overrides DayWorldSource.stand.
	func stand(spec: DaySpec) -> DayWorld:
		var home: CityMap = city.map() if spec.goal_kind() == DaySpec.Goal.HOME else null
		var world := DayWorld.in_the_city(city, city.map(), city.streets(), simulation.crowd(),
				simulation.poster_walls(), simulation.events(), player, baby, city.map().stepping_out_position(), home, {})
		world.use_hints(simulation.hints())
		return world


## How often each thing came in the days recorded, by its name.
var came := {}
## Why this run is not to be trusted, or empty.
var faults: Array[String] = []

var _tree: SceneTree
var _folder := ""
var _seed := 0
var _day := 0
var _writes := true
var _write_days: Array[int] = []
var _policy := ""
var _config: RunConfig
var _run: RunState
var _map: CityMap
var _city: City
var _host: Node
var _simulation: WorldSimulation
var _resistance: ResistanceDirector
var _player: Stroller
var _baby: Baby
var _clock: DayController
var _streets: Streets
var _standing: Standing
var _rows: RowForm
var _file: DawnFile
var _planning := false
var _fire_asks := 0
## How often the planner asked for the walls that can fall, and said which fell.
var _fall_asks := 0
var _fall_shows := 0
## The day's plan while its units draw, and null where the day's files are not written.
var _plan: DayPlanner.Plan
## The houses' doors and upper windows as the region plan was handed them.
var _fronts_handed: Array = []
## The units in the order they drew, and of each the rows it drew and which of them each of its places got, written.
var _order: Array[PlacementUnit] = []
var _drawn := {}
## Dawn's plans as the planner answered them: the walk takes the same list and adds what the units draw to it.
var _dawn_plans: Array[EventPlan] = []
## What stood on each location before a unit drew.
var _at_dawn: Array[EventPlan] = []
var _shut_by_dawn: Array = []
var _dressed := false


## Makes the run of `seed_value` on the game's sizes with those of `asked` in their place, and writes its city into
## `folder`. `write_days` are the days whose files are written, every one where it is empty; `policy` is which of the
## resistance's steps she touches: `all`, `none` or `every other day`.
func open(tree: SceneTree, folder: String, seed_value: int, asked: Dictionary, write_days: Array[int],
		policy: String) -> void:
	_tree = tree
	_folder = folder
	_seed = seed_value
	_write_days = write_days
	_policy = policy
	_config = RunConfig.parse(PackedStringArray(), "", true)
	var sizes := CitySizes.read(asked)
	if sizes.refusal() != "":
		faults.append("seed %d: %s" % [_seed, sizes.refusal()])
		return
	var lattice := StreetLattice.new(sizes, _config.ground_rule())
	var rows := EventCatalogue.of_run(null, _config.charger_timing(), lattice)
	_rows = RowForm.new(rows)
	_file = DawnFile.new(_rows)
	_run = RunState.new()
	_run.start_run(_seed)
	_map = CityGenerator.generate(_run.header().run_seed(), lattice)
	_store("city-%d.json" % _seed, _file.written(_map, _seed))

	_host = Node.new()
	_host.name = "Run"
	_host.process_mode = Node.PROCESS_MODE_DISABLED
	tree.root.add_child(_host)

	var trace := RunTrace.new()
	var timing := FrameTiming.new()
	var atlas := AtlasLibrary.new()
	_city = CITY_SCENE.instantiate() as City
	_city.equip(trace, atlas, timing)
	_city.use_run(_run)
	var view := DrawnView.on(_host)
	_city.use_the_drawn_view(view)
	_city.schedule_scenery(_config.ground_mode() as SceneryGround.Mode, _config.plays_the_recipe_scripted())
	_city.leave_out(_config.leaves_out_the_shadows())
	_streets = Streets.new()
	_streets.on_begun = _on_streets_begun
	_streets.on_fire_asked = _on_fire_streets_asked
	_city._streets = _streets
	var walks := Walks.new()
	walks._routes = TutorialWalks.on(_map)._routes
	walks.on_asked = _on_ground_repainted
	_city.use_tutorial_walks(walks)
	_host.add_child(_city)
	_city.build(rows, _map)
	_look_at_the_fronts()

	var builder := SimulationBuilder.new(rows)
	builder.equip(trace, atlas, timing)
	builder.use_bus(EventBus)
	builder.use_the_mark(func() -> Vector2: return _resistance.mark_on_offer())
	builder.use_the_babys_sleep(func() -> bool: return _baby.is_asleep())
	builder.use_the_drawn_view(view)
	_simulation = builder.in_the_city(_city, _city.map(), _city.navigator(), _city.streets(), _city.traffic_signals(),
			_city.buildings(), _run, false)
	var events := _simulation.events()
	# No clock the game reads by the time a machine takes: the events' work ahead has a budget of it.
	events.use_clock(func() -> int: return 0, func() -> int: return 0)
	# As the builder has it, the garbage makes way for a row put down; the recorder looks before it does.
	events.use_row_listener(_on_a_row_put_down)
	var posters := _simulation.poster_walls()
	var door := _city.map().home_tile()
	_store("tags-%d.json" % _seed, _file.file("tags", _seed, 0,
			_file.tags(posters.cells_for_tags(), door, posters._graffiti._places)))
	var planner := Planner.new(events.world)
	planner.on_start = _on_planning_starts
	planner.on_planned = _on_planned
	events._planner = planner
	events.stream_within(INF)

	_player = STROLLER_SCENE.instantiate() as Stroller
	_player.use_atlas(atlas)
	_player.draw_as_father(_run.header().parent_is_father())
	_player.step_at(_config.step_rate())
	_player.use_a_steady_camera(true)
	_player.use_lead_growth(_config.lead_growth())
	_baby = _player.get_node("Baby") as Baby
	_baby.use_bus(EventBus)
	_baby.use_frame_timing(timing)
	_city.add_entity(_player)
	_player.clear_camera_limits()
	_player.set_map(_city.map())
	_baby.set_world(_city)
	events.use_player(_player)
	events.use_view_focus(StrollerViewFocus.new(_player))
	_simulation.meet_her(_player)

	_resistance = ResistanceDirector.new()
	_resistance.name = "Resistance"
	_host.add_child(_resistance)
	_resistance.use_trace(trace)
	_resistance.use_atlas(atlas)
	_resistance.use_bus(EventBus)
	_resistance.use_frame_timing(timing)
	_resistance.setup(rows, _city.map(), _run, events, _city.streets(), _city.fronts(), _city, _city.navigator(),
			events.spawn_siting())
	_resistance.use_player(_player)
	_resistance.set_sight(events.visible_view())

	_clock = DayController.new()
	_clock.name = "Day"
	_host.add_child(_clock)
	_clock.setup(_run)

	_standing = Standing.new()
	_standing.city = _city
	_standing.simulation = _simulation
	_standing.player = _player
	_standing.baby = _baby


## Puts the recorder's fronts in the place of the city's, over the same buildings and door, before anything is handed
## them.
func _look_at_the_fronts() -> void:
	var stood := _city.fronts()
	var looking := Fronts.new()
	looking._buildings = stood._buildings
	looking._home_door = stood._home_door
	looking._door_x_range = stood._door_x_range
	looking._map = stood._map
	looking._run = stood._run
	looking._trace = stood._trace
	looking.on_falls = _on_falls_asked
	looking.on_fallen = _on_walls_fallen
	_city._fronts = looking


## Takes the run through day `day`: starts it as the game starts one, touches what the policy has her touch, settles
## her on calm ground, ends the day as won and lets one frame pass, which frees what was let go.
func play(day: int) -> void:
	_day = day
	_writes = _write_days.is_empty() or _write_days.has(day)
	_plan = null
	_dressed = false
	_record("run", _file.run(_run))
	var director := DayDirector.new(_run.calendar(), _run.facts(), _run.attempt_spend())
	director.use_the_world(null, _resistance, _clock)
	director.use_worlds(_standing)
	director.use_first_day(day == 1)
	var spec := DaySpec.for_day(day, _config.day_length_for(day))
	_run.facts().set_escape_section(spec.section_kind())
	var errors := director.start(spec)
	for error in errors:
		faults.append("seed %d day %d: %s" % [_seed, day, error])
	_finish_the_draws()
	_record_the_dressing()
	if _policy == "all" or (_policy == "every other day" and day % 2 == 1):
		_touch_the_steps_on_offer()
	_settle()
	var end := director.finish_day(GameEnums.DayResult.WON)
	_run.facts().set_last_day_seconds(end.lasted_seconds())
	await _tree.process_frame


## Frees what the run stood.
func close() -> void:
	if _host != null:
		_host.free()
		_host = null
	await _tree.process_frame


## The faults of the rows' form, which stop the recording as a run's own do.
func row_faults() -> Array[String]:
	var found: Array[String] = []
	for fault: String in (_rows.fault() if _rows != null else [] as Array[String]):
		found.append("seed %d %s" % [_seed, fault])
	return found


# ------------------------------------------------------------------- what looks in ---

func _on_ground_repainted() -> void:
	_record("today-painted", _file.today(_city.map()))


func _on_streets_begun() -> void:
	var walk := _streets.tutorial_route()
	if walk != null:
		_record("lesson-walk", _file.lesson_walk(walk))
		_count("lesson walks")
	_record("routes", _file.routes(_streets.route_tree()))
	var fronts := _city.fronts()
	_fronts_handed = [fronts.house_doors()._feet, fronts.upper_windows()._feet]
	_record("house-doors", _file.front_places("doors", fronts.house_doors()))
	_record("upper-windows", _file.front_places("windows", fronts.upper_windows()))
	_record("region-plan", _file.region_plan(_streets.region_plan(), _day))
	var fires := _streets.fire_streets()
	_record("fires", _file.fires(fires))
	_record("closures", _file.closures(_streets.closures()))
	if not fires.is_empty():
		_count("days a house may burn")
	for closure in _streets.closures():
		_count("closure %s" % RoadClosure.Kind.find_key(closure.kind()))
	if not _streets.region_plan().wall_segments().is_empty():
		_count("days with a region wall")
	if not _streets.region_plan().door_segments().is_empty():
		_count("days with a region door")


func _on_planning_starts() -> void:
	_planning = true
	_fire_asks = 0
	_fall_asks = 0
	_fall_shows = 0
	var fronts := _city.fronts()
	if _fronts_handed != [fronts.house_doors()._feet, fronts.upper_windows()._feet]:
		faults.append("seed %d day %d: the seals are handed other doors or windows than the region plan" % [_seed, _day])


## The walls that can fall, as the seals are handed them and before one is let fall.
func _on_falls_asked(falls: FallPlaces) -> void:
	_fall_asks += 1
	_record("falls", _file.falls(falls))
	_count("days a wall may fall")


## Which walls the seals let fall, as the houses are told. A day no front may fall on has the planner ask for no walls
## and hand the seals none.
func _on_walls_fallen(fallen: Array[WallFall]) -> void:
	_fall_shows += 1
	if _fall_asks == 0:
		_record("falls", _file.falls(FallPlaces.new()))
	_record("fallen", _file.fallen(fallen))
	if not fallen.is_empty():
		_count("days with a fallen wall")
	for fall in fallen:
		_count("fallen wall %s" % WallFall.Wall.find_key(fall.side()))


func _on_fire_streets_asked() -> void:
	if not _planning:
		return
	_fire_asks += 1
	if _fire_asks == 1:
		_record("today-closed", _file.today(_city.map()))
	elif _fire_asks == 2:
		_record("today-sealed", _file.today(_city.map()))


func _on_planned(plan: DayPlanner.Plan, day_seed: int) -> void:
	_planning = false
	if _fall_asks > 1 or _fall_shows != 1:
		faults.append("seed %d day %d: the walls that can fall were asked for %d times and the fallen told %d times"
				% [_seed, _day, _fall_asks, _fall_shows])
	if _fire_asks != 2:
		faults.append("seed %d day %d: the planner asked for the fire streets %d times, not twice"
				% [_seed, _day, _fire_asks])
	_record("day-plan", _file.day_plan(plan, _streets.region_plan(), _day))
	for placed in plan.placements():
		if placed._is_a_seal:
			_count("seal %s" % placed.row_id())
		if placed.row_id() == "burning_building":
			_count("a burning building")
	_watch_the_draws(plan, day_seed)


## Writes what a unit's draw of `plan` starts from, and has the draws of this day looked at as they happen. No unit has
## drawn yet: the walk's start, after this, draws them.
func _watch_the_draws(plan: DayPlanner.Plan, day_seed: int) -> void:
	_order.clear()
	_drawn.clear()
	_at_dawn.clear()
	var draw := plan.unit_draw()
	if draw == null:
		faults.append("seed %d day %d: a day with no units to draw" % [_seed, _day])
		return
	if not _writes:
		return
	_plan = plan
	_dawn_plans = plan.placements().duplicate()
	for unit in draw.units().all():
		if unit.is_drawn():
			faults.append("seed %d day %d: %s drew before the walk started" % [_seed, _day, unit.name()])
	var all := plan.locations().all()
	for location in all:
		_at_dawn.append(location._plan)
	_record("locations", _file.locations(all, draw, plan.placements(), day_seed))
	var bags := Bags.new()
	bags.inner = draw._bags
	bags.on_asked = _on_a_unit_draws
	draw._bags = bags


## A unit starts its draw: the one before it has recorded its own.
func _on_a_unit_draws(unit: PlacementUnit) -> void:
	if _order.is_empty():
		_shut_by_dawn = _simulation.events()._walk_events.reach().shut().keys()
	else:
		_take_the_draw(_order.back())
	if not unit.beats().is_empty():
		faults.append("seed %d day %d: %s draws round a beat her walk laid" % [_seed, _day, unit.name()])
	_order.append(unit)


## Writes down what `unit` has just drawn.
func _take_the_draw(unit: PlacementUnit) -> void:
	var rows := unit.drawn()
	var written: Array[String] = []
	for row in rows:
		written.append(_file.unit_row(row, _day))
	var all := _plan.locations().all()
	var holds: Array[String] = []
	for location in unit.locations():
		var held: EventPlan = location._plan
		if held == null or held == _at_dawn[all.find(location)]:
			holds.append("null")
			continue
		var at := rows.find(held)
		if at < 0:
			faults.append("seed %d day %d: %s holds a plan it did not draw" % [_seed, _day, unit.name()])
		holds.append(str(at))
	_drawn[unit.name()] = [written, holds]


## Writes the draws of the day, once the walk has started.
func _finish_the_draws() -> void:
	if _plan == null or _order.is_empty():
		if _plan != null:
			faults.append("seed %d day %d: no unit drew at the walk's start" % [_seed, _day])
		return
	_take_the_draw(_order.back())
	var units := _plan.unit_draw().units()
	var all := _plan.locations().all()
	var written: Array[String] = []
	for unit in units.all():
		if not _drawn.has(unit.name()):
			faults.append("seed %d day %d: %s did not draw" % [_seed, _day, unit.name()])
			return
		written.append(_file.drawn_unit(unit, units, all, _drawn[unit.name()][0], _drawn[unit.name()][1]))
	# The walk's plans are dawn's and then each unit's in the order drawn, which is what the garbage was handed.
	var walk := _simulation.events().plans()
	var expected := _plans_of_the_walk()
	if walk.size() < expected.size() or walk.slice(0, expected.size()) != expected:
		faults.append("seed %d day %d: the walk's plans are not dawn's and then the units'" % [_seed, _day])
	var order: Array[int] = []
	var every := units.all()
	for unit in _order:
		order.append(every.find(unit))
	_record("draws", _file.draws(written, order, _shut_by_dawn, _simulation.events()._walk_events.reach().shut().keys()))


## Dawn's plans and then what each unit drew, in the order the units drew.
func _plans_of_the_walk() -> Array[EventPlan]:
	var found: Array[EventPlan] = _dawn_plans.duplicate()
	for unit in _order:
		found.append_array(unit.drawn())
	return found


## A row is put down after dawn: the garbage is written as it was put out, and then makes way, as the builder has it.
func _on_a_row_put_down(plan: EventPlan) -> void:
	if _city._sacks != null:
		_record_the_dressing()
	_city.make_way_for(plan)


## Writes what lies on the city, once a day. The ground it keeps off and the walk's plans make the same sacks again, or
## the recording stops.
func _record_the_dressing() -> void:
	if _dressed or _plan == null:
		return
	_dressed = true
	var fronts := _city.fronts()
	var kept_free: Array[Rect2] = fronts.doorways() + _city._ground_shut_off
	var kept_open: Array[Rect2] = []
	if _day >= GarbageSacks.LARGE_DAY:
		kept_open = fronts.sheet_ground()
	var sacks := _city._garbage.keys()
	var map := _city.map()
	var again := GarbageSacks.new(map, _day, TakenGround.new(map, _plans_of_the_walk(), kept_free, kept_open))
	var made: Array = []
	for placed in again.put_out(_city._garbage_sites()):
		made.append([placed.picture(), placed.at()])
	var stood: Array = []
	for placed: GarbageSacks.Placed in sacks:
		stood.append([placed.picture(), placed.at()])
	if made != stood:
		faults.append("seed %d day %d: the sacks do not follow from the plans and the ground kept" % [_seed, _day])
	var tags_standing: int = _simulation.poster_walls()._graffiti.standing()
	_record("dressing", _file.dressing(kept_free, kept_open, sacks, _city._decals._placed, tags_standing))
	_count("sacks and heaps", sacks.size())


# ------------------------------------------------------------------- the day's end ---

## Completes the steps on offer as her touch does, until the one on offer is another.
func _touch_the_steps_on_offer() -> void:
	while _resistance.current_step() != null:
		var offered: int = _resistance.current_step().index
		var contact := _resistance.contact()
		if contact == null:
			return
		contact.complete_now()
		_count("steps touched")
		if _resistance.current_step() == null or _resistance.current_step().index == offered:
			return


## Settles her as a day won does: on the calm ground of the nearest calm area to home that she has not used this act
## and that today's routes have not shut, and the baby falls asleep there.
func _settle() -> void:
	var map := _city.map()
	var used := _run.calendar().settled_this_act()
	var home := map.home_world_position()
	var best := Vector2.INF
	for block: Vector2i in map.calm_blocks_now():
		var anchor := map.anchor_of(block)
		if used.has(anchor) or map.shut_calm().has(anchor) or anchor == map.fenced_park_block():
			continue
		var spot := CalmSpot.of(map, block)
		if spot != Vector2.INF and spot.distance_to(home) < best.distance_to(home):
			best = spot
	if best != Vector2.INF:
		_player.global_position = best
	_baby.force_sleep()


# ------------------------------------------------------------------------ writing ---

func _record(result: String, fields: Array[String]) -> void:
	if _writes:
		_store("%s-%d-%d.json" % [result, _seed, _day], _file.file(result, _seed, _day, fields))


func _store(file_name: String, text: String) -> void:
	var file := FileAccess.open(_folder.path_join(file_name), FileAccess.WRITE)
	if file == null:
		faults.append("%s: %s" % [file_name, error_string(FileAccess.get_open_error())])
		return
	file.store_string(text)
	file.close()


func _count(what: String, more := 1) -> void:
	if _writes:
		came[what] = int(came.get(what, 0)) + more
