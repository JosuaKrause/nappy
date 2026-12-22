extends RefCounted
## Measurement probe for the masked man on the escape's right stairs (inbox #2568: "second you enter in the
## middle and the man chases from the top floor"; inbox #764 in minty-lemur: she has to run to the door):
## who gets down to the lobby's door ahead of him, and by how much. Not a suite: it prints rather than
## asserts. Run by name:
##
##     tools/test.sh probes/escape_stairwell_guard_trigger.gd
##     SPEED=140 LINE=steered tools/test.sh probes/escape_stairwell_guard_trigger.gd
##
## The second tries another speed for his row, on one line down alone. Her real carrying body walks with the
## real stair steering and collision, and the real man is set off, created and driven by the building's
## `EventManager._physics_process()`, stepped at the game's 30Hz: a tick moves her, then the manager. She
## steps onto the first floor's right door, stands on it for the door's fade to black
## (`InteriorScene.FADE_SECONDS`), and is put down in the doorway on the stairs, where the clock starts.
##
## A line is `STAIRS <line> <how> D | <outcome> at <t>s | closest <d>px`, `t` from the moment she is put
## down: the lines are the row of the landing she turns onto the flight at and what she holds there;
## `walk` walks all the way, `run after D` stands in the doorway for D seconds from the moment the door's
## picture is fully there (`InteriorScene.FADE_SECONDS` after she is put down) and then runs all the way,
## `walk then run D` walks for D seconds first, `wrong flight then run D` stands the same D seconds, walks
## half a second up the flight he comes down and then turns and runs, `stand` never leaves the doorway,
## and `back after D` walks down for D seconds and then back up to the doorway. The catch is
## `EventCatalogue.MASKED_PURSUER_CATCH`. She holds on to her line's keys through the lobby door's fade to
## black, during which she still stands on the stairs, and `closest` counts it.

const BuildingEvents := preload("res://tests/building_events.gd")
const StrollerSteer := preload("res://tests/probes/stroller_velocity_step.gd")
const TICK := 1.0 / 30.0
## How long `wrong flight then run` walks up the flight he comes down, in seconds.
const WRONG_FOR := 0.5
const LINES := {
	"left-10": [10, ["move_left"]],
	"left-11": [11, ["move_left"]],
	"down-left-9": [9, ["move_left", "move_down"]],
	"down-left-10": [10, ["move_left", "move_down"]],
	"up-left-11": [11, ["move_left", "move_up"]],
	"down-left-8": [8, ["move_left", "move_down"]],
	"steered": [99, []],
}

func run(t: TestRunner) -> void:
	var only := OS.get_environment("LINE")
	for line: String in LINES:
		if only != "" and line != only:
			continue
		await _case(t, line, "walk", 0.0)
		for i in 13:
			await _case(t, line, "run after", 0.1 * i)
		for i in 7:
			await _case(t, line, "walk then run", 0.5 * i)
		for i in 3:
			await _case(t, line, "wrong flight then run", 0.1 * i)
	await _case(t, "left-10", "stand", 0.0)
	for i in 6:
		await _case(t, "left-10", "back after", 0.3 + 0.1 * i)

## One case, with a frame passed after it: the engine gives a freed building's blockers back at the end
## of the frame, and it dies of the count of them when every case runs in one.
func _case(t: TestRunner, line: String, how: String, delay: float) -> void:
	_once(t, line, how, delay)
	await t.get_tree().physics_frame

