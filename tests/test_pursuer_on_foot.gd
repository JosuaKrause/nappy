extends RefCounted
## The pursuer on foot: the one a torn poster's pursuit marble sends at her at once from off screen,
## a policeman through day 8 and a guardsman from day 9.
##
## The player's words *(inbox #591 in olive-hedgehog: "the poster pursuit should not be placed! it
## should happen instantly with the pursuer spawning off-screen! and it should be a proper pursuer
## not a police car -- maybe a policeman on foot?" · "the poster tear marble bag is a completely
## separate marble bag than the event marbles. nothing influences across them. the pursuer is not a
## scheduled event. it is instant! policemen get switched to guardman on day 9."; merry-stork, his
## catch: "Ends the day (Recommended)")*. A real `City` stands under every check that sends one,
## with a stand-in for her in the `"player"` group, the one thing `EventManager` asks of her here.
##
## **Its cities come from the cache of generated cities** (`tests/city_map_cache.gd`): each
## seed's city is generated once in the test process and every case is handed a copy of its own,
## the same city `CityGenerator.generate()` builds for the seed. **Two cases stand on drawn streets**
## (`StreetMap.full()`): the car's stop in a junction box and the whole encounter's cost. Each asks of the
## street only a carriageway lane and the junction boxes along it, so it names its lane and finds no city
## that happens to lay one; the whole encounter stands the manager on them with no city round it
## (`StreetEvents.over()`). The other cases keep a generated city, each for the reason its comment gives: a
## real `City` and the manager's own steps over the streets the generator made. What the whole encounter
## costs over the real patrol routes of generated cities is a measurement, read by
## `tests/probes/gentle_otter_whole_encounter.gd`.

const MapCache := preload("res://tests/city_map_cache.gd")
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEED := 4242
const STEP := 1.0 / 60.0
## The seconds a tick of her walk covers (`_what_the_walk_hands_her()`): the director's clock turns
## on the tick, so what is asked of it is her walking, not a frame's.
const WALK_TICK := 0.1

func run(t: TestRunner) -> void:
	_test_the_two_rows_are_the_task_robbers_chase_in_a_uniform(t)
	_test_neither_is_ever_the_schedulers(t)
	await _test_day_8_is_a_policeman_and_day_9_a_guardsman(t)
	await _test_a_pursuit_marble_sends_him_at_once_from_off_screen_already_chasing(t)
	await _test_no_pursuer_comes_from_behind_something_shut(t)
	await _test_a_second_marble_while_he_is_after_her_sends_nobody(t)
	await _test_a_tear_and_its_pursuer_move_nothing_the_day_draws(t)
	_test_walking_away_is_caught_before_the_cap_and_running_shakes_him_off(t)
	_test_his_catch_ends_the_day_with_its_own_line(t)
	_test_the_man_out_of_the_car_owes_the_pursuit_contract(t)
	_test_his_stop_costs_her_and_never_ends_a_calm_day_by_itself(t)
	_test_he_waits_outside_a_hold_to_stop_her(t)
	_test_an_investigating_car_stops_on_its_road_and_a_policeman_gets_out(t)
	await _test_the_whole_encounter_from_calm_costs_what_its_lane_gives(t)
	_test_an_investigating_car_never_stops_in_a_junction_box(t)
	_test_the_car_does_not_notice_her_through_a_building(t)
	_test_the_hunting_vans_hunt_on_foot(t)
	_test_no_vehicle_pursues_her(t)
	_test_a_hunting_van_stops_and_lets_men_out(t)
	_test_a_hunting_van_waits_for_its_men(t)
	await _test_walking_into_the_van_mans_raised_hand_on_the_real_meter(t)

# ------------------------------------------------------------------ the rig ---

## A real city on `SEED`'s map in the tree, over a run of its own (`RunCity.started_run()`), its
## events told it is `day`, and a stand-in for her at a sidewalk beside a building, returned as
## `[city, her]`. She is a body the events can read a velocity off (`EventsAhead.place_what_is_owed_ahead()`
## asks for a `CharacterBody2D`), standing still unless a check gives her one.
func _city_with_her(t: TestRunner, day: int) -> Array:
	var map := MapCache.of(SEED)
	var run := RunCity.started_run(SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, map)
	# The manager is told which day it is by a walk with nothing planned in it (`start_recipe()`): the
	# checks plant what they watch themselves, and no day's seals or doors come with it.
	var no_plans: Array[EventPlan] = []
	RunCity.events(city).start_recipe(no_plans, DaySpec.for_day(day), day, Vector2.ZERO)
	var her := CharacterBody2D.new()
	her.add_to_group("player")
	RunCity.events(city).use_player(her)
	t.add_child(her)
	her.global_position = _a_sidewalk(map)
	return [city, her]

## How far along her street from her the home block is nowhere beside it (`_a_sidewalk()`), in tiles.
const _AWAY_FROM_HOME := 6

## Whether no tile within `_AWAY_FROM_HOME` along the row of `tile`, nor on the rows either side of it, is on
## the home block.
static func _away_from_home(map: CityMap, tile: Vector2i) -> bool:
	for dx in range(-_AWAY_FROM_HOME, _AWAY_FROM_HOME + 1):
		for dy in range(-1, 2):
			if map.is_on_home_block(tile + Vector2i(dx, dy)):
				return false
	return true

## The centre of a sidewalk tile on an east-west street, well inside the map and off the home block,
## with the home block nowhere beside it for `_AWAY_FROM_HOME` tiles along the street either way, so
## nothing a case stands along from her stands at the home's door.
func _a_sidewalk(map: CityMap) -> Vector2:
	var middle := map.size_in_tiles() / 2
	for radius in range(0, 40):
		for dx in range(-radius, radius + 1):
			var tile := middle + Vector2i(dx, radius)
			if map.tile_at(tile) == GameEnums.TileType.SIDEWALK and _away_from_home(map, tile) \
					and map.pavement_inward(tile).y != 0:
				return map.tile_to_world(tile)
	return map.tile_to_world(middle)

## The manager over `map` (`StreetEvents.over()`) in a run of its own (`RunCity.started_run()`), its events
## told it is `day`, and a stand-in for her at `at`, returned as `[manager, her]`. She is a body the events can
## read a velocity off (`EventsAhead.place_what_is_owed_ahead()` asks for a `CharacterBody2D`), standing still
## unless a check gives her one. No city stands round them: a case on drawn streets asks of the map only what
## the manager does.
func _manager_with_her(t: TestRunner, map: CityMap, day: int, at: Vector2) -> Array:
	var events := StreetEvents.over(t, map, RunCity.started_run(SEED), DayStreets.new(), INF)
	var no_plans: Array[EventPlan] = []
	events.start_recipe(no_plans, DaySpec.for_day(day), day, Vector2.ZERO)
	var her := CharacterBody2D.new()
	her.add_to_group("player")
	events.use_player(her)
	t.add_child(her)
	her.global_position = at
	return [events, her]

func _free_manager(events: EventManager, her: Node2D) -> void:
	her.free()
	events.free()

func _done(city: City, her: Node2D) -> void:
	her.free()
	city.free()

## The pursuer a torn poster sent, in the world, or null: the instance of either on-foot row, which no
## scheduler places, so it is the one a pursuit marble sent.
func _the_pursuer_sent(city: City) -> EventInstance:
	for instance in RunCity.events(city).instances():
		if instance.row_id() in ["policeman_giving_chase", "guardsman_giving_chase"]:
			return instance
	return null

## Runs his warning down on real physics ticks of `STEP` seconds, with her standing where she
## is: the manager's own tick runs the board (`EventManager._tick_the_events()`), and the wait
## ends on the tick that takes the badge down, for a second at most. Answers how many ticks it
## took.
func _run_the_warning(t: TestRunner, city: City) -> int:
	var events := RunCity.events(city)
	var passed := [0]
	var down := func(ticks: int) -> bool:
		passed[0] = ticks
		return events.pending_warnings().is_empty()
	await PhysicsTicks.pass_ticks_faster(t, _ticks_in_a_second(), PhysicsTicks.FASTER, down,
			_scale())
	return passed[0]

## The speed that makes every physics tick cover `STEP` seconds.
func _scale() -> float:
	return STEP * Engine.physics_ticks_per_second

## The ticks a second of `STEP` seconds each takes.
func _ticks_in_a_second() -> int:
	return PhysicsTicks.ticks_for(1.0, _scale())

# ------------------------------------------------------------------ the rows ---

## Every number of each is the task robber's (`robber_giving_chase`): his field, his 175.5px/s, his
## 26px catch and 143px lunge, the dog's half-second badge, no telegraph, the 30s cap — and his
## catch that ends the day. Only the picture and the id are their own.
func _test_the_two_rows_are_the_task_robbers_chase_in_a_uniform(t: TestRunner) -> void:
	var robber := Shipped.rows().by_id("robber_giving_chase")
	for id: String in ["policeman_giving_chase", "guardsman_giving_chase"]:
		var def := Shipped.rows().by_id(id)
		t.check(def != null, "the catalogue carries '%s'" % id)
		if not def:
			continue
		t.check(def.warning().is_warned_first() and def.starts_by(PursuitSpec.Start.ARRIVES_CHASING) and def.telegraphs_for() == 0.0,
				"'%s' is warned of before it exists and arrives chasing, with no closing in" % id)
		t.check(is_equal_approx(def.warned_for(), robber.warned_for())
				and def.warned_for() <= Tuning.WARNING_ALONE_MAX,
				"'%s' has the robber's %.1fs badge" % [id, robber.warned_for()])
		t.check(is_equal_approx(def.lasts_for(), Tuning.PURSUIT_TIME),
				"'%s' chases for the %.0fs cap" % [id, Tuning.PURSUIT_TIME])
		t.check(def.pursues() and is_equal_approx(def.chase_speed(), robber.chase_speed())
				and is_equal_approx(def.lethal_reach(), robber.lethal_reach())
				and is_equal_approx(def.standoff_reach(), robber.standoff_reach())
				and is_equal_approx(def.peak(), robber.peak())
				and is_equal_approx(def.heard_within(), robber.heard_within()),
				"'%s' chases, catches and costs exactly as the task's robber" % id)
		t.check(def.ground_shape() != null and is_equal_approx(def.ground_shape().reach(), robber.ground_shape().reach()),
				"'%s' stands on the robber's own shape" % id)
		t.check(def.validate(), "'%s' passes the catalogue's own contracts" % id)

## Never placed by the scheduler and never in the day's queue: no day of the run, at any heat,
## offers either to the roll, its stream or its budget.
func _test_neither_is_ever_the_schedulers(t: TestRunner) -> void:
	for id: String in ["policeman_giving_chase", "guardsman_giving_chase"]:
		var offered := false
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			for heat in EventCatalogue.heat_levels():
				for def in Shipped.rows().available_on(day, heat):
					offered = offered or def.id() == id
		t.check(not offered, "no day of the run, at any heat, offers '%s' to the scheduler" % id)

