extends RefCounted
## What the baby's influence sweep (`Baby._physics_process()`) and the events' physics step
## (`EventManager._physics_process()`) cost per 30/s tick, on fixed seeds and days — a headless
## workload on this machine, not a phone frame.
## Run explicitly: `tools/test.sh probes/m159_tick_sweep_events_cost.gd` (`TICK_SWEEP_SEEDS`,
## `TICK_SWEEP_DAYS` and `TICK_SWEEP_WALKS`, comma-separated, narrow it to some sweeps; `TICK_SWEEP_FORCE=<row>`
## makes the director hand out that one row every `TICK_SWEEP_FORCE_SECONDS` seconds (5 when unset), as the game's
## `--force` flag does; `TICK_SWEEP_SPOT=1` starts her on a straight sidewalk beside a carriageway and centres her view on her (so `van_in_view` can be true), and `TICK_SWEEP_VANS=1` does that and puts an unmarked van into her view every `VAN_EVERY` ticks (`_send_a_van()`); each report then counts the most vans and the most men (the man a van lets out, for her or for a passer-by) live at once, and each
## row says whether a van was live (`van_live`) and in her view (`van_in_view`) on that tick); each report also counts the ticks a live
## unmarked van stood in the world (`van_ticks`) and in her view (`van_in_view_ticks`); one `TICK_SWEEP_JSON`
## line per run is printed. Its `columns` name each value of a row: a reader sums the tick's parts by name and leaves
## out the flag columns `van_live`, `van_in_view` and `crying` (the older `docs/evidence/m159-tick-sweep-events-2026-10-12/
## analyse.py` reads the last column as `crying` and must skip the two van flags before it); this probe's own figures
## are in `docs/evidence/brisk-marmot-measure-2026-12-06/` (`tick-summary.txt`, `van-in-view/summary.txt`).
##
## Every run starts the seed's city on the day the way `main._start()` does — the day's
## closures and region plan (`City.start_day()`), the day's events planned and streamed around the
## doorstep (`EventManager.start_day()`), the crowd from a fixed RNG seed with the day's gates — and
## walks a player rig with a real `Baby` down from the doorstep and then along one of two walks
## (`WALKS`): back and forth along the street, or from tick `CHASE_FROM` from event to event.
## One simulated thirtieth of a second is one physics tick: the crowd's with every agent's step
## inside it, the events' with every live event's step inside it, and the baby's, in that order.
## The first `WARMUP` ticks are not timed; the next `WINDOW` are.
##
## **Two modes over the same simulation.** `whole` times the real `EventManager._physics_process()`
## and `Baby._physics_process()` as one span each. `split` makes the events' step's own calls in its
## own order (`_tick_the_events()`), timing each apart, and times the sweep's three queries
## (`EventSources.sources_at()`, `door_holding_her_at()`, `CrowdSources.sources_at()`)
## on their own before the baby's whole step — so the split's `baby` column is the step with the
## queries' caches already warm, and is not comparable with `whole`'s. Both modes chain a SHA-256
## over every event's and every agent's state, her alert and the baby's meters after every tick,
## and the probe fails unless the two chains agree: that is what proves `split` is still the step
## the game runs. The same chain, compared between two revisions, is the check that an optimization
## changed nothing: any event, agent, attribution or meter that differs by one bit on any tick
## changes every digest after it.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
## The seed each city's run starts from: fixed, so the probe measures the same runs on every machine.
const RUN_SEED := 2
const STEP := 1.0 / 30.0
## The phone frame record's own seed (docs/evidence/m159-phone-frame-record-2026-10-04/) and the
## seed every other crowd probe uses.
const SEEDS: Array[int] = [478156010, 4242]
## Day 1 is the phone record's own day and the densest crowd; day 9 the first walled day; day 14
## the last day, with the most of the catalogue in play.
const DAYS: Array[int] = [1, Tuning.REGION_WALL_FIRST_DAY, 14]
## `street` is the crowd probe's fixed walk; `events` walks from tick `CHASE_FROM` at the nearest
## live event she has not yet reached, and on to the next once she has, so fields that reach her,
## warnings, the mark over her head and her attribution are in the hash. She moves on rather than
## standing in one. Some days still end her crying on that walk, and a crying baby returns from
## the sweep at once, so every row ends with whether she was (`crying`).
const WALKS: Array[String] = ["street", "events"]
const CHASE_FROM := 90
const REPETITIONS := 3
const WARMUP := 150
## `TICK_SWEEP_VANS` sends an unmarked van every this many ticks from `VAN_FROM` ticks into the window, alternately the
## one that comes for her and the one that takes a passer-by (`_send_a_van()`).
const VAN_FROM := 30
const VAN_EVERY := 150
## The progress the van that comes for her is heated to (the passers-by probe's own).
const HUNT_PROGRESS := 4
## A split tick's owed-row step at least this slow (microseconds) is reported with what it did (`slow_owed_steps`).
const SLOW_OWED_USEC := 700
const WINDOW := 600
## The events' step's calls, in `EventManager._tick_the_events()`'s order.
const EVENT_PARTS: Array[String] = ["broadcast", "repeats", "camera", "unit_draw", "site", "stream",
		"owed", "sighted", "pelicans", "encounters", "set_off", "warnings", "tell", "step", "officers",
		"ground", "doors", "hard_fails"]
