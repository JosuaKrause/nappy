extends RefCounted
## One meeting with the escape's masked man on his stairs, for `test_interior_masked_man.gd` and
## `probes/escape_stairwell_guard_trigger.gd`: her step onto the first floor's door to them, through the
## building's own door and its fade, and her way down from the doorway in their middle to the lobby's door.

const InteriorRig := preload("res://tests/interior_rig.gd")
const BuildingEvents := preload("res://tests/building_events.gd")

var _rig: InteriorRig

func _init(rig: InteriorRig) -> void:
	_rig = rig

## What she does on the stairs, from the moment the door's picture is there, which she can set off at the
## earliest (`Stroller.come_out_of_a_door()`).
class Way:
	extends RefCounted
	## What to call it.
	var label := ""
	## The row of the landing she turns at, local to the grammar: she walks straight down to it. With the
	## landing's first (`FIRST_ROW`) she holds her stick from where the door puts her down, with no walk before it.
	var row := 0
	## The stick she holds from there.
	var stick := Vector2.ZERO
	## Seconds she stands where the door put her down first, and seconds she walks before she runs.
	var stands := 0.0
	var walks := 0.0
	## Seconds she holds up and left, onto the flight he comes down, before she turns to her line.
	var wrong_for := 0.0
	## Seconds after she sets off at which she turns back to the door she came out of.
	var back_after := INF
	## The stick to hold from where she stands, in tiles of the grammar, in place of `row` and `stick`: a
	## `func(local: Vector2) -> Vector2`. Invalid for a line that holds one stick.
	var steers := Callable()

	func _init(named: String, turns_at: int, holds: Vector2) -> void:
		label = named
		row = turns_at
		stick = holds

	## The same line, stood for and walked for before she runs.
	func after(standing: float, walking: float) -> Way:
		var way := Way.new(label, row, stick)
		way.steers = steers
		way.stands = standing
		way.walks = walking
		return way

	## The same line after `seconds` up the wrong flight.
	func after_the_wrong_flight(seconds: float) -> Way:
		var way := after(stands, walks)
		way.wrong_for = seconds
		return way

	## The same line, turned back to the door after `seconds` of it.
	func and_back_after(seconds: float) -> Way:
		var way := after(stands, walks)
		way.back_after = seconds
		return way

## The landing's first row below the doorway, local to the grammar.
const FIRST_ROW := 8
const _LEFT := Vector2(-1.0, 0.0)
const _DOWN_LEFT := Vector2(-0.70710678, 0.70710678)
const _UP_LEFT := Vector2(-0.70710678, -0.70710678)

## The lines onto the flight down that a held key or two makes.
static func lines() -> Array[Way]:
	return [
		Way.new("down-left from where the door puts her down", FIRST_ROW, _DOWN_LEFT),
		Way.new("down-left from row 9 (the row above the flight's head tread, the quickest way)", 9, _DOWN_LEFT),
		Way.new("down-left from row 10", 10, _DOWN_LEFT),
		Way.new("plain left from row 10 (level with the flight's head tread)", 10, _LEFT),
		Way.new("plain left from row 11 (the landing's lowest row)", 11, _LEFT),
		Way.new("up-left from row 11 (the slowest way)", 11, _UP_LEFT),
	]

## A stick held `degrees` below straight left.
static func stick_at(degrees: float) -> Vector2:
	return Vector2.LEFT.rotated(-deg_to_rad(degrees))

## The line she holds with a stick `degrees` below straight left from where the door puts her down.
static func held_at(degrees: float) -> Way:
	return Way.new("a stick %.0f degrees below left" % degrees, FIRST_ROW, stick_at(degrees))

