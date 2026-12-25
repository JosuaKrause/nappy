extends RefCounted
## Evidence probe for the harbor's prerendered water: the real game booted on a day, the crowd, the day's events and the drawn street trees
## taken off, and at the sea wall every water surface and every splash laid over with the pictures `harbor.py` wrote. Each picture of the
## clip is taken twice in neighbouring ticks, once with the new water (`<place>-new-<number>.png`) and once with today's
## (`<place>-old-<number>.png`), so the two show the same place in the same seconds.
##
## Not a suite: it draws rather than asserts. It runs from `tests/probes/`, where it is copied to and not kept. `SHOTS` is the folder
## the captures go to and `PICTURES` the one with the pictures. `ONLY` names one place and `CLIP` how many pictures of 50 ms to take.
##
##     SHOTS=<folder> PICTURES=<folder> CLIP=96 godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/shots.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
const DAY := 1
const PLACES := ["bridge", "corner"]


## The new water over one region: its water cells from the water's picture and its wall cells from the wall's, both by where they lie in
## the world. A stretch further along the wall shows a later moment, as the pictures were made for.
class Laid extends Node2D:
	var water: Array[Texture2D] = []
	var wall: Array[Texture2D] = []
	var cells: Array[Rect2] = []
	var walls: Array[Rect2] = []
	var foot := 0.0
	var later := 0
	var picture := 0

	func show_picture(n: int) -> void:
		picture = n
		queue_redraw()

	func _draw() -> void:
		for cell in cells:
			_lay(water, cell, foot)
		for cell in walls:
			var high := wall[0].get_size().y
			_lay(wall, Rect2(cell.position.x, foot - high, cell.size.x, high), foot - high)

	func _lay(pictures: Array[Texture2D], cell: Rect2, top: float) -> void:
		var wide := pictures[0].get_size().x
		var x := cell.position.x
		while x < cell.end.x:
			var stretch := floori(x / wide)
			var until := minf(cell.end.x, (stretch + 1) * wide)
			var texture := pictures[posmod(picture + stretch * later, pictures.size())]
			draw_texture_rect_region(texture, Rect2(x, cell.position.y, until - x, cell.size.y),
					Rect2(x - stretch * wide, cell.position.y - top, until - x, cell.size.y))
			x = until


var _city: City
var _her: Stroller
var _shots: String

func run(t: TestRunner) -> void:
	var from := OS.get_environment("PICTURES")
	_shots = OS.get_environment("SHOTS")
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://harbor_water.json",
			["--seed", str(SEED), "--day", str(DAY), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	_city = Boot.city(booted.main)
	_her = Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	_her.set_physics_process(false)
	var water := _pictures(from, "water")
	var wall := _pictures(from, "wall")
	var made: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "/loop.json"))
	for place: String in PLACES:
		if OS.get_environment("ONLY") in ["", place]:
			await _take(t, place, water, wall, int(made["later"]))
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _pictures(from: String, named: String) -> Array[Texture2D]:
	var all: Array[Texture2D] = []
	while FileAccess.file_exists("%s/%s_%02d.png" % [from, named, all.size()]):
		all.append(ImageTexture.create_from_image(Image.load_from_file("%s/%s_%02d.png" % [from, named, all.size()])))
	return all

func _take(t: TestRunner, place: String, water: Array[Texture2D], wall: Array[Texture2D], later: int) -> void:
	var edge := _city.bridge_world_position()
	var stand := Vector2(edge.x + 232.0, edge.y - 22.0) if place == "bridge" else Vector2(84.0, edge.y - 22.0)
	_her.reset_at(stand, Vector2.RIGHT)
	await _pass(t, 120)
	RunCity.crowd(_city).clear()
	var events := RunCity.events(_city)
	for other: EventInstance in events.instances().duplicate():
		events.retire(other)
	for tree in _city.props():
		tree.visible = false
	await _pass(t, 60)
	var old: Array[CanvasItem] = []
	var laid: Array[Laid] = []
	for region in _city.find_children("*", "SceneryRegion", true, false):
		var new := Laid.new()
		new.water = water
		new.wall = wall
		new.later = later
		for child in region.get_children():
			if child is SceneryWater:
				for cell in (child as SceneryWater).cells:
					new.cells.append(_city.map().lattice().grid().rect_of(Rect2i(cell, Vector2i.ONE)))
			elif child is SeaWallSplash:
				for cell in (child as SeaWallSplash).wall_cells():
					new.walls.append(_city.map().lattice().grid().rect_of(Rect2i(cell, Vector2i.ONE)))
			else:
				continue
			old.append(child)
		new.foot = edge.y + 32.0
		new.visible = false
		region.add_child(new)
		laid.append(new)
	print("SHOT %s: her at %s, %d surfaces of today's, foot of the wall %s, view %s" % [place, stand, old.size(), edge.y + 32.0,
			t.get_viewport().get_canvas_transform().affine_inverse() * t.get_viewport().get_visible_rect()])
	await _pass(t, 5)
	for n in maxi(1, int(OS.get_environment("CLIP"))):
		for new in laid:
			new.show_picture(n)
		for turn: String in ["new", "old"]:
			for new in laid:
				new.visible = turn == "new"
			for one in old:
				one.visible = turn == "old"
			await t.get_tree().physics_frame
			for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):  # it would lie over the picture
				(bubble as CanvasItem).visible = false
				(bubble as CanvasItem).self_modulate.a = 0.0
			await RenderingServer.frame_post_draw
			t.get_viewport().get_texture().get_image().save_png("%s/%s-%s-%04d.png" % [_shots, place, turn, n])
		await t.get_tree().physics_frame
	for new in laid:
		new.queue_free()
	for one in old:
		one.visible = true
	await _pass(t, 5)

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