# ------------------------------------------------------------- day 8, day 9 ---

## "policemen get switched to guardman on day 9": through day 8 a policeman, from day 9 the guard,
## as the row and as what a pursuit marble actually sends.
func _test_day_8_is_a_policeman_and_day_9_a_guardsman(t: TestRunner) -> void:
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		var expected := "guardsman_giving_chase" if day >= 9 else "policeman_giving_chase"
		t.check(Shipped.rows().on_foot_on(DaySpec.for_day(day)).id() == expected,
				"day %d's pursuer on foot is %s" % [day, expected])
	for day: int in [8, 9]:
		var rig := _city_with_her(t, day)
		var city: City = rig[0]
		var her: Node2D = rig[1]
		RunCity.events(city).send_a_pursuer()
		await _run_the_warning(t, city)
		var sent := _the_pursuer_sent(city)
		var expected: EventDef.Look = EventDef.Look.GUARDSMAN_GIVING_CHASE if day == 9 \
				else EventDef.Look.POLICEMAN_GIVING_CHASE
		t.check(sent != null and sent.row().picture() == expected,
				"on day %d a pursuit marble sends %s" % [day,
				"a guardsman" if day == 9 else "a policeman"])
		_done(city, her)

# --------------------------------------------------------------- at once ---

## A pursuit marble drawn with something shut all round her: no badge and nobody, and once it is open and she has walked a
## tile, the badge, since he is owed.
func _test_no_pursuer_comes_from_behind_something_shut(t: TestRunner) -> void:
	var rig := _city_with_her(t, 6)
	var city: City = rig[0]
	var her: Node2D = rig[1]
	var events := RunCity.events(city)
	RingedIn.shut(city.map(), her.global_position)
	events.send_a_pursuer()
	t.check(events.pending_warnings().is_empty() and _the_pursuer_sent(city) == null,
			"with every way to her shut, no badge goes up and nobody is sent")
	RingedIn.open(city.map())
	her.global_position += Vector2(0.0, Tuning.TILE_SIZE * 1.5)
	await PhysicsTicks.pass_ticks_faster(t, _ticks_in_a_second() * 3, PhysicsTicks.FASTER, func(_ticks: int) -> bool:
		return not events.pending_warnings().is_empty(), _scale())
	t.check(events.pending_warnings().size() == 1, "opened, he is still owed and his badge goes up")
	_done(city, her)

## **At once, from off screen, already chasing**: the badge is up the moment the marble is drawn,
## with her standing still at the wall — no wait for a heading or a street — and nothing in the
## world; once its half second is up he is created wholly out of her sight, with a clear run at her,
## chasing from his first frame, and the counter is told once.
func _test_a_pursuit_marble_sends_him_at_once_from_off_screen_already_chasing(t: TestRunner) -> void:
	var rig := _city_with_her(t, 6)
	var city: City = rig[0]
	var her: Node2D = rig[1]
	var told := [0]
	var on_sent := func() -> void: told[0] += 1
	EventBus.poster_pursuit_sent.connect(on_sent)
	var before := RunCity.events(city).instances().size()
	var account: Array[String] = []
	RunCity.events(city).world.surroundings().tracing_to(RecordingTrace.new(account))
	RunCity.events(city).send_a_pursuer()
	EventBus.poster_pursuit_sent.disconnect(on_sent)
	var warnings := RunCity.events(city).pending_warnings()
	t.check(warnings.size() == 1 and warnings[0].row().id() == "policeman_giving_chase",
			"the badge is up the moment the marble is drawn, with her standing still")
	t.check(RunCity.events(city).instances().size() == before and _the_pursuer_sent(city) == null,
			"and nothing is in the world yet")
	t.check(told[0] == 1, "the counter's poster-pursuit goes out as he is sent (%d)" % told[0])
	await _run_the_warning(t, city)
	var sent := _the_pursuer_sent(city)
	t.check(sent != null, "once the badge's time is up he is in the world")
	var starts_clear := func(line: String) -> bool:
		return line.begins_with("roll poster tear: a policeman sent after her") \
				and line.ends_with("(a clear run at her)")
	t.check(account.any(starts_clear),
			"and, from a sidewalk in the city, his start has a clear run at her (%s)" % [account])
	if sent:
		var view := SpawnSiting.seen_from(RunCity.events(city).visible_view(), her.global_position)
		# The tick that made him gave him his first step, which a creation is read before: where
		# he was made is one stride back along the way he is going (`travel_velocity()`).
		var made_at := sent.global_position - sent.travel_velocity() * STEP
		t.check(SpawnSiting.is_out_of_sight(view, EventFootprints.footprint_of(sent.row()),
				her.global_position, made_at),
				"created wholly out of her sight (%.0fpx off)"
				% sent.global_position.distance_to(her.global_position))
		t.check(sent.was_warned_of() and not sent.is_telegraphing() and not sent.is_waiting(),
				"already chasing from his first frame, with no closing in")
		t.check(not RunCity.events(city).plans().any(func(plan: EventPlan) -> bool:
				return RunCity.events(city).event_of(plan) == sent), "and outside the day's plan")
	_done(city, her)

## One at a time: a second pursuit marble while his badge is up, or while he is after her, sends
## nobody more and tells the counter nothing; once he has given up, the next marble sends the next.
func _test_a_second_marble_while_he_is_after_her_sends_nobody(t: TestRunner) -> void:
	var rig := _city_with_her(t, 6)
	var city: City = rig[0]
	var her: Node2D = rig[1]
	var told := [0]
	var on_sent := func() -> void: told[0] += 1
	EventBus.poster_pursuit_sent.connect(on_sent)
	RunCity.events(city).send_a_pursuer()
	RunCity.events(city).send_a_pursuer()
	t.check(RunCity.events(city).pending_warnings().size() == 1 and told[0] == 1,
			"a second marble while his badge is up sends nobody (%d warnings, %d told)"
			% [RunCity.events(city).pending_warnings().size(), told[0]])
	await _run_the_warning(t, city)
	var first := _the_pursuer_sent(city)
	RunCity.events(city).send_a_pursuer()
	t.check(RunCity.events(city).pending_warnings().is_empty() and told[0] == 1,
			"nor while he is after her")
	if first:
		first.give_up_the_chase()
	RunCity.events(city).send_a_pursuer()
	t.check(RunCity.events(city).pending_warnings().size() == 1 and told[0] == 2,
			"once he has given up, the next marble sends the next one")
	EventBus.poster_pursuit_sent.disconnect(on_sent)
	_done(city, her)
	# A city of its own for the escape, where nothing is after her or owed yet, so what refuses
	# him is the escape's walk (`DaySpec.sends_a_pursuer_for_a_torn_poster()`) and not the pursuer already sent.
	rig = _city_with_her(t, 6)
	city = rig[0]
	her = rig[1]
	RunCity.events(city).use_the_spec(DaySpec.for_section(DaySpec.Section.CITY,
			RunConfig.FINALE_LENGTH_SECONDS))
	RunCity.events(city).send_a_pursuer()
	t.check(RunCity.events(city).pending_warnings().is_empty(), "and during the escape nobody is sent")
	_done(city, her)

## **"nothing influences across them"**: on a planned day, sending him and running his warning
## leaves the director's owed queue, its clock, its route bag and the day's stream exactly where
## they were. Read as the day it makes: two cities on the same map and the same run seed start day 6
## alike; in one a pursuer is sent and his warning run down, and then she walks the same minute in
## both with the director asked as the game asks it every tick
## (`EventsAhead.place_what_is_owed_ahead()`). The two days tell the run log the same `ahead`
## lines, one after another at the same place, and leave the same number owed and the same plan,
## and the day's stream stands where it stood. A queue, a clock or a bag he had moved would hand
## her another event, or the same one at another moment.
func _test_a_tear_and_its_pursuer_move_nothing_the_day_draws(t: TestRunner) -> void:
	var days: Array[Dictionary] = []
	for sends: bool in [false, true]:
		var rig := _city_with_her(t, 6)
		var city: City = rig[0]
		var her: CharacterBody2D = rig[1]
		# The two days are compared line for line, and a line that says a unit was drawn before its
		# draw was worked out ahead (`EventsAhead`) depends on how many steps fit a frame's 2 ms:
		# a clock that never spends the budget, one frame a physics tick, makes it the day's alone.
		RunCity.events(city).use_clock(func() -> int: return 0,
				func() -> int: return Engine.get_physics_frames())
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d:%d" % [SEED, 6])
		var consumed: Array[String] = []
		var spec := DaySpec.for_day(6)
		RigStreets.begin(city.streets(), city.map(), spec)
		RunCity.events(city).start_day(spec, rng, consumed, her.global_position)
		var owed_at_dawn := RunCity.events(city).owed_ahead()
		var plans := RunCity.events(city).plans().size()
		var state := rng.state
		# Both days pass the same second of ticks before she walks on, so the clock every moving
		# thing keeps is the same in both and only the tear differs.
		var waited := 0
		if sends:
			RunCity.events(city).send_a_pursuer()
			waited = await _run_the_warning(t, city)
			t.check(_the_pursuer_sent(city) != null, "on a planned day he is sent")
			t.check(RunCity.events(city).owed_ahead() == owed_at_dawn and rng.state == state,
					"the day's owed queue and its stream are untouched at once")
		await PhysicsTicks.pass_ticks_faster(t, _ticks_in_a_second() - waited,
				PhysicsTicks.FASTER, Callable(), _scale())
		var handed := await _what_the_walk_hands_her(t, city, her, 120.0)
		days.append({"city": city, "her": her, "handed": handed,
				"owed": RunCity.events(city).owed_ahead(),
				"plans": RunCity.events(city).plans().size(),
				"stream": rng.state, "plans_at_dawn": plans})
	var plain: Dictionary = days[0]
	var torn: Dictionary = days[1]
	t.check((plain["handed"] as Array).size() >= 2,
			"the plain day hands her events to compare (%d)" % (plain["handed"] as Array).size())
	t.check(plain["handed"] == torn["handed"],
			"the same `ahead` lines, in the same order, on the day with a tear "
			+ "(%s, then %s)" % [plain["handed"], torn["handed"]])
	t.check(plain["owed"] == torn["owed"] and plain["stream"] == torn["stream"],
			"and as many still owed (%d, then %d), the stream where it was"
			% [plain["owed"], torn["owed"]])
	t.check(torn["plans"] == plain["plans"],
			"and nothing joins the day's plan (%d, then %d, from %d)"
			% [plain["plans"], torn["plans"], plain["plans_at_dawn"]])
	for day in days:
		_done(day["city"], day["her"])

