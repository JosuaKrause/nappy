extends RefCounted
## The escape's masked man and her body on the stairwell flights, on real physics ticks: the 45-degree
## walk of every flight, the lines down from the doorway in the middle of his stairs that a walker is
## caught on and a runner gets through on, the screen-edge badge from his run, and a fresh man each time
## she takes the door. Split from `test_interior.gd` for its wall time: these walk thousands of real
## ticks, so the shard planner can put the pieces on different shards.
## The one case that is not a walk asks the building's events what the building's own walls do to
## the masked man's field and the explosion's (`CityMap.wall_between()`'s geometry is
## `test_wall_shield.gd`'s).

const BuildingEvents := preload("res://tests/building_events.gd")
const InteriorRig := preload("res://tests/interior_rig.gd")
const MaskedManMeeting := preload("res://tests/masked_man_meeting.gd")
const _SIZE := float(Tuning.TILE_SIZE)
## How much faster than real time a long stretch of real physics ticks runs (`Engine.time_scale`, put
## back by `PhysicsTicks`).
const FAST_SCALE := 8.0

var _rig := InteriorRig.new()
var _meeting := MaskedManMeeting.new(_rig)

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	await _test_her_body_walks_every_flight_at_45_degrees(t)
	await _test_she_has_to_run_to_the_lobbys_door(t)
	await _test_standing_in_the_doorway_is_caught(t)
	await _test_the_edge_badge_points_at_the_masked_man_until_she_sees_him(t)
	await _test_he_comes_again_from_the_top_each_time_she_takes_the_door(t)
	await _test_the_building_inside_stops_it_at_its_own_walls(t)

## **Her body walks the flight's 45 degrees, not only her steering** *(inbox #783 in minty-lemur)*. A real carrying
## rig holds one sideways action from a landing tile's centre until she stands on the next landing,
## on every flight of both shafts, down and up. Her own `_physics_process()` runs on real physics
## ticks, redirecting and accelerating her velocity and moving her with `move_and_slide()` against the
## scene's registered blockers; the walk is read after each tick (her position, and
## `get_slide_collision_count()` for the walls she touched).
##
## Sampled every tenth of a second, her displacement while she is on flight tiles heads within
## `_STAIR_HEADING_TOLERANCE` of the flight's own 45 degrees. A landing leaves her press as it is,
## so her first step is level until she stands on the flight. From a landing tile level with the
## flight's end tread that step puts her on the flight's line, and she never touches a wall on it.
## From the row below the flight's end tread (`second_row`) she is a tile under the flight's line,
## and slides along the stair side onto it, so there the samples are pinned once she is two tiles
## along. With full-cell blockers beside the flight the same walks zigzag between flat and 80
## degrees, since the blockers' corners are closer together across the slope than her body is wide.
const _STAIR_HEADING_TOLERANCE := 2.0
const _STAIR_WALKS := [
	# [local start, the next landing's column, action, second_row]
	[Vector2i(1, 2), 8, "move_right", false], [Vector2i(1, 3), 8, "move_right", true],
	[Vector2i(8, 8), 1, "move_left", false],
	[Vector2i(8, 10), 1, "move_left", false], [Vector2i(8, 11), 1, "move_left", true],
	[Vector2i(1, 16), 8, "move_right", false],
]