## The sweep's queries, then the baby's whole step.
const SWEEP_PARTS: Array[String] = ["event_sources", "door", "crowd_sources", "baby"]

func run(t: TestRunner) -> void:
	var rig := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	rig.add_child(camera)
	t.add_child(rig)
	rig.set_physics_process(false)
	rig.set_process(false)
	for city_seed in _listed("TICK_SWEEP_SEEDS", SEEDS):
		var run := RunCity.started_run(RUN_SEED)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, CityGenerator.generate(city_seed, Lattices.game()))
		for day in _listed("TICK_SWEEP_DAYS", DAYS):
			for walk in _listed_words("TICK_SWEEP_WALKS", WALKS):
				for repetition in REPETITIONS:
					var chains := {}
					for mode: String in ["whole", "split"]:
						var report := _run_once(city, rig, city_seed, day, mode, walk)
						report["repetition"] = repetition
						chains[mode] = report.chain
						print("TICK_SWEEP_JSON " + JSON.stringify(report))
					t.check(chains.whole == chains.split,
							("seed %d, day %d, %s walk, repetition %d: the split step changes every "
							+ "event, agent and meter exactly as the real one")
							% [city_seed, day, walk, repetition])
		RunCity.events(city).stand_down()
		RunCity.crowd(city)._player = null
		RunCity.crowd(city).use_focus(null)
		city.free()
	rig.free()