## What the director puts in front of her as she walks `seconds` along the east-west street she
## stands on (`_a_sidewalk()`), turning at the map's edges, a tick at a time as the manager's tick
## asks it: she walks rather than marking time, since a row the director sends ahead of her is
## sent only where she is has ground for it (a sidewalk, a carriageway), its marble spent as it is
## drawn and the row waiting for a later turn of the director's clock, and standing still turns no
## clock at all. Read where the game writes it: each line the events tell the run log under the kind
## `ahead` (a row sent at her, a place put on her route), since the streaming also brings in the
## day's planned events on her way, which the director did not put there. The torn poster's pursuer
## is no line of it.
func _what_the_walk_hands_her(t: TestRunner, city: City, her: CharacterBody2D,
		seconds: float) -> Array[String]:
	var events := RunCity.events(city)
	var told: Array[String] = []
	events.world.surroundings().tracing_to(RecordingTrace.new(told))
	her.velocity = Vector2(Tuning.WALK_SPEED, 0.0)
	var width := city.map().world_size().x
	# Real physics ticks of `WALK_TICK` seconds, the manager's own tick in the game's order; after
	# each she is moved on. Ticks of `STEP` take 7,200 of them where these take 1,200, and the whole
	# suite two and a half times as long.
	var scale := WALK_TICK * Engine.physics_ticks_per_second
	var each := func(_ticks: int) -> bool:
		her.global_position += her.velocity * WALK_TICK
		if her.global_position.x < Tuning.TILE_SIZE * 2.0 \
				or her.global_position.x > width - Tuning.TILE_SIZE * 2.0:
			her.velocity = -her.velocity
		return false
	await PhysicsTicks.pass_ticks_faster(t, PhysicsTicks.ticks_for(seconds, scale),
			PhysicsTicks.FASTER, each, scale)
	her.velocity = Vector2.ZERO
	var handed: Array[String] = []
	for line in told:
		if line.begins_with("ahead "):
			handed.append(line)
	return handed

# ------------------------------------------------------------- the chase ---

## Walking straight away from him, from just out of sight above her, he catches her well within
## `Tuning.PURSUIT_TIME`, never giving up; running away as he is created, he gives up within a
## second. A bare instance, created as `EventManager.spawn_warned()` creates him.
func _test_walking_away_is_caught_before_the_cap_and_running_shakes_him_off(t: TestRunner) -> void:
	for id: String in ["policeman_giving_chase", "guardsman_giving_chase"]:
		var def := Shipped.rows().by_id(id)
		for running: bool in [false, true]:
			var pursuer_where := WhereSheIs.nowhere()
			var pursuer := EventInstance.new()
			pursuer.setup(def, Vector2(0.0, -Offscreen.min_boundary() - 40.0),
					PackedVector2Array(), Vector2.RIGHT,
					EventSurroundings.new().reading(Shipped.rows()) \
					.hearing(pursuer_where))
			pursuer.arrive_from_its_warning()
			pursuer.restore(EventSave.new(EventSpawner.age_when_warned(def), 0.0))
			var at := Vector2.ZERO
			var elapsed := 0.0
			var caught := INF
			var speed := Tuning.RUN_SPEED if running else Tuning.WALK_SPEED
			while elapsed < def.lasts_for() + 1.0:
				at += Vector2.DOWN * speed * STEP
				pursuer_where.tell(at, Vector2.INF, null, running)
				pursuer.step(STEP)
				elapsed += STEP
				if pursuer.is_lethal_at(at):
					caught = elapsed
					break
				if pursuer.is_on_its_way_out() or pursuer.is_gone():
					break
			if running:
				t.check(pursuer.has_given_up() and caught == INF and elapsed < 1.0,
						"'%s': running away, he gives up within a second (%.2fs)" % [id, elapsed])
			else:
				t.check(caught < def.lasts_for() and not pursuer.has_given_up(),
						"'%s': walking away, he catches her at %.1fs, before the %.0fs cap"
						% [id, caught, def.lasts_for()])
			pursuer.free()

## His catch ends the day, and the day says who it was.
func _test_his_catch_ends_the_day_with_its_own_line(t: TestRunner) -> void:
	for id: String in ["policeman_giving_chase", "guardsman_giving_chase"]:
		var line: String = Texts.HARD_FAIL_TEXT.get(id, "")
		t.check(line != "", "'%s' has its own loss line" % id)

# ----------------------------------------------------------- out of the car ---

## The man an investigating patrol car lets out is the day's pursuer on foot, met in her view:
## not warned of from off screen and not arriving chasing, but standing where he got out with his
## hand raised for the badge's heads-up — `Tuning.WARNING_ALONE_MAX`, at least
## `Tuning.OFFSCREEN_WARNING_MIN` (inbox #764 in minty-lemur) — and then chasing under the pursuit contract, which
## `validate()` holds him to. **His catch is a stop, never the end of the
## day** *(inbox #669 in coral-lark: "it needs to give a substantial cost but not lethal directly")*: standing
## beside him she is reached only after his notice, and stopped rather than struck.
func _test_the_man_out_of_the_car_owes_the_pursuit_contract(t: TestRunner) -> void:
	for day: int in [8, 9]:
		var out := Shipped.rows().man_out_of(Shipped.investigating_patrol(), DaySpec.for_day(day))
		var own := Shipped.rows().on_foot_on(DaySpec.for_day(day))
		t.check(out.id() == own.id() and out.picture() == own.picture(),
				"day %d: the man out of a patrol car is %s" % [day, own.id()])
		t.check(not out.ends_the_day() and is_equal_approx(out.pursuit().stop_excitement(),
				EventCatalogue.OFFICER_STOP_EXCITEMENT),
				"day %d: and his catch is a stop of %.0f points, never the end of the day"
				% [day, out.pursuit().stop_excitement()])
		t.check(not out.warns_before_it_exists() and not out.starts_by(PursuitSpec.Start.ARRIVES_CHASING),
				"day %d: he gets out in her view, with no off-screen badge" % day)
		t.check(out.starts_by(PursuitSpec.Start.SETS_OFF_BESIDE_HER) and out.pursuit().stands_for_its_notice()
				and is_equal_approx(out.telegraphs_for(), Tuning.WARNING_ALONE_MAX)
				and out.telegraphs_for() >= Tuning.OFFSCREEN_WARNING_MIN,
				"day %d: he stands with his hand raised for a %.1fs heads-up before he chases"
				% [day, out.telegraphs_for()])
		t.check(out.validate(), "day %d: and the pursuit contract holds him" % day)
		var her := Vector2.ZERO
		var man_where := WhereSheIs.nowhere()
		var man := EventInstance.new()
		man.setup(out, Vector2(60.0, 0.0), PackedVector2Array(), Vector2.RIGHT,
				EventSurroundings.new().reading(Shipped.rows()).hearing(man_where))
		var stopped := INF
		var struck := false
		var elapsed := 0.0
		while elapsed < out.telegraphs_for() + 4.0:
			man_where.tell(her)
			man.step(STEP)
			elapsed += STEP
			struck = struck or man.is_lethal_at(her)
			if man.has_stopped_her():
				stopped = elapsed
				break
		t.check(stopped >= out.telegraphs_for() and stopped < INF,
				"day %d: standing beside him, he reaches her only after his notice (%.2fs)"
				% [day, stopped])
		t.check(not struck, "day %d: and his catch never strikes her" % day)
		man.free()

## **What reaching her costs** *(inbox #669 in coral-lark, the player: "we make it somewhat costly" · "it needs
## to give a substantial cost but not lethal directly" · "well if the excitement meter is already
## high it can be lethal")*: substantial — over a conversation's cost and over three contacts — and
## under the whole meter, so it never ends a calm day by itself, but more than the push at the cap
## that ends a high one (`Baby.EXCITEMENT_OVERFLOW_TO_CRY`). Measured off his own field: standing
## beside him through the stop she takes the whole of it, and walking straight away the moment he
## reaches her takes little of it off — it is a moment, not a place; after the stop he charges
## nothing, walking back.
func _test_his_stop_costs_her_and_never_ends_a_calm_day_by_itself(t: TestRunner) -> void:
	var stop := EventCatalogue.OFFICER_STOP_EXCITEMENT
	var contact := Crowd.BUMP_INTENSITY * Crowd.BUMP_DURATION * 0.5
	t.check(stop > Tuning.CHAT_EXCITEMENT and stop > 3.0 * contact,
			"a stop (%.0f) costs more than a conversation (%.0f) and three contacts (%.1f each)"
			% [stop, Tuning.CHAT_EXCITEMENT, contact])
	t.check(stop < Tuning.METER_MAX, "and less than the whole meter, so a calm day survives it")
	t.check(stop > Baby.EXCITEMENT_OVERFLOW_TO_CRY,
			"but more than the push at the cap, so a meter already high can be ended by it")
	var out := Shipped.rows().man_out_of(Shipped.investigating_patrol(), DaySpec.for_day(8))
	for walks_away: bool in [false, true]:
		var man_where := WhereSheIs.nowhere()
		var man := EventInstance.new()
		man.setup(out, Vector2(60.0, 0.0), PackedVector2Array(), Vector2.RIGHT,
				EventSurroundings.new().reading(Shipped.rows()).hearing(man_where))
		var her := Vector2.ZERO
		var landed := 0.0
		var after := 0.0
		var elapsed := 0.0
		while elapsed < out.telegraphs_for() + 8.0 and not man.is_gone():
			man_where.tell(her)
			man.step(STEP)
			elapsed += STEP
			if man.has_stopped_her() and not man.is_on_its_way_out():
				landed += man.source().contribution_at(her) * STEP
				if walks_away:
					her += Vector2.LEFT * Tuning.WALK_SPEED * STEP
			elif man.is_on_its_way_out():
				after += man.source().contribution_at(her) * STEP
		if walks_away:
			t.check(landed >= stop * 0.9,
					"walking away as he reaches her, she still takes %.1f of its %.0f" % [landed, stop])
		else:
			t.check(absf(landed - stop) <= 1.5,
					"standing beside him she takes the whole stop (%.1f of %.0f)" % [landed, stop])
		t.check(man.has_stopped_her() and after == 0.0,
				"and once he turns to walk back he charges nothing (%.2f)" % after)
		man.free()

## **Inside a district door's hold he waits for her**: the door's toll is all that reaches her
## there, so a stop would land nothing. Beside her through the whole hold he does not stop her; the
## frame she is let out, he does.
func _test_he_waits_outside_a_hold_to_stop_her(t: TestRunner) -> void:
	var out := Shipped.rows().man_out_of(Shipped.investigating_patrol(), DaySpec.for_day(8))
	var man_where := WhereSheIs.nowhere()
	var man := EventInstance.new()
	man.setup(out, Vector2(60.0, 0.0), PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(man_where))
	var her := Vector2.ZERO
	var elapsed := 0.0
	man_where.tell(man_where.at(), Vector2.INF, null, false, true, true)
	while elapsed < out.telegraphs_for() + 4.0:
		man_where.tell(her, Vector2.INF, null, false, true, man_where.is_held_at_a_door())
		man.step(STEP)
		elapsed += STEP
	t.check(not man.has_stopped_her() and man.global_position.distance_to(her) <= out.lethal_reach(),
			"held in a hut, he is beside her (%.0fpx) and has not stopped her"
			% man.global_position.distance_to(her))
	man_where.tell(her)
	man.step(STEP)
	t.check(man.has_stopped_her(), "let out, she is stopped at once")
	man.free()

