extends RefCounted
## What the danger cues and the sweep they read cost per 30/s tick on fixed seeds and days, and a
## digest of everything they decide, a headless workload on this machine and not a phone frame.
## Run explicitly: `tools/test.sh probes/misty_raven_cues_cost.gd`; one `CUES_COST_JSON` line per run
## is printed, and the evidence's `analyse.py` reads them.
##
## Every run starts the seed's city on the day the way `main._start()` does (the day's closures, the
## events planned and streamed round the doorstep, the crowd from a fixed RNG seed with the day's
## gates) and walks a player rig with a real `Baby`, a real `ExcitementHalo` and a real `DangerEdge`,
## down from the doorstep and then along one of two walks: back and forth along the street, or from
## tick `CHASE_FROM` from event to event. One simulated thirtieth of a second is the crowd's tick,
## the events', the baby's, every live event's drawn frame, then the three timed things:
## the halo's frame (`ExcitementHalo._process()`: which source charges her and every caret's
## projection), the edge's measuring (`DangerEdge._measure()`) and `CrowdSources.sources_at()`
## at her (`BATCH` calls, the mean taken), each outside the others' span. `pairs` is the cost of
## building only the `[source, contribution]` arrays that last answer held, the part of
## `sources_at()` a pooled pair would save.
##
## The digest chains, after every tick and outside every timer, each source's contribution, gross
## and net projection, lethal and caret, whether it holds a rim, every pair `sources_at()` answers,
## the badges the edge has up and the baby's meters. Two revisions that print the same chain have
## drawn and decided the same on every tick of the run.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const RUN_SEED := 2
const STEP := 1.0 / 30.0
const SEEDS: Array[int] = [478156010, 4242]
const DAYS: Array[int] = [1, Tuning.REGION_WALL_FIRST_DAY, 14]
const WALKS: Array[String] = ["street", "events"]
const CHASE_FROM := 90
const WARMUP := 150
const WINDOW := 600
const BATCH := 16
## The rows that come under a warning, sent at her from a quarter turn further round each time at
## the ticks in `SENT`: nothing in the day's own plan is warned of in the seconds a window runs, and
## the edge's answer is only held to the same on both revisions where it has badges to give.
const SENT_ROWS: Array[String] = ["fire_truck", "cyclist", "military_convoy", "cyclist"]
const SENT: Array[int] = [120, 300, 420, 560]
const SENT_FROM := 650.0
const COLUMNS: Array[String] = ["halo", "edge", "sources", "pairs", "positives", "live", "badges",
		"crying"]

func run(t: TestRunner) -> void:
	for city_seed in SEEDS:
		var run := RunCity.started_run(RUN_SEED)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, CityGenerator.generate(city_seed, Lattices.game()))
		for day in DAYS:
			for walk in WALKS:
				var report := _run_once(t, city, city_seed, day, walk)
				var rows: Array = report["rows"]
				t.check(rows.size() == WINDOW, "seed %d, day %d, %s walk: a full window"
						% [city_seed, day, walk])
				print("CUES_COST_JSON " + JSON.stringify(report))
		RunCity.events(city).stand_down()
		RunCity.crowd(city)._player = null
		RunCity.crowd(city).use_focus(null)
		city.free()

func _run_once(t: TestRunner, city: City, city_seed: int, day: int, walk: String) -> Dictionary:
	var rig := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	rig.add_child(camera)
	t.add_child(rig)
	rig.set_physics_process(false)
	rig.set_process(false)
	var state := CityState.new()
	state.begin_day(city.map().plans_by_block(), day)
	city.start_day(state, day, _rng("closures", city_seed, day))
	var start := city.map().doorstep_world_position()
	var consumed: Array[String] = []
	var events := RunCity.events(city)
	events.start_day(DaySpec.for_day(day), _rng("events", city_seed, day), consumed, start)
	events.stream_around(start)
	var crowd := RunCity.crowd(city)
	crowd.start_day(day, _rng("crowd", city_seed, day), start)
	crowd.set_gates(city.streets().region_plan().gate_states())
	crowd._player = rig
	crowd.use_focus(StrollerFocus.new(rig))
	crowd.use_bus(EventBus)
	events.use_player(rig)
	rig.global_position = start
	rig.velocity = Vector2.ZERO
	var baby := Baby.new()
	baby.name = "Baby"
	baby.use_bus(EventBus)
	rig.add_child(baby)
	baby.set_physics_process(false)
	baby.set_world(city)
	var halo := ExcitementHalo.new()
	t.add_child(halo)
	halo.set_process(false)
	halo.setup(RunCity.simulation(city).excitement_sources(), rig, baby)
	var edge := DangerEdge.new()
	edge.visible = false
	edge.set_process(false)
	t.add_child(edge)
	edge.setup(events, rig)
	var chain := PackedByteArray()
	chain.resize(32)
	var marks: Array[String] = []
	var rows: Array = []
	var here := start
	var reached := {}
	var most_badges := 0
	var crying_ticks := 0
	for tick in WARMUP + WINDOW:
		var going := _street_heading(tick) if walk == "street" or tick < CHASE_FROM \
				else _heading_at_the_next_event(events, here, reached)
		here += going * Tuning.WALK_SPEED * STEP
		rig.global_position = here
		rig.velocity = going * Tuning.WALK_SPEED
		if tick in SENT:
			_send(events, here, SENT.find(tick))
		crowd._physics_process(STEP)
		var was_crying := baby.condition() == GameEnums.BabyState.CRYING
		events._physics_process(STEP)
		baby._physics_process(STEP)
		for instance in events.instances():
			instance._process(STEP)
		here = rig.global_position
		var began := Time.get_ticks_usec()
		halo._process(STEP)
		var halo_done := Time.get_ticks_usec()
		edge._measure(STEP)
		var edge_done := Time.get_ticks_usec()
		var pairs: Array = []
		for batch in BATCH:
			pairs = crowd.sources().sources_at(here)
		var sources_done := Time.get_ticks_usec()
		var sink: Array = []
		for batch in BATCH:
			sink.clear()
			for pair: Array in pairs:
				sink.append([pair[0], pair[1]])
		var pairs_done := Time.get_ticks_usec()
		var badges := edge.badges().announcing().size()
		most_badges = maxi(most_badges, badges)
		if baby.condition() == GameEnums.BabyState.CRYING:
			crying_ticks += 1
		chain = _chain(chain, events, crowd, edge, baby, here, pairs)
		if tick >= WARMUP:
			rows.append([halo_done - began, edge_done - halo_done,
					float(sources_done - edge_done) / BATCH, float(pairs_done - sources_done) / BATCH,
					pairs.size(), events.active_count(), badges, int(was_crying)])
		if (tick + 1) % 150 == 0:
			marks.append(chain.hex_encode())
	halo.free()
	edge.free()
	baby.free()
	rig.free()
	return {"schema_version": 1, "seed": city_seed, "day": day, "walk": walk,
		"most_badges": most_badges, "crying_ticks": crying_ticks, "planned_events": events.planned_count(),
		"agents": crowd.agent_count(), "step_seconds": STEP, "warmup_ticks": WARMUP,
		"window_ticks": WINDOW, "batch": BATCH, "columns": COLUMNS, "rows": rows,
		"chain": chain.hex_encode(), "chain_every_150_ticks": marks,
		"engine": Engine.get_version_info().string, "os": OS.get_name(),
		"processor": OS.get_processor_name()}

