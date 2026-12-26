extends RefCounted
## Measurement probe for misty-koala and golden-bunny: how often a chase runs against something shut, and for how
## long. Not a suite: it prints rather than asserting, so it lives under `tests/probes/` and runs only by name:
##
##     MISTY_KOALA_MODE=sent MISTY_KOALA_FROM=0 MISTY_KOALA_CITIES=5 tools/test.sh probes/misty_koala_chases_held.gd
##
## Generated cities as the game stands them, the day started by the events' manager and ticked by it, city `i` on day
## 3 to 14 in turn, or on `MISTY_KOALA_DAY` where it is set. The modes:
## - **`sent`**: the dog sent down her heading (`PendingWarning.kept_down_her_heading()`), asked at `ASKS` sidewalk
##   places a city with the day's bodies round her standing, and each one that has a place let run at her for `RUNS`
##   seconds while she walks on, turning where her way is shut;
## - **`waiting`**: the dog that waits on the map, stood in her view with a clear line to her at as many places, while she
##   walks on past him and turns the next corner she can;
## - **`days`**: nothing forced: she walks the main road's sidewalk for the whole day, and every chase of every row is
##   watched. Everything created near her that chases or comes at her is counted once more as it starts ("started"), and
##   each one with its way to her shut then ("started shut"): one that waits, as it notices her;
## - **`starts`**: at as many sidewalk places a city, where each thing that is no dog would start: the pursuer a torn poster
##   sends, the fire engine called to a front near her, day 13's column on the main road beside her. Counted: a
##   place, no place, and a place with something shut on its way (the engine's to its kerb, the column's to her level and
##   to the end of its road);
## - **`held`**: the poster's pursuer and the fire engine sent under their badge at as many places, while she runs
##   toward the place it chose, away from it, or across, as far as the ground lets her. Counted: badges up, down with
##   nobody, who came where the badge chose, further along the same line or elsewhere, and with a shut way to her
##   (the engine's: to its kerb);
## - **`walls`** (`MISTY_KOALA_DAY` 10 or 13): `held` for the pursuer alone, she 60 to 420px from a body of the day's wall
##   or a district's door and running at the place the badge chose, three in four. In both, counted besides: who came
##   with his run at her through such a body, on ground no start may stand on, or in her view;
## - **`fires`** (`MISTY_KOALA_DAY` 3): a fire at a front near her and in her view, and she wandering for `WANDERS`
##   seconds. Counted: fires whose engine is called at once, later (and how late), or never;
## - **`bikes`**: the cyclist sent as the director sends him, at ten times as many places and both ways down her street,
##   while she walks on, turns into the side street to her left or right, turns about or stands, at a walk and at a run, and
##   he is followed until he is gone. Counted for each: badges, down with nobody, who was made off the lane his badge chose
##   and how far, who was shut short of her, was never in her view, passed her within his field or reached her, and the
##   times from the badge;
## - **`men`** (`MISTY_KOALA_DAY` 10): a patrol car driven past her in the lane beside her and a raid's van parked on her
##   sidewalk, both as the hottest run has them, until each lets its men out. Counted: men, those with no straight clear way to
##   her, and what becomes of those with her standing;
## - **`leaves`** (`MISTY_KOALA_DAY` 10 or 12): each kind of chaser in turn (the men out of a patrol car driven past and out
##   of a raid's van parked on her sidewalk, a torn poster's pursuer, the dog sent down her heading, the dog that waits),
##   she standing, walking away from it, walking across or turning a corner wherever one opens, for `LEAVES_FOR` seconds. Counted, and in `days`, `corners`,
##   `sent` and `waiting` besides: chases that had been in her view and left it, those that came back into it, and those that came
##   back from another side (more than an eighth of a turn from where it was last seen), each apart for a way round;
## - **`corners`**: nothing forced: the same day's length walked from her home, turning corners, the dog's badges
##   counted beside its chases;
## - **`badges`**: the same walker for `FORCED_WALK` seconds with the dog sent down her heading every `FORCED_EVERY`,
##   each badge counted, withdrawn or followed by a dog, and how that dog starts;
## - **`doors`** (days 9 to 14): every raised boom of the city walked under from each side, she standing, walking on or
##   running and turning while the crossing's warning is up. Counted: crossings, guards who came, and guards with no
##   straight clear run at her, and what becomes of those with her standing.
##
## **The view leads her** as her camera does once she has walked one way for a while: `Stroller.lead_for()` and the
## game's own `Tuning.CAMERA_LEAD_GROWS_ACROSS` and its reach down and up, or, with `MISTY_KOALA_GROWN=0`, without
## the part that grows.
##
## **Held** is a tick in which a chaser past its notice, or still closing through it, more than `NEAR` from her, moves
## less than a quarter of its own speed (`Navigator.reaches()`'s measure of a chaser standing at a wall). The longest
## unbroken stretch is a chase's own figure.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 20.0
const EDGE := 200.0
const ASKS := 20
const RUNS := 10.0
const NEAR := 45.0
const FORCED_WALK := 110.0
const WANDERS := 60.0
const FORCED_EVERY := 8.0
const LEAVES_FOR := 16.0

## One chase watched: where it was, its held stretch now, the longest one, and all of them.
class Watched:
	extends RefCounted
	var row := ""
	var at := Vector2.ZERO
	var held := 0.0
	var longest := 0.0
	## The longest before it caught her: past a catch the day would be over, and this walker walks on.
	var before_a_catch := 0.0
	var whole := 0.0
	var chased := 0.0
	var caught := false
	var was_going_round := false
	var was_let_go := false
	## Whether any of it was in her view last tick, whether it was before that and left it, and where from her it was last seen.
	var is_seen := false
	var has_left := false
	var seen_toward := Vector2.ZERO
	var unseen := 0.0
	var has_gone_round := false

var _totals := {}
var _usec: Array[int] = []

func run(t: TestRunner) -> void:
	var from := int(OS.get_environment("MISTY_KOALA_FROM"))
	var cities := maxi(1, int(OS.get_environment("MISTY_KOALA_CITIES")))
	var mode := OS.get_environment("MISTY_KOALA_MODE")
	for i in range(from, from + cities):
		var day := int(OS.get_environment("MISTY_KOALA_DAY"))
		_one_city(t, absi(hash("misty-koala:%d" % i)), day if day > 0 else 3 + i % (Tuning.RUN_LENGTH_DAYS - 2), mode)
	_usec.sort()
	if not _usec.is_empty():
		print("MK TICK usec median %d p95 %d p999 %d worst %d of %d" % [_usec[_usec.size() / 2],
				_usec[_usec.size() * 95 / 100], _usec[_usec.size() * 999 / 1000], _usec[-1], _usec.size()])
	print("MK TOTAL %s from %d, %d cities: %s" % [mode, from, cities, _totals])
	var keys := _totals.keys()
	keys.sort()
	for key: String in keys:
		if mode == "leaves" or " | " in key:
			print("MK COUNT %s: %s" % [key, snappedf(float(_totals[key]), 0.01)])
	t.check(true, "printed")

