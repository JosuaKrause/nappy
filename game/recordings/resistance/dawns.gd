extends "res://game/recordings/finding-the-way/ground_file.gd"
## Takes runs through their days as the suites do (`DayStarts`) and writes down, at the days asked about, what the old
## director's dawn offers: the step, its place, its guard, what it asked and was answered on the way, what it told and
## wrote to the log, and where its stream of draws then stood. What the run did with each day's task is what the run is
## named for: `done` does it, `failed` reads the mark and loses the task, `left` leaves it, `mixed` takes the three in
## turn, and `court` leaves it with every mark of a through alley counted as used, so that the marks of the courtyards'
## passages are drawn.

const Ways := preload("res://game/recordings/finding-the-way/days.gd")
const Watched := preload("watched.gd")
const WatchedSiting := preload("watched_siting.gd")

const EVERY := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14]
const FROM_THE_FIRST_TASK := [6, 7, 8, 9, 10, 11, 12, 13, 14]
const SMALL := {4242: {"done": [6, 9, 14]}, 17: {"mixed": [5, 9], "court": [6, 7]}}
const LARGE := {
	4242: {"done": EVERY, "failed": EVERY, "left": EVERY, "mixed": EVERY, "court": FROM_THE_FIRST_TASK},
	90: {"done": EVERY, "failed": EVERY, "left": EVERY, "mixed": EVERY, "court": FROM_THE_FIRST_TASK},
	17: {"done": EVERY, "failed": EVERY, "left": EVERY, "mixed": EVERY, "court": FROM_THE_FIRST_TASK},
}


## A run's days with the watched director standing in the game's place, in a city of its seed's sizes.
class Watch:
	extends DayStarts

	const CityFile := preload("res://game/recordings/facts/city_file.gd")

	var director: Watched

	func _build(t: TestRunner, seed_value: int) -> void:
		_run = RunCity.started_run(seed_value)
		_city = RunCity.new_city(CITY_SCENE)
		t.add_child(_city)
		var lattice := Lattices.game()
		if CityFile.new().sizes_of(seed_value) == "uneven":
			lattice = StreetLattice.new(CitySizes.read(CityFile.UNEVEN))
		RunCity.build(_city, _run, CityGenerator.generate(_run.header().run_seed(), lattice))
		director = Watched.new()
		_resistance = director
		_resistance.use_bus(EventBus)
		var watched := director
		_resistance.use_trace(RunTrace.new(func(kind: String, text: String) -> void:
			if watched.watching:
				watched.notes.append("[%s,%s]" % [JSON.stringify(kind), JSON.stringify(text)])))
		t.add_child(_resistance)
		_resistance.set_process(false)
		_resistance.setup(Shipped.rows(), _city.map(), _run, RunCity.events(_city),
				_city.streets(), _city.fronts(), _city, null, RunCity.spawn_siting(_city))
		var real := RunCity.spawn_siting(_city)
		var siting := WatchedSiting.new(real._map, real._navigator, real._view, real._region)
		siting.watch_for(director)
		director._spawn_siting = siting
		_player = Stroller.new()
		var camera := Camera2D.new()
		camera.name = "Camera2D"
		camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
		_player.add_child(camera)
		_baby = Baby.new()
		_baby.name = "Baby"
		_baby.use_bus(EventBus)
		_player.add_child(_baby)
		t.add_child(_player)
		_player.set_physics_process(false)
		_baby.set_physics_process(false)
		RunCity.show_her_to_the_walls_and_the_blackout(_city, _player)
		_clock = DayController.new()
		t.add_child(_clock)
		_clock.setup(_run)
		_config = RunConfig.parse(PackedStringArray(), "", true)
		_days = DayDirector.new(_run.calendar(), _run.facts(), _run.attempt_spend())
		_days.use_the_world(null, _resistance, _clock)
		_days.use_worlds(StandingCity.new(_city, _player, _baby))


