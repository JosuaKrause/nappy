extends RefCounted
## **Whether somebody who walks straight at a thing gets its thought, for every kind of thing that has one** (the entry
## grassy-kestrel): every day of a run, each started by the real `DayDirector` (`DayStarts`), and for each planned thing
## whose row raises a thought (`ThoughtSpec.raises()`) a walk down the middle of the sidewalk it is met from, both ways
## along its street, until she is abreast of it. A thing whose centre is on a sidewalk is walked at on that one, any other on
## every sidewalk of its street beside it. A thing nothing places at dawn (the director sends it) is made down the sidewalk of a
## thing that stands on one, coming at her, or down the lane beside it where it goes on the road. A district door she may walk through is
## walked at too, a hut along its sidewalk and an alley's guard along his alley.
##
## Not a suite: it prints rather than asserts, and runs only by name, one Godot at a time:
##
##     KESTREL_SEEDS=1,2 tools/test.sh probes/grassy_kestrel_walks_at_every_kind.gd
##
## `KESTREL_SEEDS` are the run seeds (1), `KESTREL_WALKS` the most walks at one kind in a seed (40), `KESTREL_KINDS` the
## rows to walk at, by id, all where it is not given.
##
## - `AT`: each walk: the row, where its centre stands, whether its thought went up and how far off it was then, whether the
##   sidewalk-is-blocked thought did, for how many ticks it was plainly seen and for how many its noise at the top of its
##   beat was over the walking decay where she stood, and every thought that went up.
## - `KIND`: per row, the walks, the walks on which it was plainly seen, and how many of them brought its thought.

const Rig := preload("res://tests/tutorial_walk_rig.gd")
const EveryDay := preload("res://tests/probes/grassy_kestrel_thoughts_on_every_day.gd")
const STEP := 0.1
## How far short of the thing she starts, and the least of it that has to be open sidewalk or junction, in px.
const FROM := 400.0
const AT_LEAST := 170.0
## How far across from a thing's centre a sidewalk is still of its street, in px.
const BESIDE := 150.0

## What the walks at one kind came to.
class _Kind extends RefCounted:
	var walks := 0
	var seen := 0
	var thought := 0
	var blocked := 0
	var loud_unsaid := 0

## One walk to make: where she starts and which way she goes.
class _Way extends RefCounted:
	var from: Vector2
	var heading: Vector2
	var open := 0.0
	func _init(start: Vector2, facing: Vector2, length: float) -> void:
		from = start
		heading = facing
		open = length

## What she walks at: a plan of the day, or a thing made for the walk.
class _Target extends RefCounted:
	var plan: EventPlan = null
	var made: EventInstance = null
	var id := ""
	var at := Vector2.ZERO
	func live(events: EventManager) -> EventInstance:
		if plan != null:
			return events.event_of(plan)
		return made if is_instance_valid(made) else null

func run(t: TestRunner) -> void:
	var seeds := OS.get_environment("KESTREL_SEEDS")
	for word in (seeds if seeds != "" else "1").split(","):
		_a_run(t, int(word))

func _a_run(t: TestRunner, seed_value: int) -> void:
	var most := int(OS.get_environment("KESTREL_WALKS")) if OS.get_environment("KESTREL_WALKS") != "" else 40
	var only := OS.get_environment("KESTREL_KINDS").split(",", false)
	var kinds: Dictionary[String, _Kind] = {}
	var starts := DayStarts.of_the_run(t, seed_value)
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		starts.start(day)
		_a_day(t, seed_value, day, starts.city(), kinds, maxi(2, most / 4), most, only)
		starts.touch_the_steps_on_offer()
		starts.settle()
		starts.run().calendar().finish_day(GameEnums.DayResult.WON)
	starts.stand_down()
	for id in kinds:
		var kind := kinds[id]
		print("KIND seed %d %s: %d walks, plainly seen on %d, its thought on %d, blocked on %d, seen and loud with neither on %d" % [
				seed_value, id, kind.walks, kind.seen, kind.thought, kind.blocked, kind.loud_unsaid])
	t.check(true, "ran")

