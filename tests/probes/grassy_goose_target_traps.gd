extends RefCounted
## Measurement probe for grassy-goose (inbox #556), "a touched target sends the robber from off
## screen": where the trap's start falls on each target's own ground — the burnt building's door on
## its facade (day 8), the district door in a region wall (day 9), a mast's foot (day 11), the swing
## in its park (day 12) and the station's door on its facade (the last night) — and whether walking
## away from him escapes. Not a suite: it prints rates rather than asserting them, so it lives under
## `tests/probes/`, where the runner never discovers it, and runs only by name:
##
##     tools/test.sh probes/grassy_goose_target_traps.gd
##
## **In parts**: `GRASSY_GOOSE_FROM` (the first seed, 1) and `GRASSY_GOOSE_SEEDS` (how many, `SEEDS_TO_SWEEP`) sweep a
## part of the seeds. With `GRASSY_GOOSE_LATE=1` it prints instead **how late each trap comes**: each case is sent
## through the day's warning board (`WarningBoard.send_from_out_of_sight()`) with her walking from there to her own
## doorstep and standing on it, or, where no whole way home is found, walking the streets, for `LATE_FOR` seconds, and counted is how long after the task his badge first went
## up, whether he came at all, and whether his straight run at her was clear as he did.
##
## **The rig.** Per seed and day, a real city through the real day order (`CityState.begin_day()`,
## `City.start_day()`, `EventManager.start_day()`, then the director), the mark read so the task is
## placed, and her standing where the trap is sent from:
##
## - on its contact for a mast's foot and the swing;
## - for a door on a facade, on the sidewalk tile straight below it, inside its reach;
## - for day 9's district door, where an inspection lets her out: the gatehouse the arrow names,
##   `obstructs_within() + PLAYER_BODY_RADIUS + CHECKPOINT_RELEASE_MARGIN` (54px) past the door's line
##   along the street, once on each side (`CheckpointController._release_finished_holds()`), so
##   day 9 counts two cases a city.
##
## From there `ResistanceDirector._draw_arrival_position()` — the same call `_set_the_trap_on_her()`
## makes, told whether the target is a front door — is asked with the director's own `_rng` and the
## day's view looked through about her, the unrotated 640x360 screen round her. Counted per case: a
## start from across the street, above or below her with a clear run, beside her along her street
## with one, a legal
## start with no clear run at all, and no legal start; and, independently of the director, whether
## his straight run at her passes through a district door's line
## (`CheckpointController._where_she_crossed()` over each door body).
##
## **Walking away.** From each start a `robber_giving_chase` is walked against her for his whole
## notice and chase (`EventInstance.step()` at 60 steps a second): once with her standing still,
## and once walking at `Tuning.WALK_SPEED` in each of the four street directions, sliding along
## walls the way a body does. "A walk escapes" counts the cases where at least one of the four walks
## outlasts him — the trap a player beats without running. Each such case is printed with the
## headings that escape and his start relative to her.
##
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEEDS_TO_SWEEP := 30
const DAYS: Array[int] = [8, 9, 11, 12, 14]
## How long after the task a trap is waited for, in seconds, and the step it is watched at.
const LATE_FOR := 120.0
const LATE_STEP := 0.05
const STEP := 1.0 / 60.0
## The seed each city's run starts from: fixed, so the probe measures the same runs on every machine.
const RUN_SEED := 2
const HEADINGS: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]

## Columns of the start table, in print order.
const ACROSS := 0
const ABOVE_BELOW := 1
const BESIDE := 2
const NO_CLEAR_RUN := 3
const NO_START := 4
const NO_TASK := 5
## Columns of the escape table.
const CASES := 0
const THROUGH_THE_DOOR := 1
const STOOD_CAUGHT := 2
const A_WALK_ESCAPES := 3

