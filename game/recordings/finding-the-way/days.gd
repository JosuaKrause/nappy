extends RefCounted
## Takes three runs through their days as the suites do (`DayStarts`), and at the days asked about writes the ground of
## the day (`ground_file.gd`) and puts the questions of `questions.gd` to it. The runs: 4242 and 90 on the game's
## streets, 17 on uneven ones (`city_file.gd`).

const Asking := preload("../base/asking.gd")
const GroundFile := preload("ground_file.gd")
const Questions := preload("questions.gd")

## The runs of each set with the days asked about, and how often each question is asked.
const SMALL := {4242: [9], 17: [5]}
const LARGE := {4242: [1, 5, 9, 14], 17: [1, 5, 9, 14], 90: [1, 5, 9, 14]}
const SMALL_CASES := 24
const LARGE_CASES := 240


## The runner the game's helper for days is handed, without the suites it would run.
class Stand:
	extends TestRunner

	func _ready() -> void:
		pass

	func _exit_tree() -> void:
		pass


## `DayStarts` on a city whose streets are uneven.
class Uneven:
	extends DayStarts

	const CityFile := preload("res://game/recordings/facts/city_file.gd")

	func _build(t: TestRunner, seed_value: int) -> void:
		_run = RunCity.started_run(seed_value)
		_city = RunCity.new_city(CITY_SCENE)
		t.add_child(_city)
		var lattice := StreetLattice.new(CitySizes.read(CityFile.UNEVEN))
		RunCity.build(_city, _run, CityGenerator.generate(_run.header().run_seed(), lattice))
		_resistance = ResistanceDirector.new()
		_resistance.use_bus(EventBus)
		t.add_child(_resistance)
		_resistance.set_process(false)
		_resistance.setup(Shipped.rows(), _city.map(), _run, RunCity.events(_city),
				_city.streets(), _city.fronts(), _city, null, RunCity.spawn_siting(_city))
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
	var writer := GroundFile.new()
	var cases := LARGE_CASES if is_large else SMALL_CASES
	var asking := Asking.new(folder.path_join("ways.answers"), cases)
	var list := FileAccess.open(folder.path_join("days.list"), FileAccess.WRITE)
	var questions := Questions.new()
	var runs: Dictionary = LARGE if is_large else SMALL
	for seed_value: int in runs:
		var days: Array = runs[seed_value]
		var t := Stand.new()
		tree.root.add_child(t)
		var starts: DayStarts
		if writer.sizes_of(seed_value) == "uneven":
			starts = Uneven.new()
			starts._build(t, seed_value)
		else:
			starts = DayStarts.of_the_run(t, seed_value)
		var lattice := starts.city().map().lattice()
		var laid := CityGenerator.generate(seed_value, lattice)
		writer.keep(laid, seed_value, folder)
		for day in range(1, int(days.max()) + 1):
			var fence := starts.run().facts().fenced_park()
			var fence_act := starts.run().facts().fenced_park_act()
			starts.start(day)
			if days.has(day):
				_a_day(starts, writer, questions, asking, laid, seed_value, day, fence, fence_act, folder)
				list.store_line("%d %d %s" % [seed_value, day, writer.sizes_of(seed_value)])
			starts.touch_the_steps_on_offer()
			starts.settle()
			starts.run().calendar().finish_day(GameEnums.DayResult.WON)
		starts.stand_down()
		t.queue_free()
		await tree.process_frame
	list.close()
	questions.ask_of_no_ground(asking)
	asking.close()
	var done := FileAccess.open(folder.path_join("done"), FileAccess.WRITE)
	done.store_line("done")
	done.close()


func _a_day(starts: DayStarts, writer: GroundFile, questions: Questions, asking: Asking, laid: CityMap,
		seed_value: int, day: int, fence: Vector2i, fence_act: int, folder: String) -> void:
	var city := starts.city()
	RunCity.events(city).stream_within(INF)
	var map := city.map()
	var walk := _her_walk(map, seed_value * 100 + day)
	var text := writer.ground(city, laid, starts.run().attempt_spend().block_arcs(), starts.run().calendar(), fence,
			fence_act, walk)
	var file := FileAccess.open(folder.path_join("ground-%d-%d.json" % [seed_value, day]), FileAccess.WRITE)
	file.store_string(text)
	file.close()
	questions.ask_of_a_day(asking, city, walk, "%d %d" % [seed_value, day])


## A walk of hers from the door: way by way to calm ground and to places drawn, a step a tile, every third kept, with how
## she goes there: standing, walking or running on.
func _her_walk(map: CityMap, seed_value: int) -> Array:
	var draws := Asking.Inputs.new("her walk %d" % seed_value)
	var navigator := Navigator.new(map)
	var on_foot := Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)
	var at := map.doorstep_world_position()
	var places: Array[Vector2] = [at]
	var goals: Array[Vector2] = []
	for block: Vector2i in map.calm_blocks_now():
		var spot := CalmSpot.of(map, block)
		if spot != Vector2.INF:
			goals.append(spot)
	for hop in 40:
		var goal: Vector2
		if hop % 3 == 0 and not goals.is_empty():
			goal = goals[draws.whole(0, goals.size() - 1)]
		else:
			var x := draws.between(-900.0, 900.0)
			goal = at + Vector2(x, draws.between(-900.0, 900.0))
		var way := navigator.path(at, goal, on_foot)
		if way.is_empty():
			continue
		places.append_array(way)
		at = way[way.size() - 1]
		if places.size() > 200:
			break
	var walk: Array = []
	for i in range(0, places.size(), 3):
		var next := places[mini(i + 1, places.size() - 1)]
		var faces := (next - places[i]).normalized()
		var pace: float = [0.0, Tuning.WALK_SPEED, Tuning.RUN_SPEED][draws.whole(0, 2)]
		walk.append([places[i], faces * pace])
	return walk
