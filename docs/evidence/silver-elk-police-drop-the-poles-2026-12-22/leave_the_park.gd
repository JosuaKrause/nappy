extends "res://build/close_frames.gd"
## `close_frames.gd` with somebody leaving the park over the loose tape: she walks to the last gap at tick `CLOSE_LEAVE`
## of the close, `CLOSE_ASIDE` px beside it along the edge, and out of the park at tick `CLOSE_OUT`; the park's own
## people get up `CLOSE_LATE` seconds later than they would, so that the officers are at the gap before they are out.

func _close_the_park() -> void:
	await super()
	var director: ResistanceDirector = get_tree().current_scene.get("_resistance")
	var happenings: ResistanceHappenings = director.get("_happenings")
	var cordon := happenings.cordon
	var her: Node2D = get_tree().get_first_node_in_group("player")
	await get_tree().physics_frame
	for person: ParkCordon.Leaver in cordon.get("_people"):
		person.wait += float(OS.get_environment("CLOSE_LATE"))
	var outward := Vector2(cordon.gap[0].outward)
	var beside := cordon.last_gap + Vector2(outward.y, outward.x).abs() * float(OS.get_environment("CLOSE_ASIDE"))
	var tick := 0
	var is_leaving := false
	while true:
		await get_tree().physics_frame
		tick += 1
		if tick < int(OS.get_environment("CLOSE_LEAVE")):
			continue
		var off := beside + outward * (110.0 if is_leaving else -40.0) - her.global_position
		if off.length() < 12.0 and tick >= int(OS.get_environment("CLOSE_OUT")):
			is_leaving = true
		for way: String in ["left", "right", "up", "down"]:
			Input.action_release("move_" + way)
		if absf(off.x) > 3.0:
			Input.action_press("move_right" if off.x > 0.0 else "move_left")
		if absf(off.y) > 3.0:
			Input.action_press("move_down" if off.y > 0.0 else "move_up")
