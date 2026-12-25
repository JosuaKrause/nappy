extends RefCounted
## Evidence probe for what shuts a whole street, as the running game stands it (`City`, `StreetFilling`, `RoadDugUp`).
##
## By itself: a day booted, one more street closed by its road dug up on a street running across and on one running up, and she and
## the stroller before the barrier at either end, on either sidewalk. Its other events, the crowd and the thoughts are taken off.
##
## With `WALKED` (seconds): the day's own streets closed for roadworks that an alley or an archway opens on, the crowd left in. She
## stands out of the way in each for that long, a line says how many people of the crowd were in the street and how many of them ever
## stood on the ground of the trench, then she walks into the trench and the line says how far onto it she got. No picture without `SHOTS`.
##
## With `THOUGHT`: she walks up against the barriers of a street running up until she thinks of turning back, and the picture has the
## thought over her.
##
## With `PRESSED`: on a street running across she walks up against the barriers until she is stopped, from both ends on six lines from
## wall to wall, and between the barriers against the trench from both sides and against the barriers and their sign. A line says how far
## from the middle of the barriers, or from the trench's edge, she stops.
##
## Not a suite: it draws rather than asserts. `SHOTS` is the folder the pictures go to, `<place>.png`; `SEED` and `DAY` the city
## and its day (4242 and 1), `AT` how many streets that would do are passed over first, and `DAYLIGHT` the light of the day as
## `--daylight` takes it.
##
##     SHOTS=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/curly_walrus_whole_street_in_the_game.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")

var _city: City
var _her: Stroller

func run(t: TestRunner) -> void:
	var city_seed := int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 4242
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(city_seed))
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_whole_street_in_the_game.json",
			["--seed", str(city_seed), "--day", OS.get_environment("DAY") if OS.has_environment("DAY") else "1",
			"--player-view", "--no-focus-pause", "--invincible"] + (["--daylight", OS.get_environment("DAYLIGHT")] if OS.has_environment("DAYLIGHT") else []))
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	_city = Boot.city(booted.main)
	_her = Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	_her.set_physics_process(false)
	if OS.has_environment("WALKED"):
		await _walk_the_open_ones(t, float(OS.get_environment("WALKED")))
	elif OS.has_environment("PRESSED"):
		await _press_against_all(t)
	elif OS.has_environment("THOUGHT"):
		await _press_against_one(t)
	else:
		await _stand_before_the_ends(t)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _stand_before_the_ends(t: TestRunner) -> void:
	for runs_up: bool in [false, true]:
		var closures: Array[RoadClosure] = [RoadClosure.new(RoadClosure.Kind.ROADWORKS, _street(runs_up))]
		_city._stand_what_shuts_the_streets(closures, _city._roads_dug_up(closures))
		var mouths := closures[0].mouth_centres(_city.map())
		for n in 2:
			for side: float in [-1.0, 1.0]:
				var out := Vector2(0.0, 1.0) if runs_up else Vector2(1.0, 0.0)
				var aside := Vector2(1.0, 0.0) if runs_up else Vector2(0.0, 1.0)
				var at := mouths[n] + out * (48.0 if n == 1 else -56.0) + aside * side * (100.0 if runs_up else 76.0)
				_her.reset_at(at, -out if n == 1 else out)
				await _pass(t, 60)
				RunCity.crowd(_city).clear()
				for other: EventInstance in RunCity.events(_city).instances().duplicate():
					RunCity.events(_city).retire(other)
				await _pass(t, 6)
				await _save(t, "closed-%s-%s-%s" % ["up" if runs_up else "across", "far" if n == 0 else "near", "low" if side < 0.0 else "high"])

func _press_against_one(t: TestRunner) -> void:
	var closures: Array[RoadClosure] = [RoadClosure.new(RoadClosure.Kind.ROADWORKS, _street(true))]
	var dug_up := _city._roads_dug_up(closures)
	_city.map().close_streets(closures, dug_up)
	_city._stand_what_shuts_the_streets(closures, dug_up)
	_her.reset_at(closures[0].mouth_centres(_city.map())[1] + Vector2(40.0, 90.0), Vector2.UP)
	_her.set_physics_process(true)
	RunCity.crowd(_city).clear()
	Input.action_press(&"move_up")
	for tick in 600:
		await t.get_tree().physics_frame
		if tick > 60 and t.get_tree().root.find_children("*", "ThoughtBubble", true, false).any(
				func(bubble: Node) -> bool: return (bubble as CanvasItem).is_visible_in_tree()):
			break
	await _pass(t, 30)
	await _save(t, "thought", true)
	Input.action_release(&"move_up")

func _press_against_all(t: TestRunner) -> void:
	var closures: Array[RoadClosure] = [RoadClosure.new(RoadClosure.Kind.ROADWORKS, _street(false))]
	var dug_up := _city._roads_dug_up(closures)
	_city.map().close_streets(closures, dug_up)
	_city._stand_what_shuts_the_streets(closures, dug_up)
	var mouths := closures[0].mouth_centres(_city.map())
	var trench := dug_up[0].filling().ground()
	trench.position += dug_up[0].middle()
	_her.set_physics_process(true)
	for aside: float in [-96.0, -60.0, -12.0, 0.0, 50.0, 88.0]:
		var line := Vector2(0.0, aside)
		for n in 2:
			var out := Vector2.LEFT if n == 0 else Vector2.RIGHT
			await _press(t, "outside-%d-%d" % [n, aside], mouths[n] + line + out * 80.0, -out, mouths[n].x)
			var edge := Vector2(trench.position.x if n == 0 else trench.end.x, mouths[n].y)
			await _press(t, "trench-%d-%d" % [n, aside], edge + line + out * 26.0, -out, edge.x)
			await _press(t, "inside-%d-%d" % [n, aside], mouths[n] + line - out * 60.0, out, mouths[n].x)

