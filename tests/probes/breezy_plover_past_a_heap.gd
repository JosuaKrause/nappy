extends RefCounted
## **A large heap in the running game, with her and the walkers about it**: on each of the sidewalks `SIDES` (`upper`, `lower`,
## `beside`) of the city `SEED` on `DAY`, the `AT`th large heap. She stands across the street from it for `WATCH` seconds, and of
## the walkers it prints how many came by, how many of them turned round on the way, how many had their feet on what stops her, how
## many stood still beside it for `STUCK` seconds, and how many were beside it at once, at the mean and at most; then she walks down its sidewalk along the wall, is stopped by it, and goes round. `PAST` lines say how far she came and how long
## it took, `CLIP` lines the drawn frames her walk begins and ends at, for a movie.
##
##     SEED=401 DAY=12 SIDES=upper,lower,beside AT=0 WATCH=40 tools/test.sh probes/breezy_plover_past_a_heap.gd
##     SEED=401 DAY=12 SIDES=upper AT=0 WATCH=6 godot --path . --resolution 1280x720 --write-movie <folder>/f.png --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/breezy_plover_past_a_heap.gd
##
## With `ONLY_WATCH=1` the walkers alone, past the `HEAPS` heaps from the `AT`th on, with a `SUM` of each sidewalk, and with
## `WITHOUT=1` the heaps' bodies taken away, which is the street with no body on any garbage: the two beside each other say
## whether anybody piles up at one. With `PRECINCT=1` the heaps of the two pedestrian streets alone.

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const PhysicsTicks := preload("res://tests/physics_ticks.gd")
const KEYS: Array[String] = ["move_left", "move_right", "move_up", "move_down"]
const WALLS := {"upper": Vector2i.UP, "lower": Vector2i.DOWN, "beside": Vector2i.LEFT}
## How long a walker stands beside a heap to count as stuck there, in seconds, and how near it that is, in px.
const STUCK := 6.0
const NEAR := 70.0
const FASTER := 8
## What `SUM` adds up of one sidewalk's heaps, by the names it prints them under.
const SUMMED: Array[String] = ["heaps", "came by", "turned round", "through it", "stood still"]

var _sums: Dictionary[String, float] = {}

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
	if OS.has_environment("WITHOUT"):
		_take_the_bodies_away(city)
	for side in OS.get_environment("SIDES").split(","):
		_sums.clear()
		for past in maxi(1, int(OS.get_environment("HEAPS"))):
			var heap := _heap(city, WALLS[side] as Vector2i, int(OS.get_environment("AT")) + past)
			if heap == null:
				print("PAST %d %s: none" % [seed_value, side])
				break
			await _past(t, "%d %s" % [seed_value, side], city, her, heap)
		if OS.has_environment("ONLY_WATCH"):
			print("SUM %d day %s %s%s: %s" % [seed_value, OS.get_environment("DAY"), side, ", without the bodies" if OS.has_environment("WITHOUT") else "", _sums])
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
	var turned := {}
	var set_out := {}
	# How many are beside it, tick by tick.
	var beside: Array[int] = []
	var tick_seconds := 1.0 / Engine.physics_ticks_per_second
	await PhysicsTicks.pass_ticks_faster(t, roundi(float(OS.get_environment("WATCH")) / tick_seconds), FASTER if OS.has_environment("ONLY_WATCH") else 1, func(tick: int) -> bool:
		var here := 0
		for agent in RunCity.crowd(city).agents():
			if agent.lane().kind() != CrowdAgent.Kind.WALKER or agent.position.distance_to(middle) > half + NEAR:
				still.erase(agent)
				set_out.erase(agent)
				continue
			var on := (agent.position - middle).dot(along)
			if (agent.position - out).dot(wall) > -out.distance_to(curb) - 4.0:
				passed[agent] = true
				here += 1
				# Which end of it he came to first, and whether he goes away from the side he came from.
				var from: float = set_out.get_or_add(agent, on)
				if signf(from) == signf(on) and absf(on) > absf(from) + 12.0:
					turned[agent] = true
			if body.any(func(rect: Rect2) -> bool: return rect.has_point(agent.position)):
				through[agent] = true
			var since: Array = still.get(agent, [agent.position, tick])
			if (since[0] as Vector2).distance_to(agent.position) > 6.0:
				since = [agent.position, tick]
			still[agent] = since
			if (tick - int(since[1])) * tick_seconds > STUCK:
				stuck[agent] = map.world_to_tile(agent.position)
		beside.append(here)
		return false)
	var all_told: int = beside.reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	print("WALKERS %s: %d came by on its sidewalk, %d turned round, %d through it, %d stood %.0f s beside it %s, %.2f there at the mean and %d at most" \
			% [told, passed.size(), turned.size(), through.size(), stuck.size(), STUCK, stuck.values(), float(all_told) / beside.size(), beside.max()])
	var counted: Array[float] = [1.0, passed.size(), turned.size(), through.size(), stuck.size()]
	for index in SUMMED.size():
		_sums[SUMMED[index]] = _sums.get(SUMMED[index], 0.0) + counted[index]
	_sums["there at the mean"] = _sums.get("there at the mean", 0.0) + float(all_told) / beside.size()
	_sums["at most"] = maxf(_sums.get("at most", 0.0), beside.max() as float)
	if OS.has_environment("ONLY_WATCH"):
		return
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

## Takes the bodies of every large heap out of the world and off the map's record.
func _take_the_bodies_away(city: City) -> void:
	var garbage: Dictionary = city.get("_garbage")
	for placed: GarbageSacks.Placed in garbage:
		if placed.stops_her():
			city.map().release_obstruction(placed.get_instance_id())
			((garbage[placed] as Prop).get_node("HeapBody") as StaticBody2D).collision_layer = 0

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
		if OS.has_environment("PRECINCT") \
				and map.street_kind_at(toward.x != 0, map.world_to_tile(placed.at())) != GameEnums.StreetKind.PEDESTRIAN:
			continue
		if past == 0:
			return placed
		past -= 1
	return null
