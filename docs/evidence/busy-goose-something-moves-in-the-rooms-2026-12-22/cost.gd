## Measures what a window that moves takes of a frame, in an empty project of its own and not in the game: so many nodes that
## each draw one part of a picture and take the next part eight times a second, against the same frame without them. One window
## alone is too little to be seen in a frame's time, so there are many, and the time is divided.
##
##     mkdir /tmp/cost && touch /tmp/cost/project.godot && cp cost.gd /tmp/cost/
##     godot --path /tmp/cost --script res://cost.gd --resolution 1280x720 --disable-vsync
extends SceneTree

const WINDOWS := 4000
const PART := Vector2(24.0, 28.0)
const PICTURES := 24
const TICK := 0.125
const FRAMES := 400


class Moving extends Node2D:
	var picture: Texture2D
	var clock := 0.0
	var part := 0

	func _process(delta: float) -> void:
		clock += delta
		if clock >= TICK:
			clock -= TICK
			part = (part + 1) % PICTURES
			queue_redraw()

	func _draw() -> void:
		draw_texture_rect_region(picture, Rect2(Vector2.ZERO, PART), Rect2(Vector2(PART.x * part, 0.0), PART))


func _initialize() -> void:
	_measure()


func _measure() -> void:
	var image := Image.create(int(PART.x) * PICTURES, int(PART.y), false, Image.FORMAT_RGBA8)
	image.fill(Color(0.6, 0.5, 0.4))
	var picture := ImageTexture.create_from_image(image)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var results: Array[PackedFloat64Array] = []
	for turn: int in 6:  # without and with them, three times each, since other work on the machine comes and goes
		var holder := Node2D.new()
		root.add_child(holder)
		if turn % 2 == 1:
			for n: int in WINDOWS:
				var moving := Moving.new()
				moving.picture = picture
				moving.clock = TICK * float(n % 64) / 64.0
				moving.position = Vector2(float(n % 50) * 25.0, float(n / 50 % 24) * 29.0)
				holder.add_child(moving)
		for n: int in 60:
			await process_frame
		var took := PackedFloat64Array([0.0, 0.0, 0.0])
		for n: int in FRAMES:
			var from := Time.get_ticks_usec()
			await process_frame
			took[0] += float(Time.get_ticks_usec() - from) / FRAMES
			took[1] += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()) * 1000.0 / FRAMES
			took[2] += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()) * 1000.0 / FRAMES
		results.append(took)
		print("%d windows: a frame %.0f us, of it drawing on the processor %.0f us and on the graphics card %.0f us" % [WINDOWS * (turn % 2), took[0], took[1], took[2]])
		holder.free()
	for turn: int in 3:
		var more: Array[float] = []
		for k: int in 3:
			more.append((results[2 * turn + 1][k] - results[2 * turn][k]) / WINDOWS)
		print("one window: a frame %.2f us more, drawing %.2f and %.2f us" % more)
	quit()