func run(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("robber_giving_chase")
	var starts := {}
	var walks := {}
	for day in DAYS:
		starts[day] = [0, 0, 0, 0, 0, 0]
		walks[day] = [0, 0, 0, 0]
	var from := maxi(1, int(OS.get_environment("GRASSY_GOOSE_FROM")))
	var seeds := int(OS.get_environment("GRASSY_GOOSE_SEEDS"))
	seeds = seeds if seeds > 0 else SEEDS_TO_SWEEP
	var late := OS.get_environment("GRASSY_GOOSE_LATE") == "1"
	var delays := {}
	for day in DAYS:
		delays[day] = []
	for seed_value in range(from, from + seeds):
		var run := RunCity.started_run(RUN_SEED)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, CityGenerator.generate(seed_value, Lattices.game()))
		for day in DAYS:
			var tally: Array = starts[day]
			var walked: Array = walks[day]
			var finale := day == Tuning.RUN_LENGTH_DAYS
			var done: Array[int] = []
			for step in ResistanceSteps.all():
				if (finale and not step.needs_goal) or (not finale and step.index <= 2 * (day - 6)):
					done.append(step.index)
			GivenRun.completed_steps(run, done)
			run.resistance().set_progress(Tuning.RESISTANCE_GOAL if finale else 0)
			GivenRun.alley_tiles(run, [])
			GivenRun.scars(run, [])
			run.header().set_day(day)
			var state := run.attempt_spend().block_arcs()
			state.reset()
			state.begin_day(city.map().plans_by_block(), day)
			city.start_day(state, day, _rng(seed_value, day, "closures"))
			RunCity.events(city).start_day(DaySpec.for_day(day), _rng(seed_value, day, "events"), [],
					city.map().doorstep_world_position())
			var director := ResistanceDirector.new()
			t.add_child(director)
			director.set_process(false)
			director.setup(Shipped.rows(), city.map(), run, RunCity.events(city),
					city.streets(), city.fronts(), city, null,
					RunCity.spawn_siting(city))
			director.start_day(day, _rng(seed_value, day, "resistance"), 300.0)
			var offered := director.current_step()
			if offered and offered.is_pickup:
				director._on_contact_completed(offered.index)
			var task := director.current_step()
			if task == null or task.is_pickup:
				tally[NO_TASK] += 1
				director.free()
				continue
			var front_door := task.target_kind == ResistanceSteps.TargetKind.STATION_DOOR \
					or task.task_event_id == "burnt_shell"
			for her: Vector2 in _where_she_stands(city, director, day):
				if late:
					var came := _how_late(city, director, her, def, front_door)
					(delays[day] as Array).append(came[0])
					print("GG LATE seed %d day %d: badge %.1fs, came %.1fs, clear %d" % [seed_value, day, came[0],
							came[1], came[2]])
					continue
				var result := _draw(director, her, def, front_door)
				var start := result.at
				if start == Vector2.INF:
					tally[NO_START] += 1
					continue
				if result.across:
					tally[ACROSS] += 1
				elif result.beside:
					tally[BESIDE] += 1
				elif result.clear:
					tally[ABOVE_BELOW] += 1
				else:
					tally[NO_CLEAR_RUN] += 1
					print("[grassy-goose] seed %d day %d: no clear run to her at %s"
							% [seed_value, day, city.map().world_to_tile(her)])
				walked[CASES] += 1
				if _runs_through_a_door(city, start, her):
					walked[THROUGH_THE_DOOR] += 1
				if _chase(t, city, def, start, her, Vector2.ZERO):
					walked[STOOD_CAUGHT] += 1
				var escaped: Array[String] = []
				for heading in HEADINGS:
					if not _chase(t, city, def, start, her, heading):
						escaped.append("%s" % heading)
				if not escaped.is_empty():
					walked[A_WALK_ESCAPES] += 1
					print("[grassy-goose] seed %d day %d: walking %s escapes him from %s off her"
							% [seed_value, day, ", ".join(escaped), start - her])
			director.free()
		city.free()
	if late:
		for day in DAYS:
			var all: Array = delays[day]
			var at_once := 0
			var never := 0
			var worst := 0.0
			for seconds: float in all:
				at_once += int(seconds >= 0.0 and seconds < LATE_STEP * 1.5)
				never += int(seconds < 0.0)
				worst = maxf(worst, seconds)
			print("GG LATE day %d: %d cases, badge at once %d, later %d, never %d, latest %.1fs" % [day, all.size(),
					at_once, all.size() - at_once - never, never, worst])
		t.check(true, "probe ran")
		return
	print("\n== grassy-goose: where a touched target's robber starts, %d seeds ==" % SEEDS_TO_SWEEP)
	print("| day | across the street | above/below, clear run | beside, clear run | no clear run at all | no legal start | no task |")
	print("|---|---|---|---|---|---|---|")
	for day in DAYS:
		var tally: Array = starts[day]
		print("| %d | %d | %d | %d | %d | %d | %d |" % [day, tally[ACROSS], tally[ABOVE_BELOW],
				tally[BESIDE], tally[NO_CLEAR_RUN], tally[NO_START], tally[NO_TASK]])
	print("\n== grassy-goose: walking away from him ==")
	print("| day | cases with a start | run through a district door | standing still is caught | a walk escapes |")
	print("|---|---|---|---|---|")
	for day in DAYS:
		var walked: Array = walks[day]
		print("| %d | %d | %d | %d | %d |" % [day, walked[CASES], walked[THROUGH_THE_DOOR],
				walked[STOOD_CAUGHT], walked[A_WALK_ESCAPES]])
	t.check(true, "probe ran")

