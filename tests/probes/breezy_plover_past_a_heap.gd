extends RefCounted
## **A large heap in the running game, with her and the walkers about it**: on each of the sidewalks `SIDES` (`upper`, `lower`,
## `beside`) of the city `SEED` on `DAY`, the `AT`th large heap. She stands across the street from it for `WATCH` seconds, and of
## the walkers it prints how many had their feet on what stops her, and how many stood still beside it for `STUCK` seconds; then
## she walks down its sidewalk along the wall, is stopped by it, and goes round. `PAST` lines say how far she came and how long
## it took, `CLIP` lines the drawn frames her walk begins and ends at, for a movie.
##
##     SEED=401 DAY=12 SIDES=upper,lower,beside AT=0 WATCH=40 tools/test.sh probes/breezy_plover_past_a_heap.gd
##     SEED=401 DAY=12 SIDES=upper AT=0 WATCH=6 godot --path . --resolution 1280x720 --write-movie <folder>/f.png --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/breezy_plover_past_a_heap.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const KEYS: Array[String] = ["move_left", "move_right", "move_up", "move_down"]
const WALLS := {"upper": Vector2i.UP, "lower": Vector2i.DOWN, "beside": Vector2i.LEFT}
## How long a walker stands beside a heap to count as stuck there, in seconds, and how near it that is, in px.
const STUCK := 6.0
const NEAR := 70.0

func run(t: TestRunner) -> void:
	var seed_value := int(OS.get_environment("SEED"))
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(seed_value))
	var booted: Boot.Booted = await seat.boot(t, "user://breezy_plover_past.json",
			["--seed", str(seed_value), "--day", OS.get_environment("DAY"), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	var city := Boot.city(booted.main)
	var her := Boot.player(booted.main)
	for side in OS.get_environment("SIDES").split(","):
		var heap := _heap(city, WALLS[side] as Vector2i, int(OS.get_environment("AT")))
		if heap == null:
			print("PAST %d %s: none" % [seed_value, side])
			continue
		await _past(t, "%d %s" % [seed_value, side], city, her, heap)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _past(t: TestRunner, told: String, city: City, her: Stroller, heap: GarbageSacks.Placed) -> void:
	var map := city.map()
	var wall := Vector2(heap.site().wall())
	var along := Vector2(absf(wall.y), absf(wall.x))
	var body := heap.body()
	var covered := body[0]
	for rect in body:
		covered = covered.merge(rect)
	var middle := covered.get_center()
	var out := middle - wall * covered.size.dot(wall.abs()) * 0.5
	var curb := middle + wall * covered.size.dot(wall.abs()) * 0.5 - wall * map.lattice().streets(wall.x != 0.0).sidewalk_px()
	var half := covered.size.dot(along) * 0.5
	print("PAST %s: %s at tile %s, %.0f px between its front and the curb" % [told, heap.picture(), map.world_to_tile(heap.at()), out.distance_to(curb)])
	# Over the road from it, so that the walkers beside it are none she holds up.
	her.reset_at(curb - wall * (map.lattice().streets(wall.x != 0.0).road_px() + 30.0), Vector2.DOWN)
	var through := {}
	var stuck := {}
	var still := {}
	var passed := {}
	for tick in roundi(float(OS.get_environment("WATCH")) * Engine.physics_ticks_per_second):
		await t.get_tree().physics_frame
		for agent in RunCity.crowd(city).agents():
			if agent.lane().kind() != CrowdAgent.Kind.WALKER or agent.position.distance_to(middle) > half + NEAR:
				still.erase(agent)
				continue
			if (agent.position - out).dot(wall) > -out.distance_to(curb) - 4.0:
				passed[agent] = true
			if body.any(func(rect: Rect2) -> bool: return rect.has_point(agent.position)):
				through[agent] = true
			var since: Array = still.get(agent, [agent.position, tick])
			if (since[0] as Vector2).distance_to(agent.position) > 6.0:
				since = [agent.position, tick]
			still[agent] = since
			if tick - int(since[1]) > STUCK * Engine.physics_ticks_per_second:
				stuck[agent] = map.world_to_tile(agent.position)
	print("WALKERS %s: %d came by on its sidewalk, %d through it, %d stood %.0f s beside it %s" % [told, passed.size(), through.size(), stuck.size(), STUCK, stuck.values()])
	var by_the_wall := middle + wall * (covered.size.dot(wall.abs()) * 0.5 - Tuning.PLAYER_BODY_RADIUS - 8.0)
	var by_the_curb := (out + curb) * 0.5
	her.reset_at(by_the_wall - along * (half + 150.0), along)
	print("CLIP %s begins %d" % [told, Engine.get_frames_drawn()])
	var began := Engine.get_physics_frames()
	# Along the wall until it stops her, then round it and back to the wall.
	var stopped := await _to(t, her, by_the_wall, 2.0)
	print("PAST %s: along the wall it %s her %.0f px short of its middle" % [told, "let through" if stopped else "stopped", (by_the_wall - her.global_position).dot(along)])
	var ways: Array[Vector2] = [by_the_curb - along * (half + 20.0), by_the_curb + along * (half + 20.0), by_the_wall + along * (half + 90.0), by_the_wall + along * (half + 170.0)]
	for way in ways:
		if not await _to(t, her, way, 5.0):
			print("PAST %s: she did not come to %s, she is at %s" % [told, way, her.global_position])
			break
	_press(Vector2.ZERO)
	print("CLIP %s ends %d" % [told, Engine.get_frames_drawn()])
	print("PAST %s: %.0f px past its middle after %.1f s" % [told, (her.global_position - middle).dot(along), float(Engine.get_physics_frames() - began) / Engine.physics_ticks_per_second])

## Has her walk to `at` with the keys, for no longer than `seconds`; answers whether she came there.
func _to(t: TestRunner, her: Stroller, at: Vector2, seconds: float) -> bool:
	for tick in roundi(seconds * Engine.physics_ticks_per_second):
		var way := at - her.global_position
		if way.length() < 7.0:
			return true
		_press(way)
		await t.get_tree().physics_frame
	return false

func _press(way: Vector2) -> void:
	var held := {"move_left": way.x < -4.0, "move_right": way.x > 4.0, "move_up": way.y < -4.0, "move_down": way.y > 4.0}
	for key in KEYS:
		if held[key]:
			Input.action_press(key)
		else:
			Input.action_release(key)

## The `past`th large heap whose wall lies `toward`, out of the way of the map's edge.
func _heap(city: City, toward: Vector2i, past: int) -> GarbageSacks.Placed:
	var map := city.map()
	var garbage: Dictionary = city.get("_garbage")
	for placed: GarbageSacks.Placed in garbage:
		if not placed.stops_her() or placed.site().wall() != toward \
				or not Rect2i(Vector2i(24, 24), map.size_in_tiles() - Vector2i(48, 48)).has_point(map.world_to_tile(placed.at())):
			continue
		if past == 0:
			return placed
		past -= 1
	return null
