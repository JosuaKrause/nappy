extends RefCounted
## Evidence probe for the harbor's water (`HarborWater`): the real game booted, her put down on the promenade at the places below, the
## crowd, the day's events and the street trees taken off, and the running game taken every third tick of 60 a second, so that a clip of
## the pictures at 50 ms each runs at the game's own pace. She walks east. Not a suite: it draws rather than asserts.
##
##     SHOTS=<folder> ONLY=bridge|corner|dusk CLIP=96 godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/harbor_water_shots.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")

func run(t: TestRunner) -> void:
	var place := OS.get_environment("ONLY")
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(4242))
	var arguments := ["--seed", "4242", "--day", "1", "--player-view", "--no-focus-pause", "--invincible"]
	if place == "dusk":
		arguments.append_array(["--time-of-day", "0.9"])
	var booted: Boot.Booted = await seat.boot(t, "user://harbor_water.json", arguments)
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	var city := Boot.city(booted.main)
	var her := Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	var edge := city.bridge_world_position()
	her.reset_at(Vector2(84.0 if place == "corner" else edge.x + 232.0, edge.y - float(OS.get_environment("OFF") if OS.has_environment("OFF") else "22")), Vector2.RIGHT)
	her.set_physics_process(false)
	await _pass(t, 60)
	RunCity.crowd(city).clear()
	var events := RunCity.events(city)
	for other: EventInstance in events.instances().duplicate():
		events.retire(other)
	for tree in city.props():
		tree.visible = false
	await _pass(t, int(OS.get_environment("BEFORE")) if OS.has_environment("BEFORE") else 300)
	for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
		(bubble as CanvasItem).self_modulate.a = 0.0
	print("SHOT %s her at %s" % [place, her.global_position])
	for n in maxi(1, int(OS.get_environment("CLIP"))):
		await _pass(t, 3)
		await RenderingServer.frame_post_draw
		t.get_viewport().get_texture().get_image().save_png("%s/%s-%04d.png" % [OS.get_environment("SHOTS"), place, n])
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