func record(tree: SceneTree, folder: String, is_large: bool) -> void:
	var list := FileAccess.open(folder.path_join("dawns.list"), FileAccess.WRITE)
	var cities: Dictionary = LARGE if is_large else SMALL
	for seed_value: int in cities:
		var runs: Dictionary = cities[seed_value]
		for answers: String in runs:
			var days: Array = runs[answers]
			var t := Ways.Stand.new()
			tree.root.add_child(t)
			var starts := Watch.new()
			starts._build(t, seed_value)
			var laid := CityGenerator.generate(seed_value, starts.city().map().lattice())
			keep(laid, seed_value, folder)
			var dawns: Array[String] = []
			for day in range(1, int(days.max()) + 1):
				if answers == "court":
					_use_the_through_alleys(starts)
				var fence := starts.run().facts().fenced_park()
				var fence_act := starts.run().facts().fenced_park_act()
				var used := starts.run().facts().completed_resistance_alley_tiles().duplicate()
				starts.start(day)
				if days.has(day):
					dawns.append(_a_dawn(starts, laid, day, fence, fence_act, used))
				_answer(starts, answers, day)
				starts.settle()
				starts.run().calendar().finish_day(GameEnums.DayResult.WON)
			starts.stand_down()
			t.queue_free()
			await tree.process_frame
			var name := "dawns-%d-%s.json" % [seed_value, answers]
			var file := FileAccess.open(folder.path_join(name), FileAccess.WRITE)
			file.store_string("[%s]" % ",\n".join(dawns))
			file.close()
			list.store_line("%d %s %s" % [seed_value, answers, sizes_of(seed_value)])
	list.close()
	var done := FileAccess.open(folder.path_join("done"), FileAccess.WRITE)
	done.store_line("done")
	done.close()


## Counts the mark of every through alley as one an earlier task used, so that only those of the courtyards are left.
func _use_the_through_alleys(starts: Watch) -> void:
	var map := starts.city().map()
	for tile: Vector2i in map.chalk_marks().tiles():
		for lot: Rect2i in map.alley_lots():
			if lot.has_point(tile):
				starts.run().facts().record_completed_alley_tile(tile)


## What the run does with the day's task.
func _answer(starts: Watch, answers: String, day: int) -> void:
	var how := answers
	if answers == "mixed":
		how = ["done", "failed", "left"][day % 3]
	var director := starts.director
	if director.current_step() == null:
		return
	if how == "done":
		starts.touch_the_steps_on_offer()
	elif how == "failed":
		var offered := director.current_step().index
		director.contact().complete_now()
		var task := director.current_step()
		starts.run().fail_resistance_step(task.index if task else offered)


func _a_dawn(starts: Watch, laid: CityMap, day: int, fence: Vector2i, fence_act: int,
		used: Array[Vector2i]) -> String:
	var director := starts.director
	var map := starts.city().map()
	var changed: Array = []
	var types := map.tile_types()
	var before := laid.tile_types()
	for index in types.size():
		if types[index] != before[index]:
			changed.append(Vector2i(index, types[index]))
	var calendar := starts.run().calendar()
	var step := director.current_step()
	var guard: EventInstance = director._guard
	var mark := director.mark_on_offer()
	var arrow := director.red_arrow_target()
	var guarded := "null"
	if guard != null and is_instance_valid(guard):
		guarded = "{%s}" % ",".join([
			_named("row", _text(guard.row_id())),
			_named("at", _place(guard.global_position)),
			_named("facing", _place(guard.facing_now())),
		])
	var fields: Array[String] = [
		_named("day", str(day)),
		_named("state", JSON.stringify(starts.run().attempt_spend().block_arcs().snapshot())),
		_named("act", str(calendar.current_act())),
		_named("spent", _list(calendar.settled_this_act(), _cell)),
		_named("fenced", _cell(fence) if fence != Vector2i(-1, -1) else "null"),
		_named("fenced_act", str(fence_act)),
		_named("changed", _list(changed, _cell)),
		_named("run", director.run_as_chosen),
		_named("run_seed", str(starts.run().header().run_seed())),
		_named("used", _list(used, _cell)),
		_named("step", str(step.index) if step else "null"),
		_named("at", _place(director.contact().global_position) if step else "null"),
		_named("ground", _cell(director._ground) if step else "null"),
		_named("reach", _bits(director.contact().touch_reach()) if step else "null"),
		_named("mark", _place(mark) if mark != Vector2.INF else "null"),
		_named("arrow", _place(arrow) if arrow != Vector2.INF else "null"),
		_named("guard", guarded),
		_named("told", _list(director.told, _whole)),
		_named("notes", "[%s]" % ",".join(director.notes)),
		_named("draws", _text(str(director._rng.state))),
		_named("asked", "[%s]" % ",".join(director.asked)),
	]
	return "{%s}" % ",".join(fields)