func _a_day(t: TestRunner, seed_value: int, day: int, city: City, kinds: Dictionary[String, _Kind], a_day: int, most: int,
		only: PackedStringArray) -> void:
	var events := RunCity.events(city)
	var map := city.map()
	var player := EveryDay._Walker.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.enabled = false
	player.add_child(camera)
	t.add_child(player)
	player.set_physics_process(false)
	player.global_position = map.doorstep_world_position()
	var focus := FakeViewFocus.new()
	events.use_player(player)
	events.use_view_focus(focus)
	var today: Dictionary[String, int] = {}
	var sent: Dictionary[String, EventDef] = {}
	for plan: EventPlan in events.plans().duplicate():
		var id := plan.row_id()
		var door := plan.row().thought().called_as() == WalkThroughHutWatcher.HUT \
				or plan.row().thought().called_as() == WalkThroughHutWatcher.POST
		if not (door or plan.row().thought().raises()) or plan.is_spent() or (not only.is_empty() and not only.has(id)):
			continue
		if not kinds.has(id):
			kinds[id] = _Kind.new()
		if not plan.is_placed():
			sent[id] = plan.row()
			continue
		var target := _Target.new()
		target.plan = plan
		target.id = id
		target.at = plan.body_at()
		for way in _ways_at(map, plan):
			if kinds[id].walks >= most or today.get(id, 0) >= a_day or plan.is_spent():
				break
			today[id] = today.get(id, 0) + 1
			_walk(t, seed_value, day, map, events, player, camera, focus, target, way, kinds[id])
	for id in sent:
		for way in _clear_stretches(map, hash("%d:%d:%s" % [seed_value, day, id]), a_day):
			if kinds[id].walks >= most:
				break
			var target := _Target.new()
			target.id = id
			var side := Vector2.ZERO
			if sent[id].id() == "military_convoy":
				var inward := Vector2(map.pavement_inward(map.world_to_tile(way.from)))
				var street := map.lattice().streets(way.heading.y != 0.0)
				side = -inward * (street.sidewalk_px() * 0.5 + street.road_px() * 0.25)
			target.at = way.from + way.heading * 420.0 + side
			player.global_position = way.from
			events.stream_around(way.from)
			target.made = events.spawn_extra(sent[id], target.at, PackedVector2Array([target.at, way.from - way.heading * 300.0 + side]))
			_walk(t, seed_value, day, map, events, player, camera, focus, target, way, kinds[id])
			if is_instance_valid(target.made):
				events.retire(target.made)
	events.use_player(null)
	player.free()

## `count` stretches of sidewalk with nothing standing on them, long enough for a thing to come down toward her.
func _clear_stretches(map: CityMap, seed_value: int, count: int) -> Array[_Way]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var ways: Array[_Way] = []
	for i in 4000:
		if ways.size() >= count:
			break
		var tile := Vector2i(rng.randi_range(0, map.home_tile().x * 2), rng.randi_range(0, map.home_tile().y * 2))
		var runs := map.street_runs_along(tile)
		if map.tile_at(tile) != GameEnums.TileType.SIDEWALK or runs == Vector2i.ZERO:
			continue
		var heading := Vector2(runs) * (1.0 if rng.randf() < 0.5 else -1.0)
		var at := map.tile_to_world(tile)
		var middle := HerWay._middle_of_her_sidewalk(map, tile, runs.x != 0)
		if middle == INF:
			continue
		at = Vector2(at.x, middle) if runs.x != 0 else Vector2(middle, at.y)
		var clear := true
		var px := -300.0
		while clear and px <= 460.0:
			clear = _walks_on(map, at + heading * px) and not map.is_obstructed(map.world_to_tile(at + heading * px))
			px += 16.0
		if clear:
			ways.append(_Way.new(at, heading, 460.0))
	return ways

## The walks at `plan`: both ways along every sidewalk it is met from.
func _ways_at(map: CityMap, plan: EventPlan) -> Array[_Way]:
	var at := plan.body_at()
	var ways: Array[_Way] = []
	var alley := map.alley_at(map.world_to_tile(at))
	if alley.has_area() and plan.is_door():
		for toward: float in [1.0, -1.0]:
			var along := Vector2.DOWN * toward if alley.size.y > alley.size.x else Vector2.RIGHT * toward
			var clear := 0.0
			while clear < FROM and map.is_open(map.world_to_tile(at - along * (clear + 16.0))):
				clear += 16.0
			ways.append(_Way.new(at - along * clear, along, clear))
		return ways
	for heading: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		if plan.walks().size() >= 2 and plan.walks()[0].direction_to(plan.walks()[1]).dot(heading) > -0.7:
			continue
		var across := Vector2(absf(heading.y), absf(heading.x))
		var on_one := map.tile_at(map.world_to_tile(at)) == GameEnums.TileType.SIDEWALK
		var lines: Array[float] = []
		var offset := -BESIDE
		while offset <= BESIDE:
			var middle := _middle(map, at + across * offset, heading)
			if middle != INF and not lines.has(middle):
				lines.append(middle)
			offset += 8.0
		for line in lines:
			var abreast := Vector2(at.x, line) if heading.x != 0.0 else Vector2(line, at.y)
			if on_one and absf((at - abreast).dot(across)) > 48.0:
				continue
			var open := 0.0
			while open < FROM and _walks_on(map, abreast - heading * (open + 16.0)):
				open += 16.0
			if open >= AT_LEAST:
				ways.append(_Way.new(abreast - heading * open, heading, open))
	return ways

