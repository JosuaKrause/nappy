extends "res://tests/probes/minty_quail_crowd_yields.gd"
## **Day 13's army column against her on the main road**, the trucks alone: three of them come down one lane of it
## (`ResistanceHappenings._send_the_column()`) while she does one of these, level with her doorstep:
##
## - `beside it, stroller over the curb` and `beside it, along the curb`: she stands with her middle 2px from the edge;
## - `before it, stays`: she stands in its lane from before its badge and does not move;
## - `before it, walks off`: the same, and walks to the nearer curb once a truck warns her;
## - `crosses at the badge`: she walks over the road from the moment the column's badge is up;
## - `between two, walks` and `between two, runs`: she steps off the curb as the first truck's tail is past her;
## - `behind the last`: the same behind the last one.
##
## It asks nothing a branch could have renamed, so the same file runs on main and on a branch. One `COLUMN_JSON` line a
## city and way: `tries`, `struck`, `over` (got where she was going). Run it with
## `tools/test.sh probes/speckled_wombat_column.gd`; `PROBE_SEEDS` chooses the cities.

const WAYS: Array[String] = ["beside it, stroller over the curb", "beside it, along the curb", "before it, stays",
		"before it, walks off", "crosses at the badge", "between two, walks", "between two, runs", "behind the last"]
const TRIES := 6
const HALF_A_TRUCK := 26.0

## Overrides minty_quail_crowd_yields._the_runs.
func _the_runs(t: TestRunner) -> void:
	for seed_value in _listed("PROBE_SEEDS", SEEDS):
		var run := RunCity.started_run(RUN_SEED)
		var library := AtlasLibrary.new()
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		var builder := RunCity.new_builder()
		var drawn := DrawnView.on(t)
		builder.use_the_drawn_view(drawn)
		builder.use_the_crowds_screen(ScreenCrowdView.new(t, drawn), CrowdTiming.new())
		RunCity.build(city, run, CityGenerator.generate(seed_value, Lattices.game()), builder, false, library)
		_a_day(t, city, run, library, seed_value, ResistanceHappenings.COLUMN_DAY)
		RunCity.crowd(city)._player = null
		RunCity.crowd(city).use_focus(null)
		city.free()
	t.check(_lines > 0, "there were runs to print (%d)" % _lines)

## Overrides minty_quail_crowd_yields._the_column.
func _the_column(city: City, director: ResistanceDirector, player: Stroller, label: Dictionary) -> void:
	for way in WAYS:
		var tally := {"tries": 0, "struck": 0, "over": 0, "warned": INF}
		for i in TRIES:
			_a_try(city, director, player, way, i, tally)
		_lines += 1
		if tally["warned"] == INF:
			tally.erase("warned")
		print("COLUMN_JSON " + JSON.stringify({"seed": label["seed"], "way": way}.merged(tally)))

func _a_try(city: City, director: ResistanceDirector, player: Stroller, way: String, turn: int, tally: Dictionary, lane := INF) -> void:
	var map := city.map()
	var spine := map.lattice().up()
	var corridor := map.main_road_corridor()
	var low := spine.start_px(corridor) + spine.sidewalk_px()
	var high := spine.end_px(corridor) - spine.sidewalk_px()
	var level := map.doorstep_world_position().y + float(turn) * 40.0
	var from_low := turn % 2 == 0
	var curb := low - 2.0 if from_low else high + 2.0
	var over := Vector2.RIGHT if from_low else Vector2.LEFT
	var start := Vector2(curb, level)
	var goal := Vector2(high + 24.0 if from_low else low - 24.0, level)
	if lane < INF:
		start = Vector2(lane, level)
		goal = Vector2(low - 24.0 if lane - low < high - lane else high + 24.0, level)
	_stand(city, player, start)
	player._facing = Vector2.DOWN if way == "beside it, along the curb" else over
	player.velocity = Vector2.ZERO
	var before := RunCity.events(city).instances().duplicate()
	var happenings: ResistanceHappenings = director._happenings
	if happenings._send_the_column(start) == null:
		return
	tally["tries"] += 1
	var pace := Tuning.RUN_SPEED if way.ends_with("runs") else Tuning.WALK_SPEED
	var goes := way == "crosses at the badge"
	var placed := false
	var warned_at := INF
	for tick in 900:
		RunCity.events(city)._warnings.run(STEP, player.global_position)
		_tick_events(city)
		var trucks: Array[EventInstance] = []
		for item: Variant in RunCity.events(city).instances():
			if is_instance_valid(item) and not before.has(item) and (item as EventInstance).row_id() == "military_convoy":
				trucks.append(item as EventInstance)
		if trucks.size() == Tuning.COLUMN_TRUCKS and not placed:
			placed = true
			if way.begins_with("before it") and lane == INF:
				# Which lane is theirs shows once they are there: once more, with her in it from the start.
				var theirs := trucks[0].global_position.x
				_take_out(city, before)
				tally["tries"] -= 1
				_a_try(city, director, player, way, turn, tally, theirs)
				return
		var passed := 0
		var struck := false
		for truck in trucks:
			var heading := truck.travel_velocity().normalized()
			passed += int((player.global_position - truck.global_position).dot(heading) < -HALF_A_TRUCK - 14.0)
			struck = struck or truck.is_lethal_at(player.global_position)
			if truck.closes_on(player.global_position) and warned_at == INF:
				warned_at = float(tick) * STEP
				goes = goes or way == "before it, walks off"
		if struck:
			tally["struck"] += 1
			if warned_at < INF:
				tally["warned"] = minf(tally["warned"], float(tick) * STEP - warned_at)
			break
		goes = goes or (way.begins_with("between two") and passed >= 1) \
				or (way == "behind the last" and passed == Tuning.COLUMN_TRUCKS)
		if goes:
			var next := player.global_position.move_toward(goal, pace * STEP)
			player.velocity = (next - player.global_position) / STEP
			_stand(city, player, next)
			if next.is_equal_approx(goal):
				tally["over"] += 1
				break
		elif placed and passed == Tuning.COLUMN_TRUCKS:
			tally["over"] += 1
			break
	_take_out(city, before)
