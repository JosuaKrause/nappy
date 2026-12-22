extends RefCounted
## **How often a car ends a walk over the road**, walked the ways people walk it, on the traffic of days 1 to 14. It asks
## nothing a branch could have renamed, so the same file runs on main and on a branch and the lines are compared:
##
## - `looks first`: she waits at the curb for a gap long enough to cross in, then walks straight over;
## - `heeds the horn`: she steps off without looking, and walks to the nearer curb when a car sounds its horn at her;
## - `never looks`: straight over whatever comes, which nobody owes her a crossing for;
## - `at the crosswalk`: she waits two seconds at the curb of a crosswalk of a street that gives way, and walks over it;
## - `at the light`: at a crosswalk of the main road, whose cars stop for the light alone, she sets off as it turns for her;
## - `along the curb`: down the sidewalk with her middle 2px from its edge.
##
## One `HONEST_WALK_JSON` line a city, day and way: `tries`, `struck`, `over` (got across, or to the end), `stuck` (neither
## in `TRY_SECONDS`), and `through`: the ticks a car stood or drove on her ground with nothing happening. `PROBE_SEEDS`,
## `PROBE_DAYS` and `PROBE_WAYS` (comma-separated) choose the cities, days and ways, `PROBE_TRIES` the tries of each. Cars
## that stand stop her where the code has them solid, and she walks round them, behind them first. Every strike has a
## `HONEST_WALK_STRIKE` line with the car and its street, and every stuck try a `HONEST_WALK_STUCK` one. `PROBE_TRACE=1`
## prints every tick's cars near her.
##
## Run it with `tools/test.sh probes/speckled_wombat_honest_walks.gd`.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 30.0
const WARMUP := 240
const TRIES := 12
const TRY_SECONDS := 25.0
const WAYS: Array[String] = ["looks first", "heeds the horn", "never looks", "at the crosswalk", "at the light", "along the curb"]
const RUN_SEED := 2
## A car's ground: half its spine and the radius round it.
const SPINE := 11.0
const ROUND := 15.0

var _horn_at_her := false
var _strikes := 0
var _map: CityMap
var _signals: TrafficSignals
## The junction whose crosswalk she walks over, and whether its light has been against her since she came.
var _junction: Vector2i
var _was_red := false
## Whether this tree's cars have a body for her, which came with the strike box going.
var _solid := not ResourceLoader.exists("res://src/crowd/car_strike.gd")

func run(t: TestRunner) -> void:
	var on_horn := func(_at: Vector2) -> void: _horn_at_her = true
	var on_strike := func(_why: String) -> void: _strikes += 1
	EventBus.car_near_miss.connect(on_horn)
	EventBus.hard_fail_triggered.connect(on_strike)
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.set_process(false)
	for city_seed in _listed("PROBE_SEEDS", [4242]):
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, RunCity.started_run(RUN_SEED), CityGenerator.generate(city_seed, Lattices.game()))
		for day in _listed("PROBE_DAYS", [1, 4, 8, 13]):
			for way in WAYS:
				if OS.get_environment("PROBE_WAYS") != "" and not OS.get_environment("PROBE_WAYS").split(",").has(way):
					continue
				print("HONEST_WALK_JSON " + JSON.stringify(_walks(city, her, city_seed, day, way)))
		RunCity.crowd(city).use_player(null)
		RunCity.crowd(city).use_focus(null)
		city.free()
	her.free()
	EventBus.car_near_miss.disconnect(on_horn)
	EventBus.hard_fail_triggered.disconnect(on_strike)
	t.check(true, "ran")

func _listed(name: String, fallback: Array[int]) -> Array[int]:
	if OS.get_environment(name) == "":
		return fallback
	var listed: Array[int] = []
	for part in OS.get_environment(name).split(","):
		listed.append(int(part))
	return listed