## How far the middle of the picture lies from her, walking `way`.
func _led(way: Vector2) -> Vector2:
	var grown := LeadGrowth.new(Tuning.CAMERA_LEAD_GROWS_ACROSS, Tuning.CAMERA_LEAD_GROWS_DOWN,
			Tuning.CAMERA_LEAD_GROWS_UP) if OS.get_environment("MISTY_KOALA_GROWN") != "0" else LeadGrowth.new()
	# Told once, for as long as it takes to be whole.
	grown.step(way, LeadGrowth.WHOLE_AFTER)
	return Stroller.lead_for(way) + grown.offset() if way != Vector2.ZERO else Vector2.ZERO

func _count(key: String, by := 1.0) -> void:
	_totals[key] = float(_totals.get(key, 0.0)) + by

func _one_city(t: TestRunner, city_seed: int, day: int, mode: String) -> void:
	var run_state := RunCity.started_run(city_seed)
	run_state.header().set_day(day)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run_state, CityGenerator.generate(city_seed, Lattices.game()), RunCity.new_builder())
	var events := RunCity.events(city)
	events.set_physics_process(false)
	events.stream_within(Tuning.EVENT_STREAM_RADIUS)
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.enabled = false
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	events.use_player(her)
	var focus := FakeViewFocus.new()
	events.use_view_focus(focus)
	if mode == "doors":
		day = 9 + day % (Tuning.RUN_LENGTH_DAYS - 8)
		run_state.header().set_day(day)
	var spec := DaySpec.for_day(day)
	RigStreets.begin(city.streets(), city.map(), spec)
	var rng := RandomNumberGenerator.new()
	rng.seed = city_seed
	var consumed: Array[String] = []
	var start := CrowdLanes.arterial_pavement(city.map())
	start.y = city.map().world_size().y * 0.5
	her.global_position = start
	events.start_day(spec, rng, consumed, start)
	if mode == "starts":
		_starts(events, her, focus, city_seed, day)
	elif mode == "doors":
		_doors(events, her, focus, city_seed)
	elif mode == "held" or mode == "walls":
		_held(events, her, focus, city_seed, day, mode == "walls")
	elif mode == "fires":
		_fires(events, her, focus, city_seed)
	elif mode == "bikes":
		_bikes(events, her, focus, city_seed)
	elif mode == "men":
		_men(events, her, focus, city_seed, day)
	elif mode == "leaves":
		_leaves(events, her, focus, city_seed, day)
	elif mode == "days":
		_walk_the_day(events, her, focus, start, Tuning.day_length(day))
	elif mode == "corners":
		_turn_corners(events, her, focus, day, city_seed, Tuning.day_length(day), false)
	elif mode == "badges":
		_turn_corners(events, her, focus, day, city_seed, FORCED_WALK, true)
	else:
		_forced(events, her, focus, day, city_seed, mode)
	her.free()
	city.free()

func _forced(events: EventManager, her: Stroller, focus: FakeViewFocus, day: int, city_seed: int, mode: String) -> void:
	var map := events.world.city_map()
	var navigator := Navigator.new(map)
	var walks := Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("misty-koala:asks:%d" % city_seed)
	var ways: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
	var size := map.size_in_tiles()
	var asked := 0
	while asked < ASKS:
		var tile := Vector2i(rng.randi_range(0, size.x - 1), rng.randi_range(0, size.y - 1))
		var way := ways[rng.randi_range(0, 3)]
		if map.tile_at(tile) != GameEnums.TileType.SIDEWALK or not map.passable(tile, walks) \
				or not _runs_on(map, tile, Vector2i(way)):
			continue
		asked += 1
		_count("asked")
		var at := map.tile_to_world(tile)
		her.global_position = at
		her.velocity = way * Tuning.WALK_SPEED
		focus.move_to(at + _led(way), 0.0)
		events.stream_around(at)
		# One tick, so the view is looked through where she stands now.
		events._physics_process(STEP)
		var dog: EventInstance
		if mode == "sent":
			var row := Shipped.rows().by_id("charging_dog").for_day(Tuning.RUN_TAUGHT_DAY)
			var place: Vector2 = PendingWarning.kept_down_her_heading(map, row, way,
					func() -> VisibleView: return events.visible_view()).call(at)
			if place == Vector2.INF:
				_count("no place")
				continue
			_count("sited")
			if not navigator.is_open_way(place, at, EventInstance.mover_for(row)):
				_count("its way shut")
			dog = events.spawn_warned(row, PackedVector2Array([place]))
		else:
			var row := Shipped.rows().by_id("charging_dog").for_day(Tuning.RUN_TAUGHT_DAY + 1)
			var place := at + way.rotated(rng.randf_range(-1.2, 1.2)) * rng.randf_range(70.0, 150.0)
			if not map.passable(map.world_to_tile(place), EventInstance.mover_for(row)):
				_count("no place")
				continue
			_count("stood")
			dog = events._spawner.spawn(row, place)
		_let_it_run(events, her, focus, navigator, walks, dog, way, rng)

## Where the pursuer of a torn poster, a fire engine and the column would start with her at `ASKS` places, and what
## stands on the way from there.
func _starts(events: EventManager, her: Stroller, focus: FakeViewFocus, city_seed: int, day: int) -> void:
	var map := events.world.city_map()
	var navigator := Navigator.new(map)
	var walks := Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("misty-koala:starts:%d" % city_seed)
	var man := Shipped.rows().on_foot_on(DaySpec.for_day(maxi(day, 9)))
	var engine := Shipped.rows().by_id("fire_truck")
	var fire := Shipped.rows().by_id("burning_building")
	var truck := Shipped.rows().by_id("military_convoy")
	var size := map.size_in_tiles()
	var spine := map.lattice().up()
	var asked := 0
	while asked < ASKS:
		var tile := Vector2i(rng.randi_range(0, size.x - 1), rng.randi_range(0, size.y - 1))
		if map.tile_at(tile) != GameEnums.TileType.SIDEWALK or not map.passable(tile, walks):
			continue
		asked += 1
		var at := map.tile_to_world(tile)
		_stand(events, her, focus, at)
		var start := events._ahead._where_the_sent_pursuer_starts(man, at, Vector2.ZERO, asked % 2 == 0)
		_count_a_start("sent man", start.at, start.at != Vector2.INF
				and navigator.is_open_way(start.at, at, EventInstance.mover_for(man)))
		if start.at != Vector2.INF:
			_count("sent man open but for her own tile", float(navigator.clear_line(start.at, at, EventInstance.mover_for(man))
					and not navigator.is_open_way(start.at, at, EventInstance.mover_for(man))))
		if map.pavement_inward(tile) != Vector2i.ZERO:
			events._warnings.clear()
			events._spawner._summon_the_sighted_row(fire, at)
			var up := events._warnings.pending_warnings()
			var place: Vector2 = up[0]._place if not up.is_empty() else Vector2.INF
			var kerb := EngineStop.beside(map, at)
			if place != Vector2.INF and absf(place.x - kerb.x) > 1.0 and absf(place.y - kerb.y) > 1.0:
				_count("fire engine round a corner")
				place = kerb
			_count_a_start("fire engine", place, place != Vector2.INF and navigator.is_open_way(place,
					kerb, EventInstance.mover_for(engine)))
			events._warnings.clear()
		if map.main_road_corridor() < 0:
			continue
		at.x = CrowdLanes.arterial_pavement(map).x
		_stand(events, her, focus, at)
		var going := 1.0 if asked % 2 == 0 else -1.0
		var lane := CrowdLanes.lane_centre(spine, map.main_road_corridor(), CrowdLanes.road_lane(spine, going))
		var bottom := map.world_size().y - Tuning.TILE_SIZE * 0.5
		var front := PendingWarning.in_its_lane(truck, at, Vector2(lane, 0.0), Vector2(0.0, going),
				Tuning.TILE_SIZE * 0.5, bottom, events.visible_view())
		var drives := EventInstance.mover_for(truck)
		_count_a_start("column", front, front != Vector2.INF and navigator.is_open_way(front, Vector2(lane, at.y), drives))
		if front != Vector2.INF:
			_count("column shut before its road ends", float(not navigator.is_open_way(front,
					Vector2(lane, bottom if going > 0.0 else Tuning.TILE_SIZE * 0.5), drives)))