## The `index`th row of `SENT_ROWS` made under a warning, standing `SENT_FROM` px off in the `index`th
## quarter turn and heading for the place she stands.
func _send(events: EventManager, here: Vector2, index: int) -> void:
	var from := here + Vector2.from_angle(float(index) * PI * 0.5 + 0.4) * SENT_FROM
	events.spawn_warned(Shipped.rows().by_id(SENT_ROWS[index]), PackedVector2Array([from, here]))

func _rng(stream: String, city_seed: int, day: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("misty-raven-cues-cost:%s:%d:%d" % [stream, city_seed, day])
	return rng

## Down from the doorstep for three seconds, then two-second legs east and west along the street.
func _street_heading(tick: int) -> Vector2:
	if tick < 90:
		return Vector2.DOWN
	return Vector2.RIGHT if (tick - 90) / 60 % 2 == 0 else Vector2.LEFT

## Toward the live, unfinished event nearest `here` that she has not reached yet, the first in the
## manager's order on a tie; within half a tile of it, it counts as reached and she turns for the
## next. Straight on south when there is none.
func _heading_at_the_next_event(events: EventManager, here: Vector2, reached: Dictionary) -> Vector2:
	var best := INF
	var target: EventInstance = null
	for instance in events.instances():
		if instance.is_gone() or reached.has(instance):
			continue
		var distance := instance.global_position.distance_squared_to(here)
		if distance < best:
			best = distance
			target = instance
	if target == null:
		return Vector2.DOWN
	if best < pow(Tuning.TILE_SIZE * 0.5, 2.0):
		reached[target] = true
		return _heading_at_the_next_event(events, here, reached)
	return (target.global_position - here).normalized()

## The running digest, read after the tick and outside every timer: the previous one followed by
## every source's answers at her (what the halo and the carets read), every pair the crowd's sweep
## answers, the badges up and the baby's meters.
func _chain(previous: PackedByteArray, events: EventManager, crowd: Crowd, edge: DangerEdge,
		baby: Baby, her: Vector2, pairs: Array) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(previous)
	var state := PackedFloat64Array()
	for instance in events.instances():
		context.update(instance.row_id().to_utf8_buffer())
		_append_the_source(state, instance.source(), her)
	for agent in crowd.agents():
		_append_the_source(state, agent.mood(), her)
	for pair: Array in pairs:
		var source: ExcitementSource = pair[0]
		state.append(source.body().global_position.x)
		state.append(source.body().global_position.y)
		state.append(pair[1])
	for badge in edge.badges().announcing():
		context.update(badge.logged_name().to_utf8_buffer())
		state.append(badge.distance())
		state.append(badge.approach())
	state.append(her.x)
	state.append(her.y)
	state.append(baby.excitement_level())
	state.append(baby.sleepiness_level())
	state.append(float(baby.condition()))
	state.append(baby.last_frame_incoming())
	state.append(baby.last_frame_decay())
	state.append(baby.self_landed())
	state.append(baby.decay_in_window())
	context.update(state.to_byte_array())
	return context.finish()

func _append_the_source(state: PackedFloat64Array, source: ExcitementSource, her: Vector2) -> void:
	state.append(source.contribution_at(her))
	state.append(source.expected_gross_at(her))
	state.append(source.expected_impact_at(her))
	state.append(source.landed())
	state.append(float(source.will_be_lethal(her)))
	state.append(float(source.caret_strength()))
	state.append(float(source.rim().is_held()))
