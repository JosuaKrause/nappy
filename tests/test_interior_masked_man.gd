extends RefCounted
## The escape's masked man and her body on the stairwell flights, on real physics ticks: the 45-degree
## walk of every flight, a stick held at every angle down the landing in the middle of his stairs, the
## same sweep and the lines down that landing with him after her, walked and run, the way back in
## at the door she came out of, the screen-edge badge from his run, and a fresh man each time she takes the door. Split from `test_interior.gd` for its wall time: these walk thousands of real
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
	await _test_no_stick_held_down_the_landing_stands_her_still(t)
	await _test_she_has_to_run_to_the_lobbys_door(t)
	await _test_standing_where_the_door_puts_her_is_caught(t)
	await _test_turning_back_to_the_door_lets_her_in(t)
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
## so her first step is level until she stands on the flight, and she comes round onto its line over
## three ticks: the samples are read from a tile along. From a landing tile level with the
## flight's end tread that step puts her on the flight's line, and she never touches a wall on it.
## From the row below the flight's end tread (`second_row`) she is a tile under the flight's line,
## and slides along the stair side onto it, so there the samples are pinned once she is two tiles
## along. With full-cell blockers beside the flight the same walks zigzag between flat and 80
## degrees, since the blockers' corners are closer together across the slope than her body is wide.
const _STAIR_HEADING_TOLERANCE := 2.0
## The row of the landing the upper flight ends on and the lower one leaves from.
const FIRST_LANDING_ROW := 8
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
			# The burning shaft's lower flight is no walk: its steps are shut (`BuildingPlan.burning_steps()`,
			# held by `tests/test_building_rooms.gd`). The other shaft has the same flight.
			if side == BuildingPlan.BURNING_SIDE and (walk[0] as Vector2i).y > FIRST_LANDING_ROW:
				continue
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
						and moved.length() > 1.0 and along >= InteriorScene.TILE * (2.0 if second_row else 1.0):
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
			var pressed := Input.get_action_strength(action)
			Input.action_release(action)
			t.check(scene.map().world_to_tile(player.global_position).x == column,
					"%s: she reaches the next landing (%d steps, ended on %s, going %s with %.1f pressed and the tree %s)"
					% [label, steps, scene.map().world_to_tile(player.global_position) - origin,
						player.velocity, pressed, "paused" if t.get_tree().paused else "running"])
			t.check(sampled >= 10, "%s: the walk had samples on the flight to read (%d)" % [label, sampled])
			t.check(worst <= _STAIR_HEADING_TOLERANCE,
					"%s: her body heads within %.0f degrees of 45 on the flight (worst %.1f)"
					% [label, _STAIR_HEADING_TOLERANCE, worst])
			if not second_row:
				t.check(flight_contacts == 0,
						"%s: and touches no wall on it (%d contacts)" % [label, flight_contacts])
	player.free()
	scene.free()

## **A stick held down the landing never stands her still against the stairs** (the wedge between the
## flight up and the flight down, `InteriorMapPlan.blocker_outline()`). Her real body starts on every
## fourth pixel of the landing below the doorway, all of them at once and none in another's way, standing
## and already going down, walking and running, with the stick held from straight left down to
## `_STEEPEST` in steps of `_STICK_STEP`: each is on a flight within the time a walk to it takes, and none
## has stood still on the way for a tenth of a second. Steeper than that the stick is all but straight down, into the landing's
## own floor (`InteriorMapPlan.goes_along_a_wall_from()`).
const _STICK_STEP := 5
const _STEEPEST := 80
func _test_no_stick_held_down_the_landing_stands_her_still(t: TestRunner) -> void:
	const APART := 4.0
	# A walk down the whole landing and off it, and a half again.
	const SECONDS := 2.2
	const WALK_PACE := 8
	const STILL_TICKS := 3
	var scene := InteriorScene.new()
	t.add_child(scene)
	var map := scene.map()
	var origin := Vector2(map.waypoint("stairwell_right") - InteriorMap.STAIRWELL_TOP_LANDING_LOCAL) * _SIZE
	var first := origin + Vector2(8.5, MaskedManMeeting.FIRST_ROW + 0.5) * _SIZE
	var last := origin.y + 12.0 * _SIZE - Tuning.PLAYER_BODY_RADIUS
	var packed: PackedScene = load("res://scenes/player/stroller.tscn")
	var them: Array[Stroller] = []
	for i in int((last - first.y) / APART) + 1:
		var one: Stroller = packed.instantiate()
		one.use_carrying_rig()
		one.set_map(map)
		one.collision_layer = 0
		scene.add_entity(one)
		them.append(one)
	for degrees in range(0, _STEEPEST + 1, _STICK_STEP):
		for case: Array in [[false, false], [false, true], [true, false], [true, true]]:
			var runs: bool = case[0]
			var going_down: bool = case[1]
			for i in them.size():
				them[i].reset_at(first + Vector2(0.0, APART * i))
				if going_down:
					them[i].velocity = Vector2.DOWN * (Tuning.RUN_SPEED if runs else Tuning.WALK_SPEED)
			_meeting.hold(MaskedManMeeting.stick_at(degrees), runs)
			var was: Array[Vector2] = []
			for one in them:
				was.append(one.global_position)
			var still := PackedInt32Array()
			still.resize(them.size())
			var stood: Array[int] = []
			var read_them := func(_ticks: int) -> bool:
				var all_on := true
				for i in them.size():
					var here := them[i].global_position
					if (here.x - origin.x) / _SIZE < 6.0:
						continue
					all_on = false
					still[i] = still[i] + 1 if here.distance_to(was[i]) < 0.5 else 0
					if still[i] >= STILL_TICKS and not i in stood:
						stood.append(i)
					was[i] = here
				return all_on
			await PhysicsTicks.pass_ticks_faster(t, PhysicsTicks.ticks_for(SECONDS), WALK_PACE, read_them)
			var short := 0
			for one in them:
				if (one.global_position.x - origin.x) / _SIZE >= 6.0:
					short += 1
			t.check(stood.is_empty() and short == 0,
					"a stick %d degrees below left, %s from %s: she is on a flight from every place on the landing (%d not, stood still from %s)"
					% [degrees, "running" if runs else "walking", "going down" if going_down else "standing",
					short, stood])
	_meeting.hold(Vector2.ZERO, false)
	for one in them:
		one.free()
	scene.free()

