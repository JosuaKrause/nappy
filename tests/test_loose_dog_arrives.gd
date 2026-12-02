extends RefCounted
## **A loose dog sent from behind her arrives and runs past, or is retired out of sight.**
## *(sunny-hedgehog, 2026-09-27: "a loose dog that spawns behind me never arrives it stays offscreen
## indefinitely".)* The director sends the dog ahead of her; she may then turn round, or run. Run over
## a generated map through `EventsAhead._send_down_her_line()`, the dog sent from behind her while she
## stands, while she walks away at `Tuning.WALK_SPEED` (it closes on her at 40px/s) and while she
## runs away at `Tuning.RUN_SPEED` (it cannot). The first two must reach her and be gone; the third,
## sent from the furthest the director sites it, must be retired once it is out of sight and not
## closing, rather than run its whole route there — which is what a check on `main` fails.
##
## **The subject is the event manager and what it sends**, so it is built over a copy of the generated
## city's map and no city (`tests/fixtures/street_events.gd`): the dog's line, and the solid across it on
## seed 4242, are the streets' and the siting's own, and nothing else of a city is read.

const MapCache := preload("res://tests/city_map_cache.gd")
## The run's seed. Where each dog runs is chosen clear of the day's bodies (`_on_a_clear_line()`),
## whatever the seed's draw stands on the arterial.
const RUN_SEED := 2
## The engine's clock for the walks: each physics tick carries `1 / Engine.physics_ticks_per_second
## * Engine.time_scale` seconds, so the stretch is sped up and put back after it.
const FAST_SCALE := 3.0
## How near it comes to count as having reached her, px: her body and its own.
const REACHED := 40.0
## Seconds between two forced dogs: short, so the first is sent within the walk toward it.
const FORCED_INTERVAL := 1.0
## Game seconds the walk toward the dog may take before it is sent, and the ones after the turn.
const SEND_WITHIN := 20.0
const AFTER_THE_TURN := 25.0
## Game seconds the far dog is watched for: the check is that it is retired within 7.
const RUN_AWAY_FOR := 10.0

var _events: EventManager
var _map: CityMap
var _run: RunState
## Today's streets the manager plans each day against, begun before each (`RigStreets.begin()`).
var _streets := DayStreets.new()
var _rig: Stroller

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	_run = RunState.new()
	_run.start_run(RUN_SEED)
	_map = MapCache.of(4242)
	_events = StreetEvents.over(t, _map, _run, _streets)
	_rig = Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.enabled = false
	_rig.add_child(camera)
	t.add_child(_rig)
	_rig.set_physics_process(false)
	_events.use_player(_rig)
	for speed: float in [0.0, Tuning.WALK_SPEED]:
		_start_the_day(true)
		_rig.global_position = _on_a_clear_line(_rig.global_position)
		var seen := await _meet_and_turn(t, speed)
		t.check(seen["sent"],
				"the director sent a loose dog down her line, she going away at %.0fpx/s" % speed)
		if not seen["sent"]:
			continue
		t.check(seen["finished"], "a dog sent from behind her, she going away at %.0fpx/s, is over" % speed)
		t.check(seen["closest"] < REACHED, "and it reached her (%.0fpx at its nearest)" % seen["closest"])
	_start_the_day(false)
	var far := _send_from_behind_far()
	var far_run := await _run_away(t, far, Tuning.RUN_SPEED)
	t.check(not far_run["left"],
			"the dog was retired where it stood, not walked off by leaving its route first")
	t.check(far_run["over_at"] < 7.0,
			"a dog she runs away from, sent from behind the furthest out, is retired within 7s (%.1fs)"
			% far_run["over_at"])
	var out_of_sight := Shipped.rows().by_id("loose_dog").out_of_sight_beyond()
	t.check(far_run["gap_when_over"] > out_of_sight,
			"and out of sight, nothing it draws on the screen, its lead included (%.0fpx from her, past %.0fpx)"
			% [far_run["gap_when_over"], out_of_sight])
	t.check(far_run["distance_to_route_end"] > Tuning.TILE_SIZE,
			"before it ran its route out")
	_rig.free()
	_events.free()

