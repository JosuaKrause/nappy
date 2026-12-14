extends Node
## Draws one street of the game several ways and takes pictures of them or measures them.
##
##   godot --path . -- --shots DIR --scenes a,b,c        # every way's picture of every scene, and how they differ
##   godot --path . -- --measure FILE --scene avenue --rounds 5 --frames 300
##
## In a browser the page's query gives the same: `?measure=1&scene=avenue&rounds=5&frames=300`; the result
## is posted to `/result` on the server the page came from.
##
## The ways: `sorted` the game's own; `feet` the same with the stroller, each bird and a barrier's post at
## their own feet, and `feet-bands` with birds of nearly one row kept together; `slices` that and a car in two
## halves; `shader`; `depth` in 3D with soft edges and `depth-hard` with none. With `-one` every atlas page is on
## one picture, with `-birds` the birds are on the crowd's page, with `-two` the stroller too, with `-kin` she
## as well.

const WAYS: Array[String] = ["sorted", "feet", "feet-bands", "feet-birds", "feet-two", "feet-kin",
	"slices", "slices-two", "shader", "shader-two", "shader-kin", "depth", "depth-hard", "sorted-kin", "sorted-one", "feet-one", "shader-one", "depth-one"]
const WARM := 60

var _options := {}

func _ready() -> void:
	_options = _asked()
	if _options.has("shots"):
		await _take_shots()
	elif _options.has("measure"):
		await _measure()
	else:
		print("nothing asked for: see street.gd")
	if not OS.has_feature("web"):
		get_tree().quit()

func _asked() -> Dictionary:
	var asked := {}
	if OS.has_feature("web"):
		var query: String = JavaScriptBridge.eval("location.search.slice(1)")
		for pair in query.split("&", false):
			asked[pair.get_slice("=", 0)] = pair.get_slice("=", 1)
		return asked
	var words := OS.get_cmdline_user_args()
	for i in range(0, words.size() - 1, 2):
		asked[words[i].trim_prefix("--")] = words[i + 1]
	return asked

static func way_called(name: String) -> Way:
	var way := name if _layout(name) == "" else name.trim_suffix("-" + _layout(name))
	match way:
		"shader":
			return WayShader.new()
		"depth":
			return WayDepth.new()
		"depth-hard":
			var hard := WayDepth.new()
			hard.soft_edges = false
			return hard
	var sorted := WaySorted.new()
	sorted.own_feet = way != "sorted"
	sorted.halves = way == "slices"
	if way == "feet-bands":
		sorted.band = BAND
	return sorted

## How many rows apart the feet of two birds are that `feet-bands` keeps together.
const BAND := 12.0

static func _layout(name: String) -> String:
	for layout: String in ["one", "birds", "two", "kin"]:
		if name.ends_with("-" + layout):
			return layout
	return ""

func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame

func _picture_of(name: String, scene: String) -> Image:
	var street := SceneData.new(scene, _layout(name))
	var way := way_called(name)
	add_child(way)
	way.build(street)
	street.go_to(float(str(_options.get("at", "0"))))
	way.follow()
	await _frames(4)
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	var shown := Vector2i(street.view.size * 2.0).min(image.get_size())
	way.free()
	await _frames(2)
	return image.get_region(Rect2i(Vector2i.ZERO, shown))

func _take_shots() -> void:
	var folder := str(_options["shots"])
	var lines: Array[String] = []
	for scene in str(_options["scenes"]).split(","):
		var first: Image = null
		for name in WAYS:
			var image: Image = await _picture_of(name, scene)
			if not OS.has_feature("web"):
				image.save_png(folder.path_join("%s.%s.png" % [scene, name]))
			if first == null:
				first = image
				continue
			lines.append("DIFFERS %s %s: %s" % [scene, name, _difference(first, image)])
			print(lines[-1])
	if OS.has_feature("web"):
		_post("\n".join(lines))

## How many pixels of the screen differ from the game's way: at all by more than one step, and by so
## much that another thing is shown there.
func _difference(one: Image, other: Image) -> String:
	var little := 0
	var much := 0
	for y in one.get_height():
		for x in one.get_width():
			var a := one.get_pixel(x, y)
			var b := other.get_pixel(x, y)
			var most := maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b))) * 255.0
			if most > 1.5:
				little += 1
			if most > 24.0:
				much += 1
	return "%d of %d pixels by more than a step, %d by more than 24" % [little,
			one.get_width() * one.get_height(), much]

func _post(text: String) -> void:
	JavaScriptBridge.eval("fetch('/result',{method:'POST',body:%s})" % JSON.stringify(text))

func _middle(values: Array[float]) -> float:
	var ordered := values.duplicate()
	ordered.sort()
	return ordered[ordered.size() / 2]

func _measure() -> void:
	var scene := str(_options.get("scene", "avenue"))
	var count := int(str(_options.get("frames", "300")))
	var rounds := int(str(_options.get("rounds", "5")))
	var names: Array[String] = []
	names.assign(Array(str(_options.get("ways", ",".join(WAYS))).split(",")))
	var root := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(root, true)
	var rows: Array[Dictionary] = []
	for round_of in rounds:
		for turn in names.size():
			# Each round begins with the next way, so that none always follows the same one.
			var name := names[(turn + round_of) % names.size()]
			var before := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)
			var video_before := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
			var street := SceneData.new(scene, _layout(name))
			var way := way_called(name)
			add_child(way)
			way.build(street)
			for extra in way.extra_viewports():
				RenderingServer.viewport_set_measure_render_time(extra, true)
			await _frames(WARM)
			var following: Array[float] = []
			var rendering: Array[float] = []
			var frame: Array[float] = []
			var draws: Array[float] = []
			var last := Time.get_ticks_usec()
			for i in count:
				var started := Time.get_ticks_usec()
				street.go_to(i / 60.0)
				var moved := Time.get_ticks_usec()
				way.follow()
				following.append((Time.get_ticks_usec() - moved) / 1000.0)
				await get_tree().process_frame
				var cpu := RenderingServer.get_frame_setup_time_cpu() \
						+ RenderingServer.viewport_get_measured_render_time_cpu(root)
				for extra in way.extra_viewports():
					cpu += RenderingServer.viewport_get_measured_render_time_cpu(extra)
				rendering.append(cpu)
				draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
				frame.append((Time.get_ticks_usec() - last) / 1000.0 - (moved - started) / 1000.0)
				last = Time.get_ticks_usec()
			rows.append({"way": name, "round": round_of,
				"draws": _middle(draws), "draws_least": draws.min(), "draws_most": draws.max(),
				"primitives": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
				"follow_ms": _middle(following), "render_cpu_ms": _middle(rendering), "frame_ms": _middle(frame),
				"texture_mb": (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)
						- before) / 1048576.0,
				"video_mb": (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
						- video_before) / 1048576.0,
				"things": street.things.size()})
			print("MEASURED ", JSON.stringify(rows[-1]))
			way.free()
			street = null
			await _frames(5)
	var out := JSON.stringify({"device": RenderingServer.get_video_adapter_name(), "scene": scene, "rows": rows})
	if OS.has_feature("web"):
		_post(out)
		return
	var file := FileAccess.open(str(_options["measure"]), FileAccess.WRITE)
	file.store_string(out)
	file.close()