func _test_her_body_walks_every_flight_at_45_degrees(t: TestRunner) -> void:
	# Six seconds of the game's 30Hz ticks, taken eight times as often as the engine would.
	const MAX_TICKS := 180
	const WALK_PACE := 8
	var f := InteriorMap.build()
	var scene := InteriorScene.new()
	t.add_child(scene)
	scene.build()
	var packed: PackedScene = load("res://scenes/player/stroller.tscn")
	var player: Stroller = packed.instantiate()
	player.use_carrying_rig()
	player.set_map(scene.map())
	scene.add_entity(player)
	var body_collision := player.get_node("CollisionShape2D") as CollisionShape2D
	var body_circle := body_collision.shape as CircleShape2D
	t.check(not body_collision.disabled and body_circle != null
			and is_equal_approx(body_circle.radius, Tuning.PLAYER_BODY_RADIUS),
			"the walks use the enabled real 14px player circle")
	t.check((player.get_node("PramCollisionShape2D") as CollisionShape2D).disabled,
			"and the pram body is off while she carries the baby")
	for side: String in ["left", "right"]:
		var origin: Vector2i = f.waypoint("stairwell_%s" % side) - InteriorMap.STAIRWELL_TOP_LANDING_LOCAL
		for walk: Array in _STAIR_WALKS:
			var start: Vector2i = origin + (walk[0] as Vector2i)
			var column: int = origin.x + int(walk[1])
			var action: String = walk[2]
			var second_row: bool = walk[3]
			var label := "%s shaft from %s, %s" % [side, walk[0], action]
			t.check(f.floor_kind_at(start) == InteriorTile.Kind.STAIRWELL_FLOOR,
					"%s: starts on a landing tile" % label)
			for a: String in ["move_left", "move_right", "move_up", "move_down"]:
				Input.action_release(a)
			Input.action_press(action)
			player.global_position = scene.map().tile_to_world(start)
			player.velocity = Vector2.ZERO
			# Her own `_physics_process()` walks her on real ticks with the key held; what the walk
			# reads is sampled after each tick, where the tick left her.
			var walk_state := {"ticks": 0, "sampled": 0, "worst": 0.0, "flight_contacts": 0,
					"last": player.global_position}
			var read_the_walk := func(ticks: int) -> bool:
				# Whether she stood on the flight before this tick: the tick's contacts are the
				# flight's if she did.
				var was_on_flight := scene.map().slope_dir_at(walk_state["position"]) != 0
				walk_state["position"] = player.global_position
				if was_on_flight:
					walk_state["flight_contacts"] += player.get_slide_collision_count()
				walk_state["ticks"] = ticks
				if scene.map().world_to_tile(player.global_position).x == column \
						and scene.map().slope_dir_at(player.global_position) == 0:
					return true
				# Every tenth of a second: three ticks of the game's 30Hz.
				if ticks % 3 != 0:
					return false
				var last: Vector2 = walk_state["last"]
				var moved := player.global_position - last
				var along := absf(last.x - scene.map().tile_to_world(start).x)
				if scene.map().slope_dir_at(last) != 0 and scene.map().slope_dir_at(player.global_position) != 0 \
						and moved.length() > 1.0 and (not second_row or along >= InteriorScene.TILE * 2.0):
					walk_state["sampled"] += 1
					# 45 degrees off the vertical, whichever of the four diagonals.
					var off_vertical := absf(absf(rad_to_deg(moved.angle())) - 90.0)
					walk_state["worst"] = maxf(walk_state["worst"], absf(off_vertical - 45.0))
				walk_state["last"] = player.global_position
				return false
			walk_state["position"] = player.global_position
			await PhysicsTicks.pass_ticks_faster(t, MAX_TICKS, WALK_PACE, read_the_walk)
			var steps: int = walk_state["ticks"]
			var sampled: int = walk_state["sampled"]
			var worst: float = walk_state["worst"]
			var flight_contacts: int = walk_state["flight_contacts"]
			Input.action_release(action)
			t.check(scene.map().world_to_tile(player.global_position).x == column,
					"%s: she reaches the next landing (%d steps, ended on %s)"
					% [label, steps, scene.map().world_to_tile(player.global_position) - origin])
			t.check(sampled >= 10, "%s: the walk had samples on the flight to read (%d)" % [label, sampled])
			t.check(worst <= _STAIR_HEADING_TOLERANCE,
					"%s: her body heads within %.0f degrees of 45 on the flight (worst %.1f)"
					% [label, _STAIR_HEADING_TOLERANCE, worst])
			if not second_row:
				t.check(flight_contacts == 0,
						"%s: and touches no wall on it (%d contacts)" % [label, flight_contacts])
	player.free()
	scene.free()

## **She has to run to the door** *(inbox #764 in minty-lemur, the player: "player should have to run to the
## door"; inbox #2568 in frosty-elk: "second you enter in the middle and the man chases from the top floor")*. Her step
## onto the first floor's door to his stairs sends him down from the top landing; she comes out in the
## middle of them when the door's fade is black, he on the flight above her, and makes for the lobby's
## door by each line a player turns onto the flight by. Stepped at the game's own rhythm: the game's
## physics ticks at 30Hz (`common/physics_ticks_per_second` in `project.godot`), and on each tick her real
## carrying body moves with the real stair steering and collision, then the building's
## `EventManager._physics_process()` tells him where she is, steps him, and checks the catch.
##
## **A walker is caught on every line, though she walks from the moment she is put down.** **A runner who
## is off a fifth of a second after the door's picture is fully there gets through on every line, and he
## comes no nearer than his catch and half her body again**; so does one who walks for a second and a half
## first. How much longer she may wait differs by line and is measured, not pinned
## (`tests/probes/escape_stairwell_guard_trigger.gd`).
func _test_she_has_to_run_to_the_lobbys_door(t: TestRunner) -> void:
	const TO_REACT := 0.2
	const WALKS_FIRST := 1.5
	var spare := Tuning.PLAYER_BODY_RADIUS
	for line: Array in MaskedManMeeting.LINES:
		var walked := await _meeting.meet(t, line, 0.0, INF)
		t.check(walked["outcome"] == "caught", "%s at a walk: caught (%s, %.0fpx from him at the closest)"
				% [line[2], walked["outcome"], walked["closest"]])
		for case: Array in [[InteriorScene.FADE_SECONDS + TO_REACT, 0.0, "standing until the picture is there and then running"],
				[0.0, WALKS_FIRST, "walking for %.1fs and then running" % WALKS_FIRST]]:
			var ran := await _meeting.meet(t, line, case[0], case[1])
			t.check(ran["outcome"] == "through"
					and ran["closest"] > EventCatalogue.MASKED_PURSUER_CATCH + spare,
					"%s, %s: through with room to spare (%s, %.0fpx from him at the closest)"
					% [line[2], case[2], ran["outcome"], ran["closest"]])