func _walks(city: City, her: Stroller, city_seed: int, day: int, way: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("honest-walks:%d:%d:%s" % [city_seed, day, way])
	var tally := {"seed": city_seed, "day": day, "way": way, "tries": 0, "struck": 0, "over": 0, "stuck": 0, "through": 0}
	var crowd := RunCity.crowd(city)
	_map = city.map()
	_signals = city.traffic_signals()
	for i in _listed("PROBE_TRIES", [TRIES])[0]:
		var ends := _ends_of(city.map(), rng, way, i % 2 == 0 or way == "at the light")
		var day_rng := RandomNumberGenerator.new()
		day_rng.seed = rng.randi()
		crowd.start_day(day, day_rng, ends[0])
		crowd.use_player(her)
		crowd.use_focus(StrollerFocus.new(her))
		crowd.use_bus(EventBus)
		_try(crowd, her, ends, way, tally)
	return tally

func _try(crowd: Crowd, her: Stroller, ends: Array[Vector2], way: String, tally: Dictionary) -> void:
	tally["tries"] += 1
	var line := ends[0].direction_to(ends[1])
	her._facing = line
	her.global_position = ends[0]
	her.velocity = Vector2.ZERO
	for tick in WARMUP:
		crowd._physics_process(STEP)
	_strikes = 0
	_horn_at_her = false
	var waits := 60 if way == "at the crosswalk" else 0
	var goal := ends[1]
	var set_off := way != "looks first" and way != "at the light"
	_was_red = false
	for tick in int(TRY_SECONDS / STEP):
		var here := her.global_position
		if not set_off:
			set_off = _has_a_gap(crowd, ends) if way == "looks first" else _the_light_turns_for_her()
		var going := Vector2.ZERO
		if way == "heeds the horn" and _horn_at_her and goal == ends[1]:
			goal = ends[1] if here.distance_to(ends[1]) < here.distance_to(ends[0]) else ends[0]
		_horn_at_her = false
		waits -= 1
		if set_off and waits < 0:
			going = here.direction_to(goal)
			her._facing = going if going != Vector2.ZERO else her._facing
			var next := here + going * minf(Tuning.WALK_SPEED * STEP, here.distance_to(goal))
			if _solid and _into_a_standing_car(crowd, here, next, her._facing):
				next = _round_the_car(crowd, here, line, her._facing)
			her.global_position = next
		her.velocity = going * Tuning.WALK_SPEED
		var before := _the_cars_near(crowd, her) if OS.get_environment("PROBE_TRACE") != "" else ""
		crowd._physics_process(STEP)
		if before != "":
			print("HONEST_WALK_TRACE %d her=%s going=%s | %s" % [tick, her.global_position, going, before])
		if _strikes > 0:
			tally["struck"] += 1
			_print_the_strike(crowd, her, ends, way, tick)
			crowd._struck = false
			return
		if _nearest_gap(crowd, her.global_position, false) < -1.0:
			tally["through"] += 1
		if set_off and her.global_position.distance_to(goal) < 1.0:
			tally["over"] += 1
			return
	tally["stuck"] += 1
	print("HONEST_WALK_STUCK way=%s her=%s from=%s to=%s set_off=%s" % [way, her.global_position.round(), ends[0].round(),
			ends[1].round(), set_off])

## Every car within 90px of her: where it is, its speed and each part of her from it, ahead and to its side.
func _the_cars_near(crowd: Crowd, her: Stroller) -> String:
	var told := ""
	for agent in crowd.agents():
		if agent.lane().kind() != CrowdAgent.Kind.CAR or agent.global_position.distance_to(her.global_position) > 90.0:
			continue
		told += "%d at %s speed %.1f:" % [agent.get_index(), agent.global_position, agent.speed()]
		for part: Vector2 in [her.global_position, her.global_position + her._facing * Tuning.PLAYER_BODY_RADIUS]:
			told += " %s" % (part - agent.global_position).rotated(-agent.heading().angle()).snapped(Vector2(0.1, 0.1))
		told += "; "
	return told

## Whether the light by her crosswalk has just turned green for the arm she walks along.
func _the_light_turns_for_her() -> bool:
	var green := _signals.green_for(_junction, false)
	_was_red = _was_red or not green
	return green and _was_red

## A step along the side of the car that stands in her way, toward its back where that is free, or none.
func _round_the_car(crowd: Crowd, here: Vector2, line: Vector2, faces: Vector2) -> Vector2:
	var nearest: CrowdAgent = null
	for agent in crowd.agents():
		if agent.lane().kind() == CrowdAgent.Kind.CAR and (nearest == null
				or agent.global_position.distance_to(here) < nearest.global_position.distance_to(here)):
			nearest = agent
	var aside := line.orthogonal() * (-1.0 if line.orthogonal().dot(nearest.heading()) > 0.0 else 1.0)
	for way: Vector2 in [aside, -aside]:
		var next := here + way * Tuning.WALK_SPEED * STEP
		if not _into_a_standing_car(crowd, here, next, faces):
			return next
	return here

func _print_the_strike(crowd: Crowd, her: Stroller, ends: Array[Vector2], way: String, tick: int) -> void:
	var car := crowd.car_that_struck_her()
	if car == null:
		return
	var vertical := car.travelling_vertically()
	var kind := _map.street_kind_at(vertical, _map.world_to_tile(car.global_position))
	print("HONEST_WALK_STRIKE way=%s tick=%d crosses=%s car_street=%s speed=%.0f turning=%s her=%s from=%s to=%s car=%s heading=%s" % [way,
			tick, "across" if absf(ends[0].x - ends[1].x) > 1.0 else "along", GameEnums.StreetKind.keys()[kind], car.speed(),
			car.is_turning(), her.global_position.round(), ends[0].round(), ends[1].round(), car.global_position.round(), car.heading()])

## Whether that step takes her body, or her stroller pushed the way she `faces`, into a car that stands or the back of one.
func _into_a_standing_car(crowd: Crowd, here: Vector2, next: Vector2, faces: Vector2) -> bool:
	var pram := faces * Tuning.PLAYER_BODY_RADIUS
	for part: Array in [[Vector2.ZERO, Tuning.PLAYER_BODY_RADIUS], [pram, Stroller.PRAM_BODY_RADIUS]]:
		var off: Vector2 = part[0]
		var radius: float = part[1]
		var gap := _nearest_gap(crowd, next + off, true, radius)
		if gap < 0.0 and gap < _nearest_gap(crowd, here + off, true, radius):
			return true
	return false

## How near ground `radius` round `here`, her body's if not said, is to the nearest car's; where `standing`, only
## to one that stops her: that stands, or whose back it is.
func _nearest_gap(crowd: Crowd, here: Vector2, standing: bool, radius := Tuning.PLAYER_BODY_RADIUS) -> float:
	var least := INF
	for agent in crowd.agents():
		if agent.lane().kind() != CrowdAgent.Kind.CAR:
			continue
		var local := (here - agent.global_position).rotated(-agent.heading().angle())
		if standing and agent.speed() > 1.0 and local.x > -SPINE - ROUND:
			continue
		local.x -= clampf(local.x, -SPINE, SPINE)
		least = minf(least, local.length() - ROUND - radius)
	return least

## Whether no car would come within a car's length of her way over while she walks it, each driving on as it does.
func _has_a_gap(crowd: Crowd, ends: Array[Vector2]) -> bool:
	var takes := ends[0].distance_to(ends[1]) / Tuning.WALK_SPEED + 0.5
	var line := ends[0].direction_to(ends[1])
	for agent in crowd.agents():
		if agent.lane().kind() != CrowdAgent.Kind.CAR:
			continue
		var offset := agent.global_position - ends[0]
		var over := offset.dot(line)
		if over < 0.0 or over > ends[0].distance_to(ends[1]):
			continue
		var beside := offset - line * over
		var pace := maxf(agent.speed(), Tuning.CAR_SPEED.x)
		if beside.length() < 60.0 or (beside.dot(agent.heading()) < 0.0 and beside.length() < pace * takes + 60.0):
			return false
	return true

## The two ends of a walk: from curb to curb over a street that runs up or across, in the middle of a block or at its
## crosswalk, each 24px onto its sidewalk; or along a curb for a block.
func _ends_of(map: CityMap, rng: RandomNumberGenerator, way: String, vertical: bool) -> Array[Vector2]:
	var streets := map.lattice().streets(vertical)
	var others := map.lattice().streets(not vertical)
	for attempt in 2000:
		var street := rng.randi_range(2, 8)
		var block := rng.randi_range(2, 7)
		var from := others.end_px(block)
		var to := others.start_px(block + 1)
		var along := lerpf(from, to, 0.5) if not way.begins_with("at the") else _crosswalk(map, vertical, streets, others, street, block)
		var low := streets.start_px(street) + streets.sidewalk_px()
		var high := streets.end_px(street) - streets.sidewalk_px()
		var middle := map.world_to_tile(_at(vertical, along, streets.middle_px(street)))
		if along == INF or map.street_kind(vertical, street, middle.y if vertical else middle.x) == GameEnums.StreetKind.PEDESTRIAN \
				or not (Tile.is_road(map.tile_at(middle)) or map.is_crossing(middle)):
			continue
		var on_the_main_road := map.street_kind(vertical, street, middle.y if vertical else middle.x) == GameEnums.StreetKind.MAIN
		if (way == "at the crosswalk" and on_the_main_road) or (way == "at the light" and not on_the_main_road):
			continue
		_junction = Vector2i(street, block) if vertical else Vector2i(block, street)
		if way == "along the curb":
			return [_at(vertical, from + 20.0, low - 2.0), _at(vertical, to - 20.0, low - 2.0)]
		return [_at(vertical, along, low - 24.0), _at(vertical, along, high + 24.0)]
	return [Vector2.ZERO, Vector2.ONE]

func _crosswalk(map: CityMap, vertical: bool, streets: StreetSection, others: StreetSection, street: int, block: int) -> float:
	var middle := streets.middle_px(street)
	var at := others.end_px(block) - others.sidewalk_px()
	while at < others.start_px(block + 1) + others.sidewalk_px():
		if map.is_crossing(map.world_to_tile(_at(vertical, at + 8.0, middle))):
			return at + 16.0
		at += 8.0
	return INF

func _at(vertical: bool, along: float, across: float) -> Vector2:
	return Vector2(across, along) if vertical else Vector2(along, across)