## A lane on an east-west street off the main road, with a sidewalk tile beside it: `[lane point,
## sidewalk point]` on `map`, or empty.
func _a_lane_beside_a_sidewalk(map: CityMap) -> Array:
	for y in range(2, map.size_in_tiles().y - 2):
		for x in range(12, map.size_in_tiles().x - 12):
			var tile := Vector2i(x, y)
			if map.tile_at(tile) != GameEnums.TileType.ROAD \
					or map.tile_at(tile + Vector2i.UP) != GameEnums.TileType.SIDEWALK:
				continue
			var run := true
			for dx in range(-10, 14):
				run = run and Tile.is_road(map.tile_at(tile + Vector2i(dx, 0)))
			if run and not map.is_on_home_block(tile + Vector2i.UP):
				return [map.tile_to_world(tile), map.tile_to_world(tile + Vector2i.UP)]
	return []

## One frame of what `EventManager` does for a vehicle and its men, with her where she
## stands: the manager's own encounter step (tell everything where she is, tick every instance, let
## out whoever is owed), then the look for a day-ending catch.
func _tick(events: EventManager) -> void:
	events.step_the_encounters(STEP)
	events.check_hard_fails()

## **The investigating car stops on its road, the man gets out and pursues her, reaches her, stops
## her, walks back and gets in, and the car drives on.** On a real city, through the manager's own
## steps: a heated patrol drives its lane toward her standing on the sidewalk beside it; it stays on
## its lane every frame, stops once she is within its reach, and the day's man — a policeman on day
## 8, a guardsman on day 9 — appears at its door on her side, with no badge; the car stands while he
## is out; standing still, she is reached after his notice and stopped, and the day does not end;
## he walks back along the way he came to the door he got out of and is gone there; and the car
## drives on along its route the way it was going — never turned round on the spot in her view.
func _test_an_investigating_car_stops_on_its_road_and_a_policeman_gets_out(t: TestRunner) -> void:
	for day: int in [8, 9]:
		var rig := _city_with_her(t, day)
		var city: City = rig[0]
		var her: Node2D = rig[1]
		var spot := _a_lane_beside_a_sidewalk(city.map())
		t.check(spot.size() == 2, "found a lane beside a sidewalk")
		if spot.size() != 2:
			_done(city, her)
			return
		var lane: Vector2 = spot[0]
		her.global_position = spot[1]
		var hot := Shipped.rows().heated(Shipped.rows()
				.by_id("police_patrol"),
				Tuning.RESISTANCE_GOAL)
		var route := PackedVector2Array([lane - Vector2(280.0, 0.0), lane + Vector2(400.0, 0.0)])
		for end in route:
			t.check(Tile.is_road(city.map().tile_type_at_world(end)), "its route is on the road")
		var car := RunCity.events(city).spawn_extra(hot, route[0], route)
		var events := RunCity.events(city)
		var told: Array[String] = []
		events.world.surroundings().tracing_to(RecordingTrace.new(told))
		var off_its_lane := 0.0
		var officer: EventInstance = null
		var door := Vector2.INF
		var out_at := INF
		var stopped_her_at := INF
		var back_at := Vector2.INF
		var stopped_at := Vector2.INF
		var car_moved := 0.0
		var turned_round := false
		var drove_on := 0.0
		var called_while_driving := 0
		var not_called_while_out := 0
		var struck := [""]
		var on_struck := func(id: String) -> void: struck[0] = id
		EventBus.hard_fail_triggered.connect(on_struck)
		var elapsed := 0.0
		events.use_player(her)
		while elapsed < 30.0 and struck[0] == "" and drove_on < 40.0:
			_tick(events)
			elapsed += STEP
			off_its_lane = maxf(off_its_lane, absf(car.global_position.y - lane.y))
			turned_round = turned_round or car.facing_now().dot(Vector2.RIGHT) < 0.999
			if officer == null and MenLetOut.first_of(events, car) != null:
				officer = MenLetOut.first_of(events, car)
				# Where he was put down, the first point of his trail: this frame has already
				# stepped him toward her.
				var trail: PackedVector2Array = officer.save().state_of("EventOfficer").get("trail",
						PackedVector2Array())
				door = trail[0]
				out_at = elapsed
				stopped_at = car.global_position
				t.check(events.pending_warnings().is_empty(),
						"day %d: he gets out with no off-screen badge" % day)
				var reach := door.distance_to(car.global_position)
				t.check(reach <= car.vehicle_ground().half_extents(car.facing_now()).y + officer.ground_shape().reach() + 2.0,
						"day %d: at the car's door (%.0fpx from its middle)" % [day, reach])
			if officer and is_instance_valid(officer):
				if stopped_her_at == INF and officer.has_stopped_her():
					stopped_her_at = elapsed
				back_at = officer.global_position
			if stopped_at != Vector2.INF:
				var out := officer != null and is_instance_valid(officer) and not officer.is_gone()
				if out:
					car_moved = maxf(car_moved, car.global_position.distance_to(stopped_at))
					not_called_while_out += 0 if car.is_on_a_call() else 1
				else:
					drove_on = car.global_position.x - stopped_at.x
			if stopped_at == Vector2.INF or drove_on > 0.0:
				# The one frame it stops on may come before the frame its man is out.
				called_while_driving += 1 if car.is_on_a_call() and car.covered_in_the_last_tick() > 0.0 else 0
		EventBus.hard_fail_triggered.disconnect(on_struck)
		var expected := "guardsman_giving_chase" if day >= 9 else "policeman_giving_chase"
		t.check(off_its_lane < 0.01, "day %d: the car kept to its lane (%.2fpx off it)"
				% [day, off_its_lane])
		t.check(stopped_at != Vector2.INF
				and stopped_at.distance_to(her.global_position) <= hot.notice_within() + 0.5,
				"day %d: it stopped once close to her (%.0fpx)"
				% [day, stopped_at.distance_to(her.global_position)])
		t.check(officer != null and is_instance_valid(officer) and officer.row_id() == expected,
				"day %d: and %s got out" % [day, expected])
		t.check(car_moved < 0.01, "day %d: the car stood while he was out" % day)
		t.check(not_called_while_out == 0 and called_while_driving == 0,
				"day %d: it is on a call while he is out and on none as it drives (%d ticks out without, %d driving with)"
				% [day, not_called_while_out, called_while_driving])
		var named_by_its_row := told.filter(func(line: String) -> bool:
			return line.begins_with("ahead police_patrol stops at ") and line.ends_with("and a %s gets out"
					% Shipped.rows().on_foot_on(DaySpec.for_day(day)).noun_for(1)))
		t.check(named_by_its_row.size() == 1,
				"day %d: the run log's ahead line names the car by its row (%d of them)"
				% [day, named_by_its_row.size()])
		var his_notice := Shipped.rows().man_out_of(Shipped.investigating_patrol(),
				DaySpec.for_day(day)).telegraphs_for()
		t.check(stopped_her_at < INF and stopped_her_at - out_at >= his_notice,
				"day %d: standing still, she is reached after his notice " % day
				+ "(%.2fs) and stopped" % (stopped_her_at - out_at))
		t.check(struck[0] == "", "day %d: and the day does not end (%s)" % [day, struck[0]])
		t.check(back_at.distance_to(door) <= 1.0 and officer != null
				and (not is_instance_valid(officer) or officer.is_gone()),
				"day %d: he walked back and got in at the door he got out of (%.1fpx from it)"
				% [day, back_at.distance_to(door)])
		t.check(drove_on >= 40.0, "day %d: and then the car drove on along its route (%.0fpx)"
				% [day, drove_on])
		t.check(not turned_round, "day %d: the way it was going, never turned round" % day)
		_done(city, her)

## **The whole encounter, from a calm meter, standing still, costs what its lane's geometry gives and
## never ends the day by itself.** *(Inbox #669 in coral-lark, the player: "it needs to give a substantial cost but not
## lethal directly" · "well if the excitement meter is already high it can be lethal".)* On drawn streets
## (`StreetMap.full()`) and the manager over them (`StreetEvents.over()`), through the manager's own steps:
## a heated patrol comes up a carriageway lane that crosses its junction boxes, stops where she stands beside
## the lane clear of every box, lets the day's man out (the row the day names: a policeman on day 8, a guardsman on day 9), who
## stands his notice, walks at her, stops her and walks back to get in, and the car drives on past her until it
## has left her field. No lights, so no car is held beside her by one. Standing still nothing decays
## (`Baby.EXCITEMENT_DECAY_IDLE` is 0), so everything the day's events land on her is the meter from 0.
## What lands is held to `_what_the_lane_gives()`, the cost worked out from the lane's own distances and
## speeds, within `LANE_TOLERANCE`, and under the whole meter by `ENCOUNTER_MARGIN` — the cap never
## reached, let alone the push past it that ends the day — and over his stop alone. What it costs over the
## real patrol routes of generated cities is a measurement, `tests/probes/gentle_otter_whole_encounter.gd`.
func _test_the_whole_encounter_from_calm_costs_what_its_lane_gives(t: TestRunner) -> void:
	t.check(is_zero_approx(Baby.EXCITEMENT_DECAY_IDLE), "standing still, nothing decays")
	var hot := Shipped.rows().heated(Shipped.rows().by_id("police_patrol"),
			Tuning.RESISTANCE_GOAL)
	var map := StreetMap.full()
	var route := PackedVector2Array([map.tile_to_world(LANE_FROM), map.tile_to_world(LANE_TO)])
	for day: int in [8, 9]:
		var rig := _manager_with_her(t, map, day, _her_beside_the_lane())
		var events: EventManager = rig[0]
		var her: Node2D = rig[1]
		var man := Shipped.rows().man_out_of(Shipped.investigating_patrol(), DaySpec.for_day(day))
		var gives := _what_the_lane_gives(hot, man, route, _her_beside_the_lane())
		var played := await _the_whole_encounter(t, events, her, hot, route)
		var landed: float = played["landed"]
		t.check(landed >= 0.0, "day %d: the car stopped for her, the man got out and was done, and the car "
				% day + "left her field")
		if landed >= 0.0:
			var cost: float = gives["cost"]
			t.check(absf(landed - cost) <= LANE_TOLERANCE,
					"day %d: the whole encounter lands %.2f, as the lane's geometry gives (%.2f)"
					% [day, landed, cost])
			var stopped: Vector2 = played["car_stopped_at"]
			var should_stop: Vector2 = gives["car_stops_at"]
			t.check(stopped.distance_to(should_stop) <= LANE_STOP_TOLERANCE,
					"day %d: the car stopped where she first came inside its notice (%.1fpx off)"
					% [day, stopped.distance_to(should_stop)])
			var nose := Vector2(hot.vehicle_ground().half_length(false), 0.0)
			t.check(Lattices.game().junction_at(map.world_to_tile(stopped - nose)) == Vector2i(-1, -1)
					and Lattices.game().junction_at(map.world_to_tile(stopped + nose)) == Vector2i(-1, -1),
					"day %d: and it stood clear of every junction box" % day)
			t.check(landed < Tuning.METER_MAX - ENCOUNTER_MARGIN,
					"day %d: it lands %.1f, under the whole meter by %.0f" % [day, landed, ENCOUNTER_MARGIN])
			t.check(landed > EventCatalogue.OFFICER_STOP_EXCITEMENT,
					"day %d: and costs her more than his stop alone (%.1f)" % [day, landed])
		_free_manager(events, her)

