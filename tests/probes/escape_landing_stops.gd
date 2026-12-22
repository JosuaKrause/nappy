extends RefCounted
## WIP probe: 33 of her real body at every height of the landing, a stick held at each angle; U or D for the flight each takes, ? for
## one that stands still, and where. Prints STUCK lines.
func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	var scene := InteriorScene.new()
	t.add_child(scene)
	var map := scene.map()
	var origin: Vector2i = map.waypoint("stairwell_right") - InteriorMap.STAIRWELL_TOP_LANDING_LOCAL
	var packed: PackedScene = load("res://scenes/player/stroller.tscn")
	var them: Array[Stroller] = []
	for i in 33:
		var p: Stroller = packed.instantiate()
		p.use_carrying_rig()
		p.set_map(map)
		p.collision_layer = 0
		scene.add_entity(p)
		them.append(p)
	for deg: int in range(0, 91, 3):
		for run: bool in [false, true]:
			for mom: bool in [false, true]:
				for i in 33:
					them[i].reset_at(Vector2(origin) * 32.0 + Vector2(8.5, 7.5 + 0.125 * i) * 32.0)
					if mom:
						them[i].velocity = Vector2.DOWN * (Tuning.RUN_SPEED if run else Tuning.WALK_SPEED)
				var stick := Vector2.LEFT.rotated(-deg_to_rad(deg))
				TouchControls.set_axis(&"move_left", &"move_right", stick.x)
				TouchControls.set_axis(&"move_up", &"move_down", stick.y)
				if run: Input.action_press(&"run")
				else: Input.action_release(&"run")
				var last: Array[Vector2] = []
				var still: Array[float] = []
				var worst: Array[float] = []
				var where: Array[Vector2] = []
				var ends: Array[String] = []
				for i in 33:
					last.append(them[i].global_position); still.append(0.0); worst.append(0.0); where.append(Vector2.ZERO); ends.append("?")
				var each := func(_n: int) -> bool:
					for i in 33:
						var here := them[i].global_position
						var local := (here - Vector2(origin) * 32.0) / 32.0
						if local.x < 2.0:
							ends[i] = "U" if local.y < 6.0 else "D"
						if ends[i] == "?":
							still[i] = still[i] + 1.0/30.0 if here.distance_to(last[i]) < 0.5 else 0.0
							if still[i] > worst[i]:
								worst[i] = still[i]; where[i] = local
						last[i] = here
					return false
				await PhysicsTicks.pass_ticks_faster(t, 150, 8, each)
				var out := "".join(ends)
				var bad := ""
				for i in 33:
					if worst[i] > 0.1:
						bad += " y%.3f:%.1fs@(%.2f,%.2f)" % [7.5 + 0.125 * i, worst[i], where[i].x, where[i].y]
				print("STUCK %d %s %s %s%s" % [deg, "run" if run else "walk", "mom" if mom else "rest", out, bad])
	Input.action_release(&"run")
	TouchControls.set_axis(&"move_left", &"move_right", 0.0)
	TouchControls.set_axis(&"move_up", &"move_down", 0.0)
	for p in them: p.free()
	scene.free()
