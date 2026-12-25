extends RefCounted
## Evidence probe for golden-pelican, the parked vehicles at real size: how each vehicle's picture reads at the size of a
## badge and of a thought. The real game booted on a day with her in the middle of its picture, the badge of every
## vehicle round the screen's edge, drawn by the game's own edge (`DangerEdge`), and the clouds of the two vehicles that
## raise a thought (`ThoughtSpec.raises()`) over the street, laid by the game's own bubble (`ThoughtBubble`).
##
## **No vehicle that parks has a badge in play**, since only a thing warned of before it exists has one: the edge is
## handed them here so that the picture that stands for each can be judged at that size.
##
## Not a suite: it draws rather than asserts, and runs on any revision that has the parked vehicles' rows.
##
##     OUT=<picture.png> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/golden_pelican_vehicle_marks_sheet.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
const BADGES: Array[String] = ["delivery_van", "ice_cream_van", "repair_van", "moving_van", "night_raid",
		"reversing_lorry", "burnt_out_car"]
## Where each cloud stands from her, in px of the world, with the row it is about and the way across the street its arrow
## points; none is the sound lines.
const CLOUDS: Dictionary[Vector2, Array] = {
	Vector2(-120.0, 10.0): ["ice_cream_van", Vector2i.RIGHT],
	Vector2(-40.0, 10.0): ["ice_cream_van", Vector2i.UP],
	Vector2(40.0, 10.0): ["ice_cream_van", Vector2i.ZERO],
	Vector2(120.0, 10.0): ["night_raid", Vector2i.ZERO],
}

## The game's edge, handed the rows it draws a badge for.
class _Edge extends DangerEdge:
	var rows: Array[EventDef] = []

	## Overrides DangerEdge._draw.
	func _draw() -> void:
		var to_screen := get_viewport().get_canvas_transform()
		var middle := to_screen.affine_inverse() * (size * 0.5)
		for i in rows.size():
			var way := Vector2.from_angle(TAU * float(i) / rows.size() - PI * 0.5)
			_draw_arrow(rows[i], middle + way * 900.0, 900.0, to_screen)

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://golden_pelican_vehicle_marks_sheet.json",
			["--seed", str(SEED), "--day", "2", "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	var her: Stroller = Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	her.set_physics_process(false)
	RunCity.crowd(Boot.city(booted.main)).clear()
	# A library of its own, so that every page is there whatever the day holds.
	var atlas := AtlasLibrary.new()
	for page: StringName in [&"ui", &"events", &"men", &"dogs", &"vehicle_delivery_and_moving", &"vehicle_ice_cream_truck",
			&"vehicle_repair_van", &"vehicle_riot_van", &"vehicle_backing_truck", &"vehicle_burnt_out_cars"]:
		atlas.acquire(page)
	var above := CanvasLayer.new()
	booted.main.add_child(above)
	var edge := _Edge.new()
	edge.use_atlas(atlas)
	for id in BADGES:
		edge.rows.append(Shipped.rows().by_id(id))
	above.add_child(edge)
	edge.set_process(false)
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for at in CLOUDS:
		var bubble := ThoughtBubble.new()
		bubble.use_atlas(atlas)
		bubble.position = at
		her.add_child(bubble)
		var look := Shipped.rows().by_id(String(CLOUDS[at][0])).picture()
		var across: Vector2i = CLOUDS[at][1]
		bubble.put_up(HintPictures.new(atlas).of(HintKind.Kind.WALK_WIDE, EventPictures.thought_picture_of(look)),
				HintSigns.new().of(HintKind.Kind.WALK_WIDE,
						ThoughtWay.none() if across == Vector2i.ZERO else ThoughtWay.walk(across)))
	for tick in 90:
		await t.get_tree().physics_frame
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	print("SHEET saved")
	booted.free_all()
	seat.end()
	t.check(true, "ran")
