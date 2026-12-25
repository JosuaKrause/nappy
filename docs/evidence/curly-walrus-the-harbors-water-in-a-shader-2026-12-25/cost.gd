extends RefCounted
## What the harbor's water costs a frame: nothing, today's (the tile, the risen water and its records, the surfaces and the strips) and the
## live one, drawn on every frame, on every third, and in thirds, a part of it a frame. Not a suite: it prints. It runs from `tests/probes/`, where it is copied to and not
## kept. The screen shows 640 by 360 px of the world, the wall's foot 234 px down, as beside the bridge.
##
## The five take turns, `FRAMES` frames each, `ROUNDS` times. For each it prints the middle and the ninth tenth of all frames, in
## microseconds: the whole frame, and what every picture and the screen took the processor and the card
## (`RenderingServer.viewport_get_measured_render_time_*`), added up.
## With `COPIES` every picture is drawn that many times over in its place, so that what the card pays for the drawing stands out from what a
## picture costs by being one: the difference to a run without, over the copies, is one drawing.
##
##     LIVE=res://<this folder> godot --path . --disable-vsync --resolution 1920x1080 res://tests/tests.tscn -- probes/cost.gd

const FOOT := 7136.0
const LEFT := 4928.0

class Surface extends Node2D:
	var live: Node

	func _init() -> void:
		var laid := CanvasItemMaterial.new()
		laid.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
		material = laid
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

	func _draw() -> void:
		var around := float(int(live.call("around")))
		var picture: SubViewport = live.call("view", "picture")
		var stone: SubViewport = live.call("view", "stone")
		var x := fposmod(LEFT, around)
		draw_texture_rect_region(stone.get_texture(), Rect2(LEFT, FOOT - 28.0, 640, 28), Rect2(x, 0, 640, 28), Color.WHITE, false, false)
		draw_texture_rect_region(picture.get_texture(), Rect2(LEFT, FOOT - 28.0, 640, 156), Rect2(x, 0, 640, 156), Color.WHITE, false, false)

func run(t: TestRunner) -> void:
	var frames := _number("FRAMES", 300)
	var stage := Node2D.new()
	stage.scale = Vector2(2, 2)
	stage.position = -Vector2(LEFT, FOOT - 234.0) * 2.0
	t.add_child(stage)
	var grid := TileGrid.even()
	var tile := SouthWaterTile.new()
	t.add_child(tile)
	var water := SceneryWater.new()
	water.use_tile(tile)
	var cells: Array[Vector2i] = []
	var walls: Array[Vector2i] = []
	for x in 20:
		walls.append(Vector2i(int(LEFT / 32) + x, int(FOOT / 32) - 1))
		for y in 4:
			cells.append(Vector2i(int(LEFT / 32) + x, int(FOOT / 32) + y))
	water.configure(cells, grid)
	var splash := SeaWallSplash.new()
	splash.use_tile(tile)
	splash.draw_through(SceneryDrawer.new())
	splash.configure(walls, grid)
	var today := Node2D.new()
	today.add_child(water)
	today.add_child(splash)
	stage.add_child(today)
	var live_script: GDScript = load(OS.get_environment("LIVE") + "/live_water.gd")
	var live: Node = live_script.new(OS.get_environment("LIVE"))
	t.add_child(live)
	live.call("look_at", LEFT - 16.0, 672.0)
	var surface := Surface.new()
	surface.live = live
	stage.add_child(surface)
	var asked := {"today": [tile], "live": live.call("views"), "third": live.call("views"), "parts": live.call("views"), "none": []}
	for view: Node in tile.find_children("*", "SubViewport", true, false):
		(asked["today"] as Array).append(view)
	for name: String in ["today", "live"]:
		for view: SubViewport in asked[name]:
			for part: Node in view.get_children():
				if part is ColorRect:
					for n in _number("COPIES", 1) - 1:
						view.add_child(part.duplicate())
	var screen := t.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(screen, true)
	for name: String in ["today", "live"]:
		for view: SubViewport in asked[name]:
			RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(), true)
	var clock := 0.0
	var moment := 0.0
	var found := {}
	for turn in _number("ROUNDS", 5):
		for name: String in asked:
			today.visible = name == "today"
			surface.visible = name in ["live", "third", "parts"]
			tile.keep_drawing(name == "today")
			var whole: Array = found.get_or_add(name, [[], [], []])
			var began := Time.get_ticks_usec()
			for frame in frames:
				clock += 1.0 / 60.0
				var draws := name == "today" or name == "live" or (name == "third" and frame % 3 == 0)
				if name == "today":
					tile.set_clock(clock)
				elif name == "parts":
					if frame % 3 == 0:
						moment = clock
					live.call("draw_part", frame % 3, moment)
				elif draws:
					live.call("draw_at", clock)
				await t.get_tree().process_frame
				var now := Time.get_ticks_usec()
				if frame >= 30:  # the first show the turn before
					var cpu := RenderingServer.viewport_get_measured_render_time_cpu(screen)
					var card := RenderingServer.viewport_get_measured_render_time_gpu(screen)
					if draws:
						for view: SubViewport in asked[name]:
							cpu += RenderingServer.viewport_get_measured_render_time_cpu(view.get_viewport_rid())
							card += RenderingServer.viewport_get_measured_render_time_gpu(view.get_viewport_rid())
					(whole[0] as Array).append(float(now - began))
					(whole[1] as Array).append(cpu * 1000.0)
					(whole[2] as Array).append(card * 1000.0)
				began = now
	print("COST at %s, %s" % [t.get_window().size, RenderingServer.get_video_adapter_name()])
	for name: String in asked:
		var says := PackedStringArray()
		for n in 3:
			var all: Array = found[name][n]
			all.sort()
			var sum := 0.0
			for one: float in all:
				sum += one
			says.append("%s mean %.0f middle %.0f ninth tenth %.0f" % [["frame", "processor", "card"][n], sum / all.size(),
					all[all.size() / 2], all[all.size() * 9 / 10]])
		print("COST %-6s %s" % [name, " | ".join(says)])
	for name: String in ["today", "live"]:
		for view: SubViewport in asked[name]:
			print("COST   %s %s %s: card %.0f, processor %.0f at last" % [name, view.name, view.size,
					1000.0 * RenderingServer.viewport_get_measured_render_time_gpu(view.get_viewport_rid()),
					1000.0 * RenderingServer.viewport_get_measured_render_time_cpu(view.get_viewport_rid())])
	stage.free()
	tile.free()
	live.free()
	t.check(true, "ran")

func _number(named: String, otherwise: int) -> int:
	return int(OS.get_environment(named)) if OS.has_environment(named) else otherwise
