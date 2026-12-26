extends RefCounted
## **One run of a seed, taken through its days as `main` takes it, writing what each dawn makes.** The city, the
## resistance, the day's clock, her and the baby are made as `main` makes them, each day is started by the real
## `DayDirector` and ended as a day won, so the next dawn is made from what the run has done: the steps she touched,
## the calm ground she settled on, the one-shots it spent and the marks its events left.
##
## Each result is written where the next one reads it, not at the end of the day. Four stand-ins of the game's own
## classes are what look in, each doing what its class does and saying that it was asked: the tutorial's walks (asked
## once the ground is repainted), the day's streets (told the routes, the region, the fires and the closures, and asked
## for the fire streets before and after the seals) and the day planner (which answers the day's plan).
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
		on_planned.call(made)
		return made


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
	var refused := _file.refusal(_map)
	if refused != "":
		faults.append("seed %d: %s" % [_seed, refused])
		return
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


## Takes the run through day `day`: starts it as the game starts one, touches what the policy has her touch, settles
## her on calm ground, ends the day as won and lets one frame pass, which frees what was let go.
func play(day: int) -> void:
	_day = day
	_writes = _write_days.is_empty() or _write_days.has(day)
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
	return _rows.fault() if _rows != null else []


# ------------------------------------------------------------------- what looks in ---

func _on_ground_repainted() -> void:
	_record("today-painted", _file.today(_city.map()))


func _on_streets_begun() -> void:
	var walk := _streets.tutorial_route()
	if walk != null:
		_record("lesson-walk", _file.lesson_walk(walk))
		_count("lesson walks")
	_record("routes", _file.routes(_streets.route_tree()))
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


func _on_fire_streets_asked() -> void:
	if not _planning:
		return
	_fire_asks += 1
	if _fire_asks == 1:
		_record("today-closed", _file.today(_city.map()))
	elif _fire_asks == 2:
		_record("today-sealed", _file.today(_city.map()))


func _on_planned(plan: DayPlanner.Plan) -> void:
	_planning = false
	if _fire_asks != 2:
		faults.append("seed %d day %d: the planner asked for the fire streets %d times, not twice"
				% [_seed, _day, _fire_asks])
	_record("day-plan", _file.day_plan(plan, _streets.region_plan(), _day))
	for placed in plan.placements():
		if placed._is_a_seal:
			_count("seal %s" % placed.row_id())
		if placed.row_id() == "burning_building":
			_count("a burning building")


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


func _count(what: String) -> void:
	if _writes:
		came[what] = int(came.get(what, 0)) + 1
