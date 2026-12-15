extends RefCounted
## **Where a torn poster's pursuer on foot starts, one line a tear**, so a change to how his start
## is sited can be counted: the tears whose start moves and the tears that now send nobody. Not a
## suite: it prints rather than asserts. Run by name before and after a change and compare the
## `PP ` lines:
##
##     tools/test.sh probes/poster_pursuer_starts.gd > before.txt
##     grep '^PP ' before.txt > before.pp     (and the same for after; `diff` the two)
##
## Per seed and every day posters are up (`PosterWalls.FIRST_DAY` to the last), a real city through
## the real day order with its walls pasted, a rig player handed to the events, and up to
## `TEARS_A_DAY` pasted sheets spread over the walls in tile order: she stands on the sheet's front
## tile, the day's view about her, and the pursuit marble is drawn
## (`EventManager.send_a_pursuer()`); the badge is run to its end with her standing there, and where
## he was created is printed, or that nobody was sent. Only a pursuer not yet gone counts, since the
## man of the tear before is retired but stays listed: a tear that finds no start out of her sight
## sends nobody and prints as that. The run's tear count is set to the sheet's
## index, so which way he is tried from first (a hash of the run and the count) varies across the
## tears.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEEDS := 40
const TEARS_A_DAY := 5
const STEP := 1.0 / 60.0

func run(t: TestRunner) -> void:
	var printed := 0
	var nobody := 0
	for seed_value in range(1, SEEDS + 1):
		var run := RunCity.started_run(seed_value)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, CityGenerator.generate(seed_value, Lattices.game()))
		for day in range(PosterWalls.FIRST_DAY, Tuning.RUN_LENGTH_DAYS + 1):
			run.header().set_day(day)
			var state := run.attempt_spend().block_arcs()
			state.reset()
			state.begin_day(city.map().plans_by_block(), day)
			city.start_day(state, day, _rng(seed_value, day, "closures"))
			RunCity.events(city).start_day(DaySpec.for_day(day), _rng(seed_value, day, "events"), [],
					city.map().doorstep_world_position())
			var player := Stroller.new()
			var camera := Camera2D.new()
			camera.name = "Camera2D"
			camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
			player.add_child(camera)
			t.add_child(player)
			player.set_physics_process(false)
			player.add_to_group("player")
			RunCity.events(city).use_player(player)
			var sheets: Array = run.posters().cells().keys()
			sheets.sort()
			var picked: Array[Vector2i] = []
			for i in mini(TEARS_A_DAY, sheets.size()):
				picked.append(sheets[(i * sheets.size()) / TEARS_A_DAY])
			var tears := 0
			for tile: Vector2i in picked:
				tears += 1
				GivenRun.tears(run, tears)
				var her := city.map().tile_to_world(tile)
				player.global_position = her
				RunCity.events(city).visible_view().look(Rect2(her - Tuning.VIEW_HALF_EXTENT,
						Tuning.VIEW_HALF_EXTENT * 2.0), null)
				RunCity.events(city).send_a_pursuer()
				var shown := 0.0
				while not RunCity.events(city).pending_warnings().is_empty() and shown < 5.0:
					RunCity.events(city)._warnings.run(STEP, her)
					shown += STEP
				var sent: EventInstance = null
				for instance in RunCity.events(city).instances():
					if not instance.is_gone() \
							and instance.row_id() in ["policeman_giving_chase", "guardsman_giving_chase"]:
						sent = instance
				var made := "nobody"
				if sent:
					made = "%s at (%s, %s)" % [sent.row_id(), var_to_str(sent.global_position.x),
							var_to_str(sent.global_position.y)]
					RunCity.events(city).retire(sent)
				else:
					nobody += 1
				print("PP seed %d day %d tear %d at %s -> %s" % [seed_value, day, tears,
						RunTrace.tile(tile), made])
				printed += 1
			player.free()
		city.free()
	print("PP_TOTAL %d tears, %d sent nobody" % [printed, nobody])
	t.check(printed > 0, "there were tears to print (%d)" % printed)

func _rng(seed_value: int, day: int, stream: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d:%s" % [seed_value, day, stream])
	return rng
