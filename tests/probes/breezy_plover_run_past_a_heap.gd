extends RefCounted
## **Whether a large heap costs her a chase**: in the running game, in the cities `SEEDS` on `DAYS`, the crowd and the day's
## events taken off once the garbage has its places among them, she runs with the stroller and a robber sets out behind her, and each run is run again with the heaps' bodies
## taken away, which is the street without a body on any garbage.
##
## - **`PASS`**, one after another past `EACH` large heaps of every kind of sidewalk, along each line of `LINES` (by the wall, in the
##   middle, by the curb): `ready` steps aside `SEES_IT` px before the heap, `late` only once it has stopped her. Another heap by the
##   same wall within that run is gone round in the same way.
## - **`WAY`**, the ways of the day's task: from her door to the mark, from the mark to the swing of day 12 or the roadblock of day
##   13, and on the last day from her door to the station's.
##
## Each line gives the seconds with the heaps and without, how long she came forward at less than half her pace, how near he
## came and whether he caught her; `SUM` lines add up the passes of a day.
##
##     SEEDS=401 DAYS=12 EACH=4 tools/test.sh probes/breezy_plover_run_past_a_heap.gd
##
## With `BEHIND=40` he starts so many px behind her and not `FAR_BEHIND`.
## With `CLOSE=60` she sets out `CLOSE_BEFORE` px before the heap and he is set so many px behind her `CLOSE_FROM` px before it,
## since he gives up once she has drawn ahead of him for `Tuning.PURSUIT_SHAKEN_OFF`, 80 px of her run: what a heap costs her with him at her back.
## With `ONLY=116,144` the heap on that tile alone, and a `HELD` line for what holds her up there.

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const PhysicsTicks := preload("res://tests/physics_ticks.gd")
const KEYS: Array[String] = ["move_left", "move_right", "move_up", "move_down"]
const WALLS := {"upper": Vector2i.UP, "lower": Vector2i.DOWN, "beside": Vector2i.LEFT, "beside, wall east": Vector2i.RIGHT}
const LINES: Array[String] = ["wall", "middle", "curb"]
## How far before a heap a player who sees it steps aside, in px: under half a second of her run.
const SEES_IT := 90.0
## How far behind her he starts, in px, or `BEHIND`.
const FAR_BEHIND := 90.0
const CLOSE_BEFORE := 60.0
const CLOSE_FROM := 45.0
const BEFORE := 220.0
const AFTER := 160.0
const FASTER := 8
## How many tiles before a task's place a way ends: a park's own pieces stand round a swing, on no record of the day.
const THERE := 10

## One run: how it went, filled tick by tick.
class Went:
	extends RefCounted
	var seconds := 0.0
	var slow := 0.0
	var nearest := INF
	var caught := false
	var arrived := false

	func told() -> String:
		return "%.2f s%s, slow %.2f s, he came to %.0f px%s" % [seconds, "" if arrived else " and did not arrive", slow, nearest,
				", CAUGHT" if caught else ""]

var _sums := {}

func run(t: TestRunner) -> void:
	for named in OS.get_environment("SEEDS").split(","):
		for day in OS.get_environment("DAYS").split(","):
			await _one(t, int(named), int(day))
	t.check(true, "ran")

