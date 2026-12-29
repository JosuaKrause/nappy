extends RefCounted
## **Hears what the old debug view, frame graph and shadows draw**, whole: every point of every line. `listen()` gives the
## scripts of `src/` that draw a source of their own again, in memory alone, in which each drawing call goes to the
## function of its name here. With `manual` on, a call is noted and not handed on, for a `_draw()` the asking script
## calls itself; off, it is handed on and noted on the page of its canvas item. It stands in for the engine's counters
## and clocks where the old code reads them, and for the walls a field is cut at, which it notes.
##
## The way of standing in is `game/recordings/steps/heard/canvas.gd`'s.

const SOURCES := "res://src"
const PLACE := "res://game/recordings/frame-figures/heard.gd"
const NEVER_SHOWN: Array[String] = ["res://src/ui/scratch_canvas.gd"]
const CALLS: Array[String] = ["texture_rect_region", "texture_rect", "texture", "colored_polygon", "polygon", "rect",
		"polyline", "line", "circle", "arc", "string", "set_transform_matrix", "set_transform"]

static var manual := false
## The calls of the `_draw()` the script called itself.
static var calls: Array = []
## The calls of each canvas item's own `_draw()`, by the item's number.
static var pages: Dictionary = {}
static var bases: Dictionary = {}
## The points a wall was asked about and kept the field from: `[from, to]`.
static var walls: Array = []
## The engine's counters as the old code is to read them, by monitor, and its pictures a second.
static var monitors: Dictionary = {}
static var frames_a_second := 0
## The trace's clock, its frame numbers, whether nobody is playing and what it samples.
static var now_usec := 0
static var process_frame := 0
static var drawn_frame := 0
static var stopped := false
static var counters := PackedInt64Array()


static func listen() -> bool:
	var drawing := RegEx.create_from_string("(?<!func )(?<![\\w.])((?:\\w+\\.)*)draw_(%s)\\(" % "|".join(CALLS))
	var ready := true
	for path in _scripts_in(SOURCES):
		if path in NEVER_SHOWN:
			continue
		var source := FileAccess.get_file_as_string(path)
		var heard := "_HEARD_%x" % path.hash()
		var told := ""
		var from := 0
		for found in drawing.search_all(source):
			var canvas := found.get_string(1).trim_suffix(".")
			told += source.substr(from, found.get_start() - from) + "%s.%s(%s, " % [heard, found.get_string(2),
					canvas if canvas != "" else "self"]
			from = found.get_end()
		told += source.substr(from)
		told = told.replace("RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), ",
				"%s.triangles(canvas, " % heard)
		if path.ends_with("dev/debug_layers.gd"):
			told = told.replace("grid.wall_between(", "%s.wall(grid, " % heard)
		if path.ends_with("telemetry/frame_cost.gd"):
			told = told.replace("Engine.get_frames_per_second()", "%s.frames_a_second" % heard)
			told = told.replace("Performance.get_monitor(", "%s.monitor(" % heard)
		if path.ends_with("telemetry/frame_trace.gd"):
			told = _trace_told(told, heard)
		if told == source:
			continue
		var script := load(path) as GDScript
		script.source_code = told + "\nconst %s := preload(\"%s\")\n" % [heard, PLACE]
		if script.reload(true) != OK:
			push_error("frame-figures: %s cannot be heard" % path)
			ready = false
	return ready


## The trace's own sampling with its clock, its stop and what it reads of the world handed in.
static func _trace_told(source: String, heard: String) -> String:
	var told := source.replace("var now := Time.get_ticks_usec()", "var now: int = %s.now_usec" % heard)
	told = told.replace("if get_tree().paused or _in_the_title.call() or not _day.is_running():",
			"if %s.stopped:" % heard)
	var from := told.find("var live := _events.instances()")
	var to := told.find("buffer.append(now,", from)
	var end := told.find("\n\n", to)
	if from < 0 or to < 0 or end < 0:
		push_error("frame-figures: the trace's sampling is not where it was")
		return source
	return told.substr(0, from) + "buffer.append(now, %s.process_frame, %s.drawn_frame, %s.counters)" % [heard,
			heard, heard] + told.substr(end)


static func _scripts_in(folder: String) -> PackedStringArray:
	var found := PackedStringArray()
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		found.append_array(_scripts_in(folder.path_join(inner)))
	return found


