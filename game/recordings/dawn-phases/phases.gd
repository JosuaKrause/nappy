extends "res://game/recordings/dawn/played_run.gd"
## **What each phase of a dawn asks, is answered and leaves behind, in the dawns of one run.** The run is the dawn
## recorder's, whose files hold what the dawn is given; this runs the game's own phases one by one, with a dawn, judges
## and grounds that say what they are asked in the place of the game's.
## `game/crates/dawn-phases/src/order/tests/` reads the lines and answers our phases with them.
##
## One file is one dawn, `phases-<seed>-<day>.jsonl`, each line a list whose first word says what it is. A tile is a list of
## two, a place in the world the bits of its two numbers, a set of tiles how many in a row have which number, line by line
## over the whole map:
##
## - `phase`: a phase begins; `end`: it is over, with how many plans the day has placed, those it added, and each place whose
##   holder changed: the number of its plan, `"wall"` for a body of the region wall, `"empty"` for drawn with nothing on it;
## - `rules`: the settings of the day's rules, once; `quiet`: ground they keep quiet from here on;
## - `own`: the ground of a row, for a role or for all (-1); `judge`: how a phase's judge of places is set;
## - `offer`: a row at a place, on these tiles or on all, among so many plans, and the plan it got;
## - `stands`: whether a scar or a spoiler keeps off the routes, and whether it keeps her lines too;
## - `park`: the tiles of a park for a row, each with the first of the lists that has it, `-` for none;
## - `unbuilt`: a tile a roadblock cannot be built on; `room`: one that was built there, among so many, whether it has room
##   and the role it takes; `covers`: the tiles her paths reach near one; `note`: a line of the dawn's account.
## - `recipe`, after the last phase: a row a scene names on a tile, whether the row's ground has the tile, whether the
##   ground of its role has it, whether it is a front short of road, what the old game answered and the role it gave.

const Listening := preload("listening.gd")

var _own_folder := ""
var _scripts := ""
var _made: Dictionary[String, GDScript] = {}
var _asked_days: Array[int] = []
var _out: FileAccess
var _lines: DawnFile
var _dawn: Listening.Dawn
var _held: Array = []
var _placed_before := 0
var _phase := ""
var _said := {}


## `scripts` is the folder the changed classes are put down in.
func open_phases(tree: SceneTree, folder: String, scripts: String, seed_value: int, asked: Dictionary, days: Array[int], policy: String) -> void:
	_own_folder = folder
	_scripts = scripts
	_asked_days = days
	open(tree, folder, seed_value, asked, [-1] as Array[int], policy)
	if not faults.is_empty():
		return
	var events := _simulation.events()
	var planner: DayPlanner = _our_planner().new(events.world)
	planner.set("on_start", _on_planning_starts)
	planner.set("on_planned", _on_planned)
	planner.set("dawn_of", _dawn_of)
	planner.set("build", _build)
	events._planner = planner


## The class in `text`, put down as a file beside the answers and loaded from there.
func _loaded(name: String, text: String) -> GDScript:
	var path := _scripts.path_join(name)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var made: GDScript = load(path)
	if made == null or not made.can_instantiate():
		faults.append("%s does not stand by itself" % name)
	return made


## The dawn phase in the file `name` with `was` in its text, which has to be there once, changed so that it asks our own
## `made_of` for what it would make: the game's text is read and not copied.
func _asks_us(name: String, was: String, now: String, made_of: Callable) -> DawnPhase:
	if _made.has(name):
		return _made[name].new()
	var path := "res://src/events/model/dawn_phases/" + name
	var text := FileAccess.get_file_as_string(path)
	var kept: Array[String] = []
	for line in text.split("\n"):
		if not line.begins_with("class_name ") and not line.begins_with("extends "):
			kept.append(line)
	if text.count(was) != 1:
		faults.append("%s does not have %s once" % [name, was])
	var changed := "\n".join(kept).replace(was, now)
	var made := _loaded("%d-%s" % [_seed, name], "extends DawnPhase\nstatic var made_of := Callable()\n%s" % changed)
	made.set("made_of", made_of)
	_made[name] = made
	return made.new()


