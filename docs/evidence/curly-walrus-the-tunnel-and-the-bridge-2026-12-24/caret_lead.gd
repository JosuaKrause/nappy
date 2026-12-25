extends RefCounted
## How long she has, standing in the lane at the tunnel's mouth, from the first of a car's caret to be seen until the car
## strikes her: every car that comes out in the running game while she stands there, seed 4242, day 3, --invincible.
## Copied to `tests/probes/` for a run; it is no suite. On a tree with no `Overhangs` a caret is seen from when the car's
## middle is past the portal it sorts against, which is where main draws it.

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(4242))
	var args: Array[String] = ["--seed", "4242", "--day", "3", "--player-view", "--no-title", "--no-focus-pause",
			"--invincible"]
	var booted: Boot.Booted = await seat.boot(t, "user://caret_lead.json", args)
	var city := Boot.city(booted.main)
	var her := Boot.player(booted.main)
	var crowd := RunCity.crowd(city)
	var mouth := city.tunnel_world_position()
	var has_overhangs := ResourceLoader.exists("res://src/world/overhangs.gd")
	var lane := INF
	for round_ in 14:
		var south: float = [14.5, 40.0][round_ % 2]
		her.set_physics_process(false)
		# Off the road until the queue she held up has gone, then into the lane of the cars that come out.
		her.reset_at(mouth + Vector2(-104.0, 90.0), Vector2.UP)
		var waited := 0
		while waited < 60 or waited < 1500 and _comes_near(crowd, mouth, lane):
			await t.get_tree().physics_frame
			waited += 1
		if lane == INF:
			for car: CrowdAgent in crowd.agents():
				var from := car.global_position - mouth
				if car.is_car() and car.heading().y > 0.9 and absf(from.x) < 90.0:
					lane = from.x
			if lane == INF:
				continue
		her.reset_at(mouth + Vector2(lane, south), Vector2.UP)
		var seen := {}
		for tick in 900:
			await t.get_tree().physics_frame
			await t.get_tree().process_frame
			var hit := false
			for car: CrowdAgent in crowd.agents():
				var from := car.global_position - mouth
				if not car.is_car() or car.heading().y < 0.9 or absf(from.x - lane) > 20.0 or from.y > south or from.y < -400.0:
					continue
				var id := car.get_instance_id()
				var shown := car.mood().caret_strength() == 2 and from.y > 0.0
				if has_overhangs and car.mood().caret_strength() == 2:
					for child: Node in car.get_children():
						shown = shown or child.name == &"Mark" and (child as CanvasItem).visible
				if shown and not seen.has(id):
					seen[id] = Vector2(tick, from.y)
				if CarStrike.hits(car.global_position, car.heading(), car.velocity().length(), her.global_position):
					hit = true
					var first: Vector2 = seen.get(id, Vector2(tick, from.y))
					print("LEAD round %d, her %.1f south, %.0f px/s: caret seen with its middle at %.1f, strikes at %.1f, %d ticks = %.2f s" % [
							round_, south, car.velocity().length(), first.y, from.y, tick - int(first.x),
							(tick - first.x) / Engine.physics_ticks_per_second])
			if hit:
				break
	booted.free_all()
	seat.end()
	t.check(true, "ran")

## Whether a car in her lane is between the dark and the place she steps into.
func _comes_near(crowd: Crowd, mouth: Vector2, lane: float) -> bool:
	for car: CrowdAgent in crowd.agents():
		var from := car.global_position - mouth
		if car.is_car() and car.heading().y > 0.9 and absf(from.x - lane) < 20.0 and from.y > -170.0 and from.y < 60.0:
			return true
	return false