## How far under the whole meter the whole encounter has to stay: room for a source she passes on the
## way, on top of the push at the cap (`Baby.EXCITEMENT_OVERFLOW_TO_CRY`) that would end the day.
const ENCOUNTER_MARGIN := 10.0

## How far the encounter's landed cost may stand from `_what_the_lane_gives()`, which steps the expected cost
## as the manager lands it: the rounding of the sums of floats, a hundredth of a point.
const LANE_TOLERANCE := 0.01

## How far the car's stop may stand from where the lane's geometry stops it: the rounding of floats.
const LANE_STOP_TOLERANCE := 0.01

## The lane, on the drawn streets of `StreetMap.full()` (a junction box every seventeen tiles, seven
## tiles across): it starts at the box at the map's corner, on the carriageway row of
## the street at tile rows 18 to 23, and runs east to the middle of tile 43, over the boxes at tiles 17 to 23 and 34 to 40
## and out the other side, so a car that leaves her field has room to.
const LANE_FROM := Vector2i(6, 20)
const LANE_TO := Vector2i(43, 20)

## Where she stands: on the middle of the far sidewalk's tile against the road (two tiles of road from the lane's
## row), in the clear stretch between the boxes at tiles 17 to 23 and 34 to 40, 220px past the first box's end. The
## patrol first comes inside its notice distance of her 174px short of her, with its body (43px to each end) clear of
## the first box; and she stands further than 56px (`GiveWay.CAR_ZEBRA_WAIT_RADIUS`) from the second box's near zebra
## paint, so nobody takes her to want that crosswalk and the car is never held at that box's entry line beside her.
static func _her_beside_the_lane() -> Vector2:
	return Vector2(Lattices.up().end_px(1) + 220.0, Lattices.px_at(Vector2(0.0, 22.5)).y)

## The cost of the whole encounter that the lane's geometry gives, worked out apart from the manager from
## the lane's distances and speeds and the shape of a field, tick by tick as the manager lands it
## (`STEP` seconds a tick, each tick's rate read after the tick's moves), in the four parts the encounter has, and
## answered as `{"cost": the sum, "car_stops_at": where the car stands}`:
##
## - **The car's drive**: it moves its speed's share of a tick along `route` until she is within its notice
##   distance after a move, its field stretched ahead of it as a moving field is (`GroundShape.field_distance()`);
##   it stands the next tick, charging nothing at the edge of its field.
## - **His notice**: the tick it stands he gets out at the car's flank on her side, a body's reach and a pixel from
##   its edge, and stands his warning (`EventDef.telegraphs_for()`), quiet at
##   `EventInstance.TELEGRAPH_INTENSITY_FRACTION` of his peak.
## - **His walk at her**: straight at her, his chase speed's share of a tick a tick, his field stretched ahead of
##   him, until a move brings him within his catch's reach (`EventDef.lethal_reach()`).
## - **His stop**: from that tick, twice the stop's mean rate falling to nothing over `Tuning.OFFICER_STOP_SECONDS`,
##   so the ticks land `EventCatalogue.OFFICER_STOP_EXCITEMENT` and a tick's share of the curve's first rate.
##
## Walking back he charges nothing, and the car standing and driving off beyond her field charges nothing
## either, so they add nothing. The sum is the manager's to the rounding of floats, so `LANE_TOLERANCE` is
## that and no more.
func _what_the_lane_gives(hot: EventDef, man: EventDef, route: PackedVector2Array,
		her: Vector2) -> Dictionary:
	var along := (route[1] - route[0]).normalized()
	var drive := along * hot.route().speed()
	var cost := 0.0
	var at := route[0]
	while at.distance_to(her) > hot.notice_within():
		at += drive * STEP
		cost += hot.emission_at_distance(GroundShape.eccentric_distance(at, drive, her)) * STEP
	var stops_at := at
	var across := along.orthogonal() * (1.0 if (her - at).dot(along.orthogonal()) > 0.0 else -1.0)
	var his_reach := man.ground_shape().reach()
	var door := at + across * (hot.vehicle_ground().half_width(false) + his_reach + 1.0) \
			+ along * VehicleDoor.of(EventDef.Look.POLICE_CAR, along).stands_at(his_reach).x
	var at_him := (her - door).normalized()
	var quiet := man.emission_at_distance(man.ground_shape().field_distance(door, at_him, Vector2.ZERO, her),
			man.peak() * EventInstance.TELEGRAPH_INTENSITY_FRACTION)
	cost += quiet * STEP * roundf(man.telegraphs_for() / STEP)
	var walk := at_him * man.chase_speed()
	var he := door
	while true:
		he += walk * STEP
		if he.distance_to(her) <= man.lethal_reach():
			break
		cost += man.emission_at_distance(man.ground_shape().field_distance(he, at_him, walk, her)) * STEP
	var stopped_for := 0.0
	while stopped_for < Tuning.OFFICER_STOP_SECONDS:
		cost += 2.0 * EventCatalogue.OFFICER_STOP_EXCITEMENT / Tuning.OFFICER_STOP_SECONDS \
				* (1.0 - stopped_for / Tuning.OFFICER_STOP_SECONDS) * STEP
		stopped_for += STEP
	return {"cost": cost, "car_stops_at": stops_at}

## Drives one heated patrol down `route` at her where she stands, through the manager's own steps with no
## lights, until it has let its man out, he is done, and the car has left her field — or is gone — or 40s
## have passed, which leaves a car still standing beside her. Answers `{"landed": what landed on her,
## "car_stopped_at": where the car stood while its man was out}`, the cost -1 when the car never stopped for
## her, its man was not done or the car had not left by then. Everything the encounter put in the world is
## retired.
func _the_whole_encounter(t: TestRunner, events: EventManager, her: Node2D, hot: EventDef,
		route: PackedVector2Array) -> Dictionary:
	events.world.surroundings().stopping_at(null)
	var car := events.spawn_extra(hot, route[0], route)
	var landed := 0.0
	var officer: EventInstance = null
	var stopped_at := Vector2.INF
	var left := false
	var elapsed := 0.0
	while elapsed < 40.0:
		_tick(events)
		elapsed += STEP
		landed += events.excitement_sources().total_at(her.global_position) * STEP
		if officer == null and MenLetOut.first_of(events, car) != null:
			officer = MenLetOut.first_of(events, car)
			stopped_at = car.global_position
		var out_of_reach := car.global_position.distance_to(her.global_position) \
				> hot.heard_within() + hot.ground_shape().reach()
		var his_man_is_back := officer != null and (not is_instance_valid(officer) or officer.is_gone())
		if car.is_gone() or car.is_on_its_way_out() or (his_man_is_back and out_of_reach):
			left = true
			break
	var finished := officer != null and (not is_instance_valid(officer) or officer.is_gone())
	for instance: EventInstance in events.instances().duplicate():
		events.retire(instance)
	# The tick after the retiring sweeps them out of the world.
	await PhysicsTicks.pass_ticks(t, 1)
	return {"landed": landed if finished and left else -1.0, "car_stopped_at": stopped_at}


## **It never stops in a junction box** *(sunny-finch: nothing enters a box it cannot leave)*, on
## drawn streets (`StreetMap.full()`, the lattice's junction boxes and nothing else) and not a
## generated city: the rule is about one stretch of carriageway through junction boxes. A heated patrol
## is driven down each of `_lanes()` at full heat, the lane the director sends it down, her standing on
## the sidewalk beside the lane at each of `_PLACES`, and the case drives all sixteen pairs, which
## the drawn streets make exact: `_OUTCOMES` names what each pair does, and the case asserts every
## pair does that and no other. A car that is first inside its notice distance on a clear line with
## its body clear of every box stops there (`STOPS`); one that is first in notice with its body in a
## box drives on and stops once it is out (`STOPS_AFTER_A_BOX`); a car that never stops for her in
## the minute it is given has been held at a box's entry line, as at a red light (`HELD_AT_THE_LINE`):
## the crosswalk give-way rule (`EventCarDriving._room_to_its_line()`) holds it from the box's sight
## distance out whenever she stands at the end of the zebra beyond, and not a few steps along the block from it, wherever it noticed her from, and the line is
## short of the box by a nose, beyond its notice distance, so it never reaches her; and a place with no
## sidewalk beside the lane is no pair (`NO_SIDEWALK`), which is a place inside a junction box. Wherever a car stops or is held, no part of
## its body, spine and width, is on a junction's tiles, the crossing street's corridor with its
## zebras, and a held car's nose is short of the box ahead. Every lane starts outside a box: a car born
## inside one is committed to it and stands in it, which is another case.
func _test_an_investigating_car_never_stops_in_a_junction_box(t: TestRunner) -> void:
	var hot := Shipped.rows().heated(Shipped.rows().by_id("police_patrol"),
			Tuning.RESISTANCE_GOAL)
	var map := StreetMap.full()
	var in_a_box := 0
	var lanes := _lanes()
	for lane_index in lanes.size():
		var lane: Array = lanes[lane_index]
		var route := PackedVector2Array([map.tile_to_world(lane[0]), map.tile_to_world(lane[1])])
		var along := (route[1] - route[0]).normalized()
		for place_index in _PLACES.size():
			var place := _place_along(lane, _PLACES[place_index])
			var her := _beside(map, place, along)
			var outcome := Outcome.NO_SIDEWALK
			if her == Vector2.INF:
				# Interior of a junction box: the lane's place is on the box's own tiles, where no
				# sidewalk tile lies across the lane.
				t.check(Lattices.game().junction_at(map.world_to_tile(place)) != Vector2i(-1, -1),
						"lane %d, place %d: with no sidewalk beside it, the place is inside a junction box"
						% [lane_index, place_index])
			else:
				var result := _drive_until_it_stops(t, hot, route, map, her)
				outcome = Outcome.DROVE_PAST
				if not result.is_empty():
					var car: EventInstance = result[0]
					if not result[2]:
						outcome = Outcome.HELD_AT_THE_LINE
						t.check(not _body_on_a_junction(map, car) and _a_box_lies_just_ahead(map, car),
								"lane %d, place %d: held with its body short of the box ahead (at %s)"
								% [lane_index, place_index, car.global_position])
					else:
						outcome = Outcome.STOPS_AFTER_A_BOX if result[1] else Outcome.STOPS
					if _body_on_a_junction(map, car):
						in_a_box += 1
					car.free()
			t.check(outcome == _OUTCOMES[lane_index][place_index],
					"lane %d, place %d: %s (expected %s)" % [lane_index, place_index,
					Outcome.keys()[outcome], Outcome.keys()[_OUTCOMES[lane_index][place_index]]])
	t.check(in_a_box == 0, "and no car stood with its body in a junction box (%d did)" % in_a_box)

