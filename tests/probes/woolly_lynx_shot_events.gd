class_name ShotEventsProbe
extends RefCounted
## What the opening shot shows of the day's events, by game seed: the planned events whose place comes into the
## shot camera's view and how many of them have something of their row standing there in the same tick, what
## appears or goes in view, the longest frame while it travels, and the day left behind as one line per plan
## (row, place, age, distance walked, whether it was ever in the world) with the units drawn, to compare a
## shot played, skipped at a tick of it (`SHOT_SKIP=90`) and with nothing shown.
##
## Not a suite: it prints rather than asserts, so it lives under `tests/probes/`, and runs only by name, one
## Godot at a time:
##
##     SHOT_SEEDS=1:20 tools/test.sh probes/woolly_lynx_shot_events.gd
##
## A `WAY` line says what stands or walks on her way to the park (the doorstep's street and the route's streets,
## both sidewalks, and the boxes between them) and what beside it, each with its seconds in the picture.
##
## **What appears or goes is counted through the hand-over**, the tick the figures all go and her own camera has
## the view, a skip's too. A `HAND` line says how many figures went on it and how far the nearest one's picture
## was outside hers, in px (below 0 it was in it), and the same of the dog walker.
##
## `SHOT_SEEDS` is a comma list of seeds and ranges; `SHOT_DAY=<file>` writes the days there; `SHOT_OLD=1`
## takes the figures away as the shot begins, the picture without them. `SHOT_WAIT` is the physics ticks played
## before the title's press.

const MapCache := preload("res://tests/city_map_cache.gd")
const Boot := preload("res://tests/booted_main.gd")
const Seat := preload("res://tests/seat.gd")
const _SCRATCH_SAVE := "user://woolly_lynx_shot_events.json"

func run(t: TestRunner) -> void:
	print("SHOT seed planned_in_view shown appeared vanished longest_ms median_ms rows missing")
	for part: String in (OS.get_environment("SHOT_SEEDS") if OS.has_environment("SHOT_SEEDS") else "4242").split(","):
		var bounds := part.split(":")
		for value in range(int(bounds[0]), int(bounds[bounds.size() - 1]) + 1):
			await _measure(t, value)

