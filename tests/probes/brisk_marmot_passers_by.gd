extends RefCounted
## Measurement probe for the design brisk-marmot's take, against its bars: **with the real van sent down her lane in a
## real city with its real crowd, how often it stops, where, how its man's errand ends and what it costs her, for the
## van that takes a passer-by and for the van that comes for her on the same passes.** Not a suite: it prints numbers
## rather than asserting, so it lives under tests/probes/ and runs only by name:
##
##     tools/test.sh probes/brisk_marmot_passers_by.gd      (prints PASSERS_BY, FIGURE and BAR lines)
##     PROBE_ONLY=4242/8/2,77/8/8 tools/test.sh probes/brisk_marmot_passers_by.gd      (only those passes)
##
## **What it does.** In a city of each of CITY_SEEDS, built with its simulation as the game builds it (so the crowd is
## wired to the events through PassersBy), for each of DAYS and for SPOTS sidewalk tiles beside a carriageway, the
## crowd is warmed up round her, the real EventDirector is owed the unmarked van and gives its leg down her lane as it
## does in a walk, and the van is made as the manager makes it and driven down the leg with her walking toward it at
## Tuning.WALK_SPEED, in a camera view of Tuning.VIEW_HALF_EXTENT round her, with the manager's own tick (the events'
## step, the officers let out) and the crowd's, for DRIVEN seconds, and ERRAND seconds more once it has stopped. Each
## pass is run three times on the same crowd: the van that comes for her ("the other kind"), the van that takes a
## passer-by with her walking on, and the same van with her standing still from the tick it stops ("watching").
##
## **The "somebody in reach" count is read before the van's step on each tick, and as nobody on the ticks before the
## manager has handed the van its man** (a van not yet handed one answers true, since nobody is owed a take there).
## **A pass is a pass in her line**: the nth sidewalk place of a city on a day, the van sent once down her lane.
##
## Printed: the PASSERS_BY lines per day and kind (passes, stops, ahead and past, how the stops ended, the stop's
## conditions); then the FIGURE lines, one per figure of the design's section 9 in its order, for each day and in
## total; then the BAR lines, one per bar of its section 7, each with its bar, its measure and whether it holds, a
## bar that fails is reported and nothing is tuned.
##
## **What its tests are** (rough, as the design says): "a moving car's body over the held passer-by's drawn place" is a
## car faster than CAR_STANDS_BELOW whose middle is within 18px along its lane and 12px across it of the place 12px
## behind the man; "a car stands for him" is a car slower than CAR_STANDS_BELOW with an event figure before it in its
## lane (CarStrategy.road_before_a_figure()), the man nearer it than the van and within CAR_NEAR_HIM of it; "whole in
## her view at the grab" is the walker's own answer, its whole picture inside her view, for the walker he ran at on the
## tick before.

const MapCache := preload("res://tests/city_map_cache.gd")
const Director := preload("res://tests/test_event_director.gd")
const CITY_SEEDS: Array[int] = [4242, 1, 77]
const DAYS: Array[int] = [8, 10, 12, 14]
const SPOTS := 14
const STEP := 1.0 / 30.0
const WARM_TICKS := 240
const DRIVEN := 22.0
## Seconds more, once the van has stopped, for its man to be let out, run, take (or give up) and walk back.
const ERRAND := 40.0
## Ticks the pass runs on after the van starts leaving.
const LEAVING_TICKS := 20
## The progress at which a van hunts for her (the rung's first).
const HUNT_PROGRESS := 4
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const RUN_SEED := 2
## A car slower than this stands, in px/s, and one faster moves.
const CAR_STANDS_BELOW := 5.0
## How near the man a car that stands for him is, in px.
const CAR_NEAR_HIM := 150.0
## How near him a crowd car is looked at, in px.
const CARS_WITHIN := 260.0
## The design's ceiling for a watched take, in points of the excitement meter.
const WATCHED_CEILING := 25.0

