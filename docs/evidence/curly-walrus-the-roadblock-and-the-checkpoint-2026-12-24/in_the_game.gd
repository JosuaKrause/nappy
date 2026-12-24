extends RefCounted
## Captures the roadblocks and the checkpoints a day of the running game stands on its streets, with nothing laid in: she is put beside
## each and the picture is taken. The crowd and the drawn street trees are taken off. Copied to `tests/probes/` for a run, and
## no suite; the README beside it has the command. `SHOTS` is the folder the captures go to, `DAY` and `SEED` say which day, `ONLY`
## one kind (`Row/up`), `EACH` how many of a kind and `FIRST` how many of them to pass over, `DAYLIGHT` the share of the day's light that is left, `DARK=1` puts the
## power out, `FAR=1` puts her on the far side. `CLIP` takes a picture every 50 ms of one of these: `boom`, going up and down by itself; `car`, going
## up for a car that has stopped before it, the crowd on the street; `guard`, she walks up to a roadblock whose guard hunts and
## stands still; `door`, she walks under the raised boom and a guard comes out of a booth after her. `STAND=1` has the game put
## each kind of roadblock down on the same plain street instead, running up and across, with nothing else of the day there.

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const TICKS_A_PICTURE := 3
const KINDS: Array[String] = ["roadblock", "closing_roadblock", "checkpoint_gate"]

var _her: Stroller
var _events: EventManager
var _shots := OS.get_environment("SHOTS")

func run(t: TestRunner) -> void:
	var its_seed := int(OS.get_environment("SEED"))
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(its_seed))
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_kit.json",
			_flags(its_seed))
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	var city := Boot.city(booted.main)
	_her = Boot.player(booted.main)
	_events = RunCity.events(city)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	_her.set_physics_process(false)
	if OS.get_environment("STAND") != "":
		await _put_down_both(t, city)
	var taken := {}
	for plan: EventPlan in _events.plans() if OS.get_environment("STAND") == "" else [] as Array[EventPlan]:
		var stance := BodyStance.of_plan(city.map(), plan)
		var id := plan.row_id()
		if id not in KINDS:
			continue
		var up := EventPictures.gate_runs_north_south(plan.faces()) if id == "checkpoint_gate" else not stance.lies_vertically()
		var kind := "%s-%s-%s" % [id, plan.row().body().spans(), "up" if up else "across"]
		if OS.get_environment("ONLY") not in ["", kind] or int(taken.get(kind, 0)) >= maxi(1, int(OS.get_environment("EACH"))) + int(OS.get_environment("FIRST")):
			continue
		taken[kind] = int(taken.get(kind, 0)) + 1
		if int(taken[kind]) <= int(OS.get_environment("FIRST")):
			continue
		await _take(t, city, "%s-%d" % [kind, taken[kind]], stance.center(), up, plan.gate())
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _put_down_both(t: TestRunner, city: City) -> void:
	for up: bool in [true, false]:
		var road := _a_plain_road(city.map(), up)
		for id: String in ["roadblock", "closing_roadblock"]:
			var named := "stand-%s-%s" % [id, "up" if up else "across"]
			if OS.get_environment("ONLY") not in ["", named]:
				continue
			_her.reset_at(road, Vector2.UP)
			await _pass(t, 60)
			for other: EventInstance in _events.instances().duplicate():
				_events.retire(other)
			var row := Shipped.rows().heated(Shipped.rows().by_id(id), Tuning.RESISTANCE_GOAL if OS.get_environment("CLIP") != "" else 0)
			var stood := _events.spawn_extra(row, road)
			await _take(t, city, named, stood.body_position(), up, null)
			_events.retire(stood)

## The middle of the road's lane beside the left or upper curb, halfway down an ordinary street with houses on both sides.
func _a_plain_road(map: CityMap, up: bool) -> Vector2:
	var count := StreetNetwork.junction_count()
	for x in range(2, count.x - 2):
		for y in range(2, count.y - 2):
			var key := StreetNetwork.Segment.new(map.lattice(), Vector2i(x, y), not up).key()
			if x == map.main_road_corridor() or not map.has_street(key) or map.held_streets().has(key):
				continue
			var tiles := map.street_network().by_key(key).tile_rect()
			if map.street_kind_at(up, tiles.position) != GameEnums.StreetKind.ORDINARY \
					or map.street_kind_at(up, tiles.end - Vector2i.ONE) != GameEnums.StreetKind.ORDINARY:
				continue
			var middle := tiles.position + tiles.size / 2
			var wall := Vector2i(tiles.size.x / 2 + 1, 0) if up else Vector2i(0, tiles.size.y / 2 + 1)
			if map.tile_at(middle + wall) != GameEnums.TileType.BUILDING or map.tile_at(middle - wall) != GameEnums.TileType.BUILDING:
				continue
			var start := map.lattice().streets(up).road_start()
			return map.tile_to_world(Vector2i(tiles.position.x + start, middle.y) if up else Vector2i(middle.x, tiles.position.y + start))
	return Vector2.INF