## **She has to run to the door** *(inbox #764 in minty-lemur, the player: "player should have to run to the
## door"; inbox #2568 in frosty-elk: "second you enter in the middle and the man chases from the top floor")*. Her step
## onto the first floor's door to his stairs sends him down from the top flight; the door puts her down in
## the middle of them, he on the flight above her, and she makes for the lobby's
## door. Stepped at the game's own rhythm: the game's
## physics ticks at 30Hz (`common/physics_ticks_per_second` in `project.godot`), and on each tick her real
## carrying body moves with the real stair steering and collision, then the building's
## `EventManager._physics_process()` tells him where she is, steps him, and checks the catch, and the
## building's own door carries her off (`InteriorScene.process_player()`).
##
## **The stick is swept from where the door puts her down** (`InteriorMapPlan.comes_out_at()`), held from the
## first tick with no walk before it, from straight left down to `_STEEPEST` in steps of `_SWEEP_STEP`, since the
## lobby's door lies down and to the left of there and whoever points at it presses one of these. Nothing moves
## her before the door's picture is there (`Stroller.come_out_of_a_door()`). **A runner who stands for up to
## 0.6s first gets through on every one, and he comes no nearer than `_CLEAR_OF_HIM` past his catch** until the
## lobby's door takes her; in that door's fade he may come nearer. **A walker who sets off `WALKER_LATE`
## after the picture is caught.** One who held the stick through the door's black is caught, or gets out by no
## more than `_A_HAIR`. Steeper than `_STEEPEST` the stick is all but straight down, into the landing's floor.
##
## **And by the lines that go down the landing first** (`MaskedManMeeting.lines()`): a walker is caught on those
## that turn in its lower half, and whoever walks for a second and a half and then runs is through on all.
## How much longer she may wait differs by line and is measured, not pinned
## (`tests/probes/escape_stairwell_guard_trigger.gd`, in steps of 5 degrees).
const _CLEAR_OF_HIM := 15.0
const _A_HAIR := 7.0
const _SWEEP_STEP := 10
func _test_she_has_to_run_to_the_lobbys_door(t: TestRunner) -> void:
	const STANDS: Array[float] = [0.0, 0.3, 0.6]
	const WALKS_FIRST := 1.5
	const WALKER_LATE := 0.2
	var catch := EventCatalogue.MASKED_PURSUER_CATCH
	for degrees in range(0, _STEEPEST + 1, _SWEEP_STEP):
		var way := MaskedManMeeting.held_at(degrees)
		for stands in STANDS:
			var ran := await _meeting.meet(t, way.after(stands, 0.0))
			t.check(ran["outcome"] == "through" and ran["on_the_stairs"] > catch + _CLEAR_OF_HIM,
					"%s, standing for %.1fs and then running: through with room to spare (%s, %.1fpx from him at the closest)"
					% [way.label, stands, ran["outcome"], ran["on_the_stairs"]])
		var walked := await _meeting.meet(t, way.after(0.0, INF))
		t.check(walked["outcome"] == "caught" or walked["closest"] < catch + _A_HAIR,
				"%s at a walk, held through the black: caught, or out by a hair (%s, %.1fpx from him at the closest)"
				% [way.label, walked["outcome"], walked["closest"]])
		var late := await _meeting.meet(t, way.after(WALKER_LATE, INF))
		t.check(late["outcome"] == "caught", "%s at a walk, setting off %.1fs after the picture: caught (%s, %.1fpx)"
				% [way.label, WALKER_LATE, late["outcome"], late["closest"]])
	for way in MaskedManMeeting.lines():
		if way.row > MaskedManMeeting.FIRST_ROW + 1:
			var walked := await _meeting.meet(t, way.after(0.0, INF))
			t.check(walked["outcome"] == "caught", "%s at a walk: caught (%s, %.1fpx from him at the closest)"
					% [way.label, walked["outcome"], walked["closest"]])
		var ran := await _meeting.meet(t, way.after(0.0, WALKS_FIRST))
		t.check(ran["outcome"] == "through",
				"%s, walking for %.1fs and then running: through (%s, %.1fpx from him at the closest)"
				% [way.label, WALKS_FIRST, ran["outcome"], ran["on_the_stairs"]])