## The sent pursuer and the fire engine under their badges, she running while each is up.
func _held(events: EventManager, her: Stroller, focus: FakeViewFocus, city_seed: int, day: int, by_a_wall: bool) -> void:
	var map := events.world.city_map()
	var navigator := Navigator.new(map)
	var walks := Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("misty-koala:held:%d" % city_seed)
	var man := Shipped.rows().on_foot_on(DaySpec.for_day(maxi(day, 9)))
	var fire := Shipped.rows().by_id("burning_building")
	var size := map.size_in_tiles()
	var asked := 0
	var bodies := events.spawn_siting()._region_today()
	if by_a_wall and (bodies == null or bodies.centres.is_empty()):
		_count("cities with no wall")
		return
	while asked < ASKS * (2 if by_a_wall else 1):
		var tile := Vector2i(rng.randi_range(0, size.x - 1), rng.randi_range(0, size.y - 1))
		if by_a_wall:
			tile = map.world_to_tile(bodies.centres[rng.randi_range(0, bodies.centres.size() - 1)]
					+ Vector2.RIGHT.rotated(rng.randf() * TAU) * rng.randf_range(60.0, 420.0))
		if not map.in_bounds(tile) or map.tile_at(tile) != GameEnums.TileType.SIDEWALK or not map.passable(tile, walks):
			continue
		asked += 1
		var at := map.tile_to_world(tile)
		_stand(events, her, focus, at)
		events._warnings.clear()
		var came: Array[Vector2] = []
		var up_first := asked % 2 == 0
		var search := func(standing: Vector2, prefer: Vector2) -> SpawnSiting.Start:
			return events._ahead._where_the_sent_pursuer_starts(man, standing, prefer, up_first)
		var arrive := func(place: Vector2, _standing: Vector2, _start: SpawnSiting.Start) -> void:
			came.append(place)
		events._warnings.send_from_out_of_sight(man, at, events.spawn_siting(), search, arrive)
		# By a wall she runs at the place, three in four, as the run that brings it into view does.
		_under_the_badge(events, her, focus, navigator, walks, "sent man", came, asked * 4 + (3 if asked % 4 == 3 else 0)
				if by_a_wall else asked)
		if not came.is_empty():
			var siting := events.spawn_siting()
			var now := siting.ask(EventFootprints.footprint_of(man), EventInstance.mover_for(man), her.global_position)
			for rule: SpawnSiting.Rule in [SpawnSiting.Rule.CLEAR_OF_THE_BOUNDARY, SpawnSiting.Rule.LEGAL_GROUND,
					SpawnSiting.Rule.OUT_OF_SIGHT]:
				_count("sent man came against " + str(SpawnSiting.Rule.find_key(rule)), float(not siting.allows(rule, now, came[0])))
		if by_a_wall:
			continue
		if not came.is_empty() and not navigator.clear_line(came[0], her.global_position, Mover.on_foot()):
			_chase_her_standing(events, her, events.spawn_warned(man, PackedVector2Array([came[0]])))
		if map.pavement_inward(tile) == Vector2i.ZERO:
			continue
		_stand(events, her, focus, at)
		events._warnings.clear()
		var before := events.instances().duplicate()
		events._spawner._summon_the_sighted_row(fire, at)
		came = []
		_under_the_badge(events, her, focus, navigator, walks, "fire engine", came, asked, before,
				EngineStop.beside(map, at))

## Runs the one warning up, she running under it, and counts what came of it under `who`. The arrival is read off
## `came`, or, for the engine, off the instances that are not in `before`, whose way is asked to `kerb`.
func _under_the_badge(events: EventManager, her: Stroller, focus: FakeViewFocus, navigator: Navigator,
		walks: Mover, who: String, came: Array[Vector2], turn: int, before: Array = [], kerb := Vector2.INF) -> void:
	var up := events._warnings.pending_warnings()
	if up.is_empty():
		_count(who + " no badge")
		return
	var warning := up[0]
	var chosen := warning._place
	var stood := her.global_position
	var toward := (chosen - her.global_position).normalized()
	var way := Vector2(signf(toward.x), 0.0) if absf(toward.x) > absf(toward.y) else Vector2(0.0, signf(toward.y))
	if turn % 4 == 1:
		way = -way
	elif turn % 4 == 3:
		way = way.orthogonal()
	_count(who + " badges")
	for _tick in int(3.0 / STEP):
		var moved := navigator.step(her.global_position, way * Tuning.RUN_SPEED * STEP, walks)
		her.velocity = way * Tuning.RUN_SPEED
		her.global_position += moved
		focus.move_to(her.global_position + _led(way), 0.0)
		events._physics_process(STEP)
		if not events._warnings.pending_warnings().has(warning):
			break
	if kerb != Vector2.INF:
		for instance in events.instances():
			if instance.row_id() == "fire_truck" and not before.has(instance):
				came.append(instance.global_position)
				_count("fire engine came shut", float(not navigator.is_open_way(instance.global_position, kerb,
						EventInstance.mover_for(instance.row()))))
				instance.end_now()
	if came.is_empty():
		_count(who + " down with nobody")
		return
	_count(who + " came after a wait", float(warning.shown_for() > warning.row().warned_for() + STEP))
	var off := came[0] - chosen
	# The line the badge chose it on: from her then to the place.
	var along := (chosen - stood).normalized()
	var kept := "where chosen" if off.length() < 1.0 \
			else "further along" if absf(off.cross(along)) < Tuning.TILE_SIZE else "elsewhere"
	_count(who + " " + kept)
	if who == "sent man" and not navigator.clear_line(came[0], her.global_position, Mover.on_foot()):
		_count("sent man came shut, " + kept)
		print("MK BADGE SHUT %s: chosen %s came %s she %s -> %s, open to where she stood %s" % [kept, chosen, came[0],
				stood, her.global_position, navigator.clear_line(came[0], stood, Mover.on_foot())])