func _measure(t: TestRunner, seed_value: int) -> void:
	var seat := Seat.new(t)
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(seed_value)], null, false,
			MapCache.source())
	var main := booted.main
	var events := main.find_children("*", "EventManager", true, false)[0] as EventManager
	for _tick in int(OS.get_environment("SHOT_WAIT")):
		await t.get_tree().physics_frame
	await Boot.press_title_button(t, main)
	await Boot.wait_for_the_opening_shot(main)
	var shot := main.find_children("*", "OpeningShot", false, false)[0] as OpeningShot
	if OS.has_environment("SHOT_OLD"):
		events.show_no_more()
	var entities := (Boot.city(main).get_node("Entities"))
	var planned: Dictionary[String, String] = {}
	var shown: Dictionary[String, bool] = {}
	var before: Dictionary[int, bool] = {}
	# Row and place -> the ticks any of its picture is in the shot's, for what stands or walks on her way and
	# for what stands beside it.
	var on_her_way: Dictionary[String, int] = {}
	var beside: Dictionary[String, int] = {}
	var route := Boot.city(main).streets().tutorial_route()
	var appeared := 0
	var vanished := 0
	var frames: Array[float] = []
	var last := Time.get_ticks_usec()
	var tick := 0
	var known: Dictionary[int, Rect2] = {}
	var names: Dictionary[int, String] = {}
	var her_camera := (main.find_children("*", "Stroller", true, false)[0] as Stroller).camera()
	while true:
		var handed_over := not is_instance_valid(shot) or not shot.is_running() or shot.camera() == null
		var looks := her_camera if handed_over else shot.camera()
		var view := Rect2(looks.get_screen_center_position() - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
		var now: Dictionary[int, Rect2] = {}
		var standing: Array[EventInstance] = []
		for child in entities.get_children():
			var figure := child as EventInstance
			if figure == null or figure.is_queued_for_deletion():
				continue
			standing.append(figure)
			now[figure.get_instance_id()] = figure.drawn_rect()
			if handed_over:
				continue
			names[figure.get_instance_id()] = figure.row_id()
			if view.intersects(figure.drawn_rect()):
				var place := Boot.city(main).map().world_to_tile(figure.global_position)
				var name := "%s#%d" % [figure.row_id(), figure.get_instance_id() % 100000]
				if route.runs_over(place) or on_her_way.has(name):
					on_her_way[name] = int(on_her_way.get(name, 0)) + int(beside.get(name, 0)) + 1
					beside.erase(name)
				else:
					beside[name] = int(beside.get(name, 0)) + 1
		for plan in _the_plans(events):
			if handed_over or plan.streaming_distance_from(view.get_center()) == INF or not view.has_point(plan.placed_at()):
				continue
			var key := "%s@%s%s" % [plan.row_id(), plan.placed_at(), " world" if plan.is_in_the_world() else ""]
			planned[key] = plan.row_id()
			for figure in standing:
				if figure.row_id() == plan.row_id() and figure.global_position.distance_to(plan.placed_at()) < 400.0:
					shown[key] = true
		if tick > 0:
			for id in now:
				appeared += int(not known.has(id) and view.intersects(now[id]) and now[id].has_area())
			for id in known:
				vanished += int(not now.has(id) and view.intersects(known[id]) and known[id].has_area())
		if handed_over:
			_tell_what_went(seed_value, view, known, now, names)
			break
		known = now
		tick += 1
		if OS.has_environment("SHOT_SKIP") and tick == int(OS.get_environment("SHOT_SKIP")):
			await Boot.skip_the_opening_shot(main)
			continue
		await t.get_tree().physics_frame
		var at := Time.get_ticks_usec()
		frames.append(float(at - last) / 1000.0)
		last = at
	for _tick in int(OS.get_environment("SHOT_AFTER")):
		await t.get_tree().physics_frame
	var missing: Array[String] = []
	for key in planned:
		if not shown.has(key):
			missing.append(key)
	var sorted: Array[float] = frames.duplicate()
	sorted.sort()
	var worst: float = sorted[-1] if not sorted.is_empty() else 0.0
	print("WAY %d on her way: %s | beside: %s" % [seed_value, _seconds(on_her_way), _seconds(beside)])
	print("SHOT %d %d %d %d %d %.1f@%d %.1f %s | %s" % [seed_value, planned.size(), shown.size(), appeared, vanished,
			worst, frames.find(worst), sorted[sorted.size() / 2] if not sorted.is_empty() else 0.0,
			_count(planned.values()), ", ".join(missing)])
	if OS.has_environment("SHOT_DAY"):
		_write_the_day(OS.get_environment("SHOT_DAY"), seed_value, events)
	booted.free_all()
	seat.end()

## The `HAND` line: of the figures in `known` that are not in `now`, how many, and how far outside `view` the
## picture of the nearest was, and the dog walker's.
func _tell_what_went(seed_value: int, view: Rect2, known: Dictionary[int, Rect2], now: Dictionary[int, Rect2],
		names: Dictionary[int, String]) -> void:
	var went := 0
	var nearest := INF
	var nearest_row := "none"
	var dog_walker := INF
	for id in known:
		if now.has(id):
			continue
		went += 1
		var picture := known[id]
		var outside := maxf(maxf(picture.position.x - view.end.x, view.position.x - picture.end.x),
				maxf(picture.position.y - view.end.y, view.position.y - picture.end.y))
		if outside < nearest:
			nearest = outside
			nearest_row = names[id]
		if names[id] == "dog_walker":
			dog_walker = minf(dog_walker, outside)
	print("HAND %d went %d nearest %s %.0f dog_walker %.0f" % [seed_value, went, nearest_row, nearest, dog_walker])

## The day's plans, and the rows of the units worked out and not drawn.
func _the_plans(events: EventManager) -> Array[EventPlan]:
	var all := events.walk_events().placed_and_unspent()
	var draw := events.walk_events().unit_draw()
	for unit in draw.units().all():
		for plan in draw.rows_worked_out(unit):
			if plan.is_placed():
				all.append(plan)
	return all

func _count(ids: Array[String]) -> String:
	var counts := {}
	for id in ids:
		counts[id] = int(counts.get(id, 0)) + 1
	return str(counts)

func _write_the_day(path: String, seed_value: int, events: EventManager) -> void:
	var file := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	file.seek_end()
	var lines: Array[String] = []
	for plan in events.plans():
		var live := events.event_of(plan)
		lines.append("%d %s %s %s %s %.2f %.1f" % [seed_value, plan.row_id(), plan.placed_at(),
				plan.has_been_in_the_world(), live != null,
				live.age() if live else plan.saved().age(),
				live.path_travelled() if live else plan.saved().travelled()])
	var undrawn := 0
	for unit in events.walk_events().unit_draw().units().all():
		undrawn += int(not unit.is_drawn())
	# Then every unit is drawn, for the day as she would meet the rest of it.
	events.draw_the_ground_round(Vector2.ZERO, INF)
	for plan in events.plans():
		lines.append("%d whole %s %s %s" % [seed_value, plan.row_id(), plan.placed_at(), plan.walks()])
	lines.append("%d undrawn %d bodies %d" % [seed_value, undrawn,
			Boot.city(events.get_tree().root.find_children("*", "City", true, false)[0].get_parent()).map().obstructed_tiles().size()])
	file.store_string("\n".join(lines) + "\n")

## `row seconds` of each, the longest first, and how many there are.
func _seconds(ticks: Dictionary[String, int]) -> String:
	var parts: Array[String] = []
	for name in ticks:
		parts.append("%s %.1f" % [name.get_slice("#", 0), float(ticks[name]) / float(Engine.physics_ticks_per_second)])
	parts.sort()
	return "%d (%s)" % [ticks.size(), ", ".join(parts)]