func _one(t: TestRunner, seed_value: int, day: int) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(seed_value))
	var booted: Boot.Booted = await seat.boot(t, "user://breezy_plover_run.json",
			["--seed", str(seed_value), "--day", str(day), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	var city := Boot.city(booted.main)
	var her := Boot.player(booted.main)
	var task := Boot.resistance(booted.main)
	var events := booted.main.find_children("*", "EventManager", true, false)[0] as EventManager
	RunCity.crowd(city).clear()
	var told := "%d %d" % [seed_value, day]
	var door := city.map().stepping_out_position()
	var ways: Array[Array] = []
	if day == Tuning.RUN_LENGTH_DAYS:
		ways.append(["door to the station", door, city.map().power_station_door_position()])
	elif task.contact() != null:
		var mark := task.contact_position()
		ways.append(["door to the mark", door, mark])
		her.reset_at(mark, Vector2.DOWN)
		await PhysicsTicks.pass_ticks(t, 90)
		if task.contact_position() != Vector2.INF and task.contact_position().distance_to(mark) > 64.0:
			ways.append(["mark to the task", mark, task.contact_position()])
	# Nobody else of the day is left, so that what holds her up is the street, its fixtures and the heaps.
	events.stream_within(0.0)
	await PhysicsTicks.pass_ticks(t, 30)
	for instance: EventInstance in events.instances().duplicate():
		events.retire(instance)
	await PhysicsTicks.pass_ticks(t, 4)
	print("LEFT %s: %d events" % [told, events.instances().size()])
	for way: Array in ways:
		await _way(t, "%s %s" % [told, way[0]], city, her, events, way[1] as Vector2, way[2] as Vector2)
	_sums = {}
	var each := int(OS.get_environment("EACH"))
	for side: String in WALLS:
		var heaps := _heaps(city, WALLS[side] as Vector2i)
		if OS.has_environment("ONLY"):
			heaps = heaps.filter(func(placed: GarbageSacks.Placed) -> bool: return OS.get_environment("ONLY") == "%d,%d" % [city.map().world_to_tile(placed.at()).x, city.map().world_to_tile(placed.at()).y])
		for index in mini(each, heaps.size()):
			# Spread over the city, not the first ones, which stand in one corner.
			await _past(t, told + " " + side, side, city, her, events, heaps[index * heaps.size() / mini(each, heaps.size())])
	for key: String in _sums:
		var sum: Array = _sums[key]
		print("SUM %s %s: %d passes, %.2f s longer at the mean and %.2f at worst, stopped in %d, held for good in %d, caught in %d with the heaps and %d without" \
				% [told, key, sum[0], (sum[1] as float) / maxf(1.0, sum[0] as float), sum[2], sum[3], sum[4], sum[5], sum[6]])
	booted.free_all()
	seat.end()

func _heaps(city: City, toward: Vector2i) -> Array[GarbageSacks.Placed]:
	var map := city.map()
	var found: Array[GarbageSacks.Placed] = []
	for placed: GarbageSacks.Placed in city.get("_garbage") as Dictionary:
		if placed.stops_her() and placed.site().wall() == toward \
				and Rect2i(Vector2i(16, 16), map.size_in_tiles() - Vector2i(32, 32)).has_point(map.world_to_tile(placed.at())):
			found.append(placed)
	return found

## What each large heap covers that leans on the wall `heap` leans on within the run past it, `heap` with them.
func _by_the_same_wall(city: City, heap: GarbageSacks.Placed) -> Array[Rect2]:
	var wall := Vector2(heap.site().wall())
	var found: Array[Rect2] = []
	for placed: GarbageSacks.Placed in city.get("_garbage") as Dictionary:
		var way := placed.at() - heap.at()
		if not placed.stops_her() or placed.site().wall() != heap.site().wall() or absf(way.dot(wall)) > 8.0 or way.length() > BEFORE + AFTER:
			continue
		var covered := placed.body()[0]
		for rect in placed.body():
			covered = covered.merge(rect)
		found.append(covered)
	return found

## Puts the bodies of every large heap into the world and on the map's record, or takes them out of both.
func _stand(city: City, solid: bool) -> void:
	var garbage: Dictionary = city.get("_garbage")
	for placed: GarbageSacks.Placed in garbage:
		if not placed.stops_her():
			continue
		city.map().release_obstruction(placed.get_instance_id())
		if solid:
			city.map().obstruct_tiles(placed.get_instance_id(), placed.tiles_under(city.map().grid()), true)
		((garbage[placed] as Prop).get_node("HeapBody") as StaticBody2D).collision_layer = 1 if solid else 0

func _past(t: TestRunner, told: String, side: String, city: City, her: Stroller, events: EventManager, heap: GarbageSacks.Placed) -> void:
	var wall := Vector2(heap.site().wall())
	var along := Vector2(absf(wall.y), absf(wall.x))
	var covered := heap.body()[0]
	for rect in heap.body():
		covered = covered.merge(rect)
	var middle := covered.get_center()
	var deep := covered.size.dot(wall.abs())
	var heaps := _by_the_same_wall(city, heap)
	var half := covered.size.dot(along) * 0.5
	var sidewalk := city.map().lattice().streets(wall.x != 0.0).sidewalk_px()
	# How far each line lies from the house's wall, in px.
	var out_by := {"wall": Tuning.PLAYER_BODY_RADIUS + 6.0, "middle": sidewalk * 0.5, "curb": sidewalk - Tuning.PLAYER_BODY_RADIUS - 2.0}
	var free := (deep + sidewalk) * 0.5
	var before := CLOSE_BEFORE if OS.has_environment("CLOSE") else BEFORE
	var from_the_wall := func(px: float) -> Vector2: return middle + wall * (deep * 0.5 - px)
	for line in LINES:
		var her_line: Vector2 = from_the_wall.call(out_by[line])
		var aside: Vector2 = from_the_wall.call(maxf(free, out_by[line] as float))
		for how: String in ["ready", "late"]:
			var both: Array[Went] = []
			for solid: bool in [true, false]:
				_stand(city, solid)
				var seen := {"stopped": 0, "close": false}
				var steer := func(slow_now: bool) -> Vector2:
					var on := (her.global_position - middle).dot(along)
					if OS.has_environment("CLOSE") and not seen["close"] and on > -half - CLOSE_FROM:
						seen["close"] = true
						for him: EventInstance in events.instances():
							if not him.is_chasing():
								print("  GAVE UP before the heap")
							him.global_position = her.global_position - along * float(OS.get_environment("CLOSE"))
					if on > half + AFTER:
						return Vector2.ZERO
					var stopped := int(seen["stopped"])
					if stopped <= 6:
						stopped = stopped + 1 if slow_now else 0
					seen["stopped"] = stopped
					var steps_aside := solid and heaps.any(func(one: Rect2) -> bool:
						var past_it := (her.global_position - one.get_center()).dot(along)
						var its_half := one.size.dot(along) * 0.5
						return past_it < its_half + 14.0 and past_it > -its_half - SEES_IT) and (how == "ready" or stopped > 6)
					var goes_to := aside if steps_aside else her_line
					var off := (goes_to - her.global_position).dot(wall)
					return along * 40.0 + wall * (off if absf(off) > 4.0 else 0.0)
				both.append(await _run(t, her, events, her_line - along * (half + before),
						(from_the_wall.call(sidewalk * 0.5) as Vector2) - along * (half + before + _behind()), along, steer))
			if not both[1].arrived or both[1].slow > 0.1:
				print("ELSE %s at %s by the %s, %s: something else holds her there: %s" % [told, city.map().world_to_tile(heap.at()), line, how, both[1].told()])
				continue
			print("PASS %s at %s by the %s, %s: %s | without: %s" % [told, city.map().world_to_tile(heap.at()), line, how, both[0].told(), both[1].told()])
			var key := "%s, %s" % [side, how]
			var sum: Array = _sums.get_or_add(key, [0, 0.0, 0.0, 0, 0, 0, 0])
			sum[0] += 1
			sum[1] += both[0].seconds - both[1].seconds
			sum[2] = maxf(sum[2] as float, both[0].seconds - both[1].seconds)
			sum[3] += int(both[0].slow > 0.1)
			sum[4] += int(not both[0].arrived)
			sum[5] += int(both[0].caught)
			sum[6] += int(both[1].caught)
	_stand(city, true)

func _way(t: TestRunner, told: String, city: City, her: Stroller, events: EventManager, from: Vector2, to: Vector2) -> void:
	var map := city.map()
	# Both ways over the bodies of one moment, since what is near her is put on the record as she comes.
	var fields: Dictionary[bool, PackedInt32Array] = {}
	for solid: bool in [true, false]:
		_stand(city, solid)
		var shut := map.obstructed_tiles().duplicate()
		shut.erase(map.world_to_tile(to))
		fields[solid] = map.walk_field(map.world_to_tile(to), shut)
	for solid: bool in [true, false]:
		_stand(city, solid)
		var field := fields[solid]
		var start := map.world_to_tile(from)
		if not map.reaches(field, start):
			print("WAY %s, %s: no way" % [told, "with the heaps" if solid else "without"])
			continue
		var steer := func(_slow_now: bool) -> Vector2:
			var at := map.world_to_tile(her.global_position)
			if map.reaches(field, at) and map.distance_at(field, at) <= THERE:
				return Vector2.ZERO
			var next := _next(map, field, at)
			var after := _next(map, field, next)
			# Round a corner by its middle, straight on to the tile after.
			return map.tile_to_world(after if (after - next) == (next - at) or her.global_position.distance_to(map.tile_to_world(next)) < 8.0 else next) - her.global_position
		var went := await _run(t, her, events, map.tile_to_world(start), map.tile_to_world(start) + Vector2(_behind(), 0.0), Vector2.DOWN, steer, 60.0)
		print("WAY %s, %s: %d tiles, %s, she is at %s, %d tiles before it" % [told, "with the heaps" if solid else "without",
				map.distance_at(field, start), went.told(), map.world_to_tile(her.global_position), map.distance_at(field, map.world_to_tile(her.global_position))])
	_stand(city, true)

static func _next(map: CityMap, field: PackedInt32Array, at: Vector2i) -> Vector2i:
	var best := at
	for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if map.reaches(field, at + step) and (not map.reaches(field, best) or map.distance_at(field, at + step) < map.distance_at(field, best)):
			best = at + step
	return best

## One run from `start`: he stands at `his` until he comes for her, then she runs as `steer` says, which answers no way once
## she is there and is asked with whether she is held up now.
func _run(t: TestRunner, her: Stroller, events: EventManager, start: Vector2, his: Vector2, look: Vector2, steer: Callable, at_most := 8.0) -> Went:
	_press(Vector2.ZERO, false)
	her.reset_at(start, look)
	await PhysicsTicks.pass_ticks(t, 4)
	# By its number, since he is freed while the ticks below go on.
	var robber := events.spawn_extra(Shipped.rows().task_guard(), his).get_instance_id()
	await PhysicsTicks.pass_ticks_faster(t, 300, FASTER, func(_ran: int) -> bool:
		return _him(robber) == null or _him(robber).is_chasing())
	var went := Went.new()
	var was: Array[Vector2] = [her.global_position]
	var step := 1.0 / Engine.physics_ticks_per_second
	await PhysicsTicks.pass_ticks_faster(t, roundi(at_most / step), FASTER, func(ran: int) -> bool:
		var moved := her.global_position.distance_to(was[0]) / step
		was[0] = her.global_position
		var slow_now := ran > 24 and moved < Tuning.RUN_SPEED * 0.5
		went.seconds = ran * step
		went.slow += step if slow_now else 0.0
		var him := _him(robber)
		if him != null and not him.is_gone():
			went.nearest = minf(went.nearest, him.global_position.distance_to(her.global_position))
			went.caught = went.caught or him.is_lethal_at(her.global_position)
		var way: Vector2 = steer.call(slow_now)
		if slow_now and OS.has_environment("ONLY") and ran % 20 == 0:
			var held_by: Array[String] = []
			for index in her.get_slide_collision_count():
				var met := her.get_slide_collision(index).get_collider() as Node2D
				held_by.append("%s of %s at %s" % [met.name, met.get_parent().name, met.global_position.round()])
			print("  HELD tick %d at %s going %s by %s" % [ran, her.global_position.round(), way.round(), held_by])
		_press(way, true)
		went.arrived = way == Vector2.ZERO
		return went.arrived)
	_press(Vector2.ZERO, false)
	if _him(robber) != null:
		events.retire(_him(robber))
	return went

static func _behind() -> float:
	return float(OS.get_environment("BEHIND")) if OS.has_environment("BEHIND") else FAR_BEHIND

static func _him(id: int) -> EventInstance:
	return instance_from_id(id) as EventInstance if is_instance_id_valid(id) else null

func _press(way: Vector2, runs: bool) -> void:
	var held := {"move_left": way.x < -4.0, "move_right": way.x > 4.0, "move_up": way.y < -4.0, "move_down": way.y > 4.0}
	for key in KEYS:
		if held[key]:
			Input.action_press(key)
		else:
			Input.action_release(key)
	if runs:
		Input.action_press("run")
	else:
		Input.action_release("run")
