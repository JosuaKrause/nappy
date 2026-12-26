extends RefCounted
## snowy-ferret, Opus probe 3: the crowd under today's plain px, the speeds alone and the one rule: the noise floor on
## the main road's sidewalk, a quiet street running up and one running across; the cars by the street's direction, how
## fast they go on the ground, how many stand, and how many pass one place in a minute.
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEED := 4242
const STEP := 1.0 / 30.0
const SETTLE := 40.0
const MEASURE := 90.0
const MODES := {"today": Vector2(1.0, 1.0), "speeds alone": Vector2(0.643, 1.0), "one rule": Vector2(0.643, 0.643)}
var _city: City

func run(t: TestRunner) -> void:
	for mode: String in MODES:
		var m: Vector2 = MODES[mode]
		UnshortenedGround.use(m.x, m.y)
		var started := RunCity.started_run(SEED)
		_city = RunCity.new_city(CITY_SCENE)
		t.add_child(_city)
		RunCity.build(_city, started, CityGenerator.generate(SEED, Lattices.game()))
		var map := _city.map()
		_at(mode, "main road, up", CrowdLanes.arterial_pavement(map), true, map.main_road_corridor())
		for vertical: bool in [true, false]:
			var q := _quietest(vertical)
			var street := map.lattice().streets(vertical)
			var middle := map.world_size() * 0.5
			var across := street.start_px(q) + street.sidewalk_middle_px(0)
			_at(mode, "quiet street, up" if vertical else "quiet street, across",
					Vector2(across, middle.y) if vertical else Vector2(middle.x, across), vertical, q)
		_city.free()
	UnshortenedGround.use(1.0, 1.0)
	t.check(true, "ran")

func _quietest(vertical: bool) -> int:
	var middle := Tuning.CITY_BLOCKS.x / 2
	var best := -1
	for index in range(middle - 3, middle + 4):
		if _city.map().is_main_road(vertical, index) or _has_a_precinct(vertical, index):
			continue
		if best < 0 or CrowdLanes.busyness_for(_city.map(), vertical, index, true) < CrowdLanes.busyness_for(_city.map(), vertical, best, true):
			best = index
	return best

func _has_a_precinct(vertical: bool, index: int) -> bool:
	for span in _city.map().precinct_stretches():
		if (span.x == 1) == vertical and span.y == index:
			return true
	return false

func _at(mode: String, what: String, at: Vector2, vertical: bool, corridor: int) -> void:
	var crowd := RunCity.crowd(_city)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("sf3:%s" % what)
	crowd.use_focus(null)
	crowd.start_day(1, rng, at)
	for i in int(SETTLE / STEP):
		crowd.step(STEP)
	var floor_sum := 0.0
	var steps := int(MEASURE / STEP)
	var cars := {true: 0.0, false: 0.0}
	var walkers := {true: 0.0, false: 0.0}
	var pace := {true: 0.0, false: 0.0}
	var still := {true: 0.0, false: 0.0}
	var passed := 0
	var was := {}
	var over := 0
	var tight := 0
	for i in steps:
		crowd.step(STEP)
		var got := crowd.sources().total_at(at)
		floor_sum += got
		if got > Tuning.EXCITEMENT_DECAY_WALKING:
			over += 1
		for agent in crowd.agents():
			var up := agent.travelling_vertically()
			if agent.lane().kind() != CrowdAgent.Kind.CAR:
				walkers[up] += 1.0
				continue
			cars[up] += 1.0
			pace[up] += agent.speed()
			if agent.speed() < Tuning.CAR_STOPPED_SPEED:
				still[up] += 1.0
			if up == vertical and agent.lane().corridor_index() == corridor:
				var side := signf((agent.position.y - at.y) if vertical else (agent.position.x - at.x))
				var last: Vector2 = was.get(agent, Vector2.ZERO)
				if last.x != 0.0 and last.x != side and absf((agent.position.y - at.y) if vertical else (agent.position.x - at.x)) < 60.0:
					passed += 1
				was[agent] = Vector2(side, 0.0)
	var cu := maxf(cars[true], 1.0)
	var ca := maxf(cars[false], 1.0)
	print("SF3 %-13s %-21s floor %.2f, over the fall %2d%% | cars up %.1f across %.1f | ground pace up %.0f across %.0f | standing up %2d%% across %2d%% | passing her place a minute %.1f | walkers up %.0f across %.0f"
			% [mode, what, floor_sum / steps, 100 * over / steps, cars[true] / steps, cars[false] / steps,
			pace[true] / cu, pace[false] / ca, int(100.0 * still[true] / cu), int(100.0 * still[false] / ca),
			passed * 60.0 / MEASURE, walkers[true] / steps, walkers[false] / steps])
