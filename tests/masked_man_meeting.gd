extends RefCounted
## One meeting with the escape's masked man on his stairs, for `test_interior_masked_man.gd`: her step
## onto the first floor's door to them, the door's fade, and her way down from the doorway in their
## middle to the lobby's door.

const InteriorRig := preload("res://tests/interior_rig.gd")
const BuildingEvents := preload("res://tests/building_events.gd")

var _rig: InteriorRig

func _init(rig: InteriorRig) -> void:
	_rig = rig

## The lines onto the flight down, local to the grammar: the row of the landing she turns at, what she
## holds from there, and what to call it.
const LINES := [
	[9, ["move_left", "move_down"], "down-left from row 9 (the row above the flight's head tread, the quickest way)"],
	[10, ["move_left"], "plain left from row 10 (level with the flight's head tread)"],
	[10, ["move_left", "move_down"], "down-left from row 10"],
	[11, ["move_left"], "plain left from row 11 (the landing's lowest row)"],
	[11, ["move_left", "move_up"], "up-left from row 11 (the slowest way)"],
]

## One meeting: her real body steps onto the hallway's door, stands on it for the fade to black
## (`InteriorScene.FADE_SECONDS`) and is put down in the doorway on the stairs, from where she stands for
## `stands` seconds, walks for `walks` and then runs, down the landing to `line`'s row and on with its
## keys, up the lobby's landing where she comes onto it, until she is on the lobby's door or caught.
## Answers the outcome ("through", "caught" or "neither") and how near he came. With `badge` it ends as
## she comes out, and answers what the screen-edge badge did (`_watch_the_badge()`).
func meet(t: TestRunner, line: Array, stands: float, walks: float, badge := false) -> Dictionary:
	# The game's own 30Hz ticks, taken eight times as often as the engine would (`pass_ticks_faster()`),
	# a tick's step the same.
	const MAX_TICKS := 300
	const WALK_PACE := 8
	var step := 1.0 / Engine.physics_ticks_per_second
	var scene := InteriorScene.new()
	t.add_child(scene)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var events := BuildingEvents.events_in(t, scene, rng, _rig.fresh_run())
	var map := scene.map()
	var origin: Vector2i = map.waypoint("stairwell_right") - InteriorMap.STAIRWELL_TOP_LANDING_LOCAL
	var way_in := map.door("hallway_first:right")
	var bottom: Vector2i = map.door("stairwell_right:landing_lobby").tile
	var packed: PackedScene = load("res://scenes/player/stroller.tscn")
	var player: Stroller = packed.instantiate()
	player.use_carrying_rig()
	player.set_map(map)
	scene.add_entity(player)
	events.use_player(player)
	_hold_keys([], false)
	player.reset_at(map.tile_to_world(way_in.tile + Vector2i.LEFT))
	var met := {"outcome": "neither", "closest": INF, "badge_down": 0, "unseen_ticks": 0,
			"badge_side": 0.0, "seen_as_she_comes_out": false}
	# **The badge as the game raises it**: a real `DangerEdge` reading these events and her, and her real
	# camera made current, so the view it asks is the one the building is drawn from.
	var edge: DangerEdge = null
	var atlas: AtlasLibrary = null
	if badge:
		var camera := player.get_node("Camera2D") as Camera2D
		camera.make_current()
		camera.reset_smoothing()
		atlas = AtlasLibrary.new()
		atlas.acquire(&"events")
		edge = DangerEdge.new()
		edge.use_atlas(atlas)
		edge.size = Vector2(1280.0, 720.0)
		t.add_child(edge)
		edge.setup(events, player)
	await PhysicsTicks.pass_ticks(t, 1)
	player.reset_at(map.tile_to_world(way_in.tile))
	var in_the_fade := func(ticks: int) -> bool:
		# The edge draws on a frame, so the tick he comes on is seen on the next.
		if edge and ticks > 1:
			_watch_the_badge(edge, events, met)
		return false
	await PhysicsTicks.pass_ticks(t, ceili(InteriorScene.FADE_SECONDS / step), in_the_fade)
	player.reset_at(map.tile_to_world(map.door(way_in.target_door).tile), Vector2.UP)
	var state := {"turned": false}
	var hold := func(at: float) -> void:
		var here := player.global_position
		var tile := map.world_to_tile(here)
		var local := tile - origin
		if not state["turned"] and local.y >= int(line[0]) and here.y >= map.tile_to_world(tile).y:
			state["turned"] = true
		var keys: Array = ["move_down"]
		if at < stands:
			keys = []
		elif state["turned"]:
			keys = ["move_up"] if local.x <= 1 else line[1]
		_hold_keys(keys, at >= stands + walks)
	# After each tick her step and the building's manager, which steps him and checks the catch, have run,
	# in the tree's order.
	var after_the_tick := func(ticks: int) -> bool:
		var man := BuildingEvents.live(events, "masked_pursuer")
		if man != null:
			met["closest"] = minf(met["closest"], man.global_position.distance_to(player.global_position))
			if man.is_lethal_at(player.global_position):
				met["outcome"] = "caught"
				return true
		if map.world_to_tile(player.global_position) == bottom:
			met["outcome"] = "through"
			return true
		hold.call(ticks * step)
		return false
	hold.call(0.0)
	if edge:
		await PhysicsTicks.pass_ticks(t, 1)
		var man := BuildingEvents.live(events, "masked_pursuer")
		met["seen_as_she_comes_out"] = man != null and _in_sight(events, man)
	else:
		await PhysicsTicks.pass_ticks_faster(t, MAX_TICKS, WALK_PACE, after_the_tick)
	_hold_keys([], false)
	if edge:
		edge.free()
		atlas.release(&"events")
	player.free()
	events.free()
	scene.free()
	return met

## Whether she can see any of `man`: the point he stands at, or any of what he draws, asked of the
## events' view (`EventManager.sees()`, the view the edge reads, and `VisibleView.sees_any()` on the drawn box
## `EventInstance.drawn_box()`).
func _in_sight(events: EventManager, man: EventInstance) -> bool:
	if events.sees(man.global_position):
		return true
	var box := man.drawn_box()
	return box.has_area() and events.visible_view().sees_any(Rect2(man.global_position + box.position, box.size))

## One tick of the edge watching him while she stands on the hallway's door: counted into `met` where he
## is in the world and out of her sight, whether his badge is up, and which side of the screen's middle it
## stands on (px, right positive).
func _watch_the_badge(edge: DangerEdge, events: EventManager, met: Dictionary) -> void:
	var man := BuildingEvents.live(events, "masked_pursuer")
	if man == null or _in_sight(events, man):
		return
	met["unseen_ticks"] = int(met["unseen_ticks"]) + 1
	var up := false
	for b: EdgeBadges.Badge in edge.badges().announcing():
		if b.logged_name() == "masked_pursuer":
			up = true
			met["badge_side"] = signf(man.global_position.x - edge.get_viewport().get_camera_2d().global_position.x)
	if not up:
		met["badge_down"] = int(met["badge_down"]) + 1

func _hold_keys(actions: Array, running: bool) -> void:
	for a: String in ["move_left", "move_right", "move_up", "move_down", "run"]:
		Input.action_release(a)
	for a: String in actions:
		Input.action_press(a)
	if running:
		Input.action_press("run")
