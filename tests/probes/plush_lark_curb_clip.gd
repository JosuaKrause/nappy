extends RefCounted
## Evidence probe for plush-lark, a car does not stand at a crosswalk without end: the real game booted on a day, her put
## at the curb of an ordinary street's crosswalk near her door with the day's own traffic, where she stands while the
## cars wait for her, stands on while they go past her, and crosses once they wait again. `CLIP` lines give the drawn
## frames of the clip's first and last and of her step, how many cars stood within `NEAR` px of her and how many
## went by her in the traffic's turn, so a crosswalk with traffic can be found headless before one is drawn.
##
## Not a suite: it draws rather than asserts. `CLIP_AT` is which crosswalk, counted from her door (0 the nearest), and `CLIP_SETTLE`
## how many seconds the traffic runs before she comes to the curb. With `CLIP_STEPS=1` she does not wait for the second time: in the
## traffic's turn she runs out in front of the first car that goes past her, and the clip begins two seconds before that turn.
##
##     CLIP_AT=2 CLIP_SETTLE=16 godot --path . --resolution 1280x720 --write-movie <folder>/f.png --fixed-fps 30 \
##             res://tests/tests.tscn -- probes/plush_lark_curb_clip.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
## Not day 1, whose first streets are kept free of cars.
const DAY := 2
const NEAR := 220.0
## How much further back than the tile against the road she stands, in px.
const PRAM := 16.0
const TICK := 1.0 / 30.0
## How long into the second wait she starts to cross.
const LOOKS := 3.0

var _main: Node
var _crowd: Crowd
var _her: Stroller

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://plush_lark_curb_clip.json",
			["--seed", str(SEED), "--day", str(DAY), "--player-view", "--no-focus-pause", "--invincible"])
	_main = booted.main
	await Boot.press_title(t, _main)
	await Boot.wait_out_her_door(t, _main)
	var city := Boot.city(_main)
	_crowd = RunCity.crowd(city)
	EventBus.hard_fail_triggered.connect(func(why: String) -> void: print("CLIP the day is lost: ", why))
	_her = Boot.player(_main)
	var all := _crosswalks(city.map())
	print("CLIP the nearest crosswalks: ", all.slice(0, 6).map(func(one: PackedVector2Array) -> Vector2: return one[0]))
	var ends := all[int(OS.get_environment("CLIP_AT"))]
	var over := (ends[1] - ends[0]).normalized()
	# Her pram reaches a head in front of her, so she stands that much further back and it stays off the road.
	ends[0] -= over * PRAM
	# Against the wall she is waited for by nobody, so the street has its ordinary traffic when she comes to the curb.
	_her.reset_at(ends[0] - over * 16.0, over)
	await _pass(t, float(OS.get_environment("CLIP_SETTLE")))
	print("CLIP begins %d at %s" % [Engine.get_frames_drawn(), ends[0]])
	_her.reset_at(ends[0], over)
	var steps_out := OS.has_environment("CLIP_STEPS")
	await _pass(t, CrosswalkWish.HOLDS_SECONDS - (2.0 if steps_out else 0.0))
	print("CLIP cars that stand by her %d" % _cars(true))
	if steps_out:
		print("CLIP begins %d at %s" % [Engine.get_frames_drawn(), ends[0]])
		await _pass(t, 2.0)
		await _step_out_in_front_of_a_car(t, over, ends[1])
		print("CLIP ends %d" % Engine.get_frames_drawn())
		booted.free_all()
		seat.end()
		t.check(true, "ran")
		return
	var before := {}
	var past := 0
	for tick in roundi(CrosswalkWish.GOES_SECONDS / TICK):
		await t.get_tree().physics_frame
		for agent in _crowd.agents():
			if agent.lane().kind() != CrowdAgent.Kind.CAR:
				continue
			var ahead := (_her.global_position - agent.position).dot(agent.heading())
			if before.get(agent, -1.0) > 0.0 and ahead <= 0.0 and agent.position.distance_to(_her.global_position) < NEAR * 0.5:
				past += 1
			before[agent] = ahead
	print("CLIP cars that went by her %d" % past)
	await _pass(t, LOOKS)
	print("CLIP steps out %d, cars that stand %d, that drive %d" % [Engine.get_frames_drawn(), _cars(true), _cars(false)])
	var keys := "move_right" if over.x > 0.5 else "move_left" if over.x < -0.5 else "move_down" if over.y > 0.0 else "move_up"
	Input.action_press(keys)
	for tick in 600:
		await t.get_tree().physics_frame
		if (_her.global_position - ends[1]).dot(over) >= 0.0:
			break
	Input.action_release(keys)
	print("CLIP is over at %s of %s" % [_her.global_position, ends[1]])
	await _pass(t, 2.0)
	print("CLIP ends %d" % Engine.get_frames_drawn())
	booted.free_all()
	seat.end()
	t.check(true, "ran")

