extends RefCounted
## Seconds she takes to walk one block and its street, up the screen and across, timed in physics frames with a
## real Stroller in a real city with no events started and no crowd. Also the walk from her doorstep to calm
## ground in tiles (CityMap.home_to_nearest_calm()) and day 1's and 2's tutorial routes in junctions.
## Seeds 1000 + i*7919 as the cities probe; DB_COUNT cities (4).

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STROLLER_SCENE := preload("res://scenes/player/stroller.tscn")

func run(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var count := maxi(4, int(OS.get_environment("DB_COUNT")))
	for i in count:
		var map := CityGenerator.generate(1000 + i * 7919, lattice)
		var run_state := RunCity.started_run(2)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run_state, map)
		var walks := TutorialWalks.on(map)
		for walk: DaySpec.TutorialWalk in [DaySpec.TutorialWalk.FIRST, DaySpec.TutorialWalk.SECOND]:
			var route := walks.route_for(walk)
			if route != null:
				print("WL city %d walk %d lesson-streets %d junctions %s" % [i, walk, route.lesson_streets().size(),
						str(route.junctions())])
		for up: bool in [true, false]:
			var done := false
			# Streets until one lets her through, so a fixture or a tree on the line does not stop the measure.
			for j in range(2, 8):
				var box := lattice.box_rect(Vector2i(j, j))
				var period := (lattice.across().period() if up else lattice.up().period()) * Tuning.TILE_SIZE
				var from := map.tile_to_world(box.position)
				var heading := Vector2.DOWN if up else Vector2.RIGHT
				var stroller: Stroller = STROLLER_SCENE.instantiate()
				(stroller.get_node("Baby") as Baby).use_bus(EventBus)
				t.add_child(stroller)
				stroller.set_map(map)
				stroller.global_position = from
				stroller.use_a_steady_camera(true)
				var press := stroller.press_for(heading)
				TouchControls.set_axis(&"move_left", &"move_right", press.x)
				TouchControls.set_axis(&"move_up", &"move_down", press.y)
				var frames := 0
				var covered := 0.0
				var began := Engine.get_physics_frames()
				while frames < 1500 and covered < period:
					await t.get_tree().physics_frame
					frames = Engine.get_physics_frames() - began
					covered = (stroller.global_position - from).dot(heading)
				TouchControls.set_axis(&"move_left", &"move_right", 0.0)
				TouchControls.set_axis(&"move_up", &"move_down", 0.0)
				stroller.free()
				if covered >= period:
					print("WB city %d %s junction %d period_px %d seconds %.2f" % [i, "up" if up else "across", j,
							period, float(frames) / Engine.physics_ticks_per_second])
					done = true
					break
				print("WB_STUCK city %d %s junction %d covered %.0f of %d" % [i, "up" if up else "across", j, covered, period])
			if not done:
				print("WB_NONE city %d %s" % [i, "up" if up else "across"])
		city.free()
	t.check(true, "printed")