## Starts the day over on day `RUN_TAUGHT_DAY + 2` with the director forced to owe the loose dog
## every `FORCED_INTERVAL` seconds, or with nothing forced.
func _start_the_day(forced: bool) -> void:
	_events.force("loose_dog" if forced else "", FORCED_INTERVAL if forced else 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var consumed: Array[String] = []
	var spec := DaySpec.for_day(Tuning.RUN_TAUGHT_DAY + 2)
	RigStreets.begin(_streets, _map, spec)
	_events.start_day(spec, rng, consumed)
	# Every unit drawn first: the stretch each dog runs is chosen clear of the day's bodies
	# (`_on_a_clear_line()`), so every body the day stands has to stand before it is chosen.
	_events.draw_the_ground_round(Vector2.ZERO, INF)
	_rig.global_position = CrowdLanes.arterial_pavement(_map)
	_rig.velocity = Vector2.ZERO

## A dog placed as far out behind her (`Vector2.DOWN`, she heads up) as the director ever sites one,
## 700px, rather than just out of sight. She stands where the dog's line is clear (`_on_a_clear_line()`),
## since what is checked is the retiring of a dog she outruns, not one a body turns off its route.
func _send_from_behind_far() -> EventInstance:
	var def := Shipped.rows().by_id("loose_dog")
	_rig.global_position = _on_a_clear_line(_rig.global_position)
	var her := _rig.global_position
	var place := her + Vector2.DOWN * 700.0
	var path := PendingWarning.route_down_her_line(null, place, her, Vector2.DOWN)
	var made := _events.spawn_extra(def, path[0], path)
	made.restore(EventSave.new(EventSpawner.age_when_warned(def), 0.0))
	return made

## The nearest point up the street from `start` with walkable ground under the dog's whole line and
## no body the day placed within two tiles of it: the day's own draw decides what stands on any one
## stretch of the arterial, so the stretch is chosen rather than the draw. `start` itself where no
## such point is found within a few blocks.
func _on_a_clear_line(start: Vector2) -> Vector2:
	var bodies: Array[Vector2] = []
	for plan in _events.plans():
		if plan.is_placed() and plan.obstructs():
			bodies.append(plan.placed_at())
	for step in 64:
		var her := start + Vector2.UP * Tuning.TILE_SIZE * step
		var clear := true
		var along := 0.0
		while clear and along <= 800.0:
			var at := her + Vector2.DOWN * along
			clear = _map.is_walkable(_map.world_to_tile(at))
			for body in bodies:
				clear = clear and body.distance_to(at) > Tuning.TILE_SIZE * 2.0
			along += Tuning.TILE_SIZE * 0.5
		if clear:
			return her
	return start

## Lets real physics ticks pass, one a frame, with her walking down the street by hand (the rig's
## own physics is off) until the director sends a loose dog down her line, ahead of her; then she
## turns round and goes up at `speed`. The manager sends and steps the dog on its own ticks. Answers
## the dog and how near it came to her.
func _meet_and_turn(t: TestRunner, speed: float) -> Dictionary:
	var step := 1.0 / Engine.physics_ticks_per_second * FAST_SCALE
	var seen := {"dog": null, "sent": false, "closest": INF, "finished": false}
	var before := _events.instances().duplicate()
	var each := func(_n: int) -> void:
		if not seen["sent"]:
			_rig.velocity = Vector2.DOWN * Tuning.WALK_SPEED
			_rig.global_position += _rig.velocity * step
			for instance in _events.instances():
				if instance.row_id() == "loose_dog" and not before.has(instance):
					seen["dog"] = instance
					seen["sent"] = true
			return
		_rig.velocity = Vector2.UP * speed
		_rig.global_position += _rig.velocity * step
		if seen["finished"]:
			return
		var dog: EventInstance = seen["dog"]
		if not is_instance_valid(dog) or dog.is_gone():
			seen["finished"] = true
			return
		seen["closest"] = minf(seen["closest"], dog.global_position.distance_to(_rig.global_position))
	var second := PhysicsTicks.ticks_for(1.0, FAST_SCALE)
	var waited := 0
	while not seen["sent"] and waited < int(SEND_WITHIN):
		await PhysicsTicks.pass_ticks(t, second, each, FAST_SCALE)
		waited += 1
	waited = 0
	while seen["sent"] and not seen["finished"] and waited < int(AFTER_THE_TURN):
		await PhysicsTicks.pass_ticks(t, second, each, FAST_SCALE)
		waited += 1
	return seen

## Lets real physics ticks pass with her running up at `speed`; when `dog` is over, when and how far
## from her. The manager steps the dog in its own ticks.
func _run_away(t: TestRunner, dog: EventInstance, speed: float) -> Dictionary:
	var route_end := dog.walks()[dog.walks().size() - 1]
	var step := 1.0 / Engine.physics_ticks_per_second * FAST_SCALE
	var seen := {"over_at": INF, "gap": INF, "from_end": INF, "dog": dog, "left": false}
	var each := func(n: int) -> void:
		if seen["over_at"] != INF:
			return
		_rig.velocity = Vector2.UP * speed
		_rig.global_position += _rig.velocity * step
		var the_dog: EventInstance = seen["dog"]
		if is_instance_valid(the_dog) and the_dog.is_on_its_way_out():
			seen["left"] = true
		if not is_instance_valid(the_dog) or the_dog.is_gone():
			seen["over_at"] = (n - 1) * step
			return
		seen["gap"] = the_dog.global_position.distance_to(_rig.global_position)
		seen["from_end"] = the_dog.global_position.distance_to(route_end)
	await PhysicsTicks.pass_ticks(t, PhysicsTicks.ticks_for(RUN_AWAY_FOR, FAST_SCALE), each, FAST_SCALE)
	return {"over_at": seen["over_at"], "gap_when_over": seen["gap"],
			"distance_to_route_end": seen["from_end"], "left": seen["left"]}
