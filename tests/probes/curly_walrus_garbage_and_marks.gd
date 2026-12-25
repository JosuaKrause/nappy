extends RefCounted
## Evidence probe: the running game on `DAY` in the cities `SEEDS` (`401,410`), the pictures into the folder `SHOTS`. `MODE` says what:
## `marks`, how much of the day's chalk mark the garbage covers, and her beside it; `through`, she walks through a large heap on
## each kind of sidewalk; `apple`, an eaten apple beside her; `walk`, her place moved across the city, 4 px a tick, and how
## near to her any garbage comes or goes, which needs no picture.
##
##     MODE=marks DAY=11 SEEDS=401,410 SHOTS=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/curly_walrus_garbage_and_marks.gd
const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")

func run(t: TestRunner) -> void:
	var day := int(OS.get_environment("DAY"))
	var mode := OS.get_environment("MODE")
	for named in OS.get_environment("SEEDS").split(","):
		var seed_value := int(named)
		var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(seed_value))
		var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_garbage_and_marks.json",
				["--seed", str(seed_value), "--day", str(day), "--player-view", "--no-focus-pause", "--invincible"])
		await Boot.press_title(t, booted.main)
		await Boot.wait_out_her_door(t, booted.main)
		for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
			layer.visible = false
		var city := Boot.city(booted.main)
		var her := Boot.player(booted.main)
		if mode == "marks":
			await _marks(t, booted.main, city, her, seed_value, day)
		elif mode == "apple":
			var shown := 0
			for entry in Litter.placed(city.map(), day):
				if String(Litter.TEXTURES[entry.texture_index]).ends_with("apple") and shown < 3 and city.map().tile_at(city.map().world_to_tile(entry.position)) == GameEnums.TileType.SIDEWALK:
					shown += 1
					her.set_physics_process(true)
					her.reset_at(entry.position + Vector2(76.0, 6.0), Vector2.LEFT)
					for tick in 40:
						await t.get_tree().physics_frame
					her.set_physics_process(false)
					print("APPLE ", entry.position)
					await _shoot(t, "apple-%d" % shown)
		elif mode == "through":
			await _through(t, city, her, seed_value, day)
		else:
			await _walk(t, city, her, seed_value, day)
		booted.free_all()
		seat.end()
	t.check(true, "ran")

func _garbage(city: City) -> Array[Prop]:
	var found: Array[Prop] = []
	for node in city.props():
		var prop := node as Prop
		if prop != null and prop.kind() in [Prop.Kind.SACK, Prop.Kind.SACK_PILE] and not prop.is_queued_for_deletion():
			found.append(prop)
	return found

func _contacts(node: Node, into: Array[ContactPoint]) -> void:
	if node is ContactPoint:
		into.append(node as ContactPoint)
	for child in node.get_children():
		_contacts(child, into)

func _box(prop: Prop) -> Rect2:
	var box := TrashKit.picture_box(prop.get("_garbage") as StringName)
	return Rect2(prop.position + box.position, box.size)

func _marks(t: TestRunner, main: Node, city: City, her: Stroller, seed_value: int, day: int) -> void:
	var contacts: Array[ContactPoint] = []
	_contacts(main, contacts)
	for contact in contacts:
		if not contact.draws_a_mark():
			continue
		var mark := Rect2(contact.global_position - Vector2(16.0, 16.0), Vector2(32.0, 32.0))
		var most := 0.0
		for prop in _garbage(city):
			most = maxf(most, _box(prop).intersection(mark).get_area() / mark.get_area() * 100.0)
		print("MARK seed %d day %d at %s covered %.0f" % [seed_value, day, contact.global_position, most])
		if OS.get_environment("SHOTS") != "":
			her.reset_at(contact.global_position + Vector2(44.0, 60.0), Vector2.LEFT)
			her.set_physics_process(false)
			for tick in 30:
				await t.get_tree().physics_frame
			await _shoot(t, "mark-%d-%d" % [seed_value, day])

func _shoot(t: TestRunner, name: String) -> void:
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOTS"), name])

func _through(t: TestRunner, city: City, her: Stroller, seed_value: int, day: int) -> void:
	var map := city.map()
	var done := {}
	for prop in _garbage(city):
		var what := String(prop.get("_garbage"))
		var wall := GarbageSacks.site_at(map, prop.position, true).wall()
		if not what.begins_with("heap_large") or done.has(wall) or not Rect2i(Vector2i(24, 24), map.size_in_tiles() - Vector2i(48, 48)).has_point(map.world_to_tile(prop.position)):
			continue
		done[wall] = true
		var along := Vector2(absi(wall.y), absi(wall.x))
		for step in 5:
			her.set_physics_process(true)
			her.reset_at(prop.position + along * (step - 2) * 34.0 - Vector2(wall) * 10.0, along)
			for tick in 30 if step == 0 else 3:
				await t.get_tree().physics_frame
			her.set_physics_process(false)
			await _shoot(t, "through-%d-%d-%d%d-%d" % [seed_value, day, wall.x + 1, wall.y + 1, step])
		print("THROUGH %s wall %s at %s, she at last %s" % [what, wall, prop.position, her.position])

## Her place moved along streets, 4 px a tick, and every piece of garbage that comes or goes near her.
func _walk(t: TestRunner, city: City, her: Stroller, seed_value: int, day: int) -> void:
	her.set_physics_process(false)
	var size := Vector2(city.map().size_in_tiles()) * 32.0
	var before := {}
	for prop in _garbage(city):
		before[prop] = prop.position
	var nearest := INF
	var changed := 0
	var at := her.position
	for leg: Vector2 in [Vector2(size.x * 0.5, at.y), Vector2(size.x * 0.5, size.y * 0.3), Vector2(size.x * 0.8, size.y * 0.3), Vector2(size.x * 0.8, size.y * 0.75), Vector2(size.x * 0.2, size.y * 0.75)]:
		while at.distance_to(leg) > 4.0:
			at = at.move_toward(leg, 4.0)
			her.position = at
			await t.get_tree().physics_frame
			var now := {}
			for prop in _garbage(city):
				now[prop] = prop.position
			for prop: Prop in now:
				if not before.has(prop):
					changed += 1
					nearest = minf(nearest, (now[prop] as Vector2).distance_to(at))
			for prop: Variant in before:
				if not now.has(prop):
					changed += 1
					nearest = minf(nearest, (before[prop] as Vector2).distance_to(at))
			before = now
	print("WALK seed %d day %d: %d came or went, the nearest %.0f px from her" % [seed_value, day, changed, nearest])
