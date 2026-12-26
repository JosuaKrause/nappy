extends Node
## Holds her heading south, south-south-east and south-east and says which picture of the movie shows each and where she is
## on the screen. Nothing but her and the stroller is drawn, on a plain ground, so the cue and the mark are read alone. An
## autoload as `steer.gd` is; `-- --marked` puts the warning mark up.

const HOLD := 0.7
const STARTS_AFTER := 0.5

var _gone := 0.0
var _said := -1

func _ready() -> void:
	process_physics_priority = -100

func _physics_process(delta: float) -> void:
	var rig := get_tree().get_first_node_in_group("player") as Stroller
	if rig == null:
		return
	_gone += delta
	var at := _gone - STARTS_AFTER
	var step := int(floor(at / HOLD))
	if step >= 3:
		get_tree().quit()
		return
	_hide_all_but(rig)
	if "--marked" in OS.get_cmdline_user_args():
		rig.warn(Stroller.Alert.SOON, 1.0, &"look")
	# The mark is at the start of its flash and the zzz of its breath, in every frame the same.
	rig.set("_alert_phase", 0.0)
	var baby: Node = rig.get_node("Baby")
	baby.set("_state", GameEnums.BabyState.ASLEEP)
	var degrees := 90.0 - 22.5 * maxi(step, 0)
	for key: StringName in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		Input.action_release(key)
	var way := Vector2.from_angle(deg_to_rad(degrees))
	Input.action_press(&"move_down", way.y)
	if way.x > 0.01:
		Input.action_press(&"move_right", way.x)
	if step > _said and at - step * HOLD > HOLD * 0.7:
		_said = step
		var view: int = rig.pose(1.0).view
		var origin: Vector2 = rig.get_global_transform_with_canvas().origin
		print("shot %d %d view %d origin %d %d cue %.1f" % [step, Engine.get_process_frames(), view, roundi(origin.x),
				roundi(origin.y), rig.pram_draw_offset().x + rig.baby_cue_aside()])

func _hide_all_but(rig: Node) -> void:
	RenderingServer.set_default_clear_color(Color(0.6, 0.53, 0.43))
	# Her thought would stand where the cue does; shrunk, since it shows itself again.
	for child: Node in rig.get_children():
		if child is ThoughtBubble:
			(child as ThoughtBubble).scale = Vector2.ZERO
	var node := rig
	while node.get_parent() != null:
		for sibling: Node in node.get_parent().get_children():
			if sibling == node or sibling == self:
				continue
			if sibling is CanvasItem:
				(sibling as CanvasItem).visible = false
			elif sibling is CanvasLayer:
				(sibling as CanvasLayer).visible = false
		node = node.get_parent()
