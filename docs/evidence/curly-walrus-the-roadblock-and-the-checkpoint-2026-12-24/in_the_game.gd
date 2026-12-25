extends RefCounted
## Captures the roadblocks and the checkpoints a day of the running game stands on its streets, with nothing laid in: she is put beside
## each and the picture is taken. The crowd and the drawn street trees are taken off. Copied to `tests/probes/` for a run, and
## no suite; the README beside it has the command. `SHOTS` is the folder the captures go to, `DAY` and `SEED` say which day, `ONLY`
## one kind (`roadblock-0-across`: the row, its `BodySpec.Span`, the way of its street, `-alley` for a mouth's), `EACH` how many of a kind and `FIRST` how many of them to pass over, `DAYLIGHT` the share of the day's light that is left, `DARK=1` puts the
## power out, `FAR=1` puts her on the far side. `CLIP` takes a picture every 50 ms of one of these: `boom`, going up and down by itself; `car`, going
## up for a car that has stopped before it, the crowd on the street; `guard`, she walks up to a roadblock whose guard hunts and
## stands still; `door`, she walks under the raised boom and a guard comes out of a booth after her. `STAND=1` has the game put
## each kind of roadblock down on the same plain street instead, running up and across, with nothing else of the day there; `CURB=far` puts the open one
## on the lower or the right sidewalk.

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
## 50 ms at `--fixed-fps 60`.
const FRAMES_A_PICTURE := 3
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
		if city.map().alley_at(city.map().world_to_tile(stance.center())).has_area():
			kind += "-alley"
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
			var streets := map.lattice().streets(up)
			var start := streets.road_start() if OS.get_environment("CURB") != "far" else streets.road_end() - 1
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
	if clip == "guard":
		beside *= 4.0  # out of his sight
	_her.reset_at(at + beside, (Vector2.UP if up else Vector2.RIGHT) * side)
	await _pass(t, 90)
	_hide_what_is_still_drawn(city)
	if clip != "car":
		RunCity.crowd(city).clear()
		RunCity.crowd(city).set_gates([] as Array[GateState])  # the crowd lowers every boom no car waits at
	print("SHOT %s at %s" % [named, at])
	match clip:
		"boom":
			for n in 32:
				gate.set_boom_up(n >= 4 and n < 18)
				await _film(t, "%s-boom-%02d" % [named, n])
		"car":
			await _film_a_car(t, named, gate)
		"guard", "door":
			await _film_a_walk(t, named, at, up, side, gate)
		_:
			await _save(t, named)

## The drawn street trees and litter, which are no part of this.
func _hide_what_is_still_drawn(city: City) -> void:
	for tree in city.props():
		tree.visible = false
	for litter: Node in city.find_children("*", "CityDecals", true, false):
		(litter as CanvasItem).visible = false

## From a second before the boom goes up for a car until a second after it has come down behind it.
func _film_a_car(t: TestRunner, named: String, gate: GateState) -> void:
	var kept: Array[Image] = []
	var raised := -1
	var down := 0
	for n in 2400:
		_hide_the_bubbles(t)
		for frame in FRAMES_A_PICTURE:
			await RenderingServer.frame_post_draw
		kept.append(t.get_viewport().get_texture().get_image())
		if raised < 0 and kept.size() > 24:
			kept.pop_front()
		if gate.is_boom_up() and raised < 0 and n > 24:
			raised = n
		if raised >= 0 and (n > raised + 300 or not gate.is_boom_up()):
			down += 1
			if down > 20:
				break
	print("CAR %s raised at %d" % [named, raised])
	for n in kept.size():
		kept[n].save_png("%s/%s-car-%03d.png" % [_shots, named, n])

## She walks with the keys held: to 130 px before a row, whose guard sees her on the way, and back at a run once he is after her; or under the
## boom and to a stand 80 px beyond it, and on at a run once the guard is out.
func _film_a_walk(t: TestRunner, named: String, at: Vector2, up: bool, side: float, gate: GateState) -> void:
	var out := (Vector2.DOWN if up else Vector2.LEFT) * side
	var there := (&"move_up" if side > 0.0 else &"move_down") if up else (&"move_right" if side > 0.0 else &"move_left")
	var back := (&"move_down" if side > 0.0 else &"move_up") if up else (&"move_left" if side > 0.0 else &"move_right")
	_her.reset_at(at + out * (250.0 if gate == null else 70.0), -out)
	_her.set_physics_process(true)
	if gate != null:
		gate.set_boom_up(true)
	Input.action_press(there)
	var stands := false
	var ran_for := -1
	var from := Vector2.ZERO
	for n in 240:
		if n == 5:
			from = _her.global_position
		await _film(t, "%s-%s-%03d" % [named, OS.get_environment("CLIP"), n])
		if n == 14:  # ten pictures, half a second at full pace, before she stops
			print("PACE %s: she walks %.1f px in a second of the clip, and %.1f in one of the game" % [named,
					_her.global_position.distance_to(from) * 2.0, Tuning.WALK_SPEED])
		if not stands and (_her.global_position - at).dot(out) < (130.0 if gate == null else -80.0):
			stands = true
			Input.action_release(there)
			print("WALK %s stands in picture %d" % [named, n])
		if ran_for < 0 and stands and _somebody_is_after_her():
			ran_for = 0
			Input.action_press(back if gate == null else there)
			Input.action_press(&"run")
			print("WALK %s is come after in picture %d" % [named, n])
		if ran_for >= 0:
			ran_for += 1
			if ran_for > 45:
				break
	for key: StringName in [there, back, &"run"]:
		Input.action_release(key)
	_her.set_physics_process(false)

func _somebody_is_after_her() -> bool:
	for one: EventInstance in _events.instances():
		if one.is_chasing() and not one.is_telegraphing() and not one.is_waiting():
			return true
	return false

## The next picture of a clip, 50 ms after the one before.
func _film(t: TestRunner, named: String) -> void:
	_hide_the_bubbles(t)
	for frame in FRAMES_A_PICTURE:
		await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, named])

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