## What a drive of `_test_an_investigating_car_never_stops_in_a_junction_box()` ends in.
enum Outcome { NO_SIDEWALK, DROVE_PAST, HELD_AT_THE_LINE, STOPS, STOPS_AFTER_A_BOX }

## Where along a lane her place is, as a fraction of the lane's length counted in tiles from the middle of its first
## tile to the middle of its last (`_place_along()`), so a place is on the same tile whatever px its tiles are.
const _PLACES: Array[float] = [0.35, 0.55, 0.75, 0.9]

## The place `fraction` of the way along `lane` (`[from tile, to tile]`), counted in tiles and laid on the game's grid.
static func _place_along(lane: Array, fraction: float) -> Vector2:
	var from: Vector2i = lane[0]
	var to: Vector2i = lane[1]
	return Lattices.px_at(Vector2(from).lerp(Vector2(to), fraction) + Vector2(0.5, 0.5))

## The outcome of each lane's four places, read off the drive of every pair on these streets once.
const _OUTCOMES: Array[Array] = [
	[Outcome.STOPS, Outcome.STOPS, Outcome.STOPS, Outcome.HELD_AT_THE_LINE],
	[Outcome.HELD_AT_THE_LINE, Outcome.STOPS_AFTER_A_BOX, Outcome.STOPS, Outcome.STOPS],
	[Outcome.NO_SIDEWALK, Outcome.STOPS_AFTER_A_BOX, Outcome.STOPS, Outcome.NO_SIDEWALK],
	[Outcome.STOPS_AFTER_A_BOX, Outcome.STOPS, Outcome.HELD_AT_THE_LINE, Outcome.STOPS_AFTER_A_BOX],
]

## The lanes of `_test_an_investigating_car_never_stops_in_a_junction_box()`, each `[from tile, to
## tile]` of a carriageway lane, the way the director sends a patrol ahead of her on real cities: a
## straight lane a street's span long that crosses a junction box. The first is the first corridor's
## west lane running south from the first block over the box of the next street to the block past it,
## the second the second east-west street's eastbound lane running east from the middle of the first
## block, over the next box, to the sidewalk's first tile past the road in the box after; each is also
## driven the other way.
static func _lanes() -> Array[Array]:
	var up := Lattices.up()
	var across := Lattices.across()
	var west_lane := up.road_start()
	var east_lane := across.start_of(1) + across.road_end() - 1
	var past_the_road := up.start_of(2) + up.road_end()
	var in_the_block := up.end_of(0) + 4
	return [
		[Vector2i(west_lane, across.end_of(0)), Vector2i(west_lane, across.end_of(1))],
		[Vector2i(west_lane, across.end_of(1) + 2), Vector2i(west_lane, across.end_of(0))],
		[Vector2i(in_the_block, east_lane), Vector2i(past_the_road, east_lane)],
		[Vector2i(past_the_road, east_lane), Vector2i(in_the_block, east_lane)],
	]

## A walkable sidewalk point beside `at` across a route running `along`: the nearest sidewalk tile
## to either side within a street's width, or `Vector2.INF`.
func _beside(map: CityMap, at: Vector2, along: Vector2) -> Vector2:
	var across := Vector2i(along.orthogonal().round())
	var from := map.world_to_tile(at)
	var on_its_line := Vector2(absf(along.x), absf(along.y)) * at
	for k in range(1, Lattices.game().widest_street() + 1):
		for side: int in [1, -1]:
			var tile := from + across * side * k
			if map.in_bounds(tile) and map.tile_at(tile) == GameEnums.TileType.SIDEWALK:
				var middle := map.tile_to_world(tile)
				return on_its_line + Vector2(absf(float(across.x)), absf(float(across.y))) * middle
	return Vector2.INF

## Drives a fresh heated patrol down `route` on `map` with her standing at `her` until it stops for
## her: `[car, saw her from inside a box, stopped for her]`, the last false for a car still held where it
## stands when a minute is up, or empty when it leaves the lane or is gone. The car is left for the
## caller to free.
func _drive_until_it_stops(t: TestRunner, hot: EventDef, route: PackedVector2Array, map: CityMap,
		her: Vector2) -> Array:
	var car_where := WhereSheIs.nowhere()
	# She stands at the curb for as long as the case takes, wanting to cross where that is a crosswalk's.
	var wish := CrosswalkWish.new(map)
	wish.follow(0.0, her, Vector2.ZERO)
	var car := EventInstance.new()
	car.setup(hot, route[0], route, (route[1] - route[0]).normalized(),
			EventSurroundings.new().reading(Shipped.rows()).on(map) \
				.hearing(car_where))
	t.add_child(car)
	car.set_process(false)
	var saw_in_a_box := false
	var seen_her := false
	var elapsed := 0.0
	while elapsed < 60.0 and car.is_waiting() and not car.is_on_its_way_out() and not car.is_gone():
		car_where.tell(her, Vector2.INF, null, false, true, false, wish)
		# What the car notices her by, asked as it is about to step: inside its notice distance on
		# a clear line, the condition `EventInvestigation` asks of a frame it stops on while the
		# car waits; a condition added there has to be added here too. Still waiting after the
		# step, having noticed her, is a car that stands in a junction box and so drives on rather
		# than stopping.
		seen_her = seen_her or (car.global_position.distance_to(her) <= hot.notice_within()
				and car.sight_line_to_her() != Vector2.ZERO)
		car.step(STEP)
		elapsed += STEP
		if seen_her and car.is_waiting():
			saw_in_a_box = true
	if car.is_on_its_way_out() or car.is_gone():
		car.free()
		return []
	return [car, saw_in_a_box, not car.is_waiting()]

## Whether a junction box lies within 40px past the car's nose along its heading: it stands short of
## the box's entry line, as a car held at a red light does.
func _a_box_lies_just_ahead(map: CityMap, car: EventInstance) -> bool:
	var ahead := car.global_position + car.facing_now().normalized() * (car.vehicle_ground().half_extents(car.facing_now()).x + 40.0)
	return Lattices.game().junction_at(map.world_to_tile(ahead)) != Vector2i(-1, -1)

## Whether any tile under the car's body — along its spine from tail to nose, and across its width
## — is on a junction: inside the crossing corridor as well as its own (`StreetLattice.junction_at()`).
func _body_on_a_junction(map: CityMap, car: EventInstance) -> bool:
	var axis := car.facing_now().normalized()
	var half := car.vehicle_ground().half_extents(car.facing_now())
	var reach := half.x
	for i in 17:
		for j in 3:
			var point := car.global_position + axis * lerpf(-reach, reach, float(i) / 16.0) \
					+ axis.orthogonal() * lerpf(-half.y, half.y,
					float(j) / 2.0)
			if Lattices.game().junction_at(map.world_to_tile(point)) != Vector2i(-1, -1):
				return true
	return false

# ------------------------------------------------------------ the hunting vans ---

## **A hunting van stops and lets men out** *(inbox #669 in coral-lark: "Van stops, men get out (Recommended)",
## and for the unmarked van "Same as the police")*: the night raid's and the unmarked van's hunting
## copies no longer pursue her themselves — they investigate, keeping their cold row's catch — and
## let their men out, whose catch ends the day ("Ends the day (M56)"); cold the night raid is what it
## always was, and the unmarked van already stops, its man taking a passer-by.
func _test_the_hunting_vans_hunt_on_foot(t: TestRunner) -> void:
	for id: String in ["night_raid", "abduction"]:
		var cold := Shipped.rows().by_id(id)
		for level in EventCatalogue.heat_levels():
			var hot := Shipped.rows().heated(cold, level)
			var hunts := level >= EventDef.HEAT_HUNTS_LEVEL
			t.check(not hot.pursues() and hot.ends_the_day() == cold.ends_the_day(),
					"'%s' heat %d: the van itself never chases her, and is as lethal as cold"
					% [id, level])
			t.check(hot.investigates() == (hunts or cold.investigates()),
				"'%s' heat %d: it lets men out iff it hunts or stops for a take"
					% [id, level])
			t.check(hot.validate(), "'%s' heat %d: and it is fair" % [id, level])
	for day: int in [8, 10]:
		var man := Shipped.rows().man_out_of(Shipped.hunting_van(), DaySpec.for_day(day))
		t.check(man.validate(), "day %d: a hunting van's man is fair" % day)

## **No vehicle chases her like a running man, at any heat** *(azure-koala, finding 7: "police cars
## chasing the player behave like running people"; inbox #664: "I was chased by police cars still
## which is just silly")*: no row drawn as a vehicle (`EventPictures.rolls_on_its_wheels()`) and no car
## that drives pursues her at any heat.
func _test_no_vehicle_pursues_her(t: TestRunner) -> void:
	var vehicles := 0
	for def in CatalogueRows.every():
		if not (def.drives() or EventPictures.rolls_on_its_wheels(def.picture())):
			continue
		vehicles += 1
		for level in EventCatalogue.heat_levels():
			t.check(not Shipped.rows().heated(def, level).pursues(),
					"'%s' at heat %d never pursues her" % [def.id(), level])
	t.check(vehicles >= 3, "checked %d vehicle rows" % vehicles)

## **A hunting van waits for its men**: its `duration` runs from its notice, but it does not leave
## the kerb past `telegraphs_for()` + `duration` while a man it let out is still out; once he is back
## in, it leaves.
func _test_a_hunting_van_waits_for_its_men(t: TestRunner) -> void:
	var hot := Shipped.rows().heated(Shipped.rows().by_id("abduction"),
			Tuning.RESISTANCE_GOAL)
	var van_where := WhereSheIs.nowhere()
	var van := EventInstance.new()
	van.setup(hot, Vector2.ZERO, PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(van_where))
	t.add_child(van)
	van.set_process(false)
	var far := Vector2(hot.notice_within() - 10.0, 0.0)
	van_where.tell(far)
	van.step(STEP)
	t.check(van.officers_owed() == hot.lets_out(), "it notices her and owes its men")
	var men: Array[EventInstance] = []
	for i in hot.lets_out():
		var man := EventInstance.new()
		man.setup(Shipped.rows().man_out_of(Shipped.hunting_van(), DaySpec.for_day(10)),
				Vector2(0.0, -60.0))
		van.let_out(man)
		men.append(man)
	var elapsed := 0.0
	var past := hot.telegraphs_for() + hot.lasts_for() + 2.0
	while elapsed < past:
		van_where.tell(Vector2(2000.0, 0.0))
		van.step(STEP)
		elapsed += STEP
	t.check(not van.is_gone() and not van.is_on_its_way_out(),
			"%.0fs after its notice, past its own %.0fs, it still stands with its men out"
			% [elapsed, hot.telegraphs_for() + hot.lasts_for()])
	var events := EventManager.new(Shipped.rows(), EventSurroundings.new())
	for i in men.size():
		t.check(not van.is_gone() and not van.is_on_its_way_out(), "with a man still out it still stands")
		events.retire(men[i])
		van.step(STEP)
	van.step(STEP)
	t.check(not van.is_gone(), "once all are back in, it is not taken off the street at once")
	events.free()
	for man in men:
		man.free()
	van.free()