## One pass of one kind: everything the figures read, filled as the pass runs.
class Pass extends RefCounted:
	var key := ""
	var day := 0
	var sent := false
	var stop_tick := -1
	var ahead := false
	var van_distance := 0.0
	var took := false
	var why := ""
	var trace := ""
	## Seconds the van stands, from its stop to its leaving.
	var stands := 0.0
	var door_to_nearest := INF
	var chosen_distance := INF
	var chosen_tile := -1
	var take_tile := -1
	var run_seconds := 0.0
	## Where the grab was, where she was, and the view's nearest edge from the grab (negative: outside it).
	var take_at := Vector2.INF
	var her_at := Vector2.INF
	var edge_from_the_take := 0.0
	var let_go := false
	var whole_in_view := false
	var nearest_to_her := INF
	## What his own source lands on her from the stop to the grab, points, awake.
	var source := 0.0
	var road_seconds := 0.0
	var far_side := false
	var box_seconds := 0.0
	var cars_for_him := 0
	var cars_for_him_longest := 0.0
	var cars_for_him_in_a_box := 0
	var cars_for_him_in_a_box_longest := 0.0
	var cars_behind_the_van := 0
	var cars_behind_the_van_longest := 0.0
	var car_over_the_held := false

var _tally := {}
## Every pass of every kind, by "kind seed/day/spot".
var _passes: Dictionary = {}
## The pass keys in the order they were run.
var _keys: Array[String] = []
var _last_why := ""
var _last_trace := ""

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
	_report()
	t.check(not _tally.is_empty(), "the probe ran")

func _note(kind: String, text: String) -> void:
	if kind == "taken":
		_last_why = text.get_slice(": ", 1) if text.contains("takes nobody") else "somebody"
		_last_trace = text

## The passes to run, "seed/day/spot" words in the environment's PROBE_ONLY, or all of them when it is empty.
var _only: PackedStringArray = OS.get_environment("PROBE_ONLY").split(",", false)

func _wants(label: Dictionary) -> bool:
	return _only.is_empty() or _only.has("%d/%d/%d" % [int(label.seed), int(label.day), int(label.spot)])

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
		for kind: String in ["comes for her", "takes a passer-by", "watching"]:
			var label := {"seed": seed_value, "day": day, "spot": i}
			if _wants(label):
				_a_pass(t, city, player, spots[i], day, kind, label)
	player.free()

