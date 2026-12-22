class_name ShotEventsProbe
extends RefCounted
## What the opening shot shows of the day's events, by game seed: the planned events whose place comes into the
## shot camera's view and how many of them have something of their row standing there in the same tick, what
## appears or goes in view, the longest frame while it travels, and the day left behind as one line per plan
## (row, place, age, distance walked, whether it was ever in the world) with the units drawn, to compare a
## shot played, skipped in its middle (`SHOT_SKIP=1`) and with nothing shown.
##
## Not a suite: it prints rather than asserts, so it lives under `tests/probes/`, and runs only by name, one
## Godot at a time:
##
##     SHOT_SEEDS=1:20 tools/test.sh probes/cozy_shot_events.gd
##
## `SHOT_SEEDS` is a comma list of seeds and ranges; `SHOT_DAY=<file>` writes the days there; `SHOT_OLD=1`
## takes the figures away as the shot begins, the picture without them. `SHOT_HOLD` is the physics ticks played
## before the title's press.

const MapCache := preload("res://tests/city_map_cache.gd")
const Boot := preload("res://tests/booted_main.gd")
const Seat := preload("res://tests/seat.gd")
const _SCRATCH_SAVE := "user://cozy_shot_events.json"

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
	for _tick in int(OS.get_environment("SHOT_HOLD")):
		await t.get_tree().physics_frame
	await Boot.press_title_button(t, main)
	await Boot.wait_for_the_opening_shot(main)
	print("SHOTFRAME %d begins %d" % [seed_value, Engine.get_frames_drawn()])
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
	while is_instance_valid(shot) and shot.is_running() and shot.camera() != null:
		var view := Rect2(shot.camera().get_screen_center_position() - Tuning.VIEW_HALF_EXTENT,
				Tuning.VIEW_HALF_EXTENT * 2.0)
		var now: Dictionary[int, Rect2] = {}
		var standing: Array[EventInstance] = []
		for child in entities.get_children():
			var figure := child as EventInstance
			if figure == null or figure.is_queued_for_deletion():
				continue
			standing.append(figure)
			now[figure.get_instance_id()] = figure.drawn_rect()
			if view.intersects(figure.drawn_rect()):
				var place := Boot.city(main).map().world_to_tile(figure.global_position)
				var name := "%s#%d" % [figure.row_id(), figure.get_instance_id() % 100000]
				if route.runs_over(place) or on_her_way.has(name):
					on_her_way[name] = int(on_her_way.get(name, 0)) + int(beside.get(name, 0)) + 1
					beside.erase(name)
				else:
					beside[name] = int(beside.get(name, 0)) + 1
		for plan in _the_plans(events):
			if plan.streaming_distance_from(view.get_center()) == INF or not view.has_point(plan.placed_at()):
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
		known = now
		tick += 1
		if OS.has_environment("SHOT_SKIP") and tick == int(OS.get_environment("SHOT_SKIP")):
			await Boot.skip_the_opening_shot(main)
			break
		await t.get_tree().physics_frame
		var at := Time.get_ticks_usec()
		frames.append(float(at - last) / 1000.0)
		last = at
	print("SHOTFRAME %d ends %d" % [seed_value, Engine.get_frames_drawn()])
	for _tick in int(OS.get_environment("SHOT_AFTER")):
		await t.get_tree().physics_frame
	var missing: Array[String] = []
	for key in planned:
		if not shown.has(key):
			missing.append(key)
	var sorted: Array[float] = frames.duplicate()
	sorted.sort()
	var worst: float = sorted[-1] if not sorted.is_empty() else 0.0
	for figure: Node in entities.get_children():
		if OS.has_environment("SHOT_LIST") and figure is EventInstance:
			print("STANDS %s %s %s" % [(figure as EventInstance).row_id(), (figure as EventInstance).global_position, (figure as EventInstance).is_queued_for_deletion()])
	print("WAY %d on her way: %s | beside: %s" % [seed_value, _seconds(on_her_way), _seconds(beside)])
	print("SHOT %d %d %d %d %d %.1f@%d %.1f %s | %s" % [seed_value, planned.size(), shown.size(), appeared, vanished,
			worst, frames.find(worst), sorted[sorted.size() / 2] if not sorted.is_empty() else 0.0,
			_count(planned.values()), ", ".join(missing)])
	if OS.has_environment("SHOT_DAY"):
		_write_the_day(OS.get_environment("SHOT_DAY"), seed_value, events)
	booted.free_all()
	seat.end()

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