## She runs over the road from the moment a car that drives has her between `STEP_FROM` and `STEP_UNTIL` px in front of its middle, in
## whichever lane. Prints how fast it was then, where it stood for her, and whether any of her ground met a front or side that moved.
const STEP_FROM := 25.0
const STEP_UNTIL := 48.0
## One that only sets off from its line is no car that goes past her: it is at least this fast, in px/s.
const DRIVES_AT := 50.0

func _step_out_in_front_of_a_car(t: TestRunner, over: Vector2, far_curb: Vector2) -> void:
	var passes: CrowdAgent = null
	for tick in roundi(CrosswalkWish.GOES_SECONDS / TICK):
		await t.get_tree().physics_frame
		for agent in _crowd.agents():
			var to_her := _her.global_position - agent.position
			var ahead := to_her.dot(agent.heading())
			if agent.lane().kind() == CrowdAgent.Kind.CAR and agent.speed() >= DRIVES_AT and absf(agent.heading().dot(over)) < 0.1 \
					and absf(to_her.dot(over)) < 130.0 and ahead > STEP_FROM and ahead < STEP_UNTIL:
				passes = agent
		if passes != null:
			break
	if passes == null:
		print("CLIP no car went past her")
		return
	print("CLIP steps out %d, %.0f px in front of a car at %.0f px/s, %.0f px over the road from her" % [Engine.get_frames_drawn(),
			(_her.global_position - passes.position).dot(passes.heading()), passes.speed(), (passes.position - _her.global_position).dot(over)])
	var keys := "move_right" if over.x > 0.5 else "move_left" if over.x < -0.5 else "move_down" if over.y > 0.0 else "move_up"
	var touch := VehicleTouch.new(TheCar.footprint())
	var stood_after := -1
	Input.action_press(keys)
	for tick in 240:
		await t.get_tree().physics_frame
		if stood_after < 0 and passes.speed() < 1.0:
			stood_after = tick
			print("CLIP it stands %d ticks later, her %.0f px in front of its middle" % [tick, (_her.global_position - passes.position).dot(passes.heading())])
		if passes.speed() >= 1.0 and touch.there(passes.position, passes.heading()).side_touched(_her.ground()) == VehicleTouch.Touched.FRONT_OR_SIDE:
			print("CLIP touched by it at %.0f px/s" % passes.speed())
		if (_her.global_position - far_curb).dot(over) >= 0.0:
			break
	Input.action_release(keys)
	await _pass(t, 2.0)

func _pass(t: TestRunner, seconds: float) -> void:
	for tick in roundi(seconds / TICK):
		await t.get_tree().physics_frame

func _cars(standing: bool) -> int:
	var count := 0
	for agent in _crowd.agents():
		count += int(agent.lane().kind() == CrowdAgent.Kind.CAR and agent.position.distance_to(_her.global_position) < NEAR
				and (agent.speed() < Tuning.CAR_STOPPED_SPEED) == standing)
	return count

## Each ordinary street's crosswalk, from its one curb to the other, the nearest to her door first: a stroller's half
## from the paint, in the middle of its first tile.
func _crosswalks(map: CityMap) -> Array[PackedVector2Array]:
	var home := map.doorstep_world_position()
	var found: Array[PackedVector2Array] = []
	var size := map.size_in_tiles()
	for y in size.y:
		for x in size.x:
			var tile := Vector2i(x, y)
			if not map.is_crossing(tile):
				continue
			for vertical: bool in [true, false]:
				var across := Vector2i.RIGHT if vertical else Vector2i.DOWN
				if map.street_kind_at(vertical, tile) != GameEnums.StreetKind.ORDINARY or map.is_crossing(tile - across) \
						or not map.is_driveable_at(vertical, tile) or map.tile_at(tile - across) != GameEnums.TileType.SIDEWALK:
					continue
				var end := tile
				while map.is_crossing(end):
					end += across
				if end - tile == across * map.lattice().streets(vertical).road():
					found.append(PackedVector2Array([map.tile_to_world(tile - across), map.tile_to_world(end)]))
	found.sort_custom(func(a: PackedVector2Array, b: PackedVector2Array) -> bool:
		return a[0].distance_to(home) < b[0].distance_to(home))
	return found
