extends RefCounted
## Measurement probe for sandy-walrus (cars come in from the second crossing on, the delivery van's): over
## `grassy_beaver_lessons.gd`'s 144 seeds, day 1 walked from her door to the park along the route's line at her
## walking pace, with the day's events and the whole live crowd, held and let in as the game does it
## (`CarFreeStart`). She never waits for a car, so a car that does not give way strikes her.
##
## Not a suite: it prints rather than asserts. Run by name, one Godot at a time:
##
##     CARS_SEEDS=0:36 tools/test.sh probes/sandy_walrus_cars_at_the_second_van.gd
##
## `CARS_WALK=OBEY` walks as a player who does what each thought says at once and where she stands (`walk_thoughts_by_seed.gd`'s `OBEY`)
## rather than along the line, `CARS_WALK=CROSSWALK` as one who does it at the street's nearer crosswalk, `CARS_NONE_WAITS=1` lets the cars in at the same moment with none waiting before the crosswalk, and `CARS_TRACE=1` prints the
## cars of that street from when the waiting one drives, five times a second.
##
## `CARS_TURN=200:500` has her turn back 200 px short of that curb, walk 500 px back the way she came and come again: `came`, `there`,
## `near` and `passed` are then of the second time, and the line ends in how many she had seen come the first.
##
## `CARS_LIST=1000,1037` walks those seeds instead of that list.
## `CARS_SEEDS` is a range of places in the list of seeds (the first in, the last out), `CARS_PACE` her pace as a
## share of her walk, and `CARS_WAITS` the seconds she stands at the curb of the delivery van's crosswalk. Per seed it prints
## one `CARS` line:
##
## - `drives`, `let in`: how far before that curb the waiting car was told to drive and all cars were let in, in seconds (below 0 after it);
## - `first van`, `dog`: the cars in her picture while she is on the moving van's street, and while the dog
##   walker is on his and not yet behind her (and how long before that curb he is behind her);
## - `came`: the cars she has seen come along the van's street toward that crosswalk, from either side of it, by the time she is at the curb, and `there` how many are in her
##   picture on their way to it then (`near`, how far off the nearest is), `passed` how many of them have driven over it by then;
## - `van street`, `next crossing`: the cars in her picture while she walks the van's street, and while she is in the box at its far end;
## - `popped`: cars that were first there, or were somewhere else a tick before, inside her picture;
## - `in her way`: the cars that stood where she walks in the first 3 s of the crossing (she walks on through them);
## - `stood`: with `CARS_WAITS`, the longest she stood at that curb with no car in her picture coming to the crosswalk, and how
##   many drove over it meanwhile;
## - `a car stood`: the longest one car stood in her picture without a stop in between, in seconds;
## - `struck`: how often a car struck her; `took`, `meter`: the seconds of the walk and the most excited the baby was.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const Rig := preload("res://tests/tutorial_walk_rig.gd")
const Lessons := preload("res://tests/probes/grassy_beaver_lessons.gd")
const STEP := 0.05
## Half her width, in px.
const HER_HALF := 14.0

## A walker who does what each thought says (`WalkThoughtsBySeed`'s `OBEY`), and where she stood each step.
class _Obeying extends WalkThoughtsBySeed.Walk:
	var _stood: Array[Vector2] = []

	## Overrides WalkThoughtsBySeed.Walk._step_the_acts.
	func _step_the_acts() -> void:
		super()
		_stood.append(_player.global_position)

	func stood_at() -> Array[Vector2]:
		return _stood

	## With `CARS_WALK=CROSSWALK`, half way along a street she goes over at the nearer of its two ends rather than where she stands.
	##
	## Overrides WalkThoughtsBySeed.Walk._obey.
	func _obey() -> void:
		var tile := _map.world_to_tile(_player.global_position)
		var streets := _route.lesson_streets()
		var here := -1
		for i in streets.size():
			if streets[i].tile_rect().has_point(tile):
				here = i
		if OS.get_environment("CARS_WALK") != "CROSSWALK" or here < 0:
			super()
			return
		var bands := _map.lattice().sidewalk_bands(streets[here].tile_rect(), streets[here].horizontal)
		var at := _player.global_position
		var middles: Array[Vector2] = []
		for band in bands:
			middles.append(_map.tile_rect_to_world(band).get_center())
		var axis := Vector2.DOWN if streets[here].horizontal else Vector2.RIGHT
		var side := 0 if absf((at - middles[0]).dot(axis)) < absf((at - middles[1]).dot(axis)) else 1
		var ends: Array[Vector2] = []
		for junction: Vector2i in [_route.junctions()[here], _route.junctions()[here + 1]]:
			ends.append(_corner_middle(junction, TutorialRoute._corner(streets[here], side, junction)))
		var nearer := here if at.distance_to(ends[0]) < at.distance_to(ends[1]) else here + 1
		var corner := TutorialRoute._corner(streets[here], 1 - side, _route.junctions()[nearer])
		var points: Array[Vector2] = [ends[nearer - here], _corner_middle(_route.junctions()[nearer], corner)]
		if nearer == here:
			corner = TutorialRoute._corner(streets[here], 1 - side, _route.junctions()[here + 1])
			points.append(_corner_middle(_route.junctions()[here + 1], corner))
		_on_from(_route, points, here + 1, corner, _path[-1])
		_path = points
		_index = 0