## Every raised boom crossed both ways, and the guard the crossing sets on her.
func _doors(events: EventManager, her: Stroller, focus: FakeViewFocus, city_seed: int) -> void:
	var map := events.world.city_map()
	var navigator := Navigator.new(map)
	var walks := Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)
	var booms: Array[Vector2] = []
	for plan in events.plans():
		if plan.is_a_boom():
			booms.append(plan.placed_at())
	var turn := 0
	for boom_at in booms:
		for sense: float in [1.0, -1.0]:
			# Put down there, so no door's line is walked under on the way.
			her.reset_at(boom_at)
			events._checkpoints.clear()
			_stand(events, her, focus, boom_at)
			var boom: EventInstance = null
			for part in events.world.door_parts():
				if part.is_a_boom() and part.global_position.distance_to(boom_at) < 8.0:
					boom = part
			if boom == null:
				_count("boom not streamed")
				break
			var axis := boom.facing_now()
			her.reset_at(boom.global_position - axis * sense * 40.0)
			events._physics_process(STEP)
			turn += 1
			_count("crossings")
			var way := axis * sense
			var pace: float = [0.0, Tuning.WALK_SPEED, Tuning.RUN_SPEED][turn % 3]
			for i in 16:
				her.global_position = boom.global_position + axis * sense * (-40.0 + 8.0 * float(i))
				focus.move_to(her.global_position + _led(way), 0.0)
				events._physics_process(STEP)
			var before := events.instances().duplicate()
			var man: EventInstance = null
			for tick in int(3.0 / STEP):
				var side := way.orthogonal() * (1.0 if turn % 2 == 0 else -1.0)
				if tick % 12 == 11 and navigator.is_open_way(her.global_position, her.global_position + side * 90.0, walks):
					way = side
				her.velocity = way * pace
				her.global_position += navigator.step(her.global_position, way * pace * STEP, walks)
				focus.move_to(her.global_position + _led(way), 0.0)
				events._physics_process(STEP)
				for instance in events.instances():
					if instance.row_id() == "door_guard" and not before.has(instance) and not instance.is_on_its_way_out():
						man = instance
				if man != null:
					break
			if man == null:
				_count("no guard")
				continue
			_count("guard came")
			if not navigator.clear_line(man.global_position, her.global_position, Mover.on_foot()):
				_count("guard came shut")
				print("MK DOOR SHUT boom %s guard %s her %s pace %.0f" % [boom.global_position, man.global_position,
						her.global_position, pace])
				_chase_her_standing(events, her, man)
			else:
				man.end_now()

## A sidewalk place drawn from `rng` she may stand on, beside a street, or `Vector2i(-1, -1)`.
func _a_sidewalk(map: CityMap, rng: RandomNumberGenerator) -> Vector2i:
	var size := map.size_in_tiles()
	var tile := Vector2i(rng.randi_range(0, size.x - 1), rng.randi_range(0, size.y - 1))
	return tile if map.tile_at(tile) == GameEnums.TileType.SIDEWALK and map.pavement_inward(tile) != Vector2i.ZERO \
			and map.passable(tile, Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)) else Vector2i(-1, -1)

## Steps her `way` at `pace` for one tick, the events with her.
func _step_her(events: EventManager, her: Stroller, focus: FakeViewFocus, navigator: Navigator, way: Vector2, pace: float) -> bool:
	var moved := navigator.step(her.global_position, way * pace * STEP, Mover.on_foot(Tuning.PLAYER_BODY_RADIUS))
	her.velocity = way * pace
	her.global_position += moved
	focus.move_to(her.global_position + _led(way), 0.0)
	events._physics_process(STEP)
	return moved.length() >= 1.0

func _fires(events: EventManager, her: Stroller, focus: FakeViewFocus, city_seed: int) -> void:
	var map := events.world.city_map()
	var navigator := Navigator.new(map)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("misty-koala:fires:%d" % city_seed)
	var fire := Shipped.rows().by_id("burning_building")
	var asked := 0
	while asked < ASKS:
		var tile := _a_sidewalk(map, rng)
		if tile.x < 0:
			continue
		var at := map.tile_to_world(tile)
		var stands := map.world_to_tile(at + Vector2.RIGHT.rotated(rng.randf() * TAU) * rng.randf_range(40.0, 280.0))
		if not map.in_bounds(stands) or not map.passable(stands, Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)):
			continue
		_stand(events, her, focus, map.tile_to_world(stands))
		if not events.visible_view().sees(at):
			continue
		asked += 1
		var again := AskedAgain.new()
		var way := Vector2.UP.rotated(PI / 2.0 * rng.randi_range(0, 3))
		var called := -1.0
		for tick in int(WANDERS / STEP):
			events._warnings.clear()
			if events.visible_view().sees(at) and again.is_due(STEP, her.global_position):
				if events._spawner._summon_the_sighted_row(fire, at):
					called = float(tick) * STEP
					break
				again.refuse(her.global_position)
			if not _step_her(events, her, focus, navigator, way, Tuning.WALK_SPEED) or tick % 60 == 59:
				way = way.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
		events._warnings.clear()
		_count("fires")
		_count("engine never" if called < 0.0 else "engine at once" if called == 0.0 else "engine later")
		if called > 0.0:
			print("MK ENGINE after %.1fs" % called)

## What she does while his badge is up and after it, each at a walk and at a run (`bikes`).
const BIKE_MOVES: Array[String] = ["walks on", "turns left", "turns right", "turns about", "stands"]

func _bikes(events: EventManager, her: Stroller, focus: FakeViewFocus, city_seed: int) -> void:
	var map := events.world.city_map()
	var navigator := Navigator.new(map)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("misty-koala:bikes:%d" % city_seed)
	for asked in ASKS * BIKE_MOVES.size() * 2:
		var move := BIKE_MOVES[asked % BIKE_MOVES.size()]
		var pace := Tuning.WALK_SPEED if asked % (BIKE_MOVES.size() * 2) < BIKE_MOVES.size() else Tuning.RUN_SPEED
		var from := Vector2.INF
		var going := Vector2.ZERO
		while from == Vector2.INF:
			var tile := _a_sidewalk(map, rng)
			if tile.x < 0:
				continue
			var inward := map.pavement_inward(tile)
			going = Vector2(inward.y, inward.x) * (1.0 if rng.randf() < 0.5 else -1.0)
			from = map.tile_to_world(tile)
			if move.begins_with("turns ") and move != "turns about":
				from = _before_a_corner(map, navigator, from, going, _turned_to(move, going))
		_one_bike(events, her, focus, navigator, from, going, move, pace)

## The way she goes having made `move`, warned of him from `going`: to her own left or right, back, or nowhere.
static func _turned_to(move: String, going: Vector2) -> Vector2:
	match move:
		"turns left":
			return Vector2(going.y, -going.x)
		"turns right":
			return Vector2(-going.y, going.x)
		"turns about":
			return -going
		"stands":
			return Vector2.ZERO
	return going

## A place down the street from `at` where a side street opens toward `side` within two tiles, or `Vector2.INF`.
static func _before_a_corner(map: CityMap, navigator: Navigator, at: Vector2, going: Vector2, side: Vector2) -> Vector2:
	var walks := Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)
	for on in 12:
		var there := at + going * (Tuning.TILE_SIZE * float(on))
		if not navigator.is_open_way(at, there, walks):
			return Vector2.INF
		if map.pavement_inward(map.world_to_tile(there)) != Vector2i.ZERO \
				and _opens_at(navigator, there, going, side) > 0:
			return there
	return Vector2.INF

