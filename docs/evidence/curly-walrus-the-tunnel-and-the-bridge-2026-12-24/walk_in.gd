extends RefCounted
## Takes a clip of the escape's last steps into the tunnel as the game itself walks her in: its brief is answered, she is put
## before the threshold, and from there nothing leads her but `EscapeWalkIn`. A picture every third tick, 50 ms. With `THOUGHT` she still
## has a thought as the way out is won: the cloud is put up by the probe through the method the game puts it up with.
## Copied to `tests/probes/` for a run; it is no suite, and the README beside it has the command. `SHOTS` is the folder the
## captures go to.

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(4242))
	var args: Array[String] = ["--seed", "4242", "--player-view", "--no-title", "--no-focus-pause", "--invincible",
			"--start-escape", "city"]
	var booted: Boot.Booted = await seat.boot(t, "user://walk_in.json", args)
	var her := Boot.player(booted.main)
	var mouth := Boot.city(booted.main).tunnel_world_position()
	await Boot.press_continue(t, booted.main)
	var thinks := not OS.get_environment("THOUGHT").is_empty()
	var pages := AtlasLibrary.new()
	for group in ThoughtBubble.GROUPS:
		pages.acquire(group)
	her.reset_at(mouth + Vector2(0.0, 50.0), Vector2.UP)
	her.lead(Vector2.UP, Tuning.WALK_SPEED)
	for number in 34:
		if thinks and number == 0:
			var bubble := t.get_tree().root.find_children("*", "ThoughtBubble", true, false)[0] as ThoughtBubble
			for watch: Node in t.get_tree().root.find_children("*", "HintWatch", true, false):
				watch.process_mode = Node.PROCESS_MODE_DISABLED
			bubble.put_up(HintPictures.new(pages).of(HintKind.Kind.CHALK_MARK, ThoughtPicture.new()), HintSign.new())
		for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
			layer.visible = false
		await RenderingServer.frame_post_draw
		t.get_viewport().get_texture().get_image().save_png("%s/in-%02d.png" % [OS.get_environment("SHOTS"), number])
		print("SHOT ", number, " she ", her.global_position.y, " led ", her.is_led(), " paused ", t.get_tree().paused)
		for tick in 3:
			await t.get_tree().physics_frame
	booted.free_all()
	seat.end()
	t.check(true, "ran")
