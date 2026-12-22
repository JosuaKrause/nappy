extends RefCounted
## **What a loud thing's thought does to somebody who does not walk straight at it** (the entry grassy-kestrel, inbox
## #2578): she stands on the sidewalk of a thing to cross for, too far off to see it, and walks one of the `MANNERS`: straight on,
## slanting into the houses (they hold her on her sidewalk), over the street straight or at an angle, or from the road back
## onto the thing's sidewalk. Whoever leaves its sidewalk is already doing what "keep away" and "cross the street" ask, and is
## told neither; whoever stays on it or comes back to it is told.
##
## Not a suite: it prints rather than asserts, and runs only by name, one Godot at a time:
##
##     KESTREL_SEEDS=61 KESTREL_THINGS=6 tools/test.sh probes/grassy_kestrel_walks_at_an_angle.gd
##
## `KESTREL_SEEDS` are the run seeds (1), `KESTREL_DAYS` the last day (1), `KESTREL_THINGS` the most things a day (6).
##
## - `LEAVES`: a thought about the thing that went up while her heading led off its sidewalk, away from it.
## - `SUMMARY`: for each manner and each way its street runs, the walks on which the thing was whole in the picture, those on
##   which its thought went up, and those on which it did while she was leaving.

const Rig := preload("res://tests/tutorial_walk_rig.gd")
const EveryDay := preload("res://tests/probes/grassy_kestrel_thoughts_on_every_day.gd")
const STEP := 1.0 / 15.0
const TICKS := 75
## How fast her facing turns, in radians a second.
const TURNS := 12.0
## How far short of the thing she starts, in px: from out of the picture on either kind of street.
const SHORT_OF: Array[float] = [440.0, 420.0, 400.0, 380.0, 360.0, 340.0, 320.0, 260.0, 240.0, 220.0, 200.0, 180.0, 160.0]
## How she walks: the part of her heading along the street, the part of it away from the houses, and how far out from the
## sidewalk's middle she starts, in px.
const MANNERS: Dictionary[String, Vector3] = {
	"straight on": Vector3(1.0, 0.0, 0.0),
	"into the houses at 31 degrees": Vector3(1.0, -0.6, 0.0),
	"into the houses at 45 degrees": Vector3(1.0, -1.0, 0.0),
	"over the street, straight": Vector3(0.0, 1.0, 0.0),
	"over the street at 45 degrees": Vector3(1.0, 1.0, 0.0),
	"over the street at 20 degrees": Vector3(1.0, 0.36, 0.0),
	"from the road back at 45 degrees": Vector3(1.0, -1.0, 60.0),
}

var _walks: Dictionary[String, int] = {}
var _told: Dictionary[String, int] = {}
var _leaves: Dictionary[String, int] = {}

func run(t: TestRunner) -> void:
	var seeds := OS.get_environment("KESTREL_SEEDS")
	var days := OS.get_environment("KESTREL_DAYS")
	for word in (seeds if seeds != "" else "1").split(","):
		var starts := DayStarts.of_the_run(t, int(word))
		for day in range(1, (int(days) if days != "" else 1) + 1):
			starts.start(day)
			_a_day(t, "seed %s day %d" % [word, day], starts.city())
			starts.touch_the_steps_on_offer()
			starts.settle()
			starts.run().calendar().finish_day(GameEnums.DayResult.WON)
		starts.stand_down()
	for manner in _walks:
		print("SUMMARY seeds %s, %s: %d walks, %d told, %d told while she was leaving" % [seeds, manner, _walks[manner],
				_told.get(manner, 0), _leaves.get(manner, 0)])
	t.check(true, "ran")