func _walks_on(map: CityMap, at: Vector2) -> bool:
	var tile := map.world_to_tile(at)
	return map.is_street(tile) and map.is_open(tile) and (map.junction_box_at(tile) != SeenThings.NO_BOX
			or map.tile_at(tile) == GameEnums.TileType.SIDEWALK)

## The middle of the sidewalk running along `heading` that `at`, or the ground a little short of it, is on; INF for none.
func _middle(map: CityMap, at: Vector2, heading: Vector2) -> float:
	for back: float in [0.0, 48.0, 96.0, 160.0, 224.0]:
		var tile := map.world_to_tile(at - heading * back)
		if map.junction_box_at(tile) != SeenThings.NO_BOX:
			continue
		return HerWay._middle_of_her_sidewalk(map, tile, heading.x != 0.0)
	return INF

func _walk(t: TestRunner, seed_value: int, day: int, map: CityMap, events: EventManager, player: EveryDay._Walker,
		camera: Camera2D, focus: FakeViewFocus, target: _Target, way: _Way, kind: _Kind) -> void:
	var heard: Array[int] = []
	var hints: Array[StringName] = []
	var on_up := func(hint: StringName, _direction: Vector2i, _about: StringName, thing: int, _called: StringName) -> void:
		heard.append(thing)
		hints.append(hint)
	player.facing = way.heading
	player.steers = true
	player.global_position = way.from
	events.stream_around(way.from)
	var follow := Rig.FollowCamera.new(camera, Rig.AS_IN_PLAY, Rig._smoothing_speed())
	var watch := HintWatch.new()
	watch.use_bus(EventBus)
	watch.setup(EveryDay._Endless.new(), SimulationBuilder.new(Shipped.rows())._hint_watchers(map, events),
			WalkThoughtsBySeed._Pictures.new(), WalkThoughtsBySeed._Signs.new(), WalkThoughtsBySeed._Bubble.new())
	t.add_child(watch)
	watch.set_physics_process(false)
	watch.use_player(player)
	watch.begin_walk(null)
	EventBus.thought_put_up.connect(on_up)
	var seen := 0
	var loud := 0
	var off := -1.0
	var met := false
	for i in 90:
		var centre := Stroller.view_centre_of(player)
		focus.move_to(centre, 0.0)
		events.step_the_repeats(STEP)
		events.step_what_is_ahead(STEP)
		events.step_the_encounters(STEP)
		watch._physics_process(STEP)
		var event := target.live(events)
		if event == null or event.is_gone():
			if met:
				break
		else:
			met = true
			var to_it := event.body_position() - player.global_position
			if to_it.dot(way.heading) < 0.0:
				break
			if events.sees_plainly(event):
				seen += 1
			if event.loudest_at(player.global_position) > Tuning.EXCITEMENT_DECAY_WALKING:
				loud += 1
			if off < 0.0 and heard.has(event.get_instance_id()):
				off = to_it.length()
		follow.carry(player, way.heading, Tuning.WALK_SPEED * STEP, STEP)
	EventBus.thought_put_up.disconnect(on_up)
	watch.free()
	if not met:
		return
	kind.walks += 1
	kind.seen += 1 if seen > 0 else 0
	kind.thought += 1 if off >= 0.0 else 0
	var blocked := off < 0.0 and hints.has(&"cross_street")
	kind.blocked += 1 if blocked else 0
	kind.loud_unsaid += 1 if seen > 0 and loud > 0 and off < 0.0 and not blocked else 0
	print("AT seed %d day %d %s, centre on %s %.0f px across, she goes %v: %s; blocked %s, seen %d ticks, loud %d, %s" % [seed_value, day,
			target.id, GameEnums.TileType.keys()[map.tile_at(map.world_to_tile(target.at))],
			absf((target.at - way.from).dot(Vector2(absf(way.heading.y), absf(way.heading.x)))), way.heading,
			"thought at %.0f px" % off if off >= 0.0 else "no thought", blocked, seen, loud, hints])