static func _note(canvas: CanvasItem, call: Array) -> void:
	if manual:
		calls.append(call)
		return
	var id := canvas.get_instance_id()
	if not pages.has(id):
		pages[id] = []
	var at: Transform2D = canvas.get_global_transform() * (bases.get(id, Transform2D.IDENTITY) as Transform2D)
	var page: Array = pages[id]
	page.append(call + [at])


static func wall(grid: WorldMap, from: Vector2, to: Vector2) -> bool:
	var shut := grid.wall_between(from, to)
	if shut:
		walls.append([from, to])
	return shut


static func monitor(which: int) -> float:
	return monitors.get(which, 0.0)


# ------------------------------------------------------------- the engine's calls by their names ---

static func polyline(canvas: CanvasItem, points: PackedVector2Array, color: Color, width := -1.0,
		smooth := false) -> void:
	if not manual:
		canvas.draw_polyline(points, color, width, smooth)
	_note(canvas, ["line", points.duplicate(), color, width])


static func line(canvas: CanvasItem, from: Vector2, to: Vector2, color: Color, width := -1.0) -> void:
	if not manual:
		canvas.draw_line(from, to, color, width)
	_note(canvas, ["segment", from, to, color, width])


static func rect(canvas: CanvasItem, box: Rect2, color: Color, filled := true, width := -1.0) -> void:
	if not manual:
		canvas.draw_rect(box, color, filled, width)
	_note(canvas, ["rect", box, color, filled])


static func circle(canvas: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	if not manual:
		canvas.draw_circle(at, radius, color)
	_note(canvas, ["circle", at, radius, color])


static func arc(canvas: CanvasItem, at: Vector2, radius: float, from: float, to: float, points: int,
		color: Color, width := -1.0, smooth := false) -> void:
	if not manual:
		canvas.draw_arc(at, radius, from, to, points, color, width, smooth)
	_note(canvas, ["arc", at, radius, from, to, points, color])


static func string(canvas: CanvasItem, font: Font, at: Vector2, text: String,
		alignment := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, size := 16, color := Color.WHITE) -> void:
	if not manual:
		canvas.draw_string(font, at, text, alignment, width, size, color)
	_note(canvas, ["string", at, text, size, color])


static func colored_polygon(canvas: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	if not manual:
		canvas.draw_colored_polygon(points, color)
	_note(canvas, ["polygon", points.duplicate(), color])


static func polygon(canvas: CanvasItem, points: PackedVector2Array, colors: PackedColorArray,
		uvs: PackedVector2Array, picture: Texture2D = null) -> void:
	if not manual:
		canvas.draw_polygon(points, colors, uvs, picture)
	_note(canvas, ["other"])


static func triangles(canvas: CanvasItem, order: PackedInt32Array, points: PackedVector2Array,
		colors: PackedColorArray) -> void:
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), order, points, colors)
	_note(canvas, ["triangles", points.duplicate(), colors[0]])


static func texture(canvas: CanvasItem, picture: Texture2D, at: Vector2, tint := Color.WHITE) -> void:
	if not manual:
		canvas.draw_texture(picture, at, tint)
	_note(canvas, ["picture", Rect2(at, picture.get_size()), tint])


static func texture_rect(canvas: CanvasItem, picture: Texture2D, box: Rect2, tile: bool, tint := Color.WHITE,
		transpose := false) -> void:
	if not manual:
		canvas.draw_texture_rect(picture, box, tile, tint, transpose)
	_note(canvas, ["laid", box, tint])


static func texture_rect_region(canvas: CanvasItem, picture: Texture2D, box: Rect2, part: Rect2,
		tint := Color.WHITE, transpose := false, clip := true) -> void:
	if not manual:
		canvas.draw_texture_rect_region(picture, box, part, tint, transpose, clip)
	_note(canvas, ["part", box, tint])


static func set_transform(canvas: CanvasItem, at: Vector2, turned := 0.0, scale := Vector2.ONE) -> void:
	if not manual:
		canvas.draw_set_transform(at, turned, scale)
	bases[canvas.get_instance_id()] = Transform2D(turned, scale, 0.0, at)


static func set_transform_matrix(canvas: CanvasItem, base: Transform2D) -> void:
	if not manual:
		canvas.draw_set_transform_matrix(base)
	bases[canvas.get_instance_id()] = base