## One meeting: her real body steps onto the hallway's door, the building's door carries her through its
## fade (`InteriorScene.process_player()`) and puts her down on the landing of the stairs, she is held there until its
## picture is there, her stick pressed already, and from then on
## she goes `way` down, up the lobby's landing where she comes onto it, until a door has carried her off
## the stairs or she is caught. Answers the outcome ("through" to the lobby, "back" in the hallway,
## "caught" or "neither"), when, from the moment the picture was there (`at`), how near he came (`closest`),
## how far off he was at that moment (`seen_at`) and as she stepped onto the tile of the door that takes her
## (`as_taken`), from where on its fade carries her off, how near he had come until then (`on_the_stairs`), and the most seconds on end she stood still with the
## stick held, out of a doorway and off the lobby's landing (`stuck`). With `badge` it ends as she comes
## out, and answers what the screen-edge badge did (`_watch_the_badge()`).
func meet(t: TestRunner, way: Way, badge := false) -> Dictionary:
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
	var packed: PackedScene = load("res://scenes/player/stroller.tscn")
	var player: Stroller = packed.instantiate()
	player.use_carrying_rig()
	player.set_map(map)
	scene.add_entity(player)
	events.use_player(player)
	hold(Vector2.ZERO, false)
	player.reset_at(map.tile_to_world(way_in.tile + Vector2i.LEFT))
	var met := {"outcome": "neither", "closest": INF, "at": 0.0, "seen_at": INF, "stuck": 0.0, "as_taken": INF, "on_the_stairs": INF,
			"badge_down": 0, "unseen_ticks": 0, "badge_side": 0.0, "seen_as_she_comes_out": false}
	# Which part of the building the door put her down in last, "" until it has.
	var put_down := {"part": ""}
	scene.arrived_through_a_door.connect(func(at: Vector2, look: Vector2, black: float) -> void:
		player.come_out_of_a_door(at, look, black)
		put_down["part"] = InteriorMap.part_at(map.world_to_tile(at)))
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
		atlas.acquire(ModelledFigure.ATLAS_GROUP)
		edge = DangerEdge.new()
		edge.use_atlas(atlas)
		edge.size = Vector2(1280.0, 720.0)
		t.add_child(edge)
		edge.setup(events, player)
	await PhysicsTicks.pass_ticks(t, 1)
	player.reset_at(map.tile_to_world(way_in.tile))
	var through_the_door := func(ticks: int) -> bool:
		scene.process_player(player, step)
		if put_down["part"] != "":
			return true
		# The edge draws on a frame, so the tick he comes on is seen on the next.
		if edge and ticks > 1:
			_watch_the_badge(edge, events, met)
		return false
	await PhysicsTicks.pass_ticks(t, MAX_TICKS, through_the_door)
	put_down["part"] = ""
	# A line that starts where the door puts her holds its stick from the first tick. Back off the wrong flight
	# she goes down to that row first: from higher on the landing a press down and to the left climbs it again.
	var turns_at := maxi(way.row, FIRST_ROW + 1) if way.wrong_for > 0.0 else way.row
	var state := {"turned": turns_at <= FIRST_ROW, "stood": player.global_position, "still": 0.0}
	# Seconds since the door's picture was there, below zero while it is not.
	var steer_her := func(at: float) -> void:
		var here := player.global_position
		var tile := map.world_to_tile(here)
		var local := tile - origin
		if not state["turned"] and local.y >= turns_at and here.y >= map.tile_to_world(tile).y:
			state["turned"] = true
		var stick := Vector2.DOWN
		var set_off := at - way.stands
		# With no stand before it, what she does first is held through the door's black, stick and run key, so
		# she does it from the first tick she can move.
		var from_the_black := way.stands <= 0.0
		if set_off < 0.0 and not from_the_black:
			stick = Vector2.ZERO
		elif way.wrong_for > 0.0 and set_off < way.wrong_for:
			stick = _UP_LEFT
		elif set_off >= way.back_after or way.back_after <= 0.0:
			# Back up the landing to the door, or off a flight onto it first.
			stick = Vector2.RIGHT if map.slope_dir_at(here) != 0 or local.x < 8 else Vector2.UP
		elif way.wrong_for > 0.0 and local.x < 8 and local.y <= FIRST_ROW + 1 and map.slope_dir_at(here) != 0:
			# On the flight she climbed by mistake, whose foot is above the flight down: back to the landing.
			stick = Vector2.RIGHT
		elif local.x <= 1:
			stick = Vector2.UP
		elif way.steers.is_valid():
			stick = way.steers.call(here / InteriorScene.TILE - Vector2(origin))
		elif state["turned"]:
			stick = way.stick
		state["held"] = at > step and stick != Vector2.ZERO and local.x > 1 and at < way.stands + way.back_after
		var walks_first := way.wrong_for + way.walks
		hold(stick, set_off >= walks_first or (from_the_black and walks_first <= 0.0))
	# After each tick her step and the building's manager, which steps him and checks the catch, have run,
	# in the tree's order.
	var after_the_tick := func(ticks: int) -> bool:
		var at := ticks * step - InteriorScene.FADE_SECONDS
		met["at"] = at
		var man := BuildingEvents.live(events, "masked_pursuer")
		var here := player.global_position
		if man != null and put_down["part"] == "":
			met["closest"] = minf(met["closest"], man.global_position.distance_to(here))
			if at < step:
				met["seen_at"] = man.global_position.distance_to(here)
			if met["as_taken"] == INF and at > step and not map.transition_at(map.world_to_tile(here)).is_empty():
				met["as_taken"] = man.global_position.distance_to(here)
			if met["as_taken"] == INF or man.is_lethal_at(here):
				met["on_the_stairs"] = met["closest"]
			if man.is_lethal_at(here):
				met["outcome"] = "caught"
				return true
		var stood: Vector2 = state["stood"]
		state["still"] = state["still"] + step if state["held"] and here.distance_to(stood) < 0.1 else 0.0
		met["stuck"] = maxf(met["stuck"], state["still"])
		state["stood"] = here
		scene.process_player(player, step)
		if put_down["part"] != "":
			met["outcome"] = "through" if put_down["part"] == "lobby" else "back"
			return true
		steer_her.call(at)
		return false
	steer_her.call(-InteriorScene.FADE_SECONDS)
	if edge:
		await PhysicsTicks.pass_ticks(t, 1)
		var man := BuildingEvents.live(events, "masked_pursuer")
		met["seen_as_she_comes_out"] = man != null and _in_sight(events, man)
	else:
		await PhysicsTicks.pass_ticks_faster(t, MAX_TICKS, WALK_PACE, after_the_tick)
	hold(Vector2.ZERO, false)
	if edge:
		edge.free()
		atlas.release(&"events")
		atlas.release(ModelledFigure.ATLAS_GROUP)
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

## Holds the stick at `stick`, as the joystick does (`TouchControls.set_axis()`), and the run key.
func hold(stick: Vector2, running: bool) -> void:
	TouchControls.set_axis(&"move_left", &"move_right", stick.x)
	TouchControls.set_axis(&"move_up", &"move_down", stick.y)
	if running:
		Input.action_press(&"run")
	else:
		Input.action_release(&"run")