## **The van stands, two men get out, and they hunt her.** On a real city on day 10, each hunting
## van's copy at the kerb with her along the sidewalk from it: once she is within its reach along a
## clear line, two guardsmen get out at its door with no badge, and the van never moves; standing
## still she is caught by one of them, and the day ends in the raid's guardsman's name, or in the unmarked
## van's where the man is the van's (the loss line is the van's own).
func _test_a_hunting_van_stops_and_lets_men_out(t: TestRunner) -> void:
	for id: String in ["night_raid", "abduction"]:
		var rig := _city_with_her(t, 10)
		var city: City = rig[0]
		var her: Node2D = rig[1]
		var map := city.map()
		var start := map.world_to_tile(her.global_position)
		var van_tile := Vector2i(-1, -1)
		for dx: int in [5, -5, 4, -4]:
			var clear := true
			for k in range(0, absi(dx) + 1):
				clear = clear and map.tile_at(start + Vector2i(signi(dx) * k, 0)) \
						== GameEnums.TileType.SIDEWALK
			if clear:
				van_tile = start + Vector2i(dx, 0)
				break
		t.check(van_tile != Vector2i(-1, -1), "found a sidewalk along from her to stand the van on")
		if van_tile == Vector2i(-1, -1):
			_done(city, her)
			return
		var hot := Shipped.rows().heated(Shipped.rows().by_id(id),
				Tuning.RESISTANCE_GOAL)
		var van := RunCity.events(city).spawn_extra(hot, map.tile_to_world(van_tile))
		var where := van.global_position
		var events := RunCity.events(city)
		var men: Array[EventInstance] = []
		var moved := 0.0
		var struck := [""]
		var on_struck := func(by: String) -> void: struck[0] = by
		EventBus.hard_fail_triggered.connect(on_struck)
		var elapsed := 0.0
		events.use_player(her)
		while elapsed < 30.0 and struck[0] == "":
			_tick(events)
			elapsed += STEP
			moved = maxf(moved, van.global_position.distance_to(where))
			if men.is_empty() and not MenLetOut.of(events, van).is_empty():
				men = MenLetOut.of(events, van)
				t.check(events.pending_warnings().is_empty(),
						"'%s': they get out with no off-screen badge" % id)
				# Every van here comes for her: its men look at her from the frame they are put down.
				t.check(men.all(func(man: EventInstance) -> bool:
						return man.facing_now().dot(man.global_position.direction_to(her.global_position)) > 0.999),
						"'%s': and look at her from the frame they are out" % id)
		EventBus.hard_fail_triggered.disconnect(on_struck)
		t.check(men.size() == hot.lets_out() and men.all(func(man: EventInstance) -> bool:
				return is_instance_valid(man) and man.row_id() == "guardsman_giving_chase"),
				"'%s': its guardsmen got out of the van (%d)" % [id, men.size()])
		t.check(moved < 0.01, "'%s': the van never moved (%.2fpx)" % [id, moved])
		# The raid's men are caught under their own row; the unmarked van's catch is the van's own.
		var lost_to: String = {"night_raid": "guardsman_giving_chase", "abduction": "abduction"}[id]
		t.check(struck[0] == lost_to,
				"'%s': standing still she is caught and the day ends in his (or his van's) name (%s)"
				% [id, struck[0]])
		_done(city, her)

## **It notices her only along a clear line**, as every notice does: within its reach but with a
## building between them, the car drives on rather than stopping.
func _test_the_car_does_not_notice_her_through_a_building(t: TestRunner) -> void:
	var map := MapCache.of(SEED)
	var hot := Shipped.rows().heated(Shipped.rows().by_id("police_patrol"),
			Tuning.RESISTANCE_GOAL)
	var found := _a_hidden_spot(map, hot.notice_within())
	t.check(found.size() == 2, "found walkable ground in its reach behind a building")
	if found.size() != 2:
		return
	var lane: Vector2 = found[0]
	var hidden: Vector2 = found[1]
	var car_where := WhereSheIs.nowhere()
	var car := EventInstance.new()
	car.setup(hot, lane, PackedVector2Array([lane, lane + Vector2(4000.0, 0.0)]), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).on(map) \
				.hearing(car_where))
	t.add_child(car)
	car.set_process(false)
	car_where.tell(hidden)
	car.step(STEP)
	t.check(car.is_waiting() and car.officers_owed() == 0,
			"with a building between them, %.0fpx off, it has not noticed her"
			% lane.distance_to(hidden))
	car.free()

## A road tile centre on an east-west lane beside a sidewalk and a walkable point within `reach` of
## it whose straight line to it crosses a building — round a block's corner: `[lane, her]` on `map`,
## or empty.
func _a_hidden_spot(map: CityMap, reach: float) -> Array:
	var tiles := ceili(reach / Tuning.TILE_SIZE)
	for y in range(tiles, map.size_in_tiles().y - tiles):
		for x in range(tiles, map.size_in_tiles().x - tiles):
			var at := Vector2i(x, y)
			if map.tile_at(at) != GameEnums.TileType.ROAD \
					or map.tile_at(at + Vector2i.UP) != GameEnums.TileType.SIDEWALK:
				continue
			var lane := map.tile_to_world(at)
			for dy in range(-tiles, 0):
				for dx in range(-tiles, tiles + 1):
					var her := map.tile_to_world(at + Vector2i(dx, dy))
					if her.distance_to(lane) > reach or not map.is_walkable(map.world_to_tile(her)):
						continue
					var blocked := false
					for i in 65:
						var point := lane.lerp(her, float(i) / 64.0)
						blocked = blocked or map.tile_at(map.world_to_tile(point)) \
								== GameEnums.TileType.BUILDING
					if blocked:
						return [lane, her]
	return []

# ------------------------------------------------------- the walking test, on the real meter ---

## A world that charges her what the bodies in it do where she stands: the one thing the real `Baby`
## asks of the world here (`WorldContext.excitement_sources_at()`), so the meter the walk reads is the
## game's own, fed by the van's and the man's own sources.
class StreetWorld extends WorldContext:
	var bodies: Array[EventInstance] = []

	## Overrides WorldContext.decay_multiplier.
	func decay_multiplier(_world_position: Vector2) -> float:
		return 1.0

	## Overrides WorldContext.excitement_sources_at.
	func excitement_sources_at(world_position: Vector2) -> Array:
		var sources: Array = []
		for body: EventInstance in bodies:
			if not is_instance_valid(body):
				continue
			var points := body.source().contribution_at(world_position)
			if points > 0.0:
				sources.append([body.source(), points])
		return sources

## Where she stands along the block of the hand-drawn street, as tiles from the map's start: the block
## past the junction box of the third street crossing hers (a lattice period is `StreetSection.period()`,
## the box at the start of each), and she walks toward smaller tiles, so that box is the one ahead of her.
## The three places are the block's far end, its middle and its near end, as the box ahead lies.
static func _block_places(vertical: bool) -> Array[int]:
	var crossing := Lattices.game().streets(not vertical)
	var first := crossing.end_of(2)
	var last := first + crossing.period() - crossing.width() - 1
	return [last, first + (last - first + 1) / 2, first + 1]
## How she answers the raised hand: walking toward the van until `reaction` seconds after it, then turning into
## a run away from the man (`RUN_AWAY`); running toward the van at `Tuning.RUN_SPEED` through its arrival and
## stop, then turning into a run away after the same seconds (`RUN_AT_HIM`, the case the least gap does not
## price, design section 5); or walking on as she was (`DO_NOTHING`).
enum Answer { RUN_AWAY, RUN_AT_HIM, DO_NOTHING }

## The reactions the running-at-him report tries: none, 0.44s (what she can have from the least gap, design
## section 5), the house's `PursuitSpec.PURSUIT_REACTION` (0.6s) and a slow 0.85s.
const RUNNING_REACTIONS: Array[float] = [0.0, 0.44, 0.6, 0.85]