var _struck := 0
## How many horns were sounded at her so far.
var _horns := 0

func _on_horn(_at: Vector2) -> void:
	_horns += 1

func _on_struck(_reason: String) -> void:
	_struck += 1

func run(t: TestRunner) -> void:
	var seeds := Lessons._seeds()
	if OS.get_environment("CARS_LIST") != "":
		seeds.clear()
		for one in OS.get_environment("CARS_LIST").split(","):
			seeds.append(int(one))
	var ends := OS.get_environment("CARS_SEEDS").split(":")
	if ends.size() == 2:
		seeds = seeds.slice(int(ends[0]), int(ends[1]))
	EventBus.hard_fail_triggered.connect(_on_struck)
	EventBus.car_near_miss.connect(_on_horn)
	for seed_value in seeds:
		_walk(t, seed_value)
	EventBus.hard_fail_triggered.disconnect(_on_struck)
	EventBus.car_near_miss.disconnect(_on_horn)
	t.check(true, "a probe asserts nothing")

func _walk(t: TestRunner, seed_value: int) -> void:
	_struck = 0
	var obeyed: Array[Vector2] = []
	if OS.get_environment("CARS_WALK") in ["OBEY", "CROSSWALK"]:
		var walk := _Obeying.new(t, seed_value, 1, false, WalkThoughtsBySeed.Mode.OBEY)
		walk.walk()
		obeyed = walk.stood_at()
	var run_state := RunCity.started_run(seed_value)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run_state, CityGenerator.generate(seed_value, Lattices.game()))
	var map := city.map()
	var walks := TutorialWalks.on(map)
	var route := walks.route_for(DaySpec.TutorialWalk.FIRST)
	city.use_tutorial_walks(walks)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), 1)
	city.start_day(state, 1, _rng(seed_value, "closures"))
	var consumed: Array[String] = []
	var events := RunCity.events(city)
	events.start_day(DaySpec.for_day(1), _rng(seed_value, "events"), consumed, map.doorstep_world_position())
	var player := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.enabled = false
	player.add_child(camera)
	var baby := Baby.new()
	baby.name = "Baby"
	player.add_child(baby)
	t.add_child(player)
	player.set_physics_process(false)
	baby.set_physics_process(false)
	player.global_position = map.doorstep_world_position()
	baby.set_world(city)
	baby.reset()
	events.use_player(player)
	var focus := FakeViewFocus.new()
	events.use_view_focus(focus)
	var crowd := RunCity.crowd(city)
	crowd.set_physics_process(false)
	crowd.use_bus(EventBus)
	var let_in := [-1.0]
	var clock := [0.0]
	var driven := [-1.0]
	var told_to_drive := func() -> void:
		if driven[0] < 0.0:
			driven[0] = clock[0]
	var start := _car_free_start(route, map, crowd, func() -> void: let_in[0] = clock[0], told_to_drive)
	crowd.use_car_free_start(start)
	start.hold_now()
	crowd.start_day(1, _rng(seed_value, "crowd"), player.global_position)
	crowd.use_player(player)
	crowd.use_focus(StrollerFocus.new(player))
	var path: Array[Vector2] = obeyed if obeyed.size() > 1 else Rig._to_the_park(city, route)
	var pace := float(OS.get_environment("CARS_PACE")) if OS.get_environment("CARS_PACE") != "" else 1.0
	var waits := float(OS.get_environment("CARS_WAITS")) if OS.get_environment("CARS_WAITS") != "" else 0.0
	var follow := Rig.FollowCamera.new(camera, Rig.AS_IN_PLAY)
	var streets := route.lesson_streets()
	var third := map.tile_rect_to_world(streets[2].tile_rect())
	var toward := route.arrives_at(streets[2])
	var in_axis := Vector2(streets[2].other_end(toward) - toward)
	var box: Rect2i = route.quiet_ground()[2]
	# Where her line goes over the road in the box she comes by: at either arm of it.
	var crosswalk := third.get_center() - in_axis * absf(third.size.dot(in_axis)) * 0.5
	for i in range(1, path.size()):
		if box.has_point(map.world_to_tile(path[i])) and absf((path[i] - path[i - 1]).normalized().dot(in_axis)) < 0.5:
			crosswalk += in_axis * (path[i] - crosswalk).dot(in_axis)
			break
	var traces := OS.get_environment("CARS_TRACE") != ""
	if traces:
		print("PATH seed %d from %s: %s" % [seed_value, player.global_position, path if obeyed.is_empty() else path.slice(0, 1)])
	var at_van_street := [false]
	var curb := [-1.0]
	var came := {}
	var passed := {}
	var there := [0]
	var near := [INF]
	var seen_first := {}
	var seen_dog := {}
	var dog_behind := [-1.0]
	var stood := {}
	var popped := [0]
	var since := [-1.0]
	var struck_before := [0]
	var longest_alone := [0.0]
	var drove_over := [0]
	var in_her_way := {}
	var stands := {}
	var longest_stand := [0.0]
	var on_van_street := {}
	var at_next := {}
	var next_box := map.lattice().box_rect(route.junctions()[3])
	var body := VehicleFootprint.of(VehicleFootprint.CROWD_CAR)
	var most := [0.0]
	var tick := func() -> void:
		var centre := Stroller.view_centre_of(player)
		focus.move_to(centre, 0.0)
		events.step_the_repeats(STEP)
		events.step_what_is_ahead(STEP)
		events.step_the_encounters(STEP)
		crowd._tick_the_crowd(STEP)
		baby._physics_process(STEP)
		most[0] = maxf(most[0], baby.excitement_level())
		clock[0] += STEP
		var her := player.global_position
		if _struck > struck_before[0]:
			struck_before[0] = _struck
			print("STRUCK seed %d %.1f s into the walk, %.1f s after the curb, tile %s, walking %s, lesson street 2 %s" % [seed_value, clock[0],
					clock[0] - curb[0] if curb[0] >= 0.0 else -99.0, map.world_to_tile(her), player.velocity.normalized(),
					streets[2].tile_rect()])
		var tile := map.world_to_tile(her)
		var picture := Rect2(centre - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
		var dog_ahead := false
		for instance in events.instances():
			if instance.row_id() == Rig.ROW and route.is_on_lesson(TutorialLessons.Lesson.NOISE_WITH_LESS_ROOM, tile):
				var off := instance.global_position - her
				dog_ahead = dog_ahead or off.dot(Vector2(route.way_on(tile))) > 0.0
				if dog_behind[0] < 0.0 and off.dot(Vector2(route.way_on(tile))) <= 0.0:
					dog_behind[0] = clock[0]
		# At the curb: the last tick before she is on the van's street's road at the end she comes by.
		if curb[0] < 0.0 and box.has_point(tile) \
				and Tile.is_road(map.tile_at(map.world_to_tile(her + player.velocity.normalized() * 24.0))) \
				and absf(player.velocity.normalized().dot(in_axis)) < 0.5:
			curb[0] = clock[0]
			at_van_street[0] = true
		var now := {}
		for agent in crowd.agents():
			if not agent.is_car():
				continue
			var id := agent.get_instance_id()
			now[id] = agent.position
			var shows := picture.has_point(agent.position)
			# Any of its body, for what must not be seen, and its middle, for what is to be.
			var half := body.half_extents(agent.heading())
			var any_shows := picture.intersects(Rect2(agent.position - half, half * 2.0))
			stands[id] = float(stands.get(id, 0.0)) + STEP if any_shows and agent.speed() < 5.0 else 0.0
			longest_stand[0] = maxf(longest_stand[0], stands[id])
			if any_shows and (not stood.has(id) or (stood[id] as Vector2).distance_to(agent.position) > 40.0):
				popped[0] += 1
			if curb[0] >= 0.0 and clock[0] < curb[0] + 3.0 and agent.speed() < 5.0 \
					and Rect2(agent.position - half, half * 2.0).grow(HER_HALF - 2.0).has_point(her):
				in_her_way[id] = true
			if not any_shows:
				continue
			if streets[0].tile_rect().has_point(tile):
				seen_first[id] = true
			if streets[2].tile_rect().has_point(tile):
				on_van_street[id] = true
			if next_box.has_point(tile):
				at_next[id] = true
			if dog_ahead:
				seen_dog[id] = true
			if not shows:
				continue
			var off := agent.position - crosswalk
			var comes := _comes_to(agent, crosswalk, in_axis)
			if shows and curb[0] < 0.0 and not comes and came.has(id):
				passed[id] = true
			if comes and (curb[0] < 0.0 or curb[0] == clock[0]):
				came[id] = true
				if since[0] < 0.0:
					since[0] = clock[0]
				if curb[0] == clock[0]:
					there[0] += 1
					near[0] = minf(near[0], agent.position.distance_to(her))
		if traces and driven[0] >= 0.0 and (curb[0] < 0.0 or clock[0] < curb[0] + 8.0) and int(roundf(clock[0] / STEP)) % 4 == 0:
			var line := "T horns %d %.1f%s her along %.0f across %.0f tile %s |" % [_horns, clock[0] - driven[0], "*" if curb[0] >= 0.0 else "",
					(her - crosswalk).dot(in_axis), (her - crosswalk).dot(in_axis.orthogonal()), tile]
			for agent in crowd.agents():
				var off := agent.position - crosswalk
				if agent.is_car() and absf(off.dot(in_axis.orthogonal())) < 60.0 and absf(off.dot(in_axis)) < 700.0:
					line += " %d:%.0f%s v%.0f%s" % [agent.get_instance_id() % 1000, off.dot(in_axis), "<" if agent.heading().dot(in_axis) < -0.7 else (">" if agent.heading().dot(in_axis) > 0.7 else "x"),
							agent.velocity().length(), (" SEEN" if picture.has_point(agent.position) else "") + _why(agent)]
			print(line)
		stood.clear()
		stood.merge(now)
		if at_van_street[0]:
			at_van_street[0] = false
			var velocity := player.velocity
			player.velocity = Vector2.ZERO
			var alone := 0.0
			var over := {}
			for _n in int(waits / STEP):
				crowd._tick_the_crowd(STEP)
				var is_alone := true
				for agent in crowd.agents():
					var to_it := (agent.position - crosswalk) if agent.is_car() else Vector2.INF
					if to_it == Vector2.INF or absf(to_it.dot(in_axis.orthogonal())) > 60.0:
						continue
					if _comes_to(agent, crosswalk, in_axis) and picture.has_point(agent.position):
						is_alone = false
					if absf(to_it.dot(in_axis)) < 10.0:
						over[agent.get_instance_id()] = true
				alone = alone + STEP if is_alone else 0.0
				longest_alone[0] = maxf(longest_alone[0], alone)
			drove_over[0] = over.size()
			stood.clear()
			for agent in crowd.agents():
				stood[agent.get_instance_id()] = agent.position
			player.velocity = velocity
	var first_time := -1
	var turn := OS.get_environment("CARS_TURN").split(":")
	if turn.size() == 2:
		var curb_at := _to_the_curb(path, map, box, in_axis)
		var turns_at := curb_at - float(turn[0])
		Rig._along(player, _part_of(path, 0.0, turns_at), tick, follow, Tuning.WALK_SPEED * pace, Callable(), STEP)
		first_time = came.size()
		var back := _part_of(path, turns_at - float(turn[1]), turns_at)
		back.reverse()
		Rig._along(player, back, tick, follow, Tuning.WALK_SPEED * pace, Callable(), STEP)
		path = _part_of(path, turns_at - float(turn[1]), INF)
		for seen: Dictionary in [came, passed]:
			seen.clear()
		curb[0] = -1.0
		since[0] = -1.0
		there[0] = 0
		near[0] = INF
	Rig._along(player, path, tick, follow, Tuning.WALK_SPEED * pace, Callable(), STEP)
	print("CARS seed %d: drives %.1f, let in %.1f s before the curb; first van %d dog %d (behind her %.1f s before); came %d, first %.1f s before, there %d near %.0f in her way %d, passed %d; van street %d, next crossing %d; popped %d struck %d; took %.1f meter %.1f; stood %.0f s, longest with no car coming %.1f, %d over it; a car stood %.1f s%s" % [
			seed_value, curb[0] - driven[0], (curb[0] - let_in[0]) if let_in[0] >= 0.0 else -99.0, seen_first.size(), seen_dog.size(), curb[0] - dog_behind[0],
			came.size(), curb[0] - since[0] if since[0] >= 0.0 else -1.0, there[0], near[0], in_her_way.size(), passed.size(), on_van_street.size(), at_next.size(), popped[0], _struck, clock[0], most[0], waits, longest_alone[0], drove_over[0], longest_stand[0],
			"" if first_time < 0 else "; turned back, had seen %d the first time" % first_time])
	crowd.use_player(null)
	player.free()
	city.free()

## How far along `path` she is at the curb of the van's street, in the box she comes to it by: a step off its road.
static func _to_the_curb(path: Array[Vector2], map: CityMap, box: Rect2i, in_axis: Vector2) -> float:
	var walked := 0.0
	for i in range(1, path.size()):
		var way := path[i - 1].direction_to(path[i])
		var length := path[i - 1].distance_to(path[i])
		if absf(way.dot(in_axis)) < 0.5:
			for step in int(length):
				var at := path[i - 1] + way * step
				if box.has_point(map.world_to_tile(at)) and Tile.is_road(map.tile_at(map.world_to_tile(at + way * 24.0))):
					return walked + step - 1.0
		walked += length
	return walked

## The part of `path` from `from` px along it to `to`, both ends included.
static func _part_of(path: Array[Vector2], from: float, to: float) -> Array[Vector2]:
	var part: Array[Vector2] = []
	var walked := 0.0
	for i in range(1, path.size()):
		var length := path[i - 1].distance_to(path[i])
		if walked + length >= from and part.is_empty():
			part.append(path[i - 1].move_toward(path[i], maxf(from - walked, 0.0)))
		if walked + length >= to:
			part.append(path[i - 1].move_toward(path[i], to - walked))
			return part
		if not part.is_empty():
			part.append(path[i])
		walked += length
	return part

## Whether a car drives along the street of `crosswalk`, which runs along `axis`, toward it, or stands before it so.
static func _comes_to(agent: CrowdAgent, crosswalk: Vector2, axis: Vector2) -> bool:
	var off := agent.position - crosswalk
	return absf(off.dot(axis.orthogonal())) < 60.0 and absf(agent.heading().dot(axis)) > 0.7 \
			and off.dot(axis) * agent.heading().dot(axis) < 0.0

## What holds a car that stands or slows, for the trace.
static func _why(agent: CrowdAgent) -> String:
	var rules := agent.lane().strategy()
	var why := ""
	if agent.lane().junction_hold() < INF:
		why += " box %.0f" % agent.lane().junction_hold()
	if rules.waits_for_people():
		why += " people"
	if rules.past_her().holds_before_the_junction() or rules.past_her().pace() < 130.0:
		why += " her"
	if agent.lane().gap_ahead() < 200.0:
		why += " queue"
	return why

## The car-free start as `DayDirector` makes it, telling `told` when the cars are let in and `told_to_drive` each time cars are
## sent by the crosswalk.
static func _car_free_start(route: TutorialRoute, map: CityMap, crowd: Crowd, told: Callable, told_to_drive: Callable) -> CarFreeStart:
	var crossed := route.street_crossed_with_cars()
	var let_in := func() -> void:
		told.call()
		crowd.let_cars_in()
	var toward := func() -> void:
		if OS.get_environment("CARS_NONE_WAITS") == "":
			crowd.wait_with_a_car_at(crossed, route.arrives_at(crossed))
	var send_by := func(another_follows: bool) -> void:
		told_to_drive.call()
		crowd.send_cars_by(another_follows)
	return CarFreeStart.for_route(route, map.lattice(), crowd.hold_new_cars, let_in, toward, send_by)

static func _rng(seed_value: int, stream: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:1:%s" % [seed_value, stream])
	return rng
