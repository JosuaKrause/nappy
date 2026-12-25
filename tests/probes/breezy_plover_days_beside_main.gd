extends RefCounted
## **The running game's day, to lay beside another branch's**, in the cities `SEEDS` (`401,402`) on `DAYS`: its plans, its routes
## and closed streets, the task's place as she sets out, and once she has touched the mark, whom the task sent and where. And
## what the ground is with every solid body on it: the calm areas she can walk to, the ways to the task and to each corner of
## what she could reach, and whatever garbage stands in somebody the task sent in.
##
##     SEEDS=401,402 DAYS=12,13,14 tools/test.sh probes/breezy_plover_days_beside_main.gd
const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")

func run(t: TestRunner) -> void:
	for named in OS.get_environment("SEEDS").split(","):
		for day in OS.get_environment("DAYS").split(","):
			await _one(t, int(named), int(day))
	t.check(true, "ran")

func _one(t: TestRunner, seed_value: int, day: int) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(seed_value))
	var booted: Boot.Booted = await seat.boot(t, "user://breezy_plover_days.json",
			["--seed", str(seed_value), "--day", str(day), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	var city := Boot.city(booted.main)
	var map := city.map()
	var her := Boot.player(booted.main)
	var task := Boot.resistance(booted.main)
	var events := booted.main.find_children("*", "EventManager", true, false)[0] as EventManager
	var plans: Array[String] = []
	for plan in events.plans():
		plans.append("%s %s" % [plan.row_id(), plan.placed_at().round()])
	var told := "%d %d" % [seed_value, day]
	print("PLANS %s: %d %d closed %d" % [told, plans.size(), hash(plans), hash(map.closed_tile_set().keys())])
	print("TASK %s: %s" % [told, map.world_to_tile(task.contact_position())])
	_ground(told + " morning", day, city, task)
	if task.contact() != null:
		her.reset_at(task.contact_position(), Vector2.DOWN)
		var out: Dictionary = (city.get("_garbage") as Dictionary).duplicate()
		for tick in 90:
			await t.get_tree().physics_frame
			var now: Dictionary = city.get("_garbage")
			var view := Rect2(her.get_viewport().get_camera_2d().get_screen_center_position() - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
			for placed: GarbageSacks.Placed in out.keys():
				if not now.has(placed):
					print("GAVE WAY %s: %s at %s, tick %d%s" % [told, placed.picture(), placed.at(), tick, ", IN HER VIEW" if view.intersects(placed.seen()) else ""])
					out.erase(placed)
	var sent: Array[String] = []
	for instance in events.instances():
		if instance.row() != null and not events.plans().any(func(plan: EventPlan) -> bool: return plan.row_id() == instance.row().id()):
			sent.append("%s %s" % [instance.row().id(), map.world_to_tile(instance.global_position)])
			for prop in _garbage(city):
				var ground := TrashKit.covers(prop.get("_garbage") as StringName)
				if instance.row().ground_shape() != null and Rect2(prop.position + ground.position, ground.size).grow(
						instance.row().ground_shape().reach()).has_point(instance.global_position):
					print("INSIDE %s: %s in %s at %s" % [told, instance.row().id(), prop.get("_garbage"), prop.position])
	if day == 13 and task.rider() != null:
		for instance in events.instances():
			if instance.row() == Shipped.rows().task_guard() or (instance.row() != null and instance.row().id() == Shipped.rows().task_guard().id()):
				var body := task.rider().body_position()
				print("GUARD %s: %s, line to the roadblock %s, with no garbage about %s" % [told, map.world_to_tile(instance.global_position),
						map.clear_line(body, instance.global_position, Mover.on_foot()),
						map.clear_line(body, instance.global_position, Mover.of(Mover.GROUND | Mover.POSTS | Mover.CLOSED | Mover.SOFT_SEALS | 512))])
	print("AFTER %s: %s sent %s" % [told, map.world_to_tile(task.contact_position()), sent])
	_ground(told + " after the mark", day, city, task)
	booted.free_all()
	seat.end()

func _garbage(city: City) -> Array[Prop]:
	var found: Array[Prop] = []
	for node in city.props():
		var prop := node as Prop
		if prop != null and prop.kind() in [Prop.Kind.SACK, Prop.Kind.SACK_PILE] and not prop.is_queued_for_deletion():
			found.append(prop)
	return found

## What she can walk to from her door over the day's record of bodies, with the heaps on it and without.
func _ground(told: String, day: int, city: City, task: ResistanceDirector) -> void:
	var map := city.map()
	var heaps := {}
	var large := 0
	for prop in _garbage(city):
		if String(prop.get("_garbage")).begins_with("heap_large"):
			large += 1
			for rect: Rect2 in (prop.get("_heap") if prop.get("_heap") != null else []):
				for tile in GroundShape.rect(rect.size * 0.5).tiles_under(map.grid(), prop.position + rect.get_center()):
					heaps[tile] = true
	var shut := map.obstructed_tiles().duplicate()
	var recorded := 0
	for tile: Vector2i in heaps:
		recorded += int(shut.has(tile))
	var with := map.walk_field(map.home_tile(), shut)
	for tile: Vector2i in heaps:
		shut.erase(tile)
	var without := map.walk_field(map.home_tile(), shut)
	var calm := [0, 0]
	for block in map.calm_blocks_now():
		var lot := map.lot_rect(block)
		calm[0] += int(map.rect_tiles(lot).any(func(tile: Vector2i) -> bool: return map.reaches(with, tile)))
		calm[1] += int(map.rect_tiles(lot).any(func(tile: Vector2i) -> bool: return map.reaches(without, tile)))
	var at := map.world_to_tile(task.contact_position())
	# Where she stands for it: the station's front door on the last day, and round the body of what a task rides on.
	var stands: Array[Vector2i] = [at]
	if ResistanceSteps.narrow_target_on(day) != null and task.contact() == null:
		stands = ResistanceDirector.target_ground(map, day, null)
	elif task.rider() != null:
		var body := task.rider().body_position()
		stands = map.rect_tiles(Rect2i(map.world_to_tile(body) - Vector2i.ONE * 4, Vector2i.ONE * 9)).filter(func(tile: Vector2i) -> bool:
				return map.tile_to_world(tile).distance_to(body) <= task.rider().row().obstructs_within() + 60.0)
	print("STAND %s: way to where she stands for the task %d with the heaps, %d without, of %d tiles %d and %d reached" % [told,
			_nearest(map, with, stands), _nearest(map, without, stands), stands.size(),
			stands.filter(func(tile: Vector2i) -> bool: return map.reaches(with, tile)).size(),
			stands.filter(func(tile: Vector2i) -> bool: return map.reaches(without, tile)).size()])
	print("GROUND %s: large %d, heap tiles %d, on the record %d, cut off %d, calm %d of %d, way to the task %d of %d, on a heap %s" % [told,
			large, heaps.size(), recorded, map.reach_count(without) - map.reach_count(with) - recorded, calm[0], calm[1],
			map.distance_at(with, at) if map.in_bounds(at) else -9, map.distance_at(without, at) if map.in_bounds(at) else -9, heaps.has(at)])

static func _nearest(map: CityMap, field: PackedInt32Array, tiles: Array[Vector2i]) -> int:
	var least := -1
	for tile in tiles:
		if map.in_bounds(tile) and map.reaches(field, tile) and (least < 0 or map.distance_at(field, tile) < least):
			least = map.distance_at(field, tile)
	return least