## **The walking test, with the van, on the real meter** (design brisk-marmot, "running when the hand goes
## up"): on a hand-drawn street with the real block and junction-box sizes, in both orientations, the real
## escape van (whose man comes for her) is sent down the lane toward her from out of her view at each of three
## places she can be along the block, and she walks toward it at `WALK_SPEED` through its arrival, its stop
## and the raised-hand second; when his hand goes up she reacts after 0 s and after
## `PursuitSpec.PURSUIT_REACTION`, turning into a run under `Tuning.quickness()`, with a real `Baby` on her
## real `Stroller` stepped on real physics ticks and charged by the van's and the man's fields. The badge's
## second is not played: the van starts in its lane with her at her place.
##
## **Held**, wherever the van stops: his place is no nearer her than his least gap, she is never caught
## and he never comes within his lunge, he gives up, the meter never fills from an empty start, and her running
## costs under 30 points on the meter. **Doing nothing still loses.** The van stops in most of the walks.
## **Reported, not held** (the gap is priced for a walk): her running toward the van when the hand goes up, then
## turning away after her reaction, printed only from the stops that are ahead of her. Where the van stops behind
## her she runs away from him the whole walk, and the walk is labelled so and is not that case. He gets out at the
## van's door beside her line, so a runner passes him in his raised-hand second, when he cannot catch, or during
## his charge; the report prints how close she comes.
func _test_walking_into_the_van_mans_raised_hand_on_the_real_meter(t: TestRunner) -> void:
	var man_def := Shipped.rows().man_out_of(Shipped.rows().escape_van(), DaySpec.for_day(10))
	var gap := man_def.gets_out_no_nearer_than()
	var lunge := man_def.standoff_reach()
	var stops := 0
	var walks := 0
	var stops_by_orientation := [0, 0]
	var worst_meter := 0.0
	var worst_rise := 0.0
	var worst_gap := INF
	var held_up: Array[String] = []
	var report := {}
	for vertical: bool in [true, false]:
		for place: int in _block_places(vertical):
			var name := "%s street, tile %d" % ["north-south" if vertical else "east-west", place]
			for reaction: float in [0.0, PursuitSpec.PURSUIT_REACTION]:
				var ran := await _street_walk(t, vertical, place, Answer.RUN_AWAY, reaction)
				walks += 1
				if not ran["stopped"]:
					continue
				stops += 1
				stops_by_orientation[0 if vertical else 1] += 1
				worst_gap = minf(worst_gap, float(ran["gap"]))
				worst_meter = maxf(worst_meter, float(ran["meter"]))
				worst_rise = maxf(worst_rise, float(ran["rise"]))
				if ran["caught"] or float(ran["closest"]) <= lunge or not ran["gave_up"] \
						or float(ran["gap"]) < gap:
					held_up.append("%s, %.1fs: caught %s, closest %.0f, gave up %s, gap %.0f" % [name,
							reaction, ran["caught"], float(ran["closest"]), ran["gave_up"], float(ran["gap"])])
			var nothing := await _street_walk(t, vertical, place, Answer.DO_NOTHING, 0.0)
			if nothing["stopped"] and not nothing["caught"]:
				held_up.append("%s: doing nothing is not caught" % name)
			# Running toward the van when the hand goes up, then turning away after the reaction: the
			# latest reaction at this stop that still escapes his catch, and the ones that do not.
			var escaped := -1.0
			var caught_at: Array[String] = []
			var gave_up_in := 0
			var tried := 0
			var stop_gap := INF
			var closest_running := INF
			var behind := false
			for reaction: float in RUNNING_REACTIONS:
				var at_him := await _street_walk(t, vertical, place, Answer.RUN_AT_HIM, reaction)
				if not at_him["stopped"]:
					continue
				stop_gap = minf(stop_gap, float(at_him["gap"]))
				behind = bool(at_him["behind"])
				tried += 1
				gave_up_in += 1 if at_him["gave_up"] else 0
				closest_running = minf(closest_running, float(at_him["closest"]))
				if at_him["caught"]:
					caught_at.append("%.2fs" % reaction)
				else:
					escaped = maxf(escaped, reaction)
			if stop_gap < INF:
				report[name] = {"escaped": escaped, "caught": caught_at, "gap": stop_gap, "closest": closest_running,
						"gave_up": "%d of %d" % [gave_up_in, tried], "behind": behind}
	t.check(stops * 2 > walks and stops_by_orientation[0] > 0 and stops_by_orientation[1] > 0,
			"the van stopped for her in most of the walks, in both orientations (%d of %d; %d north-south, %d east-west)"
			% [stops, walks, stops_by_orientation[0], stops_by_orientation[1]])
	t.check(held_up.is_empty(), "wherever it stopped, answered by running away: never caught, outside his %.0fpx lunge, he gave up, no nearer her than %.0fpx, and doing nothing is caught%s"
			% [lunge, gap, "" if held_up.is_empty() else " -- " + "; ".join(held_up)])
	t.check(worst_meter < Tuning.METER_MAX,
			"the meter never fills from an empty start (peak %.1f of %.0f)" % [worst_meter, Tuning.METER_MAX])
	t.check(worst_rise < 30.0, "her running costs under 30 points on the real meter (at most %.1f)" % worst_rise)
	print("WALKING_TEST least gap seen %.0fpx; %d stops over 2 orientations and %d places; meter peak %.1f, running rise %.1f at most"
			% [worst_gap, stops, _block_places(true).size(), worst_meter, worst_rise])
	for key: String in report:
		var seen: Dictionary = report[key]
		var latest: float = seen["escaped"]
		if seen["behind"]:
			print("WALKING_TEST %s (gap %.0fpx): the van stopped behind her, she runs away from him the whole walk, closest %.0fpx (not running at him)"
					% [key, float(seen["gap"]), float(seen["closest"])])
			continue
		var outcome := "every reaction tried escaped (up to %.2fs)" % RUNNING_REACTIONS.back() \
				if (seen["caught"] as Array).is_empty() \
				else "latest reaction that escapes %s, caught at %s" % [
				"none" if latest < 0.0 else "%.2fs" % latest, ", ".join(seen["caught"])]
		print("WALKING_TEST running at him, %s (gap %.0fpx): %s, closest %.0fpx, he gave up in %s (reported, not held)"
				% [key, float(seen["gap"]), outcome, float(seen["closest"]), seen["gave_up"]])

## One walk, answered `{stopped, gap, caught, closest, gave_up, behind, meter, rise}`: the van sent down the lane
## toward her, her walking at it from `place`; `gap` is the nearest of his places to her as he got out;
## `rise` is how far the meter went up from the moment she began to run. Stepped by `PhysicsTicks`, the van
## and the man by hand on each tick. `answer` says how she approaches (a walk, or a run for `RUN_AT_HIM`)
## and that she turns away `reaction` seconds after his hand goes up.
func _street_walk(t: TestRunner, vertical: bool, place: int, answer: Answer, reaction: float) -> Dictionary:
	var map := _drawn_street(vertical)
	var van_row := Shipped.rows().escape_van()
	var man_def := Shipped.rows().man_out_of(van_row, DaySpec.for_day(10))
	var axis := Vector2.DOWN if vertical else Vector2.RIGHT
	var cross := Vector2.RIGHT if vertical else Vector2.DOWN
	var across := Lattices.game().grid().axis(not vertical).middle_of(Lattices.game().streets(vertical).road_end())
	var along := Lattices.game().grid().axis(vertical).middle_of(place)
	var lane := CrowdLanes.lane_centre(Lattices.game().streets(vertical), 0, CrowdLanes.road_lane(Lattices.game().streets(vertical), 1.0))
	var path := PackedVector2Array([cross * lane + axis * (along - 420.0), cross * lane + axis * (along + 200.0)])
	var world := StreetWorld.new()
	t.add_child(world)
	var rig := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	rig.add_child(camera)
	t.add_child(rig)
	# The walk sets her velocity and place, and only the baby runs.
	rig.set_physics_process(false)
	var baby := Baby.new()
	baby.name = "Baby"
	rig.add_child(baby)
	baby.set_world(world)
	var where := WhereSheIs.nowhere()
	var atlas := AtlasLibrary.new()
	atlas.acquire(&"events")
	atlas.acquire(ModelledFigure.ATLAS_GROUP)
	var surroundings := EventSurroundings.new().reading(Shipped.rows()).hearing(where).on(map) \
			.drawn_from(atlas).drawing_through(EventDrawer.new(atlas))
	var van := EventInstance.new()
	van.setup(van_row, path[0], path, axis, surroundings)
	t.add_child(van)
	van.set_process(false)
	van.lets_out_as(man_def)
	world.bodies.append(van)
	var view := VisibleView.new()
	# Kept in the state: a lambda holds a copy of a local it captures, so a place moved inside it would not
	# be the place the next tick starts from.
	var approach := Tuning.RUN_SPEED if answer == Answer.RUN_AT_HIM else Tuning.WALK_SPEED
	var state := {"her": cross * across + axis * along, "speed": -approach, "since_hand": 0.0, "man": null, "stopped": false, "gap": INF,
			"caught": false, "closest": INF, "gave_up": false, "behind": false, "meter": 0.0, "at_run": -1.0, "rise": 0.0}
	var each := func(_ticks: int) -> bool:
		# A tick's step in game seconds: the faster ticks are `time_scale` times as long each.
		var dt := Engine.time_scale / float(Engine.physics_ticks_per_second)
		var man: EventInstance = state["man"]
		var her: Vector2 = state["her"]
		var wanted := -approach
		if man != null and answer != Answer.DO_NOTHING and float(state["since_hand"]) >= reaction \
				and not man.is_on_its_way_out():
			var away := 1.0 if (her - man.global_position).dot(axis) >= 0.0 else -1.0
			wanted = away * Tuning.RUN_SPEED
		state["speed"] = move_toward(float(state["speed"]), wanted, Tuning.quickness(Vector2(float(state["speed"]), 0.0), Vector2(wanted, 0.0)) * dt)
		her += axis * float(state["speed"]) * dt
		state["her"] = her
		rig.global_position = her
		rig.velocity = axis * float(state["speed"])
		view.look(Rect2(her - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0), null)
		where.tell(her, Vector2.INF, view, absf(float(state["speed"])) > Tuning.WALK_SPEED)
		van.step(dt)
		if man == null and van.officers_owed() > 0:
			var places := van.where_its_officer_may_get_out(man_def, 0, 1)
			var at := places[0]
			man = EventInstance.new()
			man.setup(man_def, at, PackedVector2Array(), (her - at).normalized(), surroundings)
			t.add_child(man)
			man.set_process(false)
			van.let_out(man)
			world.bodies.append(man)
			state["man"] = man
			state["stopped"] = true
			var nearest := INF
			for feet: Vector2 in places:
				nearest = minf(nearest, feet.distance_to(her))
			state["gap"] = nearest
			state["behind"] = (at - her).dot(axis) > 0.0
		if man != null:
			man.step(dt)
			state["since_hand"] = float(state["since_hand"]) + dt
			state["closest"] = minf(float(state["closest"]), man.global_position.distance_to(her))
			if man.is_lethal_at(her):
				state["caught"] = true
			state["gave_up"] = man.has_given_up()
		if absf(float(state["speed"])) > Tuning.WALK_SPEED and float(state["at_run"]) < 0.0:
			state["at_run"] = baby.excitement_level()
		state["meter"] = maxf(float(state["meter"]), baby.excitement_level())
		if float(state["at_run"]) >= 0.0:
			state["rise"] = maxf(float(state["rise"]), baby.excitement_level() - float(state["at_run"]))
		var passed_by := man == null and (van.global_position - her).dot(axis) > 300.0
		return state["caught"] or (man != null and man.is_on_its_way_out()) or van.is_gone() or passed_by
	await PhysicsTicks.pass_ticks_faster(t, int(14.0 * 60.0), PhysicsTicks.FASTER, each)
	var result := {"stopped": state["stopped"], "gap": state["gap"], "caught": state["caught"],
			"closest": state["closest"], "gave_up": state["gave_up"], "behind": state["behind"], "meter": state["meter"],
			"rise": state["rise"]}
	rig.free()
	if state["man"] != null and is_instance_valid(state["man"]):
		(state["man"] as EventInstance).free()
	van.free()
	world.free()
	atlas.release(&"events")
	atlas.release(ModelledFigure.ATLAS_GROUP)
	return result

## One street a lattice period wide running north-south, or turned to run east-west: its sidewalk, its
## carriageway and its other sidewalk (`StreetSection.offset_at()` 0 to 5), buildings round it, 84 tiles
## long, so the junction boxes stand at the lattice's own places.
func _drawn_street(vertical: bool) -> CityMap:
	var length := 84
	var period := Lattices.game().streets(vertical).period()
	var map := CityMap.new(Lattices.game(), Vector2i(period, length) if vertical else Vector2i(length, period))
	map.fill_rect(Rect2i(Vector2i.ZERO, map.size_in_tiles()), GameEnums.TileType.BUILDING)
	Lattices.lay_a_street(map, Vector2i.ZERO, length, vertical)
	return map