## The game's planner with our dawn made and run.
func _our_planner() -> GDScript:
	var path := "res://src/events/simulation/day_planner.gd"
	var text := FileAccess.get_file_as_string(path)
	var from := text.find("\nfunc _plan_a_day(")
	var end := text.find("\n## ", from)
	var body := text.substr(from, end - from)
	var makes := "var dawn := DawnContext.new("
	var builds := "EventScheduler.build_day(dawn)"
	if from < 0 or end < 0 or body.count(makes) != 1 or body.count(builds) != 1:
		faults.append("the day planner makes its dawn in another way than phases.gd knows")
	return _loaded("%d-day_planner.gd" % _seed, "extends DayPlanner\nvar on_start := Callable()\nvar on_planned := Callable()\nvar dawn_of := Callable()\nvar build := Callable()\n" \
			+ "\nfunc plan(spec: DaySpec, rng: RandomNumberGenerator, consumed: Array[String]) -> Plan:\n" \
			+ "\ton_start.call()\n\tvar made := super(spec, rng, consumed)\n\ton_planned.call(made, rng.seed)\n\treturn made\n" \
			+ body.replace(makes, "var dawn: DawnContext = dawn_of.call(").replace(builds, "build.call(dawn)") + "\n")


## The game's phases in their order, each with its class's name, those that make a judge or a ground of their own with ours.
func _phases() -> Dictionary[String, DawnPhase]:
	var phases: Dictionary[String, DawnPhase] = {}
	for phase in EventScheduler._phases():
		var script: Script = phase.get_script()
		phases[String(script.get_global_name())] = phase
	var ruled := ["RuledLocationGround.new(", "RuledRoadblockGround.new(", "ParkGroundRule.new("]
	phases["DawnRoadblocks"] = _asks_us("dawn_roadblocks.gd", "judged := " + ruled[1],
			"judged: RuledRoadblockGround = made_of.call(", _roadblocks_of)
	phases["DawnTutorial"] = _asks_us("dawn_tutorial.gd", "judged := " + ruled[0],
			"judged: RuledLocationGround = made_of.call(", _places_of)
	phases["DawnScripted"] = _asks_us("dawn_scripted.gd", "phase_ground := " + ruled[0],
			"phase_ground: RuledLocationGround = made_of.call(", _places_of)
	phases["DawnSpoilers"] = _asks_us("dawn_spoilers.gd", "park_ground := " + ruled[2],
			"park_ground: ParkGroundRule = made_of.call(", _park_ground_of)
	phases["DawnRoadblockCount"] = _asks_us("dawn_roadblock_count.gd", "in RuledRoadblockGround.close_by(",
			"in made_of.call(", _close_by)
	return phases


## Overrides the recorder's: the dawn recorder's files are there already.
func _store(_file_name: String, _text: String) -> void:
	pass


func play(day: int) -> void:
	_out = null
	if _asked_days.has(day):
		_out = FileAccess.open(_own_folder.path_join("phases-%d-%d.jsonl" % [_seed, day]), FileAccess.WRITE)
		_lines = DawnFile.new(_rows)
	await super(day)
	if _out != null:
		_out.close()
	print("[phases] seed %d day %d" % [_seed, day])


## The changed phases hold what makes their judges, and are let go with it.
func close() -> void:
	for name in _made:
		_made[name].set("made_of", Callable())
	_made.clear()
	_dawn = null
	await super()


func _line(text: String) -> void:
	_out.store_string(text + "\n")


# --------------------------------------------------------------------- the dawn ---

func _dawn_of(rows: EventCatalogue, spec: DaySpec, day_seed: int, map: CityMap, walk: RouteSource, calm: CalmAreas,
		builder: PlanBuilder, _ground_of: Callable) -> DawnContext:
	if _out == null:
		return DawnContext.new(rows, spec, day_seed, map, walk, calm, builder, _ground_of)
	var ground_of := func(of: CityMap, corridor: Corridor, from_the_door: bool) -> RowGround:
		var made := Listening.Ground.new(of, corridor, from_the_door, RowGround.Weights.of(EventScheduler.EVENT_PRECINCT_WEIGHT,
				EventScheduler.EVENT_CORRIDOR_WEIGHT, EventScheduler.EVENT_WALL_RIM_WEIGHT, EventScheduler.EVENT_WALL_GAP_WEIGHT,
				EventScheduler.WALL_DEEP_WEIGHT), EventScheduler._is_a_wall_by_cost)
		made.on_offers = _on_offers
		return made
	var unbuilt := func(tile: Vector2i) -> void:
		if _phase == "DawnRoadblocks":
			_line("[\"unbuilt\",%s]" % _lines._cell(tile))
	var dawn := Listening.Dawn.new(rows, spec, day_seed, map, walk, calm, Listening.Builder.over(builder, unbuilt), ground_of)
	dawn.on_rules = _on_rules
	dawn.on_stands = _on_stands
	dawn.on_note = func(kind: String, text: String) -> void: _line("[\"note\",%s,%s]" % [_lines._text(kind), _lines._text(text)])
	return dawn


