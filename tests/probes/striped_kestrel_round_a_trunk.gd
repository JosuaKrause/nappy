extends RefCounted
## Evidence probe for striped-kestrel, a park's tree stops her at its trunk: the real game booted, her put in a park.
##
## Drawn, it plays the clip: she walks up to the trunk of a tree a little aside of its middle, slides round it, goes on under the
## crown and comes back round its other side. `CLIP_KIND` is the tree (`park_oak`), `CLIP_AT` which of those that have the
## ground round them free (0). `CLIP` lines give the drawn frames of the first and the last picture, the trunk's place on the map
## and on the screen, and the px she walks in a second. `CLIP_LIST=1` prints the trees there are to choose from and plays none.
##
##     CLIP_KIND=park_oak godot --path . --resolution 1280x720 --write-movie <folder>/f.png --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/striped_kestrel_round_a_trunk.gd
##
## With `FRAMES=1` it measures instead, and is run headless: she walks round the middle of the largest park, `TURNS` turns with every
## trunk solid and as many with none, one after the other in turn. `FRAME` lines give the engine's time for a physics tick of
## either, and what laying out the park's things takes.
##
## Not a suite: it draws and prints rather than asserts.

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
## Past the days whose hints put a thought over her.
const DAY := 5
## How much ground is free round a trunk she walks round, before it to where she sets off, and how far from the park's edge it is.
const FREE := 50.0
const BEFORE := 90.0
const FROM_THE_EDGE := 110.0
const TURNS := 6

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://striped_kestrel.json",
			["--seed", str(SEED), "--day", str(DAY), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	var map := Boot.city(booted.main).map()
	var her := Boot.player(booted.main)
	if OS.has_environment("FRAMES"):
		await _measure(t, Boot.city(booted.main), her)
	else:
		await _play(t, map, her)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _parks(map: CityMap) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for block: Vector2i in map.blocks_with_layouts():
		if map.anchor_of(block) == block and map.starting_purpose(block) == GameEnums.BlockPurpose.PARK and map.park_furniture(block) != null:
			found.append(block)
	return found

func _ground(map: CityMap, block: Vector2i) -> Rect2:
	return map.tile_rect_to_world(map.layout_of(block).open_ground())

func _measure(t: TestRunner, city: City, her: Stroller) -> void:
	var map := city.map()
	var largest := Vector2i.ZERO
	for block in _parks(map):
		if largest == Vector2i.ZERO or _ground(map, block).get_area() > _ground(map, largest).get_area():
			largest = block
	var began := Time.get_ticks_usec()
	for number in 20:
		ParkFurniture.new(map.park_layout(largest), number, 6.75, map.park_layout(largest).laid_out())
	print("FRAME the park's things laid out in %.1f ms, %d trees" % [(Time.get_ticks_usec() - began) / 20000.0, map.park_furniture(largest).trees().size()])
	her.reset_at(_ground(map, largest).get_center(), Vector2.DOWN)
	await _hold(t, [], 2.0)
	var feet: Array[CollisionShape2D] = []
	var trunks := {}
	for block in _parks(map):
		for tree in map.park_furniture(block).trees():
			trunks[tree.at()] = true
	for thing in city.props():
		if thing is ParkThing and trunks.has(thing.position):
			for shape: CollisionShape2D in thing.find_children("*", "CollisionShape2D", true, false):
				feet.append(shape)
	var took: Dictionary[bool, PackedFloat64Array] = {true: PackedFloat64Array(), false: PackedFloat64Array()}
	for turn in TURNS * 2:
		for foot in feet:
			foot.disabled = turn % 2 == 1
		for key: StringName in [&"move_up", &"move_right", &"move_down", &"move_left"]:
			Input.action_press(key)
			for _tick in 90:
				await t.get_tree().physics_frame
				took[turn % 2 == 0].append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
			Input.action_release(key)
	for solid: bool in took:
		took[solid].sort()
		print("FRAME tick with the trunks %s: median %.3f ms, of ten slow ones the first %.3f ms (%d trunks)" % ["solid" if solid else "not solid",
				took[solid][took[solid].size() / 2], took[solid][took[solid].size() * 9 / 10], feet.size()])

func _play(t: TestRunner, map: CityMap, her: Stroller) -> void:
	var kind := StringName(OS.get_environment("CLIP_KIND"))
	var offered: Array[Vector2] = []
	var seen := {}
	for block in _parks(map):
		var park := map.park_furniture(block)
		if minf(_ground(map, block).size.x, _ground(map, block).size.y) <= FROM_THE_EDGE * 2.0:
			continue
		for tree in park.trees():
			var room := Rect2(tree.at(), Vector2.ZERO).grow_individual(FREE, FREE, FREE, BEFORE)
			if _ground(map, block).grow(-FROM_THE_EDGE).has_point(tree.at()) \
					and park.solids().all(func(other: ParkFurniture.Standing) -> bool: return other == tree or not other.foot().intersects(room)):
				seen[tree.at()] = tree.thing()
				if tree.thing() == kind:
					offered.append(tree.at())
	print("CLIP free round them %s" % [seen])
	if OS.has_environment("CLIP_LIST") or offered.is_empty():
		return
	var trunk := offered[int(OS.get_environment("CLIP_AT"))]
	her.reset_at(trunk + Vector2(9.0, 74.0), Vector2.UP)
	await _hold(t, [], 1.5)
	print("CLIP begins %d, the trunk at %s, on the screen at %s" % [Engine.get_frames_drawn(), trunk, her.get_viewport_transform() * trunk])
	await _hold(t, [], 0.3)
	var from := her.global_position
	await _hold(t, [&"move_up"], 0.25)
	print("CLIP walks %.1f px a second, the game's own %.1f" % [from.distance_to(her.global_position) / 0.25, Tuning.WALK_SPEED])
	await _hold(t, [&"move_up"], 0.95)
	await _hold(t, [&"move_left"], 0.3)
	await _hold(t, [&"move_down"], 1.25)
	await _hold(t, [&"move_right"], 0.2)
	await _hold(t, [], 0.3)
	print("CLIP ends %d, she at %s" % [Engine.get_frames_drawn(), her.global_position - trunk])

func _hold(t: TestRunner, keys: Array[StringName], seconds: float) -> void:
	for key in keys:
		Input.action_press(key)
	for _tick in roundi(seconds * Engine.physics_ticks_per_second):
		await t.get_tree().physics_frame
	for key in keys:
		Input.action_release(key)