func _once(t: TestRunner, line: String, how: String, delay: float) -> void:
	var f := InteriorMap.build()
	var scene := InteriorScene.new()
	t.add_child(scene)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var events := BuildingEvents.events_in(t, scene, rng, RunState.new())
	if OS.get_environment("SPEED") != "":
		events.use_planner(_Planner.new(events.world, float(OS.get_environment("SPEED"))))
		BuildingEvents.restart(events, scene)
	var map := scene.map()
	var origin: Vector2i = f.waypoint("stairwell_right") - InteriorMap.STAIRWELL_TOP_LANDING_LOCAL
	var way_in: Vector2i = f.door("hallway_first:right").tile
	var door: Vector2i = f.door("stairwell_right:landing_first").tile
	var bottom: Vector2i = f.door("stairwell_right:landing_lobby").tile
	var packed: PackedScene = load("res://scenes/player/stroller.tscn")
	var player: Stroller = packed.instantiate()
	player.use_carrying_rig()
	player.set_map(map)
	scene.add_entity(player)
	events.use_player(player)
	player.set_physics_process(false)
	player.global_position = map.tile_to_world(way_in + Vector2i.LEFT)
	events._physics_process(TICK)
	player.global_position = map.tile_to_world(way_in)
	for i in ceili(InteriorScene.FADE_SECONDS / TICK):
		events._physics_process(TICK)
	player.global_position = map.tile_to_world(door)
	player.velocity = Vector2.ZERO
	var man := BuildingEvents.live(events, "masked_pursuer")
	if man == null:
		print("STAIRS he did not come")
	var seen := man.global_position.distance_to(player.global_position) if man else INF
	var turned := false
	var closest := INF
	var outcome := "neither"
	var at := 0.0
	var arrived := -1.0
	var before_the_door := INF
	while at < 12.0:
		var here := player.global_position
		var tile := map.world_to_tile(here) - origin
		if not turned and tile.y >= int(LINES[line][0]) and here.y >= map.tile_to_world(tile + origin).y:
			turned = true
		var keys: Array = ["move_down"]
		if turned:
			keys = ["move_up"] if tile.x <= 1 and arrived < 0.0 else LINES[line][1]
		var until := delay + InteriorScene.FADE_SECONDS
		var wrong := how == "wrong flight then run" and at < until + WRONG_FOR
		var running := how == "run after" or (how == "walk then run" and at >= delay) \
				or (how == "wrong flight then run" and not wrong)
		if how == "stand" or (at < until and (how == "run after" or wrong)):
			keys = []
		elif wrong:
			keys = ["move_left", "move_down"]
		elif how == "wrong flight then run" and tile.y <= 8 and map.slope_dir_at(here) != 0:
			keys = ["move_right"]
		elif how == "back after" and at >= delay:
			keys = ["move_up"]
			if map.slope_dir_at(here) != 0:
				keys = ["move_right"]
		_hold(keys, running)
		if line == "steered" and not keys.is_empty() and not wrong and keys != ["move_right"]:
			_steer(map, here, _next_point(here, map.tile_to_world(origin)))
		StrollerSteer.velocity_step(player, TICK)
		_move(player, player.velocity * TICK)
		events._physics_process(TICK)
		at += TICK
		here = player.global_position
		if man != null and is_instance_valid(man):
			closest = minf(closest, man.global_position.distance_to(here))
			if man.is_lethal_at(here):
				outcome = "CAUGHT" if arrived < 0.0 else "CAUGHT in the door's fade"
				break
		if arrived >= 0.0:
			if at - arrived >= InteriorScene.FADE_SECONDS:
				break
		elif map.world_to_tile(here) == bottom:
			# The door's fade to black runs from here, and until it is black she is still on the stairs.
			outcome = "through"
			arrived = at
			before_the_door = closest
		if how == "back after" and at > delay and map.world_to_tile(here) == door and here.distance_to(map.tile_to_world(door)) < 14.0:
			outcome = "back in the doorway"
			break
	_hold([], false)
	print("STAIRS %s %s %.2f | %s at %.2fs | closest %.1fpx, %.1fpx before the door | he was %.0fpx from her as she came out"
			% [line, how, delay, outcome, at if arrived < 0.0 else arrived, closest, minf(before_the_door, closest) if arrived < 0.0 else before_the_door, seen])
	player.free()
	events.free()
	scene.free()

## The building's planner, the masked man's plan made over with a copy of his row at `speed`.
class _Planner extends DayPlanner:
	var _speed := 0.0

	func _init(the_world: EventWorld, speed: float) -> void:
		super(the_world)
		_speed = speed

	## Overrides DayPlanner.plan.
	func plan(spec: DaySpec, rng: RandomNumberGenerator, consumed: Array[String]) -> Plan:
		var planned := super.plan(spec, rng, consumed)
		var map := world.map() as InteriorMapPlan
		var placements := planned.placements()
		for i in placements.size():
			var placed := placements[i]
			if placed.row_id() != "masked_pursuer":
				continue
			var draft := placed.row().redraft()
			draft.route(RouteSpec.at(_speed))
			var man := EventPlan.new(draft.build(), placed.placed_at(), placed.walks())
			man.come_whenever_she_steps_on(map.tile_rect_to_world(
					Rect2i(map.door("hallway_first:right").tile, Vector2i.ONE)))
			placements[i] = man
		return planned

## The shortest line down for a stick held at any angle, as `steered` holds it: round the landing's inner
## corner onto the flight's centre line, down it, and straight into the lobby's door.
func _next_point(here: Vector2, at_origin: Vector2) -> Vector2:
	var local := (here - at_origin) / InteriorScene.TILE
	var way: Array[Vector2] = [Vector2(7.95, 9.9), Vector2(6.9, 10.45), Vector2(2.4, 15.1), Vector2(1.0, 15.0)]
	for point in way:
		if point.y > local.y + 0.05 and not (point.x > local.x + 0.05):
			return at_origin + point * InteriorScene.TILE
	return at_origin + way[-1] * InteriorScene.TILE

func _steer(map: WorldMap, here: Vector2, to: Vector2) -> void:
	var way := (to - here).normalized()
	if map.slope_dir_at(here) != 0:
		way = Vector2.LEFT
	for pair: Array in [["move_left", -way.x], ["move_right", way.x], ["move_up", -way.y], ["move_down", way.y]]:
		var action: String = pair[0]
		var strength: float = pair[1]
		if strength > 0.0:
			Input.action_press(action, strength)
		else:
			Input.action_release(action)

func _hold(actions: Array, running: bool) -> void:
	for a: String in ["move_left", "move_right", "move_up", "move_down", "run"]:
		Input.action_release(a)
	for a: String in actions:
		Input.action_press(a)
	if running:
		Input.action_press("run")

func _move(player: CharacterBody2D, motion: Vector2) -> void:
	var collision := player.move_and_collide(motion)
	var slides := 0
	while collision != null and slides < player.max_slides:
		motion = collision.get_remainder().slide(collision.get_normal())
		if motion.is_zero_approx():
			return
		collision = player.move_and_collide(motion)
		slides += 1