func _flags(its_seed: int) -> Array[String]:
	var flags: Array[String] = ["--seed", str(its_seed), "--day", OS.get_environment("DAY"), "--player-view", "--no-focus-pause", "--invincible"]
	if OS.get_environment("DAYLIGHT") != "":
		flags.append_array(["--daylight", OS.get_environment("DAYLIGHT")])
	if OS.get_environment("DARK") != "":
		flags.append("--blackout")
	return flags

func _take(t: TestRunner, city: City, named: String, at: Vector2, up: bool, gate: GateState) -> void:
	var clip := OS.get_environment("CLIP")
	var side := -1.0 if OS.get_environment("FAR") != "" else 1.0
	var beside := (Vector2(0.0, 95.0) if up else Vector2(-95.0, 0.0)) * side
	if gate != null:
		beside *= 0.7
	if clip == "car":
		beside = Vector2(105.0, 85.0) if up else Vector2(-95.0, 85.0)
	_her.reset_at(at + beside, (Vector2.UP if up else Vector2.RIGHT) * side)
	await _pass(t, 90)
	for tree in city.props():
		tree.visible = false
	if clip != "car":
		RunCity.crowd(city).clear()
		RunCity.crowd(city).set_gates([] as Array[GateState])  # the crowd lowers every boom no car waits at
	print("SHOT %s at %s" % [named, at])
	match clip:
		"boom":
			for n in 32:
				gate.set_boom_up(n >= 4 and n < 18)
				await _pass(t, TICKS_A_PICTURE)
				await _save(t, "%s-boom-%02d" % [named, n])
		"car":
			await _film_a_car(t, named, gate)
		"guard", "door":
			await _film_a_walk(t, named, at, up, side, gate)
		_:
			await _save(t, named)

## The last second before the boom goes up for a car and the two after it.
func _film_a_car(t: TestRunner, named: String, gate: GateState) -> void:
	var kept: Array[Image] = []
	var raised := -1
	for n in 2400:
		await _pass(t, TICKS_A_PICTURE)
		_hide_the_bubbles(t)
		await RenderingServer.frame_post_draw
		kept.append(t.get_viewport().get_texture().get_image())
		if raised < 0 and kept.size() > 24:
			kept.pop_front()
		if gate.is_boom_up() and raised < 0 and n > 24:
			raised = n
		if raised >= 0 and n > raised + 56:
			break
	print("CAR %s raised at %d" % [named, raised])
	for n in kept.size():
		kept[n].save_png("%s/%s-car-%03d.png" % [_shots, named, n])

## She walks with the keys held: at the row or under the boom, and back once he is after her.
func _film_a_walk(t: TestRunner, named: String, at: Vector2, up: bool, side: float, gate: GateState) -> void:
	var out := (Vector2.DOWN if up else Vector2.LEFT) * side
	var keys: Array[StringName] = [&"move_up", &"move_down"] if up else [&"move_right", &"move_left"]
	if side < 0.0:
		keys.reverse()
	_her.reset_at(at + out * (150.0 if gate == null else 90.0), -out)
	_her.set_physics_process(true)
	if gate != null:
		gate.set_boom_up(true)
	Input.action_press(keys[0])
	var turned := false
	var n := 0
	while n < 150:
		await _pass(t, TICKS_A_PICTURE)
		await _save(t, "%s-%s-%03d" % [named, OS.get_environment("CLIP"), n])
		n += 1
		var beyond := (_her.global_position - at).dot(out)
		if not turned and (beyond < (74.0 if gate == null else -70.0)):
			turned = true
			Input.action_release(keys[0])
			print("WALK %s stands at %.0f in picture %d" % [named, beyond, n])
	Input.action_release(keys[0])
	_her.set_physics_process(false)

func _hide_the_bubbles(t: TestRunner) -> void:
	for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
		(bubble as CanvasItem).visible = false

func _save(t: TestRunner, named: String) -> void:
	_hide_the_bubbles(t)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, named])

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
