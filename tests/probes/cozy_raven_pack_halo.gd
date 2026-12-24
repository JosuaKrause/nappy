extends Node2D
## Evidence rig for cozy-raven, the halo round the schoolchildren's pack: what the rim costs a frame,
## and a picture of the pack with it at the play zoom. One real pack (`EventInstance`, the game's own
## drawer and atlas) walks down a sidewalk toward the viewer, stands, and is given the rim a pass earns
## it. Since the pack stands still, nothing of it is drawn again, and everything that changes between the
## rim shown and the rim hidden is the rim's.
##
## It prints the time the rim's `_draw()` takes to record, and, in a window, the viewport's measured
## render time and draw calls with the rim shown and hidden, taken in turn in blocks so that a drift of
## the machine's load falls on both. A headless run records the drawing and renders nothing, so it
## prints the recording time alone and saves no picture.
##
## Not a suite: it runs as a scene.
##
##     PACK_HALO_OUT=<folder> "$GODOT" --path . --resolution 1280x720 --disable-vsync \
##         res://tests/probes/cozy_raven_pack_halo.tscn -- --no-save

## How many points the rim is drawn for: about what a pass of the pack costs her awake (`docs/COSTS.md`).
const POINTS := 14.0
const BLOCKS := 10
const FRAMES_A_BLOCK := 60
## The part of the screen the picture is cut to, in screen px, about the pack.
const CUT := Rect2i(540, 180, 200, 280)

var _out := OS.get_environment("PACK_HALO_OUT")
var _atlas := AtlasLibrary.new()
var _draw_usec: Array[float] = []

func _ready() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	_go.call_deferred()

func _go() -> void:
	_atlas.acquire(&"events")
	_atlas.acquire(&"ground")
	var camera := Camera2D.new()
	camera.zoom = Vector2(2, 2)
	camera.position = Vector2(0.0, -30.0)
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(camera)
	camera.make_current()
	_lay_the_sidewalk()
	var instance := _stand_the_pack()
	instance.source().rim().set_strength(ExcitementHalo._magnitude_for(POINTS),
			ExcitementHalo._colour_for(POINTS))
	await get_tree().create_timer(EntityHalo.FADE_IN_SECONDS + 0.5).timeout
	var rim := instance.rim()
	rim.draw.disconnect(Callable(rim, "_on_draw"))
	rim.draw.connect(func() -> void:
		var from := Time.get_ticks_usec()
		rim._on_draw()
		_draw_usec.append(float(Time.get_ticks_usec() - from)))
	var viewport := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	var cpu: Array[Array] = [[], []]
	var gpu: Array[Array] = [[], []]
	var calls: Array[Array] = [[], []]
	for block in BLOCKS * 2:
		var hidden := block % 2
		rim.visible = hidden == 0
		# The render times read are those of a few frames before.
		for i in 5:
			await get_tree().process_frame
		for i in FRAMES_A_BLOCK:
			await get_tree().process_frame
			cpu[hidden].append(RenderingServer.viewport_get_measured_render_time_cpu(viewport))
			gpu[hidden].append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
			calls[hidden].append(float(RenderingServer.get_rendering_info(
					RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
	print("[halo] the rim's _draw(): median %.0f us over %d frames"
			% [_median(_draw_usec), _draw_usec.size()])
	if DisplayServer.get_name() != "headless":
		for hidden in 2:
			print("[halo] rim %s: render cpu median %.3f ms, gpu median %.3f ms, draw calls median %.0f"
					% ["shown" if hidden == 0 else "hidden", _median(cpu[hidden]),
					_median(gpu[hidden]), _median(calls[hidden])])
		rim.visible = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if _out != "":
			DirAccess.make_dir_recursive_absolute(_out)
			get_viewport().get_texture().get_image().get_region(CUT).save_png(
					_out.path_join("pack.png"))
	instance.free()
	get_tree().quit()

## A pack walked 400px down its sidewalk and left standing there, its leader at the origin.
func _stand_the_pack() -> EventInstance:
	var def := Shipped.rows().by_id("schoolchildren")
	var from := Vector2(0.0, -400.0)
	var where := WhereSheIs.nowhere()
	var instance := EventInstance.new()
	instance.setup(def, from, PackedVector2Array([from, Vector2(0.0, 4000.0)]), Vector2.DOWN,
			EventSurroundings.new().reading(Shipped.rows()).hearing(where).on(WorldMap.open_ground())
			.drawn_from(_atlas).drawing_through(EventDrawer.new(_atlas)))
	instance.arrive_from_its_warning()
	instance.restore(EventSave.new(EventSpawner.age_when_warned(def), 0.0))
	add_child(instance)
	instance.set_process(false)
	instance.set_physics_process(false)
	where.tell(Vector2(0.0, 3000.0))
	for i in 200:
		instance.step(1.0 / 60.0)
	instance.queue_redraw()
	return instance

func _lay_the_sidewalk() -> void:
	var page := _atlas.page_image(&"ground")
	var picture := page.get_region(
			AtlasTable.baked().region_rect(StringName(GroundKit.FOLDER + "sidewalk")))
	var tile := Sprite2D.new()
	tile.texture = ImageTexture.create_from_image(picture)
	tile.centered = false
	tile.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	tile.region_enabled = true
	tile.region_rect = Rect2(Vector2.ZERO, Vector2(720.0, 440.0))
	tile.position = Vector2(-360.0, -250.0)
	tile.z_index = -10
	add_child(tile)

static func _median(values: Array) -> float:
	if values.is_empty():
		return 0.0
	var sorted := values.duplicate()
	sorted.sort()
	var middle: float = sorted[sorted.size() / 2]
	return middle