## One day's warmup and window in one mode; returns the run's report.
##
## **A new `Baby` every run**: its own clock (`Baby._clock`) runs on across `reset()`, and the
## sliding windows it prunes against that clock round differently at a different starting time, so
## a baby carried from one run to the next would make a run's chain depend on the runs before it.
func _run_once(city: City, rig: Stroller, city_seed: int, day: int, mode: String,
		walk: String) -> Dictionary:
	var state := CityState.new()
	state.begin_day(city.map().plans_by_block(), day)
	city.start_day(state, day, _rng("closures", city_seed, day))
	var sends_vans := OS.get_environment("TICK_SWEEP_VANS") != ""
	# A sweep that sends vans starts her on a straight sidewalk beside a carriageway, where a van's lane is, and walks her
	# along it (`_a_sidewalk_beside_a_carriageway()`); the others start at the doorstep.
	var on_the_spot := sends_vans or OS.get_environment("TICK_SWEEP_SPOT") != ""
	var spot := _a_sidewalk_beside_a_carriageway(city.map()) if on_the_spot else []
	var start := city.map().doorstep_world_position() if spot.is_empty() else (spot[0] as Vector2)
	var consumed: Array[String] = []
	var events := RunCity.events(city)
	# Her view is centred on her (the game hands its camera's place of the tick, which this rig does not step), so
	# what is in her view is answered where a sweep sends vans or asks for it; the other sweeps keep the rig's own camera.
	events.use_view_focus(_HerView.new(rig) if on_the_spot or OS.get_environment("TICK_SWEEP_VIEW") != "" else null)
	var forced := OS.get_environment("TICK_SWEEP_FORCE")
	if forced != "":
		var seconds := OS.get_environment("TICK_SWEEP_FORCE_SECONDS")
		events.force(forced, float(seconds) if seconds != "" else 5.0)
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
	rig._alert = Stroller.Alert.NONE
	rig._alert_left = 0.0
	var baby := Baby.new()
	baby.name = "Baby"
	baby.use_bus(EventBus)
	rig.add_child(baby)
	baby.set_physics_process(false)
	# Thirty-two zero bytes rather than an empty array, which `HashingContext.update()` refuses.
	var chain := PackedByteArray()
	chain.resize(32)
	var marks: Array[String] = []
	var rows: Array = []
	var here := start
	var reached_ticks := 0
	var alert_ticks := 0
	var most_live := 0
	var van_ticks := 0
	var van_in_view_ticks := 0
	var most_vans := 0
	var most_men := 0
	var most_vans_waiting := 0
	var owed_steps: Array[Dictionary] = []
	var crying_ticks := 0
	var reached := {}
	for tick in WARMUP + WINDOW:
		var going := _street_heading(tick) if spot.is_empty() else _along(spot[2], tick)
		if walk != "street" and tick >= CHASE_FROM:
			going = _heading_at_the_next_event(events, here, reached)
		if sends_vans and tick >= WARMUP + VAN_FROM and (tick - WARMUP - VAN_FROM) % VAN_EVERY == 0:
			_send_a_van(events, here, going if spot.is_empty() else spot[2],
					Vector2.ZERO if spot.is_empty() else (spot[3] - spot[0]) as Vector2,
					(tick - WARMUP - VAN_FROM) / VAN_EVERY % 2 == 0)
		here += going * Tuning.WALK_SPEED * STEP
		rig.global_position = here
		rig.velocity = going * Tuning.WALK_SPEED
		crowd._physics_process(STEP)
		var was_crying := baby.condition() == GameEnums.BabyState.CRYING
		var row: Array[int] = []
		var owed_before := events.owed_ahead()
		var live_before := {}
		for instance: EventInstance in events.instances():
			live_before[instance] = true
		if mode == "whole":
			var began := Time.get_ticks_usec()
			events._physics_process(STEP)
			var stepped := Time.get_ticks_usec()
			baby._physics_process(STEP)
			var swept := Time.get_ticks_usec()
			row = [stepped - began, swept - stepped]
		else:
			row = _split_events(events, STEP)
			row.append_array(_split_sweep(city, baby, rig.global_position))
		if mode == "split" and row[EVENT_PARTS.find("owed")] >= SLOW_OWED_USEC:
			# A tick whose owed-row step was slow: what the director owed before and after it, and the
			# rows live after it that were not before (what it, or the stream beside it, brought).
			var arrived: Array[String] = []
			for instance: EventInstance in events.instances():
				if not live_before.has(instance):
					arrived.append(instance.row_id())
			owed_steps.append({"tick": tick, "usec": row[EVENT_PARTS.find("owed")],
					"owed_before": owed_before, "owed_after": events.owed_ahead(), "arrived": arrived})
		# Wherever the step left her: a door's release sets her down somewhere else.
		here = rig.global_position
		chain = _chain(chain, city, rig, baby)
		if baby.last_frame_incoming() > 0.0:
			reached_ticks += 1
		if baby.condition() == GameEnums.BabyState.CRYING:
			crying_ticks += 1
		if rig._alert != Stroller.Alert.NONE:
			alert_ticks += 1
		most_live = maxi(most_live, events.active_count())
		var van_here := false
		var van_seen := false
		var vans := 0
		var vans_waiting := 0
		var men := 0
		for instance: EventInstance in events.instances():
			if instance.is_gone():
				continue
			if instance.row_id() == "abduction":
				vans += 1
				vans_waiting += int(instance.is_waiting())
				van_here = true
				van_seen = van_seen or events.world.visible_view().sees(instance.global_position)
			elif instance.is_after_a_passer_by() or instance.row().warns_by_the_raised_hand_alone():
				men += 1
		most_vans = maxi(most_vans, vans)
		most_vans_waiting = maxi(most_vans_waiting, vans_waiting)
		most_men = maxi(most_men, men)
		van_ticks += int(van_here)
		van_in_view_ticks += int(van_seen)
		if tick >= WARMUP:
			# Whether the sweep ran for a crying baby, which it returns from at once: the analysis
			# leaves those ticks out of the sweep's times.
			row.append(int(van_here))
			row.append(int(van_seen))
			row.append(int(was_crying))
			rows.append(row)
		if (tick + 1) % 150 == 0:
			marks.append(chain.hex_encode())
	baby.free()
	return {"schema_version": 1, "seed": city_seed, "day": day, "mode": mode, "walk": walk,
		"reached_ticks": reached_ticks, "alert_ticks": alert_ticks, "crying_ticks": crying_ticks,
		"most_live_events": most_live, "van_ticks": van_ticks, "van_in_view_ticks": van_in_view_ticks,
		"most_vans_live": most_vans, "most_vans_waiting": most_vans_waiting, "most_men_live": most_men, "forced": forced,
		"slow_owed_steps": owed_steps,
		"planned_events": events.planned_count(), "agents": crowd.agent_count(),
		"step_seconds": STEP, "warmup_ticks": WARMUP, "window_ticks": WINDOW,
		"columns": (["events", "influence"] if mode == "whole" else EVENT_PARTS + SWEEP_PARTS) \
				+ ["van_live", "van_in_view", "crying"],
		"rows": rows, "chain": chain.hex_encode(), "chain_every_150_ticks": marks,
		"engine": Engine.get_version_info().string, "os": OS.get_name(),
		"processor": OS.get_processor_name()}