## Where she stands when the day's trap is sent — see the class doc. Day 9 is two places, one on
## each side of the door's line; every other day one.
func _where_she_stands(city: City, director: ResistanceDirector, day: int) -> Array[Vector2]:
	var her := director.contact_position()
	if day != 9:
		if not city.map().is_walkable(city.map().world_to_tile(her)):
			her += Vector2(0.0, Tuning.TILE_SIZE)
		return [her]
	var hut: EventPlan = null
	for body in city.streets().region_plan().door_plans():
		if body.detains_again() and body.placed_at().distance_to(her) < 0.5:
			hut = body
	if hut == null:
		return [her]
	var out := hut.obstructs_within() + Tuning.PLAYER_BODY_RADIUS \
			+ CheckpointController.CHECKPOINT_RELEASE_MARGIN
	return [hut.placed_at() + hut.faces() * out, hut.placed_at() - hut.faces() * out]

## `_draw_arrival_position()` asked with the day's view looked through about `her`, the
## unrotated 640x360 screen round her.
func _draw(director: ResistanceDirector, her: Vector2, def: EventDef,
		front_door: bool) -> SpawnSiting.Start:
	director._events.visible_view().look(Rect2(her - Tuning.VIEW_HALF_EXTENT,
			Tuning.VIEW_HALF_EXTENT * 2.0), null)
	return director._draw_arrival_position(director._rng, her, def, front_door)

