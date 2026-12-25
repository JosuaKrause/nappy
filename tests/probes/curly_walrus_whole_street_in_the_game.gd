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
## With `THOUGHT` (`up` or `across`): she walks up against the barriers of a street that runs so, from either end, until she thinks of
## turning back, and the picture has the thought over her. Then she stands between the barriers of a street an alley or an archway opens
## on, on day 1 or 2 off the way shown to her. Lines say each thought she has, its arrow and its words. The pictures are left out without
## `SHOTS`.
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
	var runs_up := OS.get_environment("THOUGHT") != "across"
	var kind := "up" if runs_up else "across"
	var words := HintWords.new()
	var thoughts: Array[String] = []
	var put_up := func(hint: StringName, direction: Vector2i, about: StringName, _thing: int, called: StringName) -> void:
		thoughts.append("%s %s: %s" % [hint, direction, words.line_for(hint, direction, about, called)])
	EventBus.thought_put_up.connect(put_up)
	_her.set_physics_process(true)
	# First, since this thought comes once until she has been back on the way shown to her.
	var between := _closed_with_an_opening(runs_up)
	if between != Vector2.INF:
		var way := WayToRoute.new(_city.map())
		way.begin_walk(_city.streets().tutorial_route())
		var back := way.toward(_city.map().world_to_tile(between), Vector2.DOWN)
		await _stand_until_she_thinks(t, between, -Vector2(back), &"back_to_route", thoughts)
		print("BETWEEN THE BARRIERS %s, the way back %s: %s" % [kind, back, thoughts])
	for n in 2:
		var out := (Vector2.DOWN if runs_up else Vector2.RIGHT) * (1.0 if n == 1 else -1.0)
		var closures: Array[RoadClosure] = [RoadClosure.new(RoadClosure.Kind.ROADWORKS, _street(runs_up, out * 330.0))]
		var dug_up := _city._roads_dug_up(closures)
		_city.map().close_streets(closures, dug_up)
		_city._stand_what_shuts_the_streets(closures, dug_up)
		var aside := Vector2(100.0, 0.0) if runs_up else Vector2(0.0, 76.0)
		await _walk_until_she_thinks(t, closures[0].mouth_centres(_city.map())[n] + aside + out * 330.0, -out, &"turn_back", thoughts)
		await _pass(t, 30)
		await _save(t, "thought-%s-%s" % [kind, "far" if n == 0 else "near"], true)
		print("BEFORE THE BARRIERS %s, %s end: %s" % [kind, "far" if n == 0 else "near", thoughts])
	EventBus.thought_put_up.disconnect(put_up)

## Puts her at `from`, turned to `facing`, with the walk begun afresh on the ground as it is shut now, until `thoughts` has the hint
## `wanted` or ten seconds are over.
func _stand_until_she_thinks(t: TestRunner, from: Vector2, facing: Vector2, wanted: StringName, thoughts: Array[String]) -> void:
	_her.reset_at(from, facing)
	(t.get_tree().root.find_children("*", "HintWatch", true, false)[0] as HintWatch).begin_walk(_city.streets().tutorial_route())
	thoughts.clear()
	for tick in 600:
		await t.get_tree().physics_frame
		if thoughts.any(func(thought: String) -> bool: return thought.begins_with(wanted)):
			break

## Puts her at `from`, with nobody and nothing of the day round her, and has her walk along `way` until `thoughts` has the
## hint `wanted` or ten seconds are over. The thought of the way shown to her does not go up while she walks back to it.
func _walk_until_she_thinks(t: TestRunner, from: Vector2, way: Vector2, wanted: StringName, thoughts: Array[String]) -> void:
	var key := &"move_right" if way.x > 0.0 else &"move_left" if way.x < 0.0 else &"move_down" if way.y > 0.0 else &"move_up"
	_her.reset_at(from, way)
	await _pass(t, 4)
	thoughts.clear()
	RunCity.crowd(_city).clear()
	for other: EventInstance in RunCity.events(_city).instances().duplicate():
		RunCity.events(_city).retire(other)
	Input.action_press(key)
	for tick in 600:
		await t.get_tree().physics_frame
		if thoughts.any(func(thought: String) -> bool: return thought.begins_with(wanted)):
			break
	Input.action_release(key)

## Closes a street off the way shown to her that runs so and that an alley or an archway opens on, with a walk back to that way, and answers the middle of its open sidewalks; INF where the
## city has none.
func _closed_with_an_opening(runs_up: bool) -> Vector2:
	var map := _city.map()
	var route := _city.streets().tutorial_route()
	for segment in map.street_network().segments():
		if segment.horizontal == runs_up or not map.has_street(segment.key()) or map.held_streets().has(segment.key()):
			continue
		var closures: Array[RoadClosure] = [RoadClosure.new(RoadClosure.Kind.CORDON, segment)]
		map.close_streets(closures)
		var open := closures[0].tiles(map).filter(func(tile: Vector2i) -> bool:
				return map.tile_at(tile) == GameEnums.TileType.SIDEWALK and not map.is_closed(tile))
		var middle: Vector2i = open[open.size() / 2] if not open.is_empty() else Vector2i.ZERO
		var way := WayToRoute.new(map)
		way.begin_walk(route)
		if not open.is_empty() and way.steps_from(middle) > 0 and not route.is_beside_its_park(middle):
			_city._stand_what_shuts_the_streets(closures, [] as Array[RoadDugUp])
			return map.tile_to_world(middle)
	return Vector2.INF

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

## An ordinary street with houses on both sides that nothing shuts yet; with `come_from`, one whose end there is come to by a street that
## is open to her, that far from the end.
func _street(runs_up: bool, come_from := Vector2.ZERO) -> StreetNetwork.Segment:
	var skipped := int(OS.get_environment("AT"))
	var map := _city.map()
	for segment in map.street_network().segments():
		if segment.horizontal == runs_up or not map.has_street(segment.key()) or map.held_streets().has(segment.key()) \
				or segment.a.x < 2 or segment.a.y < 2:
			continue
		if map.street_kind_at(runs_up, segment.tile_rect().position) != GameEnums.StreetKind.ORDINARY \
				or RoadDugUp.in_the_street(RoadClosure.new(RoadClosure.Kind.ROADWORKS, segment), map, [] as Array[float]) == null:
			continue
		var street := map.tile_rect_to_world(segment.tile_rect())
		var before := map.world_to_tile(street.get_center() + come_from.sign() * street.size * 0.5 + come_from)
		if come_from != Vector2.ZERO and (map.street_network().segment_containing(before) == null or ShutStreets.new(map).is_shut(before)):
			continue
		if skipped == 0:
			return segment
		skipped -= 1
	return null

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
