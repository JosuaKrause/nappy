extends RefCounted
## Measurement for the crowd at a car crash ("they should still walk through a car accident since the sidewalk is free
## there", PLAYTEST-78): on a day of a city, the crowd is gathered round four crashes in turn, on each kind of street the one
## nearest the main road and the one furthest from it, and everybody who comes to it on either sidewalk is counted: who gets
## past, who turns back, and how long anybody stands there. It asks nothing that only this branch has, so it runs on main too.
## Where somebody stands by the crash, how near the walkers come to him is said as well. Not a suite: it prints and does not
## judge.
##
## `SEED` is the city (24757), `DAY` the day (6), `SECONDS` how long each crash is watched (120).
##
##     SEED=24757 tools/test.sh probes/sunny_trout_crowd_round_the_crash.gd

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 30.0
## Who comes this near the crash along its street has come to it, and who is as far beyond it has passed.
const NEAR := 100.0
## Nearer than this a walker is drawn over somebody who stands: the two of them half as wide as they are drawn.
const IN_HIM := 12.0
## The cars are the first two pieces of a crash, and whoever stands there is after them.
const CARS := 2

func run(t: TestRunner) -> void:
	var city_seed := _said("SEED", 24757)
	var day := _said("DAY", 6)
	var map := CityGenerator.generate(city_seed, Lattices.game())
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, RunCity.started_run(city_seed), map)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	city.start_day(state, day, _numbers("closures", city_seed))
	var consumed: Array[String] = []
	RunCity.events(city).start_day(DaySpec.for_day(day), _numbers("events", city_seed), consumed)
	var main_road := map.lattice().up().middle_px(map.main_road_corridor())
	for across: bool in [false, true]:
		var there: Array[BodyStance] = []
		for plan in RunCity.events(city).plans():
			if plan.row_id() == "car_accident" and BodyStance.of_plan(map, plan).lies_vertically() == across:
				there.append(BodyStance.of_plan(map, plan))
		there.sort_custom(func(one: BodyStance, other: BodyStance) -> bool:
			return absf(one.center().x - main_road) < absf(other.center().x - main_road))
		if there.is_empty():
			continue
		_watch(city, there[0], across, main_road, day)
		if there.size() > 1:
			_watch(city, there[-1], across, main_road, day)
	city.free()
	t.check(true, "ran")

func _watch(city: City, stance: BodyStance, across: bool, main_road: float, day: int) -> void:
	var crowd := RunCity.crowd(city)
	crowd.start_day(day, _numbers("crowd", day), stance.center())
	crowd.set_gates(city.streets().region_plan().gate_states())
	crowd.use_focus(FakeCrowdFocus.new(stance.center()))
	var people := stance.pieces().slice(CARS)
	var half := city.map().lattice().streets(not across).width_px() * 0.5
	# By sidewalk, the one with the lower coordinate first.
	var past := [0, 0]
	var back := [0, 0]
	var stood := 0.0
	var nearest := INF
	var in_him := 0
	# The side each came from while they are near, and where each was a tick ago.
	var came := {}
	var was := {}
	for tick in int(_said("SECONDS", 120) / STEP):
		crowd.step(STEP)
		for agent in crowd.agents():
			if agent.is_car():
				continue
			var off := agent.position - stance.center()
			var along := off.x if across else off.y
			var aside := off.y if across else off.x
			# Who is given up and comes in again elsewhere is somebody else.
			if was.has(agent) and agent.position.distance_to(was[agent]) > 30.0:
				came.erase(agent)
			was[agent] = agent.position
			if absf(aside) > half:
				came.erase(agent)
				continue
			if absf(along) > NEAR:
				if came.has(agent):
					var kept := 1 if aside > 0.0 else 0
					if signf(along) == float(came[agent]):
						back[kept] += 1
					else:
						past[kept] += 1
					came.erase(agent)
				continue
			if not came.has(agent) and absf(along) > NEAR - 10.0:
				came[agent] = signf(along)
			if agent.speed() < 5.0:
				stood += STEP
			for one: StandingPiece in people:
				var away := agent.position.distance_to(one.center())
				nearest = minf(nearest, away)
				if away < IN_HIM:
					in_him += 1
	print("CROWD a street running %s, %.0f px from the main road: past %s, turned back %s, stood %.1f s in all, nearest to somebody who stands %.0f px, in him %d ticks"
			% ["across" if across else "up", absf(stance.center().x - main_road), past, back, stood, nearest, in_him])

func _said(named: String, otherwise: int) -> int:
	return int(OS.get_environment(named)) if OS.get_environment(named) != "" else otherwise

func _numbers(named: String, city_seed: int) -> RandomNumberGenerator:
	var numbers := RandomNumberGenerator.new()
	numbers.seed = hash("%s:%d" % [named, city_seed])
	return numbers
