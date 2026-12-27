extends SceneTree
## Draws the old game's buttons with its `TouchControls` in the states of `buttons.json` at 1280 by 720 px, one PNG each,
## for the new game's to be laid beside. `game/recordings/painter/compare.sh` runs it.

const Ask := preload("res://game/recordings/controls/ask.gd")
const SIZE := Vector2i(1280, 720)


func _initialize() -> void:
	_draw_all.call_deferred()


func _draw_all() -> void:
	var args := OS.get_cmdline_user_args()
	var states: Array = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	Input.emulate_mouse_from_touch = false
	root.content_scale_size = SIZE
	root.size = SIZE
	var rig := Ask.Rig.new()
	var rule: RefCounted = (load("res://src/ground_rule.gd") as GDScript).call(&"shipped")
	rig.travel = rule.call(&"travel")
	rig.add_to_group(&"player")
	root.add_child(rig)
	# She stands in the middle of the screen, seen at twice the ground's size, as the game's camera shows her.
	root.canvas_transform = Transform2D(0.0, Vector2(2.0, 2.0), 0.0, Vector2(SIZE) / 2.0)
	await process_frame
	for number in states.size():
		var state: Dictionary = states[number]
		var layer := CanvasLayer.new()
		root.add_child(layer)
		var controls := (load("res://scenes/ui/touch_controls.tscn") as PackedScene).instantiate() as Control
		controls.call(&"use_touch", true)
		layer.add_child(controls)
		controls.call(&"set_mode", int(state.mode), int(state.side))
		controls.call(&"match_the_pause")
		for finger: Array in state.fingers:
			_touch(int(finger[0]), Vector2(finger[1][0], finger[1][1]), true)
		for frame in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%d.png" % [args[1], number])
		for finger: Array in state.fingers:
			_touch(int(finger[0]), Vector2(finger[1][0], finger[1][1]), false)
		layer.queue_free()
		for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"run"]:
			Input.action_release(action)
		await process_frame
	quit()


func _touch(who: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = who
	event.position = at
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()