func _a_day(t: TestRunner, day: String, city: City) -> void:
	var events := RunCity.events(city)
	var map := city.map()
	var her := EveryDay._Walker.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.enabled = false
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.global_position = map.doorstep_world_position()
	var focus := FakeViewFocus.new()
	events.use_player(her)
	events.use_view_focus(focus)
	var most := int(OS.get_environment("KESTREL_THINGS")) if OS.get_environment("KESTREL_THINGS") != "" else 6
	var done := 0
	for plan: EventPlan in events.plans().duplicate():
		if done >= most or not plan.is_placed() or plan.is_spent() or not plan.row().thought().may_be_crossed_for():
			continue
		var tile := map.world_to_tile(plan.body_at())
		var runs := Vector2(map.street_runs_along(tile))
		var middle := HerWay._middle_of_her_sidewalk(map, tile, runs.x != 0.0)
		if runs == Vector2.ZERO or middle == INF:
			continue
		done += 1
		var out := -Vector2(map.pavement_inward(tile))
		for along: Vector2 in [runs, -runs]:
			for short_of in SHORT_OF:
				var from := plan.body_at() - along * short_of
				from = Vector2(from.x, middle) if runs.x != 0.0 else Vector2(middle, from.y)
				var ground := map.world_to_tile(from)
				if map.tile_at(ground) != GameEnums.TileType.SIDEWALK or not (map.street_runs_along(ground) == Vector2i.ZERO
						or map.street_runs_along(ground) == map.street_runs_along(tile)):
					continue
				for manner in MANNERS:
					var how := MANNERS[manner]
					_walk(t, "%s %s from %.0f" % [day, plan.row_id(), short_of], manner, map, events, her, camera, focus, plan,
							from + out * how.z, along, out, (along * how.x + out * how.y).normalized())
	events.use_player(null)
	her.free()

func _walk(t: TestRunner, what: String, manner: String, map: CityMap, events: EventManager, her: EveryDay._Walker, camera: Camera2D,
		focus: FakeViewFocus, plan: EventPlan, from: Vector2, along: Vector2, out: Vector2, heading: Vector2) -> void:
	her.global_position = from
	her.facing = along
	her.steers = true
	events.stream_around(from)
	var follow := Rig.FollowCamera.new(camera, Rig.AS_IN_PLAY, Rig._smoothing_speed())
	for i in 20:
		follow.carry(her, along, 0.0, STEP)
	focus.move_to(Stroller.view_centre_of(her), 0.0)
	events.step_what_is_ahead(STEP)
	events.step_the_encounters(STEP)
	var event := events.event_of(plan)
	if event == null or event.is_gone() or events.sees_plainly(event):
		return
	var watch := HintWatch.new()
	watch.use_bus(EventBus)
	watch.setup(EveryDay._Endless.new(), SimulationBuilder.new(Shipped.rows())._hint_watchers(map, events),
			WalkThoughtsBySeed._Pictures.new(), WalkThoughtsBySeed._Signs.new(), WalkThoughtsBySeed._Bubble.new())
	t.add_child(watch)
	watch.set_physics_process(false)
	watch.use_player(her)
	watch.begin_walk(null)
	var key := "a street %s, %s" % ["across the picture" if along.x != 0.0 else "up the picture", manner]
	var told := [false]
	var on_up := func(hint: StringName, _way: Vector2i, about: StringName, thing: int, _called: StringName) -> void:
		if told[0] or thing != event.get_instance_id():
			return
		told[0] = true
		_told[key] = _told.get(key, 0) + 1
		if EveryDay.Rule.leaves_the_side_of(event, her.global_position, her.facing, along, map):
			_leaves[key] = _leaves.get(key, 0) + 1
			print("LEAVES %s, %s: %s/%s at %v from her on %s, she faces %v" % [what, key, hint, about,
					(event.body_position() - her.global_position).round(),
					GameEnums.TileType.keys()[map.tile_at(map.world_to_tile(her.global_position))], her.facing.snappedf(0.01)])
	EventBus.thought_put_up.connect(on_up)
	var seen := false
	var there := false
	for i in TICKS:
		focus.move_to(Stroller.view_centre_of(her), 0.0)
		events.step_what_is_ahead(STEP)
		events.step_the_encounters(STEP)
		watch._physics_process(STEP)
		if not is_instance_valid(event) or event.is_gone():
			break
		seen = seen or events.sees_plainly(event)
		var across := (her.global_position - from).dot(out)
		there = there or absf(across) > (110.0 if heading.dot(out) > 0.0 else 60.0)
		var way := along if there else heading
		her.facing = her.facing.rotated(clampf(angle_difference(her.facing.angle(), way.angle()), -TURNS * STEP,
				TURNS * STEP)).normalized()
		follow.carry(her, her.facing, 0.0, STEP)
		# The houses hold her on her sidewalk: she slants into them and goes straight on.
		her.global_position += (along * way.dot(along) if manner.begins_with("into") else way) * Tuning.WALK_SPEED * STEP
		if not map.is_walkable(map.world_to_tile(her.global_position)):
			break
	EventBus.thought_put_up.disconnect(on_up)
	watch.free()
	if seen:
		_walks[key] = _walks.get(key, 0) + 1