## How many half tiles on from `at` the ground is open toward `side` for a street's length, up to four, or -1.
static func _opens_at(navigator: Navigator, at: Vector2, going: Vector2, side: Vector2) -> int:
	var walks := Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)
	for on in 5:
		var there := at + going * (Tuning.TILE_SIZE * 0.5 * float(on))
		if navigator.is_open_way(there, there + side * 260.0, walks):
			return on
	return -1

## Has the director site him for her at `from` walking `going`, and where he is sited puts his badge up, runs it out with
## her making `move` at `pace`, and follows whoever comes until he is gone.
func _one_bike(events: EventManager, her: Stroller, focus: FakeViewFocus, navigator: Navigator, from: Vector2,
		going: Vector2, move: String, pace: float) -> void:
	var row := Shipped.rows().by_id("cyclist")
	var key := " | %s" % move
	_stand(events, her, focus, from)
	# The camera leads her the way she walks as the badge goes up.
	focus.move_to(from + _led(going), 0.0)
	her.velocity = going * Tuning.WALK_SPEED
	events._physics_process(STEP)
	_count("bikes asked" + key)
	var began := Time.get_ticks_usec()
	var sited: Array = events._ahead._director._sited(row, from, going, events.visible_view())
	_usec.append(Time.get_ticks_usec() - began)
	var path: PackedVector2Array = sited[0]
	if path.is_empty():
		return
	var direction := (path[0] - path[1]).normalized()
	events._warnings.clear()
	events._ahead._warn_down_her_line(row, from, direction)
	var up := events._warnings.pending_warnings()
	if up.is_empty():
		_count("bikes sited and no badge" + key)
		return
	_count("bike badges" + key)
	var warning := up[0]
	var said := warning.points_at()
	var before := events.instances().duplicate()
	var way := going
	var turn := _turned_to(move, going)
	var bike: EventInstance = null
	var badge := 0.0
	var clock := 0.0
	var seen_at := INF
	var reached_at := INF
	var nearest := INF
	var box := EventFootprints.footprint_of(row)
	while clock < 12.0:
		if way != turn and (is_zero_approx(turn.dot(going)) == false or turn == Vector2.ZERO
				or navigator.is_open_way(her.global_position, her.global_position + turn * 200.0,
				Mover.on_foot(Tuning.PLAYER_BODY_RADIUS))):
			way = turn
		_step_her(events, her, focus, navigator, way, pace)
		clock += STEP
		if bike == null:
			if events._warnings.pending_warnings().has(warning):
				badge = clock
				continue
			if warning.was_withdrawn():
				_count("bike badges down with nobody" + key)
				return
			for instance in events.instances():
				if instance.row_id() == "cyclist" and not before.has(instance):
					bike = instance
			if bike == null:
				_count("bike not found" + key)
				return
			_note_where_he_comes(bike, navigator, her.global_position, said, direction, key)
			_count("bike came after a wait" + key, float(badge > row.warned_for() + STEP))
		if not is_instance_valid(bike) or bike.is_gone():
			break
		var gap := bike.global_position.distance_to(her.global_position)
		nearest = minf(nearest, gap)
		if seen_at == INF and events.visible_view().sees_any(Rect2(bike.global_position + box.position, box.size)):
			seen_at = clock
		if reached_at == INF and gap <= bike.core_within():
			reached_at = clock
	_count("bike came" + key)
	_count("bike never in her view" + key, float(seen_at == INF))
	_count("bike passed her within his field" + key, float(nearest <= row.heard_within()))
	_count("bike reached her" + key, float(reached_at < INF))
	if seen_at == INF:
		_worst("bike badge longest up with him never seen" + key, clock)
	else:
		_worst("bike badge to in view, longest" + key, seen_at)
	if reached_at < INF:
		_least("bike badge to reach, shortest" + key, reached_at)
	if is_instance_valid(bike) and not bike.is_gone():
		bike.end_now()

## Counts where `bike` was made against the place his badge said at first, `said`: down the same lane, another lane of that
## street (a street's width off at most), or off it, and whether what is shut stops him before he is level with her.
func _note_where_he_comes(bike: EventInstance, navigator: Navigator, at: Vector2, said: Vector2, direction: Vector2,
		key: String) -> void:
	var made := bike.global_position
	var off := absf((made - said).dot(direction.orthogonal()))
	_count("bike %s%s" % ["in the lane his badge chose" if off <= 16.0 else "moved over to 80px" if off <= 80.0
			else "moved over further than 80px", key])
	var level := made - direction * maxf((made - at).dot(direction), 0.0)
	_count("bike came shut short of her" + key, float(not navigator.is_open_way(made, level,
			EventInstance.mover_for(bike.row()))))

func _worst(key: String, value: float) -> void:
	_totals[key] = maxf(float(_totals.get(key, 0.0)), value)

func _least(key: String, value: float) -> void:
	_totals[key] = minf(float(_totals.get(key, INF)), value)

func _men(events: EventManager, her: Stroller, focus: FakeViewFocus, city_seed: int, day: int) -> void:
	var map := events.world.city_map()
	var navigator := Navigator.new(map)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("misty-koala:men:%d" % city_seed)
	for asked in ASKS:
		var parks := asked % 2 == 1
		var row := Shipped.rows().heated(Shipped.rows().by_id("night_raid" if parks else "police_patrol").for_day(day),
				Tuning.RESISTANCE_GOAL)
		var tile := _a_sidewalk(map, rng)
		while tile.x < 0:
			tile = _a_sidewalk(map, rng)
		var at := map.tile_to_world(tile)
		var kerb := EngineStop.beside(map, at)
		var inward := map.pavement_inward(tile)
		var along := Vector2(absi(inward.y), absi(inward.x))
		var path := PackedVector2Array([kerb - along * 420.0, kerb + along * 420.0])
		if parks:
			var stands := map.world_to_tile(at + along * rng.randf_range(90.0, 180.0) * (1.0 if rng.randf() < 0.5 else -1.0))
			if not map.in_bounds(stands) or map.tile_at(stands) != GameEnums.TileType.SIDEWALK \
					or not map.passable(stands, Mover.on_foot()):
				continue
			path = PackedVector2Array([map.tile_to_world(stands)])
		elif not navigator.is_open_way(path[0], path[1], EventInstance.mover_for(row)):
			continue
		_stand(events, her, focus, at)
		var before := events.instances().duplicate()
		var car := events._spawner.spawn(row, path[0], PackedVector2Array() if parks else path)
		_count(row.id() + " met")
		var is_out := false
		var shut_men: Array[EventInstance] = []
		for _tick in int(20.0 / STEP):
			if is_out or not is_instance_valid(car) or car.is_gone():
				break
			_step_her(events, her, focus, navigator, Vector2.ZERO, 0.0)
			for man in events.instances():
				if man == car or before.has(man) or not man.pursues():
					continue
				is_out = true
				_count(row.id() + " men")
				var shut := not navigator.clear_line(man.global_position, at, Mover.on_foot())
				_count(row.id() + " men with no clear way", float(shut))
				if shut:
					_count(row.id() + " men with no clear way, beside the vehicle's own body",
							float(not map.passable(map.world_to_tile(man.global_position), Mover.on_foot())))
					shut_men.append(man)
					man.set_meta("from", [man.global_position, car.global_position, car.where_its_officer_may_get_out(man.row(), 0, 2)])
				_count(row.id() + " men on the far side", float((man.global_position - car.global_position).dot(Vector2(inward)) > 0.0))
				before.append(man)
		for man in shut_men:
			if is_instance_valid(man) and not man.is_gone():
				_chase_her_standing(events, her, man)
		for instance: EventInstance in events.instances().duplicate():
			if instance == car or instance.pursues() and before.has(instance) and instance.get_parent() == car.get_parent() \
					and instance.global_position.distance_to(at) < 420.0:
				instance.end_now()