func _a_pass(t: TestRunner, city: City, player: Stroller, spot: Array, day: int, kind: String,
		label: Dictionary) -> void:
	var her_start: Vector2 = spot[0]
	var axis: Vector2 = spot[2]
	var map := city.map()
	var events := RunCity.events(city)
	var crowd := RunCity.crowd(city)
	var watching := kind == "watching"
	var taker := kind != "comes for her"
	var key := "day %d, the van that %s" % [day, "takes a passer-by" if taker else kind]
	var counts: Dictionary = _tally.get(key, {"sent": 0, "none": 0, "stopped": 0, "took": 0, "nobody": 0,
			"ahead": 0, "past": 0, "nearest": INF,
			"held_n": 0, "held_v": 0, "held_g": 0, "held_t": 0, "held_nvg": 0, "held_nvgt": 0,
			"held_box": 0, "held_line": 0, "held_five": 0, "frames_nvg": 0, "frames_nvgt": 0})
	if not watching:
		_tally[key] = counts
	var result := Pass.new()
	result.day = day
	result.key = "%d/%d/%d" % [int(label.seed), day, int(label.spot)]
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
		if not watching:
			counts["none"] += 1
		_store(kind, result)
		return
	if not watching:
		counts["sent"] += 1
	result.sent = true
	var def: EventDef = due[0]
	if not taker:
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
		_store(kind, result)
		return
	_last_why = ""
	_last_trace = ""
	var stopped := false
	var took := false
	var ticks := int(DRIVEN / STEP)
	var tick := 0
	var leave_tick := -1
	var held := {"n": false, "v": false, "g": false, "t": false, "nvg": false, "nvgt": false, "box": false,
			"line": false, "five": false}
	var grab_state := {"quarry": Vector2.INF, "was_whole": false, "took": false}
	var standing_cars := {}
	var behind_cars := {}
	var car_box := {}
	while tick < ticks:
		tick += 1
		if not (stopped and watching):
			her += going * Tuning.WALK_SPEED * STEP
		player.global_position = her
		view_of.call(her)
		var view := Rect2(her - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
		# What the van's stop would ask on this tick, read before its step.
		if not stopped and is_instance_valid(van) and van.is_waiting():
			var near := van.global_position.distance_to(her) <= def.notice_within()
			var whole: bool = van._would_stand_in_her_view()
			var gap: bool = van._would_let_its_men_out_clear_of_her()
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
			result.stop_tick = tick
			ticks = tick + int(ERRAND / STEP)
			var passed := (van.global_position - her).dot((path[path.size() - 1] - path[0]).normalized()) > 0.0
			result.ahead = not passed
			result.van_distance = van.global_position.distance_to(her)
			if not watching:
				counts["stopped"] += 1
				counts["past" if passed else "ahead"] += 1
				counts["nearest"] = minf(counts["nearest"], van.global_position.distance_to(her))
			if van._its_officer != null:
				var door: Vector2 = van.where_its_officer_may_get_out(van._its_officer, 0, 1)[0]
				var nearest_walker := crowd.walker_near(door, 2000.0, view)
				result.door_to_nearest = door.distance_to(nearest_walker) if nearest_walker != Vector2.INF else INF
		if stopped and is_instance_valid(van):
			var men: Array[EventInstance] = van._composed.investigation().its_officers()
			if not men.is_empty() and is_instance_valid(men[0]):
				_after_the_stop(result, van, men[0], crowd, map, her, view, grab_state, standing_cars,
						behind_cars, car_box)
				if not took and men[0].is_holding_someone():
					took = true
					var grab: EventGrab = men[0]._composed.grab()
					result.run_seconds = grab._runs_for
					result.whole_in_view = bool(grab_state["was_whole"])
					result.take_tile = int(map.tile_at(map.world_to_tile(grab.held().place())))
					result.take_at = grab.held().place()
					result.her_at = her
					var held_at: Vector2 = grab.held().place()
					result.edge_from_the_take = minf(minf(held_at.x - view.position.x, view.end.x - held_at.x),
							minf(held_at.y - view.position.y, view.end.y - held_at.y))
					grab_state["took"] = true
					var take_axis := (path[path.size() - 1] - path[0]).normalized()
					var normal := Vector2(-take_axis.y, take_axis.x)
					var door_at: Vector2 = van.where_its_officer_may_get_out(van._its_officer, 0, 1)[0]
					var door_side := (door_at - van.global_position).dot(normal)
					var take_side := (grab.held().place() - van.global_position).dot(normal)
					result.far_side = door_side * take_side < 0.0
			if leave_tick < 0 and van.is_on_its_way_out():
				leave_tick = tick
				result.stands = float(tick - result.stop_tick) * STEP
				ticks = mini(ticks, tick + LEAVING_TICKS)
	for flag: String in held:
		counts["held_" + flag] += 1 if held[flag] else 0
	if stopped and not watching:
		counts["took" if took else "nobody"] += 1
	result.took = took
	result.why = _last_why
	result.trace = _last_trace
	if stopped and leave_tick < 0:
		result.stands = float(tick - result.stop_tick) * STEP
	_close_the_cars(result, standing_cars, behind_cars, car_box)
	_store(kind, result)
	for item: Variant in events.instances().duplicate():
		if not before.has(item) and is_instance_valid(item):
			events.retire(item as EventInstance)
	events._streaming.retire_finished()

func _store(kind: String, result: Pass) -> void:
	var key := "%s %s" % [kind, result.key]
	_passes[key] = result
	_keys.append(key)

## Whether the crowd's walker nearest `at` (within 24px, the most a walker moves between two ticks of his) has its whole
## picture inside `view`, on whatever ground it stands: the walker's own answer, and not the question that chooses one.
static func _is_whole_in_view(crowd: Crowd, at: Vector2, view: Rect2) -> bool:
	var found: CrowdAgent = null
	var nearest := 24.0
	for agent: CrowdAgent in crowd._agents:
		if agent.is_car() or agent.is_held_at_a_door():
			continue
		var distance := agent.position.distance_to(at)
		if distance <= nearest:
			found = agent
			nearest = distance
	return found != null and view.encloses(found.picture_box())

## What the man is doing on one tick after the van stopped: where he runs, what he costs her, what the cars do.
func _after_the_stop(result: Pass, van: EventInstance, man: EventInstance, crowd: Crowd, map: CityMap,
		her: Vector2, view: Rect2, grab_state: Dictionary, standing_cars: Dictionary, behind_cars: Dictionary,
		car_box: Dictionary) -> void:
	var grab: EventGrab = man._composed.grab()
	var here := man.global_position
	var tile := map.tile_at(map.world_to_tile(here))
	if tile == GameEnums.TileType.ROAD or tile == GameEnums.TileType.CROSSING:
		result.road_seconds += STEP
	if map.junction_box_at(map.world_to_tile(here)) != Vector2i(-1, -1):
		result.box_seconds += STEP
	if not bool(grab_state.get("took", false)):
		result.source += man.source().contribution_at(her) * STEP
	if grab != null:
		var quarry := grab._quarry_at
		if grab._stage == EventGrab.Stage.RUNNING and quarry != Vector2.INF:
			result.nearest_to_her = minf(result.nearest_to_her, here.distance_to(her))
			var previous: Vector2 = grab_state["quarry"]
			if previous == Vector2.INF:
				result.chosen_distance = here.distance_to(quarry)
				result.chosen_tile = int(map.tile_type_at_world(quarry))
			elif here.distance_to(previous) > van._its_officer.pursuit().take().grabs_within():
				result.let_go = true
			grab_state["quarry"] = quarry
			grab_state["was_whole"] = _is_whole_in_view(crowd, quarry, view)
	var held_place := here - man._heading * 12.0
	for agent: CrowdAgent in crowd._agents:
		if not agent.is_car() or agent.position.distance_to(here) > CARS_WITHIN:
			continue
		var id := agent.get_instance_id()
		var in_box := map.junction_box_at(map.world_to_tile(agent.position)) != Vector2i(-1, -1)
		var ahead_of_it := agent.lane().strategy().road_before_a_figure(96.0) != INF
		var stands := agent.speed() < CAR_STANDS_BELOW and ahead_of_it
		var near_him := agent.position.distance_to(here) < agent.position.distance_to(van.global_position) \
				and agent.position.distance_to(here) < CAR_NEAR_HIM
		var behind_van := agent.position.distance_to(van.global_position) <= agent.position.distance_to(here) \
				and agent.position.distance_to(van.global_position) < CAR_NEAR_HIM
		if stands and near_him:
			standing_cars[id] = int(standing_cars.get(id, 0)) + 1
			if in_box:
				car_box[id] = int(car_box.get(id, 0)) + 1
		if stands and behind_van:
			behind_cars[id] = int(behind_cars.get(id, 0)) + 1
		if grab != null and grab.is_holding() and agent.speed() >= CAR_STANDS_BELOW:
			var off := held_place - agent.position
			var heading := agent.heading()
			if absf(off.dot(heading)) <= 18.0 and absf(off.dot(Vector2(-heading.y, heading.x))) <= 12.0:
				result.car_over_the_held = true

func _close_the_cars(result: Pass, standing_cars: Dictionary, behind_cars: Dictionary, car_box: Dictionary) -> void:
	result.cars_for_him = standing_cars.size()
	for id: Variant in standing_cars:
		result.cars_for_him_longest = maxf(result.cars_for_him_longest, float(int(standing_cars[id])) * STEP)
	result.cars_for_him_in_a_box = car_box.size()
	for id: Variant in car_box:
		result.cars_for_him_in_a_box_longest = maxf(result.cars_for_him_in_a_box_longest,
				float(int(car_box[id])) * STEP)
	result.cars_behind_the_van = behind_cars.size()
	for id: Variant in behind_cars:
		result.cars_behind_the_van_longest = maxf(result.cars_behind_the_van_longest, float(int(behind_cars[id])) * STEP)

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

# ---------------------------------------------------------------- the figures ---

## The passes of `kind` on `day` (0 for every day), in the order they ran.
func _of(kind: String, day: int) -> Array[Pass]:
	var found: Array[Pass] = []
	for key in _keys:
		var item: Pass = _passes[key]
		if key.begins_with(kind + " ") and (day == 0 or item.day == day):
			found.append(item)
	return found

static func _stopped(passes: Array[Pass]) -> Array[Pass]:
	var found: Array[Pass] = []
	for item in passes:
		if item.stop_tick >= 0:
			found.append(item)
	return found

static func _took(passes: Array[Pass]) -> Array[Pass]:
	var found: Array[Pass] = []
	for item in passes:
		if item.took:
			found.append(item)
	return found

## The value at the `q` quantile (0 to 1) of `values`, or NAN for none.
static func _at(values: Array[float], q: float) -> float:
	if values.is_empty():
		return NAN
	var sorted: Array[float] = values.duplicate()
	sorted.sort()
	return sorted[clampi(ceili(q * float(sorted.size())) - 1, 0, sorted.size() - 1)]

static func _spread(values: Array[float]) -> String:
	if values.is_empty():
		return "none"
	return "least %.1f, median %.1f, nine in ten within %.1f, most %.1f" % [_at(values, 0.0), _at(values, 0.5),
			_at(values, 0.9), _at(values, 1.0)]

func _report() -> void:
	var days: Array[int] = [0]
	days.append_array(DAYS)
	for day in days:
		var label := "all days" if day == 0 else "day %d" % day
		var other := _of("comes for her", day)
		var taking := _of("takes a passer-by", day)
		var watching := _of("watching", day)
		_figures(label, other, taking, watching)
	_bars()

func _figures(label: String, other: Array[Pass], taking: Array[Pass], watching: Array[Pass]) -> void:
	var other_stops := _stopped(other)
	var taking_stops := _stopped(taking)
	var distances: Array[float] = []
	for item in other_stops:
		distances.append(item.van_distance)
	var taking_distances: Array[float] = []
	for item in taking_stops:
		taking_distances.append(item.van_distance)
	var ahead_other := 0
	var ahead_taking := 0
	for item in other_stops:
		ahead_other += 1 if item.ahead else 0
	for item in taking_stops:
		ahead_taking += 1 if item.ahead else 0
	print("FIGURE 1 %s: passes %d; the other kind stops %d (%d ahead of her, %d past), from her: %s; the taking van stops %d (%d ahead, %d past), from her: %s"
			% [label, _sent(other), other_stops.size(), ahead_other, other_stops.size() - ahead_other, _spread(distances),
			taking_stops.size(), ahead_taking, taking_stops.size() - ahead_taking, _spread(taking_distances)])
	# 2: against the other kind's stop on the same pass.
	var on_its_tick := 0
	var later: Array[float] = []
	var earlier: Array[float] = []
	var where_it_does_not := 0
	for item in taking_stops:
		var mate := _mate("comes for her", item)
		if mate == null or mate.stop_tick < 0:
			where_it_does_not += 1
		elif item.stop_tick == mate.stop_tick:
			on_its_tick += 1
		elif item.stop_tick > mate.stop_tick:
			later.append(float(item.stop_tick - mate.stop_tick))
		else:
			earlier.append(float(mate.stop_tick - item.stop_tick))
	var nobody_by_reason := {}
	var nobody_traces: Array[String] = []
	for item in taking_stops:
		if not item.took:
			nobody_by_reason[item.why] = int(nobody_by_reason.get(item.why, 0)) + 1
			nobody_traces.append("%s (stop at tick %d, %s)" % [item.key, item.stop_tick, item.trace])
	print("FIGURE 2 %s: the taking van takes %d of %d stops; stops with nobody by reason %s; against the other kind's stop on the same pass: on its tick %d, on a later tick %d (ticks %s), on an earlier tick %d (ticks %s), on a pass it does not stop on %d"
			% [label, _took(taking_stops).size(), taking_stops.size(), JSON.stringify(nobody_by_reason), on_its_tick,
			later.size(), str(later), earlier.size(), str(earlier), where_it_does_not])
	for line in nobody_traces:
		print("FIGURE 2 %s: stop with nobody, trace: %s" % [label, line])
	# 3
	var door_nearest: Array[float] = []
	var chosen: Array[float] = []
	for item in taking_stops:
		if item.door_to_nearest != INF:
			door_nearest.append(item.door_to_nearest)
		if item.chosen_distance != INF:
			chosen.append(item.chosen_distance)
	print("FIGURE 3 %s: from his door to the nearest passer-by at the stop: %s; from him to the one he chooses: %s"
			% [label, _spread(door_nearest), _spread(chosen)])
	# 4
	var runs: Array[float] = []
	var let_go := 0
	for item in taking_stops:
		if item.took:
			runs.append(item.run_seconds)
		let_go += 1 if item.let_go else 0
	print("FIGURE 4 %s: his run from the end of his second to the grab, seconds: %s; runs on which the one he chose was let go beyond his reach: %d"
			% [label, _spread(runs), let_go])
	# 5
	var walking_whole := 0
	for item in _took(taking_stops):
		walking_whole += 1 if item.whole_in_view else 0
	var halt_takes := _took(_stopped(watching))
	var halt_whole := 0
	for item in halt_takes:
		halt_whole += 1 if item.whole_in_view else 0
	print("FIGURE 5 %s: takes whole in her view at the grab: walking on %d of %d; standing still from the stop %d of %d"
			% [label, walking_whole, _took(taking_stops).size(), halt_whole, halt_takes.size()])
	# 6
	var chosen_tiles := {}
	var take_tiles := {}
	for item in taking_stops:
		if item.chosen_tile >= 0:
			chosen_tiles[_tile_name(item.chosen_tile)] = int(chosen_tiles.get(_tile_name(item.chosen_tile), 0)) + 1
		if item.take_tile >= 0:
			take_tiles[_tile_name(item.take_tile)] = int(take_tiles.get(_tile_name(item.take_tile), 0)) + 1
	print("FIGURE 6 %s: the tile under each passer-by when chosen %s; under each take %s" % [label,
			JSON.stringify(chosen_tiles), JSON.stringify(take_tiles)])
	# 7
	for pair: Array in [["walking on", taking], ["standing still", watching]]:
		var group: Array[Pass] = pair[1]
		var takes := _took(_stopped(group))
		var nearest: Array[float] = []
		var costs: Array[float] = []
		var close_costs: Array[float] = []
		var far_costs: Array[float] = []
		var within_40 := 0
		var over := 0
		for item in takes:
			nearest.append(item.nearest_to_her)
			costs.append(item.source)
			over += 1 if item.source > WATCHED_CEILING else 0
			if item.nearest_to_her <= 40.0:
				within_40 += 1
				close_costs.append(item.source)
			else:
				far_costs.append(item.source)
		print("FIGURE 7 %s, her %s: his nearest approach to her during the run: %s, within 40px on %d of %d takes; what his own source lands on her from the stop to the grab, points: all takes %s, over %d points on %d; where he runs within 40px %s; the rest %s"
				% [label, pair[0], _spread(nearest), within_40, takes.size(), _spread(costs), int(WATCHED_CEILING), over,
				_spread(close_costs), _spread(far_costs)])
	# 8
	var stands_other: Array[float] = []
	var stands_taking: Array[float] = []
	for item in other_stops:
		stands_other.append(item.stands)
	for item in taking_stops:
		stands_taking.append(item.stands)
	print("FIGURE 8 %s: how long the van stands, seconds: the other kind %s; the taking van %s" % [label,
			_spread(stands_other), _spread(stands_taking)])
	# 9
	for pair: Array in [["the taking man", taking_stops], ["the other kind's man", other_stops]]:
		var group: Array[Pass] = pair[1]
		var road: Array[float] = []
		var box: Array[float] = []
		var far := 0
		var in_box_stops := 0
		var cars := 0
		var cars_longest := 0.0
		var cars_box := 0
		var cars_box_longest := 0.0
		var behind := 0
		var behind_longest := 0.0
		var over_held := 0
		for item in group:
			road.append(item.road_seconds)
			box.append(item.box_seconds)
			far += 1 if item.far_side and item.took else 0
			in_box_stops += 1 if item.box_seconds > 0.0 else 0
			cars += item.cars_for_him
			cars_longest = maxf(cars_longest, item.cars_for_him_longest)
			cars_box += item.cars_for_him_in_a_box
			cars_box_longest = maxf(cars_box_longest, item.cars_for_him_in_a_box_longest)
			behind += item.cars_behind_the_van
			behind_longest = maxf(behind_longest, item.cars_behind_the_van_longest)
			over_held += 1 if item.car_over_the_held else 0
		print("FIGURE 9 %s, %s: seconds on road and crossing tiles a stop %s; takes on the far side of the van's road %d; stops on which he stands in a junction box %d, seconds %s; crowd cars that stand for him %d on %d stops, the longest %.2fs, of them in a junction box %d, the longest %.2fs; cars that stand behind the stopped van %d, the longest %.2fs; takes with a moving car's body over the held passer-by's drawn place %d"
				% [label, pair[0], _spread(road), far, in_box_stops, _spread(box), cars, group.size(), cars_longest,
				cars_box, cars_box_longest, behind, behind_longest, over_held])

static func _sent(passes: Array[Pass]) -> int:
	var n := 0
	for item in passes:
		n += 1 if item.sent else 0
	return n

## The pass of `kind` that is the same pass as `item` (same seed, day and spot).
func _mate(kind: String, item: Pass) -> Pass:
	var key := "%s %s" % [kind, item.key]
	if not _passes.has(key):
		return null
	var found: Pass = _passes[key]
	return found

static func _tile_name(tile: int) -> String:
	var names: Array = GameEnums.TileType.keys()
	var named: String = names[tile]
	return named.to_lower()

# ------------------------------------------------------------------- the bars ---

func _verdict(held: bool) -> String:
	return "MET" if held else "MISSED"

func _bars() -> void:
	var all_other := _of("comes for her", 0)
	var all_taking := _of("takes a passer-by", 0)
	var all_watching := _of("watching", 0)
	for day in DAYS:
		var other := _stopped(_of("comes for her", day))
		var taking := _stopped(_of("takes a passer-by", day))
		var sent := _sent(_of("takes a passer-by", day))
		print("BAR day %d: the taking van stops on %d of the other kind's %d stops (bar: at least seven in ten, fitted): %s"
				% [day, taking.size(), other.size(), _verdict(float(taking.size()) >= 0.7 * float(other.size()))])
		print("BAR day %d: stops that end with nobody %d of %d (bar: at most one in six): %s" % [day,
				taking.size() - _took(taking).size(), taking.size(),
				_verdict(float(taking.size() - _took(taking).size()) <= float(taking.size()) / 6.0)])
		print("BAR day %d: passes that end in a take %d of %d (bar: at least four in ten, fitted): %s"
				% [day, _took(taking).size(), sent, _verdict(float(_took(taking).size()) >= 0.4 * float(sent))])
	var other_stops := _stopped(all_other)
	var taking_stops := _stopped(all_taking)
	var earlier := 0
	var elsewhere := 0
	var on_tick := 0
	for item in taking_stops:
		var mate := _mate("comes for her", item)
		if mate == null or mate.stop_tick < 0:
			elsewhere += 1
		elif item.stop_tick < mate.stop_tick:
			earlier += 1
		elif item.stop_tick == mate.stop_tick:
			on_tick += 1
	print("BAR all days: stops on an earlier tick than the other kind's %d (bar: none): %s" % [earlier, _verdict(earlier == 0)])
	print("BAR all days: stops on a pass the other kind does not stop on %d (bar: none): %s" % [elsewhere, _verdict(elsewhere == 0)])
	print("BAR all days: the taking van stops on %d of the other kind's %d stops (bar: at least five in six, fitted): %s"
			% [taking_stops.size(), other_stops.size(), _verdict(float(taking_stops.size()) >= 5.0 / 6.0 * float(other_stops.size()))])
	print("BAR all days: stops on the other kind's tick %d of %d (bar: at least 95 in 100): %s"
			% [on_tick, taking_stops.size(), _verdict(float(on_tick) >= 0.95 * float(taking_stops.size()))])
	var nobody := taking_stops.size() - _took(taking_stops).size()
	print("BAR all days: stops that end with nobody %d of %d (bar: at most one in ten): %s" % [nobody, taking_stops.size(),
			_verdict(float(nobody) <= float(taking_stops.size()) / 10.0)])
	var not_in_time := 0
	for item in taking_stops:
		not_in_time += 1 if item.why == "none reached in time" else 0
	print("BAR all days: \"none reached in time\" %d (bar: more than 2 is reported with its traces before anything is tuned): %s"
			% [not_in_time, "REPORTED" if not_in_time > 2 else "MET"])
	var halt_takes := _took(_stopped(all_watching))
	var whole := 0
	for item in halt_takes:
		whole += 1 if item.whole_in_view else 0
	print("BAR all days: takes whole in her view, standing still from the stop %d of %d (bar: at least nine in ten): %s"
			% [whole, halt_takes.size(), _verdict(float(whole) >= 0.9 * float(halt_takes.size()))])
	for item in halt_takes:
		if not item.whole_in_view:
			print("BAR all days: not whole in her view, standing: pass %s, the grab at %s with her at %s, %.0fpx inside the view's nearest edge, run %.1fs, from him to the one he chose %.0fpx, tile %s, %s"
					% [item.key, item.take_at.round(), item.her_at.round(), item.edge_from_the_take, item.run_seconds,
					item.chosen_distance, _tile_name(item.take_tile), item.trace])
	var walking_whole := 0
	for item in _took(taking_stops):
		walking_whole += 1 if item.whole_in_view else 0
	print("BAR all days: the same, her walking on: %d of %d (reported, no bar)" % [walking_whole, _took(taking_stops).size()])
	var off_chosen := 0
	var off_take := 0
	for item in taking_stops:
		var chosen_name := _tile_name(item.chosen_tile) if item.chosen_tile >= 0 else "sidewalk"
		off_chosen += 1 if chosen_name != "sidewalk" and chosen_name != "crossing" else 0
		var take_name := _tile_name(item.take_tile) if item.take_tile >= 0 else "sidewalk"
		off_take += 1 if take_name != "sidewalk" and take_name != "crossing" and take_name != "road" else 0
	print("BAR all days: passers-by chosen on a tile that is neither sidewalk nor crossing %d (bar: none): %s" % [off_chosen, _verdict(off_chosen == 0)])
	print("BAR all days: takes on a tile that is neither sidewalk, crossing nor road %d (bar: none): %s" % [off_take, _verdict(off_take == 0)])
	var costs: Array[float] = []
	var close_costs: Array[float] = []
	for item in halt_takes:
		costs.append(item.source)
		if item.nearest_to_her <= 40.0:
			close_costs.append(item.source)
	print("BAR all days: what his own source lands on her, awake, her standing still: nine in ten at %.1f points (bar: at most %d)): %s"
			% [_at(costs, 0.9), int(WATCHED_CEILING), _verdict(_at(costs, 0.9) <= WATCHED_CEILING)])
	print("BAR all days: the same where his run brings him within 40px of her: median %.1f over %d takes (bar: at most %d points): %s"
			% [_at(close_costs, 0.5), close_costs.size(), int(WATCHED_CEILING),
			_verdict(close_costs.is_empty() or _at(close_costs, 0.5) <= WATCHED_CEILING)])
	var costliest: Pass = null
	for item in halt_takes:
		if costliest == null or item.source > costliest.source:
			costliest = item
	if costliest != null:
		print("BAR all days: the costliest take, reported with its trace, no bar: %.1f points on pass %s, nearest to her %.0fpx, run %.1fs, %s"
				% [costliest.source, costliest.key, costliest.nearest_to_her, costliest.run_seconds, costliest.trace])
	var in_box_taking := 0
	var in_box_other := 0
	var longest_box := 0.0
	for item in taking_stops:
		in_box_taking += item.cars_for_him_in_a_box
		longest_box = maxf(longest_box, item.cars_for_him_in_a_box_longest)
	for item in other_stops:
		in_box_other += item.cars_for_him_in_a_box
	print("BAR all days: crowd cars standing in a junction box for his man, the taking man %d, the other kind's man %d, the taking man's longest %.2fs (bar: no more than the other kind's man's, none for longer than 1.0 s): %s"
			% [in_box_taking, in_box_other, longest_box, _verdict(in_box_taking <= in_box_other and longest_box <= 1.0)])
	var over_held := 0
	for item in taking_stops:
		over_held += 1 if item.car_over_the_held else 0
	print("BAR all days: takes with a moving crowd car's body over the held passer-by's drawn place %d (bar: none; one or more and the held passer-by gets a body of its own): %s"
			% [over_held, _verdict(over_held == 0)])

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