## `wanted`, or the comma-separated whole numbers in the environment variable `name` when it is set:
## a rerun of one sweep, as `TICK_SWEEP_SEEDS=478156010 TICK_SWEEP_DAYS=14`.
func _listed(name: String, wanted: Array[int]) -> Array[int]:
	var given := OS.get_environment(name)
	if given == "":
		return wanted
	var found: Array[int] = []
	for word in given.split(",", false):
		found.append(int(word))
	return found

## `wanted`, or the comma-separated words in the environment variable `name` when it is set.
func _listed_words(name: String, wanted: Array[String]) -> Array[String]:
	var given := OS.get_environment(name)
	if given == "":
		return wanted
	var found: Array[String] = []
	for word in given.split(",", false):
		found.append(word)
	return found

## One unmarked van put into the world the way the passers-by probe does (`EventManager.spawn_extra()`), driving at her
## down the lane beside her (`lane` the offset to it, or a tile to her side) from 600px ahead of her to 300px behind her, the one that comes for her when
## `for_her` and the one that takes a passer-by otherwise.
func _send_a_van(events: EventManager, here: Vector2, going: Vector2, lane: Vector2, for_her: bool) -> void:
	var row := Shipped.rows().by_id("abduction")
	if for_her:
		row = Shipped.rows().heated(row, HUNT_PROGRESS)
	var side := lane if lane != Vector2.ZERO else going.rotated(PI / 2.0) * Tuning.TILE_SIZE
	var path := PackedVector2Array([here + going * 600.0 + side, here - going * 300.0 + side])
	events.spawn_extra(row, path[0], path)

## Her view centred on her.
class _HerView extends ViewFocus:
	var _her: Stroller

	func _init(her: Stroller) -> void:
		_her = her

	## Overrides ViewFocus.where.
	func where() -> Vector2:
		return _her.global_position

