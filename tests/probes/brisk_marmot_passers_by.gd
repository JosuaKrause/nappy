extends RefCounted
## Measurement probe for the design brisk-marmot's take, against its section 11.2 bar: **with the real van sent down
## her lane in a real city with its real crowd, how often it stops, how often a stop ends in a take, where it stops,
## and the same for the van that comes for her.** Not a suite: it prints numbers rather than asserting, so it lives
## under `tests/probes/` and runs only by name:
##
##     tools/test.sh probes/brisk_marmot_passers_by.gd      (prints PASSERS_BY lines)
##
## **What it does.** In a city of each of `CITY_SEEDS`, built with its simulation as the game builds it (so the
## crowd is wired to the events through `PassersBy`), for each of `DAYS` and for `SPOTS` sidewalk tiles beside a
## carriageway, the crowd is warmed up round her, the real `EventDirector` is owed the unmarked van and gives its
## leg down her lane as it does in a walk, and the van is made as the manager makes it and driven down the leg with
## her walking toward it at `Tuning.WALK_SPEED`, in a camera view of `Tuning.VIEW_HALF_EXTENT` round her, with
## the manager's own tick (the events' step, the officers let out) and the crowd's, for `DRIVEN` seconds. The same
## is done for the van that comes for her (`EventCatalogue.heated()` at `HUNT_PROGRESS`).
##
## **The "somebody in reach" count is read before the van's step on each tick, and as nobody on the ticks before
## the manager has handed the van its man** (a van not yet handed one answers true, since nobody is owed a take there).
##
## Per day and kind it prints the passes (vans sent), the share that stopped, the share of stops that ended with a
## passer-by held and the share that ended with nobody, the stops ahead of her and past her, and the nearest a stop
## was to her.

const MapCache := preload("res://tests/city_map_cache.gd")
const Director := preload("res://tests/test_event_director.gd")
const CITY_SEEDS: Array[int] = [4242, 1, 77]
const DAYS: Array[int] = [8, 10, 12, 14]
const SPOTS := 14
const STEP := 1.0 / 30.0
const WARM_TICKS := 240
const DRIVEN := 22.0
## Seconds more, once the van has stopped, for its man to be let out, run and take (or give up).
const ERRAND := 9.0
## The progress at which a van hunts for her (the rung's first).
const HUNT_PROGRESS := 4
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const RUN_SEED := 2

var _tally := {}
## How the men who took nobody say why, by the reason in their `taken` line.
var _whys := {}

func run(t: TestRunner) -> void:
	for seed_value in CITY_SEEDS:
		var run := RunCity.started_run(RUN_SEED)
		var library := AtlasLibrary.new()
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		var builder := RunCity.new_builder()
		var drawn := DrawnView.on(t)
		builder.use_the_drawn_view(drawn)
		builder.use_the_crowds_screen(ScreenCrowdView.new(t, drawn), CrowdTiming.new())
		RunCity.build(city, run, MapCache.of(seed_value), builder, false, library)
		RunCity.events(city).world.surroundings().tracing_to(RunTrace.new(_note))
		for day in DAYS:
			_a_day(t, city, run, seed_value, day)
		RunCity.crowd(city)._player = null
		RunCity.crowd(city).use_focus(null)
		city.free()
	for key: String in _tally:
		_print(key, _tally[key])
	print("PASSERS_BY the reasons a man took nobody: %s" % JSON.stringify(_whys))
	t.check(not _tally.is_empty(), "the probe ran")

func _note(kind: String, text: String) -> void:
	if kind == "taken":
		var why := text.get_slice(": ", 1) if text.contains("takes nobody") else "somebody"
		_whys[why] = int(_whys.get(why, 0)) + 1