## Nobody waits him out where the door puts her down: he runs past it within his catch.
func _test_standing_where_the_door_puts_her_is_caught(t: TestRunner) -> void:
	var stood := await _meeting.meet(t, MaskedManMeeting.lines()[0].after(INF, 0.0))
	t.check(stood["outcome"] == "caught", "standing where the door put her down: caught (%s, %.0fpx at the closest)"
			% [stood["outcome"], stood["closest"]])

## **Turned back to the door she came out of, she is let in** (`InteriorScene.let_her_turn_back_while()`):
## turning as the door's picture is there, walking or running, she is back in the hallway, and he comes no
## nearer than `_CLEAR_OF_HIM` past his catch until the door takes her. Later is on the edge of his catch or past it,
## and is measured rather than pinned.
func _test_turning_back_to_the_door_lets_her_in(t: TestRunner) -> void:
	var near := EventCatalogue.MASKED_PURSUER_CATCH + _CLEAR_OF_HIM
	for walks: float in [INF, 0.0]:
		var back := await _meeting.meet(t, MaskedManMeeting.lines()[0].after(0.0, walks).and_back_after(0.0))
		t.check(back["outcome"] == "back" and back["on_the_stairs"] > near,
				"turning round as the picture is there, at a %s: back in the hallway (%s, %.0fpx at the closest)"
				% ["walk" if walks == INF else "run", back["outcome"], back["on_the_stairs"]])

## **The screen-edge badge points at the masked man from the tick he starts running until she sees him**
## *(inbox #788 in minty-lemur, the player, told that his only heads-up is the badge once he runs: "Let's
## show that at least"; minty-dolphin #852: "Anyway a badge shouldn't disappear before the entity is
## visible")*. His badge is his warning's, put up as she steps onto the door, and kept by the man the
## warning created until she can see him (`BadgeModel`). With her real camera and a real `DangerEdge`:
## it is up on every frame of the door's fade to black, on the door's own side of the screen, and he is
## in her sight as she comes out, so there is no moment with neither.
func _test_the_edge_badge_points_at_the_masked_man_until_she_sees_him(t: TestRunner) -> void:
	var met := await _meeting.meet(t, MaskedManMeeting.lines()[0].after(INF, 0.0), true)
	t.check(int(met["unseen_ticks"]) > 0 and int(met["badge_down"]) == 0,
			"his badge is up from his first tick until she sees him (down on %d of %d ticks)"
			% [met["badge_down"], met["unseen_ticks"]])
	t.check(met["badge_side"] > 0.0, "and it is on the right of the screen, where the door is")
	t.check(met["seen_as_she_comes_out"], "and as she comes out on the stairs he is in her sight")

## **Nobody waits him out by going back through the door**: each step onto it sends a fresh one from the
## top flight, and the one before is gone from the stairs, so he is at the same place each time she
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
	var man_row := Shipped.rows().by_id("masked_pursuer")
	var step := man_row.speed() / Engine.physics_ticks_per_second
	var badge_ticks := ceili(man_row.warned_for() * Engine.physics_ticks_per_second)
	var before: EventInstance = null
	for time in 2:
		player.global_position = hallway + Vector2(-InteriorScene.TILE, 0.0)
		await PhysicsTicks.pass_ticks(t, 1)
		player.global_position = hallway
		await PhysicsTicks.pass_ticks(t, badge_ticks + 1)
		var man := BuildingEvents.live(events, "masked_pursuer")
		t.check(man != null and man != before and man.global_position.distance_to(top) <= step * 2.0 + 1.0,
				"time %d: her step onto the door sends a fresh one from the top flight" % time)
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

	# Somewhere on the other stairs, since none comes on his (`EventPlan.stay_off()`), with open stair behind
	# a wall from it, well inside the bang's reach.
	var stands := Vector2.INF
	var behind := Vector2.INF
	var steps := scene.map().stairwell_tiles("stairwell_left")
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