## Puts her at `from`, has her walk along `way` for two seconds and says how far from the line `x` she stands then.
func _press(t: TestRunner, named: String, from: Vector2, way: Vector2, x: float) -> void:
	var key := &"move_right" if way.x > 0.0 else &"move_left"
	_her.reset_at(from, way)
	await _pass(t, 4)
	Input.action_press(key)
	await _pass(t, 100)
	RunCity.crowd(_city).clear()
	for other: EventInstance in RunCity.events(_city).instances().duplicate():
		RunCity.events(_city).retire(other)
	await _pass(t, 20)
	await _save(t, named)
	Input.action_release(key)
	print("PRESSED %s: %.0f px off, %.0f aside" % [named, absf(_her.global_position.x - x), _her.global_position.y - from.y])

func _walk_the_open_ones(t: TestRunner, seconds: float) -> void:
	for closure in _city.streets().closures():
		if closure.kind() != RoadClosure.Kind.ROADWORKS:
			continue
		var road := RoadDugUp.in_the_street(closure, _city.map(), [] as Array[float])
		var ground := closure.tiles(_city.map())
		var open := ground.filter(func(tile: Vector2i) -> bool: return not _city.map().is_closed(tile))
		print("ROADWORKS %s: %d of %d tiles open, %s" % [closure.summary_words(), open.size(), ground.size(), "dug up" if road != null else "not dug up"])
		if road != null:
			await _say_what_stands_on(t, road, closure)
		if open.is_empty():
			continue
		if road == null:
			_her.reset_at(closure.cause_centre(_city.map()), Vector2.DOWN)
			await _pass(t, 120)
			await _save(t, "not-dug-up-%s" % closure.street_words())
			continue
		var street := _city.map().tile_rect_to_world(Rect2i(ground[0], Vector2i.ONE)).merge(
				_city.map().tile_rect_to_world(Rect2i(ground[-1], Vector2i.ONE)))
		var trench := road.filling().ground()
		trench.position += road.middle()
		_her.reset_at(Vector2(street.position.x + 20.0, street.position.y + 60.0), Vector2.DOWN)
		var seen := {}
		var on_it := {}
		var events_on_it := 0
		for tick in int(seconds * 60.0):
			await t.get_tree().physics_frame
			for agent in RunCity.crowd(_city).agents():
				if street.has_point(agent.position):
					seen[agent] = true
				if trench.has_point(agent.position):
					on_it[agent] = true
			for event: EventInstance in RunCity.events(_city).instances():
				events_on_it += 1 if trench.has_point(event.body_position()) else 0
		print("WALKED %.0f s: %d of the crowd in the street, %d on the trench, events on it %d" % [seconds, seen.size(), on_it.size(), events_on_it])
		await _save(t, "open-%s" % closure.street_words())
		_her.reset_at(Vector2(road.middle().x, trench.position.y - 60.0), Vector2.DOWN)
		var solid := PhysicsRayQueryParameters2D.create(_her.global_position, _her.global_position + Vector2.DOWN * 200.0)
		solid.exclude = [_her.get_rid()]
		await _pass(t, 2)
		var hit := _her.get_world_2d().direct_space_state.intersect_ray(solid)
		print("SHE meets a body %s" % ("%.0f px before the trench's edge" % (trench.position.y - (hit["position"] as Vector2).y) if hit else "nowhere"))

## Everything of the street that stands or lies where the road is dug up: a tree, a sack, what the day placed.
func _say_what_stands_on(t: TestRunner, road: RoadDugUp, closure: RoadClosure) -> void:
	var trench := road.filling().ground()
	trench.position += road.middle()
	_her.reset_at(closure.mouth_centres(_city.map())[1] + (Vector2(0.0, 60.0) if closure.barrier_runs_across() else Vector2(60.0, 76.0)), Vector2.UP)
	await _pass(t, 30)
	var on_it: Array[String] = []
	for prop in _city.props():
		if trench.has_point(prop.global_position):
			on_it.append(str(prop.name))
	for event: EventInstance in RunCity.events(_city).instances():
		if trench.grow(30.0).has_point(event.body_position()):
			on_it.append(event.row().id())
	print("ON THE TRENCH %s: %s" % [closure.summary_words(), on_it])
	await _save(t, "dug-up-%s" % closure.street_words())

func _save(t: TestRunner, named: String, with_her_thought := false) -> void:
	if not OS.has_environment("SHOTS"):
		return
	for bubble: Node in [] as Array[Node] if with_her_thought else t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
		(bubble as CanvasItem).self_modulate.a = 0.0
		(bubble as CanvasItem).visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOTS"), named])

## An ordinary street with houses on both sides that nothing shuts yet.
func _street(runs_up: bool) -> StreetNetwork.Segment:
	var skipped := int(OS.get_environment("AT"))
	var map := _city.map()
	for segment in map.street_network().segments():
		if segment.horizontal == runs_up or not map.has_street(segment.key()) or map.held_streets().has(segment.key()) \
				or segment.a.x < 2 or segment.a.y < 2:
			continue
		if map.street_kind_at(runs_up, segment.tile_rect().position) != GameEnums.StreetKind.ORDINARY \
				or RoadDugUp.in_the_street(RoadClosure.new(RoadClosure.Kind.ROADWORKS, segment), map, [] as Array[float]) == null:
			continue
		if skipped == 0:
			return segment
		skipped -= 1
	return null

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