func _build(context: DawnContext) -> void:
	if _out == null:
		EventScheduler.build_day(context)
		return
	_dawn = context
	_said = {}
	_placed_before = 0
	_held = []
	for location in context.locations().all():
		_held.append(_holder(location))
	var phases := _phases()
	for name in phases:
		_phase = name
		_line("[\"phase\",\"%s\"]" % _phase)
		phases[name].run(context)
		_end_of_phase()
	_phase = ""
	_recipes(context)


## The rows a scene recipe is asked to stand, a wall's and a friction's among them.
const RECIPE_ROWS := ["charging_dog", "leaf_blower", "market_stall", "military_convoy"]
## How many tiles of a route, and how many of all the row's ground, one row is asked on.
const RECIPE_TILES := 6


## Asks a scene's row where it names a tile, once the dawn is done: on tiles of its ground that a route runs along, which a
## wall's role refuses, and on others. Each line says what our stand-ins answer and what the old game answered.
func _recipes(context: DawnContext) -> void:
	var day := context.day()
	var map := context.map()
	var ground := context.ground()
	var calm := context.calm()
	var standing := context.events().standing()
	var corridor := context.corridor()
	for id: String in RECIPE_ROWS:
		var def := context.rows().by_id(id)
		var on_day := def.for_day(day)
		var all := ground.tiles_for(on_day)
		var routes: Array[Vector2i] = []
		for tile: Vector2i in all:
			if corridor != null and corridor.carries_a_route(tile):
				routes.append(tile)
		var tiles: Array[Vector2i] = []
		# A row the day does not place on the map is refused before any tile is looked at: one asking holds that.
		if not def.available_on(day) or def.spawn_mode_on(day) != EventDef.SpawnMode.MAP:
			routes = [] as Array[Vector2i]
			all = all.slice(0, 1)
		for list: Array[Vector2i] in [routes, all]:
			var step := maxi(1, int(list.size() / float(RECIPE_TILES)))
			for at in range(0, list.size(), step):
				if not list[at] in tiles:
					tiles.append(list[at])
		for tile in tiles:
			var why: Array[String] = []
			var already: Array[EventPlan] = []
			var plan := EventScheduler.recipe_placement(def, day, map, context.builder(), map.tile_to_world(tile), 1, already,
					corridor, ground, context.doors(), calm, standing, context.locations(), why,
					not context.spec().seals_off_the_main_road())
			var role := EventScheduler.role_for(on_day, day)
			_line("[\"recipe\",%s,%s,%s,%s,%s,%s,%d]" % [_lines._text(id), _lines._cell(tile),
					_lines._yes(ground.offers_for(on_day).has(tile)), _lines._yes(ground.offers_for_role_at(on_day, role, tile)),
					_lines._yes(tile in ground.fronts_short_of_road(on_day)),
					_lines._text("stands" if plan else "; ".join(why)), -1 if plan == null else int(plan.role())])


func _holder(location: Location) -> String:
	if location._plan == null:
		return "\"empty\"" if location.is_drawn() else "null"
	if location._plan.is_in_the_wall():
		return "\"wall\""
	return str(_dawn.events().placements().find(location._plan))


func _end_of_phase() -> void:
	var plans := _dawn.events().placements()
	var added: Array[String] = []
	for plan: EventPlan in plans.slice(_placed_before):
		added.append(_lines._placement(plan, _streets.region_plan().gate_states(), _day))
	_placed_before = plans.size()
	var changed: Array[String] = []
	var all := _dawn.locations().all()
	for at in all.size():
		var holder := _holder(all[at])
		if holder != _held[at]:
			_held[at] = holder
			changed.append("[%d,%s]" % [at, holder])
	_line("[\"end\",%d,[%s],[%s]]" % [plans.size(), ",".join(added), ",".join(changed)])


func _on_rules(dawn: Listening.Dawn, rules: Listening.Rules) -> void:
	rules.on_room = _on_room
	rules.on_quiet = func(ground: Array[Rect2]) -> void: _line("[\"quiet\",%s]" % _lines._list(ground, _lines._area))
	var spec := dawn.spec()
	_line("[\"rules\",%s,%s,%s,%s]" % [_lines._list(dawn._leave_alone(), _lines._area), _lines._yes(spec.notices_one_at_a_time()),
		_lines._yes(spec.keeps_her_walk_open()), _lines._yes(not spec.seals_off_the_main_road())])


# -------------------------------------------------------------------- questions ---

