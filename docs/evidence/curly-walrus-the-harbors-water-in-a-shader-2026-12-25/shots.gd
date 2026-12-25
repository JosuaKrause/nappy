extends RefCounted
## Evidence probe for the harbor's live water: the real game booted on a day, the crowd, the day's events and the drawn street trees taken
## off, and at the sea wall every water surface and every splash laid over with the live water (`live_water.gd`). Each picture of the clip is
## taken in three neighbouring ticks, with the live water (`<place>-live-<number>.png`), with the prerendered first round of `harbor.py`
## (`<place>-pre-<number>.png`) and with today's (`<place>-old-<number>.png`), so the three show the same place in the same seconds.
##
## Not a suite: it draws rather than asserts. It runs from `tests/probes/`, where it is copied to and not kept. `LIVE` is this folder,
## `SHOTS` the folder the captures go to, `PICTURES` the one with the prerendered pictures. `ONLY` names one place, `CLIP` how many
## pictures of 50 ms to take, `BEFORE` how many the live water has run before the first (400).
##
##     LIVE=res://<this folder> SHOTS=<folder> PICTURES=<folder> CLIP=96 godot --path . --resolution 1280x720 --fixed-fps 60 \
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


## The live water over one region: its water cells and the foot of its wall, from the live water's pictures as they lie in the world.
class Live extends Node2D:
	const UP := 28.0
	const DEEP := 136.0
	var picture: Texture2D
	var stone: Texture2D
	var cells: Array[Rect2] = []
	var walls: Array[Rect2] = []
	var foot := 0.0

	func _init() -> void:
		var laid := CanvasItemMaterial.new()
		laid.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
		material = laid
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

	func _draw() -> void:
		for cell in walls:
			_lay(stone, Rect2(cell.position.x, foot - UP, cell.size.x, UP))
			_lay(picture, Rect2(cell.position.x, foot - UP, cell.size.x, UP))
		for cell in cells:
			var deep := minf(cell.end.y, foot + DEEP)
			if cell.position.y < deep:
				_lay(picture, Rect2(cell.position.x, cell.position.y, cell.size.x, deep - cell.position.y))

	func _lay(from: Texture2D, part: Rect2) -> void:
		var around := from.get_size().x
		draw_texture_rect_region(from, part, Rect2(fposmod(part.position.x, around), part.position.y - foot + UP, part.size.x, part.size.y),
				Color.WHITE, false, false)


var _live: Node
var _clock := 0.0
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
	var live_script: GDScript = load(OS.get_environment("LIVE") + "/live_water.gd")
	_live = live_script.new(OS.get_environment("LIVE"))
	booted.main.add_child(_live)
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
	await _pass(t, 5)
	await _pass(t, 115)
	RunCity.crowd(_city).clear()
	var events := RunCity.events(_city)
	for other: EventInstance in events.instances().duplicate():
		events.retire(other)
	for tree in _city.props():
		tree.visible = false
	await _pass(t, 60)
	var old: Array[CanvasItem] = []
	var laid: Array[Laid] = []
	var lives: Array[Live] = []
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
		var live := Live.new()
		live.picture = (_live.call("view", "picture") as SubViewport).get_texture()
		live.stone = (_live.call("view", "stone") as SubViewport).get_texture()
		live.cells = new.cells
		live.walls = new.walls
		live.foot = new.foot
		live.visible = false
		region.add_child(live)
		lives.append(live)
	print("SHOT %s: her at %s, %d surfaces of today's, foot of the wall %s, view %s" % [place, stand, old.size(), edge.y + 32.0,
			t.get_viewport().get_canvas_transform().affine_inverse() * t.get_viewport().get_visible_rect()])
	for n in int(OS.get_environment("BEFORE")) if OS.has_environment("BEFORE") else 400:  # 20 s, in which the stone gets as wet as it stays
		_step()
		await t.get_tree().physics_frame
	for n in maxi(1, int(OS.get_environment("CLIP"))):
		_step()
		for new in laid:
			new.show_picture(n)
		for turn: String in ["live", "pre", "old"]:
			for new in laid:
				new.visible = turn == "pre"
			for live in lives:
				live.visible = turn == "live"
			for one in old:
				one.visible = turn == "old"
			await t.get_tree().physics_frame
			for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):  # it would lie over the picture
				(bubble as CanvasItem).visible = false
				(bubble as CanvasItem).self_modulate.a = 0.0
			await RenderingServer.frame_post_draw
			t.get_viewport().get_texture().get_image().save_png("%s/%s-%s-%04d.png" % [_shots, place, turn, n])
	for live in lives:
		live.queue_free()
	for new in laid:
		new.queue_free()
	for one in old:
		one.visible = true
	await _pass(t, 5)

## The live water 50 ms later.
func _step() -> void:
	_clock += 0.05
	_live.call("draw_at", _clock)

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