func _a_day(t: TestRunner, city: City, run: RunState, seed_value: int, day: int) -> void:
	var done: Array[int] = []
	for step in ResistanceSteps.all():
		if step.index <= 2 * (day - 6):
			done.append(step.index)
	GivenRun.completed_steps(run, done)
	run.resistance().set_progress(0)
	GivenRun.alley_tiles(run, [])
	GivenRun.scars(run, [])
	run.header().set_day(day)
	var state := run.attempt_spend().block_arcs()
	state.reset()
	state.begin_day(city.map().plans_by_block(), day)
	city.start_day(state, day, _rng(seed_value, day, "closures"))
	RunCity.events(city).start_day(DaySpec.for_day(day), _rng(seed_value, day, "events"), [],
			city.map().doorstep_world_position())
	var player := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	player.add_child(camera)
	t.add_child(player)
	player.set_physics_process(false)
	player.set_process(false)
	player.add_to_group("player")
	player.global_position = city.map().doorstep_world_position()
	RunCity.events(city).use_player(player)
	var spots := _spots(city)
	for i in spots.size():
		for kind: String in ["takes a passer-by", "comes for her"]:
			_a_pass(t, city, player, spots[i], day, kind, {"seed": seed_value, "day": day, "spot": i})
	player.free()

func _a_pass(t: TestRunner, city: City, player: Stroller, spot: Array, day: int, kind: String,
		label: Dictionary) -> void:
	var her_start: Vector2 = spot[0]
	var axis: Vector2 = spot[2]
	var map := city.map()
	var events := RunCity.events(city)
	var crowd := RunCity.crowd(city)
	var key := "day %d, the van that %s" % [day, kind]
	var counts: Dictionary = _tally.get(key, {"sent": 0, "none": 0, "stopped": 0, "took": 0, "nobody": 0,
			"ahead": 0, "past": 0, "nearest": INF,
			"held_n": 0, "held_v": 0, "held_g": 0, "held_t": 0, "held_nvg": 0, "held_nvgt": 0,
			"held_box": 0, "held_line": 0, "held_five": 0, "frames_nvg": 0, "frames_nvgt": 0})
	_tally[key] = counts
	var going := -axis if (int(label.spot) % 2 == 0) else axis
	var director := EventDirector.new(Shipped.rows(), map)
	director.use_way_on(Director.FakeWayOn.new())
	director.force("abduction", 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	director.start_day(day, FakeWalkEvents.new().set_plans(Director._no_plans()), rng,
			DaySpec.DirectorSends.THE_DAYS_ROWS)
	var due := director.due(10.0, her_start, going * Tuning.WALK_SPEED)
	if due.size() < 2:
		counts["none"] += 1
		return
	counts["sent"] += 1
	var def: EventDef = due[0]
	if kind == "comes for her":
		def = Shipped.rows().heated(Shipped.rows().by_id("abduction"), HUNT_PROGRESS)
	var path: PackedVector2Array = due[1]
	var her := her_start
	player.global_position = her
	player.velocity = Vector2.ZERO
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = hash("pass:%s" % JSON.stringify(label))
	crowd.start_day(day, rng2, her)
	crowd.set_gates(city.streets().region_plan().gate_states())
	crowd._player = player
	crowd.use_focus(StrollerFocus.new(player))
	crowd.use_bus(EventBus)
	var before := events.instances().duplicate()
	var view_of := func(at: Vector2) -> void:
		events.visible_view().look(Rect2(at - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0), null)
	view_of.call(her)
	for warm in WARM_TICKS:
		events.step_the_encounters(STEP)
		crowd._physics_process(STEP)
	var van := events.spawn_extra(def, path[0], path)
	if van == null:
		return
	var stopped := false
	var took := false
	var ticks := int(DRIVEN / STEP)
	var tick := 0
	# Which of the stop's conditions held on some frame of this pass, alone and together.
	var held := {"n": false, "v": false, "g": false, "t": false, "nvg": false, "nvgt": false, "box": false,
			"line": false, "five": false}
	while tick < ticks:
		tick += 1
		her += going * Tuning.WALK_SPEED * STEP
		player.global_position = her
		view_of.call(her)
		# What the van's stop would ask on this tick, read before its step.
		if not stopped and is_instance_valid(van) and van.is_waiting():
			var near := van.global_position.distance_to(her) <= def.notice_within()
			var whole: bool = van._would_stand_in_her_view()
			var gap: bool = van._would_let_its_men_out_clear_of_her()
			# True of a van not yet handed its man (nobody is owed a take there), which says nothing about
			# the crowd: read as nobody until the manager has handed it its man.
			var someone: bool = van._its_officer != null and van._has_someone_to_take()
			var investigation: EventInvestigation = van._composed.investigation()
			var noticed: bool = investigation._notices_her()
			var in_box: bool = investigation._stands_in_a_junction()
			held["box"] = held["box"] or (near and whole and gap and not in_box)
			held["five"] = held["five"] or (noticed and not in_box and whole and gap and someone)
			held["line"] = held["line"] or (noticed and not in_box and whole and gap)
			held["n"] = held["n"] or near
			held["v"] = held["v"] or whole
			held["g"] = held["g"] or gap
			held["t"] = held["t"] or someone
			held["nvg"] = held["nvg"] or (near and whole and gap)
			held["nvgt"] = held["nvgt"] or (near and whole and gap and someone)
			counts["frames_nvg"] += 1 if (near and whole and gap) else 0
			counts["frames_nvgt"] += 1 if (near and whole and gap and someone) else 0
		events.step_the_encounters(STEP)
		crowd._physics_process(STEP)
		if not stopped and is_instance_valid(van) and not van.is_waiting():
			stopped = true
			ticks = tick + int(ERRAND / STEP)
			counts["stopped"] += 1
			var passed := (van.global_position - her).dot((path[path.size() - 1] - path[0]).normalized()) > 0.0
			counts["past" if passed else "ahead"] += 1
			counts["nearest"] = minf(counts["nearest"], van.global_position.distance_to(her))
		for item: EventInstance in events.instances():
			if is_instance_valid(item) and item.is_holding_someone():
				took = true
		if took:
			break
	for flag: String in held:
		counts["held_" + flag] += 1 if held[flag] else 0
	if stopped:
		counts["took" if took else "nobody"] += 1
	for item: Variant in events.instances().duplicate():
		if not before.has(item) and is_instance_valid(item):
			events.retire(item as EventInstance)
	events._streaming.retire_finished()

func _print(key: String, c: Dictionary) -> void:
	var stopped := maxf(float(c["stopped"]), 1.0)
	var sent := maxf(float(c["sent"]), 1.0)
	print("PASSERS_BY %s: %d vans sent (%d places with none); %d stopped (%.0f%%): %d ahead of her, %d past her, nearest %.0fpx; of the stops %d ended with somebody held (%.0f%%) and %d with nobody (%.0f%%)"
			% [key, c["sent"], c["none"], c["stopped"], 100.0 * c["stopped"] / sent, c["ahead"], c["past"],
			c["nearest"], c["took"], 100.0 * c["took"] / stopped, c["nobody"], 100.0 * c["nobody"] / stopped])
	print("PASSERS_BY_CONDITIONS %s: of %d passes the condition held on some frame: within notice %d, whole in view %d, least gap %d, somebody in reach %d; together (same frame): notice+view+gap %d (%d frames), and with somebody in reach %d (%d frames)"
			% [key, c["sent"], c["held_n"], c["held_v"], c["held_g"], c["held_t"], c["held_nvg"],
			c["frames_nvg"], c["held_nvgt"], c["frames_nvgt"]])
	print("PASSERS_BY_CONDITIONS %s: of %d passes, on some frame: notice+view+gap and no junction box %d; with a clear line (all but somebody in reach) %d; all five (the stop's whole test) %d"
			% [key, c["sent"], c["held_box"], c["held_line"], c["held_five"]])

func _spots(city: City) -> Array[Array]:
	var map := city.map()
	var found: Array[Array] = []
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			var tile := Vector2i(x, y)
			if map.tile_at(tile) != GameEnums.TileType.SIDEWALK or not map.is_walkable(tile) \
					or map.is_on_home_block(tile):
				continue
			for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if map.tile_at(tile + way) != GameEnums.TileType.ROAD:
					continue
				var axis := Vector2(absf(float(way.y)), absf(float(way.x)))
				var clear := true
				for k in range(-1, 6):
					var step := Vector2i(roundi(axis.x) * k, roundi(axis.y) * k)
					if map.tile_at(tile + way + step) != GameEnums.TileType.ROAD \
							or map.tile_at(tile + step) != GameEnums.TileType.SIDEWALK:
						clear = false
						break
				if clear:
					found.append([map.tile_to_world(tile), -Vector2(way), axis, map.tile_to_world(tile + way)])
				break
	var spots: Array[Array] = []
	if found.is_empty():
		return spots
	for i in SPOTS:
		spots.append(found[(i * found.size()) / SPOTS + found.size() / (SPOTS * 2)])
	return spots

func _rng(seed_value: int, day: int, stream: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d:%s" % [seed_value, day, stream])
	return rng