## Nobody waits him out in the doorway: he runs past it within his catch.
func _test_standing_in_the_doorway_is_caught(t: TestRunner) -> void:
	var stood := await _meeting.meet(t, MaskedManMeeting.LINES[0], INF, 0.0)
	t.check(stood["outcome"] == "caught", "standing in the doorway: caught (%s, %.0fpx at the closest)"
			% [stood["outcome"], stood["closest"]])

## **The screen-edge badge points at the masked man from the tick he starts running until she sees him**
## *(inbox #788 in minty-lemur, the player, told that his only heads-up is the badge once he runs: "Let's
## show that at least"; minty-dolphin #852: "Anyway a badge shouldn't disappear before the entity is
## visible")*. His badge is his warning's, put up as she steps onto the door, and kept by the man the
## warning created until she can see him (`BadgeModel`). With her real camera and a real `DangerEdge`:
## it is up on every frame of the door's fade to black, on the door's own side of the screen, and he is
## in her sight as she comes out, so there is no moment with neither.
func _test_the_edge_badge_points_at_the_masked_man_until_she_sees_him(t: TestRunner) -> void:
	var met := await _meeting.meet(t, MaskedManMeeting.LINES[0], INF, 0.0, true)
	t.check(int(met["unseen_ticks"]) > 0 and int(met["badge_down"]) == 0,
			"his badge is up from his first tick until she sees him (down on %d of %d ticks)"
			% [met["badge_down"], met["unseen_ticks"]])
	t.check(met["badge_side"] > 0.0, "and it is on the right of the screen, where the door is")
	t.check(met["seen_as_she_comes_out"], "and as she comes out on the stairs he is in her sight")

## **Nobody waits him out by going back through the door**: each step onto it sends a fresh one from the
## top landing, and the one before is gone from the stairs, so he is at the same place each time she
## comes out. Being carried back onto the hallway's side of it by the door is not a step and sends nobody.
func _test_he_comes_again_from_the_top_each_time_she_takes_the_door(t: TestRunner) -> void:
	var scene := InteriorScene.new()
	t.add_child(scene)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var events := BuildingEvents.events_in(t, scene, rng, _rig.fresh_run())
	var map := scene.map()
	var way_in := map.door("hallway_first:right")
	var hallway := map.tile_to_world(way_in.tile)
	var stairs := map.tile_to_world(map.door(way_in.target_door).tile)
	# A stand-in for her: the manager is handed where she stands and tells every instance each tick.
	var player := Node2D.new()
	player.add_to_group("player")
	t.add_child(player)
	events.use_player(player)
	var top := Vector2.INF
	for plan in events.plans():
		if plan.row_id() == "masked_pursuer":
			top = plan.placed_at()
	var step := Shipped.rows().by_id("masked_pursuer").speed() / Engine.physics_ticks_per_second
	var before: EventInstance = null
	for time in 2:
		player.global_position = hallway + Vector2(-InteriorScene.TILE, 0.0)
		await PhysicsTicks.pass_ticks(t, 1)
		player.global_position = hallway
		await PhysicsTicks.pass_ticks(t, 1)
		var man := BuildingEvents.live(events, "masked_pursuer")
		t.check(man != null and man != before and man.global_position.distance_to(top) <= step + 1.0,
				"time %d: her step onto the door sends a fresh one from the top landing" % time)
		before = man
		# Through it, long enough for him to come out of the way, and back by the same door.
		player.global_position = stairs
		await PhysicsTicks.pass_ticks(t, 10)
		player.global_position = hallway
		await PhysicsTicks.pass_ticks(t, 2)
		t.check(BuildingEvents.live(events, "masked_pursuer") == before,
				"time %d: carried back onto the hallway's side, she sends nobody" % time)
	player.free()
	events.free()
	scene.free()