func _rng(stream: String, city_seed: int, day: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("tick-sweep-events-cost:%s:%d:%d" % [stream, city_seed, day])
	return rng

## `EventManager._tick_the_events()`, call by call in its own order. Returns each call's
## microseconds in `EVENT_PARTS` order; a call the step skips this tick reads 0. **A call the tick
## gains is copied here in the same commit**: the digest check in `run()` fails the split step until it
## is, which is what keeps this the step the game runs.
func _split_events(events: EventManager, delta: float) -> Array[int]:
	var stamps: Array[int] = [Time.get_ticks_usec()]
	events._streaming.advance_the_broadcast(delta)
	stamps.append(Time.get_ticks_usec())
	events.step_the_repeats(delta)
	stamps.append(Time.get_ticks_usec())
	var found := events.world.has_player()
	var directed := found and not events._recipe_plan and events._ahead.has_director()
	if found:
		events._look_through_the_camera()
	stamps.append(Time.get_ticks_usec())
	if found:
		events._ahead.draw_what_comes_near(events.world.player().global_position,
				events._streaming.stream_radius())
	stamps.append(Time.get_ticks_usec())
	if directed:
		events._ahead.site_what_is_on_her_way(delta)
	stamps.append(Time.get_ticks_usec())
	if found:
		events._streaming.stream_around(events.world.player().global_position)
	stamps.append(Time.get_ticks_usec())
	if directed:
		events._ahead.place_what_is_owed_ahead(delta)
	stamps.append(Time.get_ticks_usec())
	if found:
		events._spawner.summon_what_has_been_sighted(0.05, events._walk_events.plans_that_call_in())
	stamps.append(Time.get_ticks_usec())
	if found:
		events._spawner.report_the_pelicans_in_view()
	stamps.append(Time.get_ticks_usec())
	if found:
		events._watch_the_encounters(delta)
	stamps.append(Time.get_ticks_usec())
	if found:
		events._set_off.watch(events.world.player().global_position)
	stamps.append(Time.get_ticks_usec())
	if found:
		events._warnings.run(delta, events.world.player().global_position)
	stamps.append(Time.get_ticks_usec())
	if found:
		events._tell_them_where_she_is()
	stamps.append(Time.get_ticks_usec())
	events._step_them(delta)
	stamps.append(Time.get_ticks_usec())
	if found:
		events._ahead.let_the_officers_out()
	stamps.append(Time.get_ticks_usec())
	if found:
		events._warnings.warn_about_the_ground_she_is_on()
	stamps.append(Time.get_ticks_usec())
	events.step_the_doors(delta)
	stamps.append(Time.get_ticks_usec())
	events.check_hard_fails()
	stamps.append(Time.get_ticks_usec())
	var parts: Array[int] = []
	for i in range(1, stamps.size()):
		parts.append(stamps[i] - stamps[i - 1])
	return parts

## The sweep's three queries timed on their own at `her`, then the baby's whole step. Returns
## microseconds in `SWEEP_PARTS` order.
func _split_sweep(city: City, baby: Baby, her: Vector2) -> Array[int]:
	var stamps: Array[int] = [Time.get_ticks_usec()]
	RunCity.events(city).excitement_sources().sources_at(her)
	stamps.append(Time.get_ticks_usec())
	RunCity.events(city).door_holding_her_at(her)
	stamps.append(Time.get_ticks_usec())
	RunCity.crowd(city).sources().sources_at(her)
	stamps.append(Time.get_ticks_usec())
	baby._physics_process(STEP)
	stamps.append(Time.get_ticks_usec())
	var parts: Array[int] = []
	for i in range(1, stamps.size()):
		parts.append(stamps[i] - stamps[i - 1])
	return parts

## Two-second legs along `axis` and back, from where a sweep that sends vans starts her.
func _along(axis: Vector2, tick: int) -> Vector2:
	return axis if tick / 60 % 2 == 0 else -axis

## A sidewalk tile off the home block with a carriageway beside it for the next six tiles, the middle one of the
## map's: `[her place, the way to the carriageway, the street's axis, the carriageway tile's place]`, as the passers-by
## probe finds its spots. Empty where the map has none.
func _a_sidewalk_beside_a_carriageway(map: CityMap) -> Array:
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
	if found.is_empty():
		return []
	return found[found.size() / 2]

## Down from the doorstep for three seconds, then two-second legs east and west along the street.
func _street_heading(tick: int) -> Vector2:
	if tick < 90:
		return Vector2.DOWN
	return Vector2.RIGHT if (tick - 90) / 60 % 2 == 0 else Vector2.LEFT

## Toward the live, unfinished event nearest `here` that she has not reached yet, the first in the
## manager's order on a tie; within half a tile of it, it counts as reached (in `reached`) and she
## turns for the next. Straight on south when there is none.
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

## The running digest: the previous one followed by every live event's id, place, age, phase and
## what it has landed on her; every agent's place, speed and what it has landed; her place and the
## mark over her head; and the baby's meters. Read after the tick and outside every timer.
func _chain(previous: PackedByteArray, city: City, rig: Stroller, baby: Baby) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(previous)
	var state := PackedFloat64Array()
	for instance in RunCity.events(city).instances():
		context.update(instance.row_id().to_utf8_buffer())
		state.append(instance.global_position.x)
		state.append(instance.global_position.y)
		state.append(instance.age())
		state.append(float(instance.is_gone()))
		state.append(float(instance.is_on_its_way_out()))
		state.append(float(instance.is_telegraphing()))
		state.append(instance.source().landed())
	state.append(float(RunCity.events(city).pending_warnings().size()))
	state.append(float(RunCity.events(city).active_count()))
	for agent in RunCity.crowd(city).agents():
		state.append(agent.global_position.x)
		state.append(agent.global_position.y)
		state.append(agent.speed())
		state.append(agent.mood().landed())
	state.append(rig.global_position.x)
	state.append(rig.global_position.y)
	state.append(float(rig._alert))
	state.append(rig._alert_left)
	state.append(baby.excitement_level())
	state.append(baby.sleepiness_level())
	state.append(float(baby.condition()))
	state.append(baby.last_frame_incoming())
	state.append(baby.last_frame_decay())
	state.append(baby.self_landed())
	state.append(baby.decay_in_window())
	context.update(state.to_byte_array())
	return context.finish()
