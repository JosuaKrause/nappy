extends Node2D
## Evidence rig for polite-owl, the guard posted at a roadblock sorted at his own feet: a roadblock
## across a street (its barrier broadside) stood in a y-sorted entity layer, a person (the busker's
## picture) behind each guard's feet and one in front of them, drawn through the real drawer from the
## real atlas. It saves the screen with the guards posted (`posted.png`), then sets the guard on
## her side off from his post and saves the frames of it (`off-1.png` to `off-3.png`).
##
## Not a suite: it needs a window, since a headless run makes no pixels:
##
##     "$GODOT" --path . --resolution 1280x720 --disable-vsync res://tests/probes/polite_owl_posted_guard_rig.tscn -- --no-save
##
## and prints where it saved. It quits on its own.

const AT := Vector2(400.0, 300.0)
const OUT := "user://posted-guard"
const STEP := 1.0 / 60.0

var _where := WhereSheIs.nowhere()
var _atlas := AtlasLibrary.new()

func _ready() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	_go.call_deferred()

func _person(at: Vector2) -> EventInstance:
	var person := EventInstance.new()
	var surroundings := EventSurroundings.new().reading(Shipped.rows()).on(WorldMap.open_ground()) \
			.drawn_from(_atlas)
	person.setup(Shipped.rows().by_id("busker"), at, PackedVector2Array(), Vector2.DOWN, surroundings)
	return person

func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	_atlas.acquire(&"events")
	var ground := ColorRect.new()
	ground.color = Color("#7b6a58")
	ground.position = AT - Vector2(300.0, 200.0)
	ground.size = Vector2(600.0, 400.0)
	add_child(ground)
	var world := Node2D.new()
	world.y_sort_enabled = true
	DrawLayer.draw_on(world, DrawLayer.Layer.ENTITIES)
	add_child(world)
	var row := Shipped.rows().heated(Shipped.rows().by_id("roadblock"), EventDef.HEAT_HUNTS_LEVEL)
	var roadblock := EventInstance.new()
	var surroundings := EventSurroundings.new().reading(Shipped.rows()).on(WorldMap.open_ground()) \
			.drawn_from(_atlas).hearing(_where)
	roadblock.setup(row, AT, PackedVector2Array(), Vector2.RIGHT, surroundings)
	world.add_child(roadblock)
	var south := AT + EventFootprints.guard_post_offset(false, 1)
	var north := AT + EventFootprints.guard_post_offset(false, -1)
	# Behind each guard's feet, to the left of him, and in front of them, to the right.
	for feet: Vector2 in [south, north]:
		world.add_child(_person(feet + Vector2(-9.0, -12.0)))
		world.add_child(_person(feet + Vector2(9.0, 12.0)))
	var camera := Camera2D.new()
	camera.position = AT + Vector2(0.0, 28.0)
	camera.zoom = Vector2(7.0, 7.0)
	add_child(camera)
	camera.make_current()
	await _wait(0.6)
	await _save("posted")
	# Her south of the barrier, close: the guard on her side sets off from his post.
	_where.tell(AT + Vector2(0.0, row.notice_within() - 10.0))
	for shot: int in 3:
		for tick: int in [1, 20, 40][shot]:
			roadblock.step(STEP)
		await _wait(0.05)
		await _save("off-%d" % (shot + 1))
	print("saved to ", ProjectSettings.globalize_path(OUT))
	get_tree().quit()

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout
	await get_tree().process_frame

func _save(name: String) -> void:
	var image := get_viewport().get_texture().get_image()
	image.save_png("%s/%s.png" % [OUT, name])