func _roadblocks_of(def: EventDef, day: int, map: CityMap, builder: PlanBuilder, events: DayEvents, ground: RowGround,
		corridor: Corridor, rules: StreetInvalidation, start: Vector2) -> RuledRoadblockGround:
	var made := Listening.Roadblocks.new(def, day, map, builder, events, ground, corridor, rules, start)
	made.on_covers = func(plan: EventPlan, among: int, found: Array[Vector2i]) -> void: _say_covers(plan, among, found)
	return made


func _close_by(map: CityMap, shut: Dictionary, plan: EventPlan) -> Dictionary:
	var found := RuledRoadblockGround.close_by(map, shut, plan)
	_say_covers(plan, _dawn.events().placements().size(), found.keys())
	return found


func _say_covers(plan: EventPlan, among: int, found: Array) -> void:
	var tiles := {}
	for tile: Vector2i in found:
		tiles[tile] = 1
	_line("[\"covers\",%s,%d,%s]" % [_lines._cell(_map.world_to_tile(plan.placed_at())), among, _runs(tiles)])


func _on_room(candidate: EventPlan, tile: Vector2i, among: int, left: float) -> void:
	if _phase == "DawnRoadblocks":
		_line("[\"room\",%s,%d,%s,%d,%s,%s,%s]" % [_lines._cell(tile), among, _lines._yes(left == INF), candidate.role(),
			_lines._place(candidate.placed_at()), _lines._list(Array(candidate.walks()), _lines._place), _lines._place(candidate.faces())])


func _places_of(day: int, base: int, map: CityMap, standing: Array[EventPlan], corridor: Corridor, fit: LocationFit,
		rules: StreetInvalidation, ground: RowGround, roomiest := true, keeps_routes := false) -> RuledLocationGround:
	var made := Listening.Places.new(day, base, map, standing, corridor, fit, rules, ground, roomiest, keeps_routes)
	_line("[\"judge\",%s,%s,%s]" % ["null" if fit._start == Vector2.INF else _lines._place(fit._start), _lines._yes(roomiest),
		_lines._yes(keeps_routes)])
	made.on_offer = func(def: EventDef, location: Location, tiles: Array[Vector2i], among: int, plan: EventPlan) -> void:
		_line("[\"offer\",\"%s\",%d,%s,%d,%s]" % [def.id(), _dawn.locations().all().find(location), _lines._list(tiles, _lines._cell),
			among, "null" if plan == null else _lines._placement(plan, _streets.region_plan().gate_states(), _day)])
	return made


func _on_offers(def: EventDef, role: int, offers: Dictionary) -> void:
	if not _phase in ["DawnRoadblocks", "DawnTutorial", "DawnScripted"]:
		return
	var question := [def.id(), role]
	if _said.has(question):
		return
	_said[question] = true
	_line("[\"own\",\"%s\",%d,%s]" % [def.id(), role, _runs(offers)])


func _on_stands(plan: EventPlan, is_off: bool, keeps: bool) -> void:
	_line("[\"stands\",\"%s\",%s,%d,%s,%s]" % [plan.row_id(), _lines._place(plan.placed_at()), _dawn.events().placements().size(),
		_lines._yes(is_off), _lines._yes(keeps)])


func _park_ground_of(map: CityMap) -> ParkGroundRule:
	var made := Listening.ParkGround.new(map)
	made.on_lists = _on_lists
	return made


func _on_lists(row: EventDef, tiles: Array[Vector2i], lists: Array[Array]) -> void:
	var first := {}
	for at in range(lists.size() - 1, -1, -1):
		for tile: Vector2i in lists[at]:
			first[tile] = at
	var words := ""
	for tile in tiles:
		words += str(first[tile]) if first.has(tile) else "-"
	_line("[\"park\",\"%s\",%d,%s,\"%s\"]" % [row.id(), lists.size(), _runs(_numbered(tiles)), words])


## The tiles, each with its place in the order, from 1.
func _numbered(tiles: Array[Vector2i]) -> Dictionary:
	var found := {}
	for tile in tiles:
		found[tile] = found.size() + 1
	return found


## The numbers of the map's tiles, line by line, as how many in a row have which: 0 for a tile that has none.
func _runs(numbers: Dictionary) -> String:
	var size := _map.size_in_tiles()
	var tiles := numbers.keys()
	tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y * size.x + a.x < b.y * size.x + b.x)
	var runs: Array[int] = []
	var next := 0
	for tile: Vector2i in tiles:
		var at := tile.y * size.x + tile.x
		var number := int(str(numbers[tile]))
		if at > next:
			runs.append_array([at - next, 0] as Array[int])
		if at == next and not runs.is_empty() and runs[-1] == number:
			runs[-2] += 1
		else:
			runs.append_array([1, number] as Array[int])
		next = at + 1
	return str(runs).replace(" ", "")