## **Indoors too.** *(plaid-wombat, inbox #554: "Excitement should not go through **any** wall".)*
## Every source in the escape's building stands on the building's map (`InteriorMapPlan`), open
## where she may stand, and its walls stop a field at the depths a city's buildings do
## (`WorldMap.wall_between()`). The masked man is stood on every point
## of his own line down his stairs and asked at every walkable point of it within his reach: nothing where
## the grid walls the line, the field itself everywhere else; the guard counts the points a field
## reached and a wall stopped, which is what the solid between two flights does to him. The
## explosion is the exception: it stands for a bang outside that has already come through the walls,
## so a wall between where its instance stands and her keeps none of it from her.
func _test_the_building_inside_stops_it_at_its_own_walls(t: TestRunner) -> void:
	var scene := InteriorScene.new()
	t.add_child(scene)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var run := RunState.new()
	run.start_run(4242)
	var events := BuildingEvents.events_in(t, scene, rng, run)
	var grid := scene.map()

	var man := BuildingEvents.masked_man(events)
	t.check(man != null, "the masked man is planned on the stairs")
	if man:
		man.restore(EventSave.new(man.telegraphs_for(), 0.0, INF))
		var shaft: Array[Vector2] = []
		for tile in scene.map().stairwell_tiles("stairwell_right"):
			if not scene.map().is_walkable(tile):
				continue
			for sy in 4:
				for sx in 4:
					shaft.append(Vector2(tile) * _SIZE + Vector2(4.0 + 8.0 * sx, 4.0 + 8.0 * sy))
		var reached := 0
		var stopped := 0
		var wrong := 0
		for point in man.walks():
			# Moved as the manager moves an event it stands elsewhere (`EventInstance.move_to()`).
			man.move_to(point)
			for her in shaft:
				var field := man.field_at(her, -1.0, Vector2.INF)
				if field <= 0.0:
					continue
				var landed := man.source().contribution_at(her)
				var walled := grid.wall_between(man.global_position, her)
				if walled:
					stopped += 1
				else:
					reached += 1
				if landed != (0.0 if walled else field):
					wrong += 1
		t.check(stopped > 0, "a wall in his shaft stands between him and her (%d points)" % stopped)
		t.check(reached > stopped, "while most of his reach is open stairs (%d points)" % reached)
		t.check(wrong == 0, "and his field reaches her exactly where no wall stops it (%d did not)"
				% wrong)

	# Somewhere on the stairs with open stair behind a wall from it, well inside the bang's reach.
	var stands := Vector2.INF
	var behind := Vector2.INF
	var steps := scene.map().stairwell_tiles("stairwell_right")
	for from in steps:
		if not scene.map().is_walkable(from):
			continue
		for tile in steps:
			var at := scene.map().tile_to_world(tile)
			if scene.map().is_walkable(tile) and at.distance_to(scene.map().tile_to_world(from)) < 200.0 \
					and grid.wall_between(scene.map().tile_to_world(from), at):
				stands = scene.map().tile_to_world(from)
				behind = at
				break
		if behind != Vector2.INF:
			break
	t.check(behind != Vector2.INF, "there is open stair behind a wall from a step of the shaft")
	var player := Node2D.new()
	player.add_to_group("player")
	events.use_player(player)
	t.add_child(player)
	player.global_position = stands
	# The manager's own physics ticks, one a frame (`PhysicsTicks`), at `FAST_SCALE` times real time
	# so the interval does not take its length of the suite, until the next bang comes: a tick count,
	# not a clock, bounds the wait, and the bang is judged on the tick it appears.
	var burst: EventInstance = null
	var ticks_left: int = PhysicsTicks.ticks_for(EventCatalogue.FINALE_EXPLOSION_INTERVAL + 1.0,
			FAST_SCALE)
	while burst == null and ticks_left > 0:
		await PhysicsTicks.pass_ticks(t, 1, Callable(), FAST_SCALE)
		ticks_left -= 1
		for instance in events.instances():
			if instance.row_id() == "finale_explosion":
				burst = instance
	t.check(burst != null and burst.global_position == stands,
			"an explosion goes off where she stands")
	if burst and behind != Vector2.INF:
		t.check(burst.source().contribution_at(behind) > 0.0,
				"and the bang reaches her behind the wall: it came through the walls from outside"
				+ " (%.1f)" % burst.source().contribution_at(behind))
		t.check(not burst.source().wall_grid().wall_between(burst.global_position, behind),
				"and the debug view's fields layer cuts it at no wall either, as the meter does")
		var outline := GroundShape.field_outline_at(burst.global_position, Vector2.ZERO,
				burst.heard_within())
		var runs := DebugLayers.open_runs(outline, burst.global_position, burst.source().wall_grid())
		t.check(runs.size() == 1 and runs[0].size() == outline.size() + 1,
				"so its outline is drawn whole, in one closed run (%d runs)" % runs.size())
	player.free()
	events.free()
	scene.free()