## The trap sent as the director sends it, with her walking home from `her`: `[seconds to his badge, seconds to him,
## whether his run at her was clear as he came]`, -1 for a badge or a man that never did.
func _how_late(city: City, director: ResistanceDirector, her: Vector2, def: EventDef,
		front_door: bool) -> Array:
	var events := RunCity.events(city)
	var walks := Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)
	var navigator := Navigator.new(city.map())
	var route := navigator.path(her, city.map().doorstep_world_position(), walks)
	var at := [her]
	events.visible_view().look(Rect2(her - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0), null)
	events._warnings.clear()
	var came := [-1.0, -1.0, 0]
	var clock := [0.0]
	var search := func(standing: Vector2, prefer: Vector2) -> SpawnSiting.Start:
		return director._draw_arrival_position(director._rng, standing, def, front_door, prefer)
	var arrive := func(place: Vector2, standing: Vector2, _start: SpawnSiting.Start) -> void:
		came[1] = clock[0]
		came[2] = int(navigator.clear_line(place, standing, Mover.on_foot(EventInstance.FIGURE_RADIUS)))
	var badge := func() -> void: came[0] = clock[0]
	events._warnings.send_from_out_of_sight(def, her, events.spawn_siting(), search, arrive, badge)
	var leg := 0
	# Where no whole way home is found (the search is bounded), she walks the streets instead, turning where hers ends.
	var heading := Vector2.LEFT if her.x > city.map().doorstep_world_position().x else Vector2.RIGHT
	while clock[0] < LATE_FOR and came[1] < 0.0:
		clock[0] += LATE_STEP
		var pace := Tuning.WALK_SPEED * LATE_STEP
		while pace > 0.0 and leg < route.size():
			var to: Vector2 = route[leg]
			var gap: float = (at[0] as Vector2).distance_to(to)
			if gap <= pace:
				at[0] = to
				pace -= gap
				leg += 1
			else:
				at[0] += (at[0] as Vector2).direction_to(to) * pace
				pace = 0.0
		if route.is_empty():
			var step := _her_step(city.map(), at[0], heading * Tuning.WALK_SPEED * LATE_STEP)
			if step.length() < 0.5:
				heading = heading.orthogonal()
			at[0] += step
		var here: Vector2 = at[0]
		events.visible_view().look(Rect2(here - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0), null)
		events._warnings.run(LATE_STEP, here)
	events._warnings.clear()
	return came

## Whether the straight run from `start` to `her` crosses the line of any of today's district-door
## bodies, the question `CheckpointController.watch_the_door_lines()` asks of her own steps.
func _runs_through_a_door(city: City, start: Vector2, her: Vector2) -> bool:
	var plan := city.streets().region_plan()
	if not plan:
		return false
	for body in plan.door_plans():
		if DoorLine.crossed_by(body.placed_at(), body.faces(), body.obstructs_within(),
				start, her):
			return true
	return false

## A `robber_giving_chase` started at `start` against her at `her`, walking `heading` at
## `Tuning.WALK_SPEED` (standing still for `Vector2.ZERO`), for his whole notice and chase. Whether
## he catches her.
func _chase(t: TestRunner, city: City, def: EventDef, start: Vector2, her_at: Vector2, heading: Vector2) -> bool:
	var chaser_where := WhereSheIs.nowhere()
	var chaser := EventInstance.new()
	chaser.setup(def, start, PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).on(city.map()) \
				.hearing(chaser_where))
	t.add_child(chaser)
	chaser.set_process(false)
	var her := her_at
	var caught := false
	var elapsed := 0.0
	var limit := def.telegraphs_for() + def.lasts_for() + 1.0
	while elapsed < limit and not chaser.is_gone() and not chaser.is_on_its_way_out():
		her += _her_step(city.map(), her, heading * Tuning.WALK_SPEED * STEP)
		chaser_where.tell(her)
		chaser.step(STEP)
		elapsed += STEP
		if chaser.is_lethal_at(her):
			caught = true
			break
	chaser.free()
	return caught

## Her own step, sliding along a wall on whichever axis is still open — the probe's stand-in for
## her body's `move_and_slide()`.
func _her_step(map: CityMap, from: Vector2, delta: Vector2) -> Vector2:
	if delta.is_zero_approx() or map.is_walkable(map.world_to_tile(from + delta)):
		return delta
	for along: Vector2 in [Vector2(delta.x, 0.0), Vector2(0.0, delta.y)]:
		if not along.is_zero_approx() and map.is_walkable(map.world_to_tile(from + along)):
			return along
	return Vector2.ZERO

func _rng(seed_value: int, day: int, stream: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d:%s" % [seed_value, day, stream])
	return rng