## Runs `man`'s chase with her standing where she is, and counts whether he reaches her or lets go.
func _chase_her_standing(events: EventManager, her: Stroller, man: EventInstance) -> void:
	her.velocity = Vector2.ZERO
	for _tick in int(12.0 / STEP):
		events._physics_process(STEP)
		if man.is_facing_her_shut_off() or man.is_on_its_way_out():
			_count("sent man shut, lets her go")
			print("MK LETS GO %s from %s at %s her %s" % [man.row_id(), man.get_meta("from", Vector2.INF), man.global_position, her.global_position])
			break
		if man.global_position.distance_to(her.global_position) <= 26.0:
			_count("sent man shut, reaches her")
			break
	man.end_now()

func _stand(events: EventManager, her: Stroller, focus: FakeViewFocus, at: Vector2) -> void:
	her.global_position = at
	her.velocity = Vector2.ZERO
	focus.move_to(at, 0.0)
	events.stream_around(at)
	events._physics_process(STEP)

func _count_a_start(who: String, place: Vector2, is_open: bool) -> void:
	_count("%s asked" % who)
	_count("%s no place" % who, float(place == Vector2.INF))
	_count("%s its way shut" % who, float(place != Vector2.INF and not is_open))

## Whether the sidewalk runs on from `tile` along `way`, as it does the way she walks down a street.
static func _runs_on(map: CityMap, tile: Vector2i, way: Vector2i) -> bool:
	for on in range(1, 5):
		if map.tile_at(tile + way * on) != GameEnums.TileType.SIDEWALK:
			return false
	return true

## Runs the manager with her walking on, `mode`'s dog watched, until it is over or `RUNS` have passed.
func _let_it_run(events: EventManager, her: Stroller, focus: FakeViewFocus, navigator: Navigator, walks: Mover,
		dog: EventInstance, way: Vector2, rng: RandomNumberGenerator) -> void:
	var watched := Watched.new()
	watched.row = dog.row_id()
	watched.at = dog.global_position
	for tick in int(RUNS / STEP):
		if tick % 30 == 29:
			# She turns the corner where there is one.
			var side := way.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
			if navigator.is_open_way(her.global_position, her.global_position + side * 90.0, walks):
				way = side
		var moved := navigator.step(her.global_position, way * Tuning.WALK_SPEED * STEP, walks)
		if moved.length() < 1.0:
			way = way.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
		her.velocity = way * Tuning.WALK_SPEED
		her.global_position += moved
		focus.move_to(her.global_position + _led(way), 0.0)
		events._physics_process(STEP)
		if is_instance_valid(dog) and not dog.is_gone():
			_watch_the_way_round(watched, dog)
		if not is_instance_valid(dog) or dog.is_gone() or dog.is_on_its_way_out():
			break
		_watch(watched, dog, her.global_position, navigator)
		if watched.caught:
			break
	_tell(watched)
	if is_instance_valid(dog):
		dog.end_now()

func _watch(watched: Watched, chaser: EventInstance, her: Vector2, navigator: Navigator) -> void:
	_watch_the_way_round(watched, chaser)
	if not watched.caught:
		_watch_it_leave(watched, watched.row, chaser, her)
	var moved := chaser.global_position.distance_to(watched.at)
	watched.at = chaser.global_position
	var gap := chaser.global_position.distance_to(her)
	if chaser.is_waiting() or chaser.is_on_its_way_out() or chaser.is_standing_for_its_notice() \
			or chaser.has_stopped_her():
		watched.held = 0.0
		return
	watched.chased += STEP
	if gap <= 26.0:
		watched.caught = true
	var is_kept_off := not chaser.is_telegraphing() or gap > chaser.row().pursuit().speed() * STEP \
			+ chaser._charge_radius() or not navigator.clear_line(chaser.global_position, her, Mover.on_foot())
	if gap > NEAR and is_kept_off and moved < chaser.row().pursuit().speed() * STEP * 0.25:
		watched.held += STEP
		watched.whole += STEP
		watched.longest = maxf(watched.longest, watched.held)
		if not watched.caught:
			watched.before_a_catch = watched.longest
	else:
		watched.held = 0.0

## Counts a chaser that had been in her view leaving it and coming back into it, as `who`'s. What is on its way out is no
## chase any more.
func _watch_it_leave(watched: Watched, who: String, chaser: EventInstance, her: Vector2) -> void:
	var view := chaser._where.view()
	if view == null or chaser.is_waiting() or chaser.is_on_its_way_out() or chaser.is_gone():
		# One that waits again warns her again before it comes.
		watched.is_seen = false
		watched.has_left = false
		return
	var box := EventFootprints.footprint_of(chaser.row())
	var sees := view.sees_any(Rect2(chaser.global_position + box.position, box.size))
	var toward := (chaser.global_position - her).normalized()
	var pursuit := chaser._composed.pursuit()
	watched.has_gone_round = watched.has_gone_round or (pursuit != null and pursuit._goes_round)
	var how := ", round" if watched.has_gone_round else ""
	if sees:
		if watched.has_left:
			_count(who + " | came back" + how)
			var is_other_side := absf(toward.angle_to(watched.seen_toward)) > PI / 4.0
			_count(who + " | came back from another side" + how, float(is_other_side))
			print("MK BACK%s %s %s unseen %.2fs, last seen %.0f degrees away, %.0fpx off, her %s it %s" % [how, who,
					"OTHER SIDE" if is_other_side else "same side", watched.unseen,
					rad_to_deg(absf(toward.angle_to(watched.seen_toward))), chaser.global_position.distance_to(her), her,
					chaser.global_position])
		watched.has_left = false
		watched.seen_toward = toward
		watched.unseen = 0.0
	elif watched.is_seen:
		watched.has_left = true
		_count(who + " | left her view" + how)
		_count(who + " | left her view, his hand still up", float(chaser.is_telegraphing()))
	if watched.has_left:
		watched.unseen += STEP
	watched.is_seen = sees

## Each kind of chaser, she standing, walking off, walking across or turning corners.
func _leaves(events: EventManager, her: Stroller, focus: FakeViewFocus, city_seed: int, day: int) -> void:
	var map := events.world.city_map()
	var navigator := Navigator.new(map)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("misty-koala:leaves:%d" % city_seed)
	var pursuer := Shipped.rows().on_foot_on(DaySpec.for_day(day))
	var kinds: Array[String] = ["night_raid", "police_patrol", "night_raid", "sent man", "night_raid", "sent dog", "waiting dog"]
	var only := OS.get_environment("MISTY_KOALA_ONLY")
	for asked in ASKS * 7:
		var kind := kinds[asked % kinds.size()]
		# Drawn whether it is watched or not, so a run of one kind meets the same places.
		var tile := _a_sidewalk(map, rng)
		while tile.x < 0:
			tile = _a_sidewalk(map, rng)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var off := rng.randf_range(90.0, 180.0)
		if only != "" and only != kind:
			continue
		var gait: String = ["stands", "walks off", "walks across", "turns corners"][(asked / kinds.size()) % 4]
		var at := map.tile_to_world(tile)
		var inward := map.pavement_inward(tile)
		var along := Vector2(absi(inward.y), absi(inward.x))
		_stand(events, her, focus, at)
		var before := events.instances().duplicate()
		var men: Array[EventInstance] = []
		var car: EventInstance = null
		if kind == "sent man":
			var start := events._ahead._where_the_sent_pursuer_starts(pursuer, at, Vector2.ZERO, asked % 2 == 0)
			if start.at != Vector2.INF:
				men.append(events.spawn_warned(pursuer, PackedVector2Array([start.at])))
		elif kind == "sent dog":
			var row := Shipped.rows().by_id("charging_dog").for_day(Tuning.RUN_TAUGHT_DAY)
			var place: Vector2 = PendingWarning.kept_down_her_heading(map, row, along * side,
					func() -> VisibleView: return events.visible_view()).call(at)
			if place != Vector2.INF:
				men.append(events.spawn_warned(row, PackedVector2Array([place])))
		elif kind == "waiting dog":
			var row := Shipped.rows().by_id("charging_dog").for_day(day)
			if map.passable(map.world_to_tile(at + along * side * off * 0.7), EventInstance.mover_for(row)):
				men.append(events._spawner.spawn(row, at + along * side * off * 0.7))
		else:
			car = _a_vehicle(events, navigator, kind, day, at, along, off * side)
			for _tick in int(20.0 / STEP):
				if not men.is_empty() or car == null or not is_instance_valid(car) or car.is_gone():
					break
				_step_her(events, her, focus, navigator, Vector2.ZERO, 0.0)
				for man in events.instances():
					if man != car and not before.has(man) and man.pursues():
						men.append(man)
		if not men.is_empty():
			_until_they_are_done(events, her, focus, navigator, men, kind + " " + gait, gait)
		for instance: EventInstance in men + [car]:
			if is_instance_valid(instance) and not instance.is_gone():
				instance.end_now()

## A patrol car driven past `at` or a raid's van parked `off` px up her sidewalk from it, as the hottest run has them on
## `day`; null where there is no ground for it.
func _a_vehicle(events: EventManager, navigator: Navigator, id: String, day: int, at: Vector2, along: Vector2,
		off: float) -> EventInstance:
	var map := events.world.city_map()
	var row := Shipped.rows().heated(Shipped.rows().by_id(id).for_day(day), Tuning.RESISTANCE_GOAL)
	if id == "police_patrol":
		var kerb := EngineStop.beside(map, at)
		var path := PackedVector2Array([kerb - along * 420.0, kerb + along * 420.0])
		if not navigator.is_open_way(path[0], path[1], EventInstance.mover_for(row)):
			return null
		return events._spawner.spawn(row, path[0], path)
	var stands := map.world_to_tile(at + along * off)
	if not map.in_bounds(stands) or map.tile_at(stands) != GameEnums.TileType.SIDEWALK or not map.passable(stands, Mover.on_foot()):
		return null
	return events._spawner.spawn(row, map.tile_to_world(stands))

## Runs `men`'s chases with her keeping `gait`, each until it reaches her, lets her go or `LEAVES_FOR` have passed. The
## camera's lead swings as hers does.
func _until_they_are_done(events: EventManager, her: Stroller, focus: FakeViewFocus, navigator: Navigator,
		men: Array[EventInstance], who: String, gait: String) -> void:
	var from := her.global_position - men[0].global_position
	var way := Vector2.ZERO
	if gait != "stands":
		way = Vector2(signf(from.x), 0.0) if absf(from.x) > absf(from.y) else Vector2(0.0, signf(from.y))
		if gait == "walks across":
			way = way.orthogonal()
	var walks := Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)
	var lead := Vector2.ZERO
	var turns := RandomNumberGenerator.new()
	turns.seed = hash(her.global_position)
	var watched: Array[Watched] = []
	var open: Array[EventInstance] = men.duplicate()
	for man in men:
		watched.append(Watched.new())
		_count(who + " | chases")
	for tick in int(LEAVES_FOR / STEP):
		if gait == "turns corners" and tick % 30 == 29:
			var side := way.orthogonal() * (1.0 if turns.randf() < 0.5 else -1.0)
			if navigator.is_open_way(her.global_position, her.global_position + side * 90.0, walks):
				way = side
		if way != Vector2.ZERO:
			var moved := navigator.step(her.global_position, way * Tuning.WALK_SPEED * STEP, walks)
			her.global_position += moved
			if moved.length() < 1.0:
				way = way.orthogonal()
		her.velocity = way * Tuning.WALK_SPEED
		lead = lead.lerp(_led(way), minf(STEP * Stroller.CAMERA_LOOK_AHEAD_EASE, 1.0))
		focus.move_to(her.global_position + lead, 0.0)
		events._physics_process(STEP)
		for i in men.size():
			var man := men[i]
			if not open.has(man):
				continue
			if is_instance_valid(man) and not man.is_gone():
				_watch_it_leave(watched[i], who, man, her.global_position)
			var how := ", round" if watched[i].has_gone_round else ""
			if not is_instance_valid(man) or man.is_gone() or man.is_on_its_way_out():
				_count(who + " | gave up" + how)
			elif not man.is_telegraphing() and not man.is_waiting() \
					and man.global_position.distance_to(her.global_position) <= 26.0:
				_count(who + " | reached her" + how)
			else:
				continue
			open.erase(man)
		if open.is_empty():
			break
	_count(who + " | neither in time", open.size())

## Counts a way round taken, once each time one is, and a chase let go because its way was shut: with the ways it had, in
## tiles beside the straight way, and whether she saw it stand there.
func _watch_the_way_round(watched: Watched, chaser: EventInstance) -> void:
	var pursuit := chaser._composed.pursuit()
	if pursuit == null:
		return
	# Past a catch the day would be over; this walker walks on, and is counted apart.
	var past := ", past a catch" if watched.caught else ""
	if pursuit._goes_round and not watched.was_going_round:
		_count(watched.row + " way round taken" + past)
		print("MK TAKEN %s%s %s" % [watched.row, past, _way_told(chaser)])
	watched.was_going_round = pursuit._goes_round
	if chaser.is_facing_her_shut_off() and not watched.was_let_go:
		watched.was_let_go = true
		_count(watched.row + " let go" + past)
		print("MK LET GO %s%s %s" % [watched.row, past, _way_told(chaser)])

## The instances counted as started, by instance id.
var _started := {}

## Counts `instance` once, as it starts at her: created for it, or done waiting. What only stands is not counted.
func _count_as_it_starts(instance: EventInstance, her: Vector2, navigator: Navigator) -> void:
	var row := instance.row()
	if _started.has(instance.get_instance_id()) or not row.pursues() and not row.comes_toward_her() \
			or row.pursues() and instance.is_waiting() or instance.is_on_its_way_out():
		return
	_started[instance.get_instance_id()] = true
	var at := instance.global_position
	var to := her
	if not row.pursues():
		# What passes her by is asked as far as her level.
		var way := instance.facing_now()
		to = at + way * maxf((her - at).dot(way), 0.0)
	_count(row.id() + " started")
	if not navigator.clear_line(at, to, EventInstance.mover_for(row), instance._body.tiles()):
		_count(row.id() + " started shut")
		print("MK SHUT %s %.0f px off, way %s" % [row.id(), at.distance_to(her), instance.facing_now()])

func _way_told(chaser: EventInstance) -> String:
	var way := chaser._chase_way
	var at := chaser.global_position
	if way == null:
		return "no way asked"
	var seen := 0
	var view := chaser._where.view()
	var tiles := way.way_from(at)
	for tile in tiles:
		seen += int(view == null or view.sees(tile))
	return "%d px off, %d tiles, straight %d, %d of %d seen, itself %s" % [at.distance_to(chaser._where.at()), way.tiles_from(at), way.tiles_straight_from(at), seen,
			tiles.size(), "seen" if view == null or view.sees(at) else "not seen"]

func _tell(watched: Watched) -> void:
	if watched.chased <= 0.0:
		return
	_count(watched.row + " chases")
	_count(watched.row + " caught", float(watched.caught))
	_count(watched.row + " held sec", watched.whole)
	for bound: float in [0.5, 1.2, 2.0, 5.0]:
		_count("%s held over %.1f" % [watched.row, bound], float(watched.longest > bound))
		_count("%s held over %.1f before a catch" % [watched.row, bound], float(watched.before_a_catch > bound))
	_totals[watched.row + " longest"] = maxf(float(_totals.get(watched.row + " longest", 0.0)), watched.longest)

func _walk_the_day(events: EventManager, her: Stroller, focus: FakeViewFocus, start: Vector2, seconds: float) -> void:
	var map := events.world.city_map()
	var navigator := Navigator.new(map)
	var way := Vector2.UP
	var margin := VisibleView.margin_after(Tuning.WALK_SPEED / Engine.physics_ticks_per_second)
	var chases: Dictionary[int, Watched] = {}
	for _tick in int(seconds / STEP):
		if her.global_position.y < EDGE:
			way = Vector2.DOWN
		elif her.global_position.y > map.world_size().y - EDGE:
			way = Vector2.UP
		her.velocity = way * Tuning.WALK_SPEED
		her.global_position = _open_beside(map, Vector2(start.x, her.global_position.y + way.y * Tuning.WALK_SPEED * STEP))
		focus.move_to(her.global_position + _led(way), margin)
		var begun := Time.get_ticks_usec()
		events._physics_process(STEP)
		_usec.append(Time.get_ticks_usec() - begun)
		for instance in events.instances():
			if instance.is_gone():
				continue
			_count_as_it_starts(instance, her.global_position, navigator)
			if not instance.row().pursues():
				continue
			var id := instance.get_instance_id()
			if not chases.has(id):
				chases[id] = Watched.new()
				chases[id].row = instance.row_id()
				chases[id].at = instance.global_position
			_watch(chases[id], instance, her.global_position, navigator)
	for id: int in chases:
		_tell(chases[id])

## A walker who sets off from home and turns corners for `seconds`, the dog's badges and chases watched; with `forced`
## the dog is sent down her heading every `FORCED_EVERY` seconds.
func _turn_corners(events: EventManager, her: Stroller, focus: FakeViewFocus, day: int, city_seed: int,
		seconds: float, forced: bool) -> void:
	var map := events.world.city_map()
	var navigator := Navigator.new(map)
	var walks := Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("misty-koala:walk:%d" % city_seed)
	var dog_row := Shipped.rows().by_id("charging_dog").for_day(day)
	her.global_position = _open_beside(map, map.doorstep_world_position())
	var way := Vector2.UP
	var margin := VisibleView.margin_after(Tuning.WALK_SPEED / Engine.physics_ticks_per_second)
	var chases: Dictionary[int, Watched] = {}
	var badges: Dictionary[int, PendingWarning] = {}
	for tick in int(seconds / STEP):
		if tick % 30 == 29:
			var side := way.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
			if navigator.is_open_way(her.global_position, her.global_position + side * 90.0, walks):
				way = side
		var moved := navigator.step(her.global_position, way * Tuning.WALK_SPEED * STEP, walks)
		if moved.length() < 1.0:
			way = way.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
		her.velocity = way * Tuning.WALK_SPEED
		her.global_position += moved
		focus.move_to(her.global_position + _led(way), margin)
		if forced and tick % int(FORCED_EVERY / STEP) == int(FORCED_EVERY / STEP) - 1:
			events._ahead._warn_down_her_heading(dog_row, her.global_position, her.global_position + way * 100.0)
		events._physics_process(STEP)
		var up := {}
		for warning in events.pending_warnings():
			if not String(warning.row().id()).begins_with("charging_dog"):
				continue
			up[warning.get_instance_id()] = true
			if not badges.has(warning.get_instance_id()):
				badges[warning.get_instance_id()] = warning
				_count("dog badges")
				if String(warning.row().id()) == "charging_dog_tutorial":
					print("MK LESSON seed %d badge at %.2fs" % [city_seed, float(tick) * STEP])
		for id: int in badges.keys():
			if not up.has(id):
				if badges[id].was_withdrawn():
					_count("dog badges withdrawn")
					print("MK WITHDRAWN day %d seed %d tick %d her %s badge at %s" % [day, city_seed, tick,
							map.world_to_tile(her.global_position), map.world_to_tile(badges[id].points_at())])
				badges.erase(id)
		for instance in events.instances():
			if not instance.row().pursues() or instance.is_gone():
				continue
			var id := instance.get_instance_id()
			if not chases.has(id):
				chases[id] = Watched.new()
				chases[id].row = instance.row_id()
				chases[id].at = instance.global_position
				if instance.row_id().begins_with("charging_dog") and instance.was_warned_of():
					_count("dogs sent")
					var from := instance.global_position
					var to := her.global_position
					var mover := EventInstance.mover_for(instance.row())
					if not navigator.is_open_way(from, to, mover):
						_count("dogs sent, straight line to her shut")
					if not navigator.is_open_way(from, to, mover):
						print("MK SHUT %s day %d seed %d dog %s her %s way %s" % [instance.row_id(), day, city_seed,
								map.world_to_tile(from), map.world_to_tile(to), way])
			_watch(chases[id], instance, her.global_position, navigator)
	for id: int in chases:
		_tell(chases[id])

## `at`, or the nearest place level with it that is open to her where that one is not, or `at` where none within a
## street's width is.
static func _open_beside(map: CityMap, at: Vector2) -> Vector2:
	var walks := Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)
	for off in range(0, 200, 8):
		for side: float in [1.0, -1.0]:
			var there := at + Vector2(side * off, 0.0)
			if map.in_bounds(map.world_to_tile(there)) and map.passable(map.world_to_tile(there), walks):
				return there
	return at
