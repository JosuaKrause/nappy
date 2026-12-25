extends RefCounted
## Whom of the crowd a car of the crowd is driven through, and why (leafy-magpie). Not a suite: it prints.
##
## For each city of `SEEDS` on each day of `DAYS`, with the day's events standing, she stands `SECONDS` long at three corners
## in turn, the crowd's box round her: one of the main road (`main`), and two of junctions no light decides (`side`, `far`).
## A meeting is one walker and one car, from when his middle is inside the ground it stands on until it no longer is, and
## is counted by its cause:
##
## - `a` over the main road, having set out on red; `b` over it on green, by a car that turns; `d` by one that drives on, the
##   light having changed while he was on the road;
## - `c` at a junction with no light; `g` over the side street beside the main road, where the light that lets him go also
##   lets the main road's cars turn;
## - `e` he walked into a car that stands; `f` anything else: a car that turns round in the street, one the crowd put down there.
##
## A `MEET` line each, a `WHO` line a corner. `stand` is the longest a car stood at the head of its queue for no red light
## with a crosswalk within `AT_PAINT` before its nose, and `stands` how many did so for longer than `LONG`; `wait` is the
## longest somebody on foot stood at a curb with no light, `red` at the main road's, `over` how many stepped onto a road, and `ms` the middle tick.
##
##     SEEDS=4242 DAYS=1 tools/test.sh probes/leafy_magpie_who_meets_whom.gd
##
## `AT=8,8;9,7` has her stand at those junctions, three at the most, instead. `CAR_BOX=26,14` measures a checkout whose cars have another size (half as long and wide, in px).

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 30.0
const AT_PAINT := 110.0
const LONG := 10.0
const CAUSES: Array[String] = ["a", "b", "c", "d", "e", "f", "g"]

class OnFoot extends RefCounted:
	var was_at: Vector2
	var stood := 0.0
	var is_on_the_road := false
	var set_out_on_red := false
	var came_on_foot := false

var _car_box := PackedFloat32Array()
var _the_car: GDScript = null

func run(t: TestRunner) -> void:
	var box := OS.get_environment("CAR_BOX")
	if box != "":
		_car_box = PackedFloat32Array([box.get_slice(",", 0).to_float(), box.get_slice(",", 1).to_float()])
	else:
		_the_car = load("res://tests/the_car.gd")
	var seconds := OS.get_environment("SECONDS").to_float() if OS.has_environment("SECONDS") else 60.0
	var all := {}
	for city_seed in _chosen("SEEDS", [4242, 90210, 31337]):
		var map := CityGenerator.generate(city_seed, Lattices.game())
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, RunCity.started_run(city_seed), map)
		for day in _chosen("DAYS", [1, 5, 9]):
			_begin(city, map, city_seed, day)
			var corners := _corners(map, city.traffic_signals())
			for which: String in corners:
				var only := OS.get_environment("ONLY")
				if only != "" and which not in only.split(","):
					continue
				var found := _watch(city, map, city_seed, day, which, corners[which], seconds)
				for key: String in found:
					var was: float = all.get(key, 0.0)
					var here: float = found[key]
					all[key] = maxf(was, here) if key in ["stand", "wait", "red", "ms"] else was + here
		city.free()
	print("WHO all: ", all)
	t.check(true, "measured")

func _chosen(named: String, otherwise: Array[int]) -> Array[int]:
	var said := OS.get_environment(named)
	if said.is_empty():
		return otherwise
	var chosen: Array[int] = []
	for one in said.split(","):
		chosen.append(one.to_int())
	return chosen

func _begin(city: City, map: CityMap, city_seed: int, day: int) -> void:
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	var closures := RandomNumberGenerator.new()
	closures.seed = hash("closures:%d:%d" % [city_seed, day])
	city.start_day(state, day, closures)
	var events := RandomNumberGenerator.new()
	events.seed = hash("events:%d:%d" % [city_seed, day])
	var consumed: Array[String] = []
	RunCity.events(city).start_day(DaySpec.for_day(day), events, consumed)

func _corners(map: CityMap, signals: TrafficSignals) -> Dictionary[String, Vector2i]:
	if OS.has_environment("AT"):
		var chosen: Dictionary[String, Vector2i] = {}
		for at in OS.get_environment("AT").split(";"):
			chosen[["main", "side", "far"][chosen.size()]] = Vector2i(at.get_slice(",", 0).to_int(), at.get_slice(",", 1).to_int())
		return chosen
	var main := map.main_road_corridor()
	var corners: Dictionary[String, Vector2i] = {"main": Vector2i(main, 5)}
	for at: Vector2i in [Vector2i(main - 1, 5), Vector2i(main - 1, 6), Vector2i(main - 2, 5), Vector2i(main - 2, 4), Vector2i(main - 1, 4),
			Vector2i(main + 1, 5), Vector2i(main + 1, 7), Vector2i(main + 2, 6), Vector2i(main + 2, 4), Vector2i(main + 1, 3)]:
		if signals.is_signalled(at) or not _is_a_crossroads(map, at):
			continue
		if not corners.has("side"):
			corners["side"] = at
		elif not corners.has("far") and absi(at.x - corners["side"].x) + absi(at.y - corners["side"].y) > 1:
			corners["far"] = at
	return corners

## Whether all four of its crosswalks are painted.
func _is_a_crossroads(map: CityMap, at: Vector2i) -> bool:
	var box := map.lattice().box_rect(at)
	var painted := 0
	for x in range(box.position.x, box.end.x):
		painted += int(map.is_crossing(Vector2i(x, box.position.y))) + int(map.is_crossing(Vector2i(x, box.end.y - 1)))
	for y in range(box.position.y, box.end.y):
		painted += int(map.is_crossing(Vector2i(box.position.x, y))) + int(map.is_crossing(Vector2i(box.end.x - 1, y)))
	return painted >= 8

func _watch(city: City, map: CityMap, city_seed: int, day: int, which: String, at: Vector2i, seconds: float) -> Dictionary:
	var signals := city.traffic_signals()
	var crowd := RunCity.crowd(city)
	var box := map.grid().rect_of(map.lattice().box_rect(at))
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	her.position = box.position + Vector2(20.0, 20.0)
	city.add_child(her)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d:%s" % [city_seed, day, which])
	crowd.start_day(day, rng, her.position)
	crowd.set_gates(city.streets().region_plan().gate_states())
	crowd.use_focus(FakeCrowdFocus.new(her.position))
	crowd.use_player(her)
	var found := {"stand": 0.0, "stands": 0.0, "wait": 0.0, "red": 0.0, "over": 0.0, "ms": 0.0}
	for cause in CAUSES:
		found[cause] = 0.0
	var afoot: Dictionary[int, OnFoot] = {}
	var met: Dictionary[Vector2i, bool] = {}
	var stood: Dictionary[int, float] = {}
	var history: Dictionary[int, Array] = {}
	var took: Array[float] = []
	for tick in ceili(seconds / STEP):
		var began := Time.get_ticks_usec()
		crowd.step(STEP)
		took.append(float(Time.get_ticks_usec() - began) / 1000.0)
		var cars: Array[CrowdAgent] = []
		for agent: CrowdAgent in crowd.agents():
			if agent.lane().kind() == CrowdAgent.Kind.CAR:
				cars.append(agent)
				_count_a_stand(crowd, map, signals, agent, stood, found)
				if OS.has_environment("MEET"):
					_remember(agent, history)
		for agent: CrowdAgent in crowd.agents():
			if agent.lane().kind() != CrowdAgent.Kind.WALKER:
				continue
			var id := agent.get_instance_id()
			var one: OnFoot = afoot.get(id)
			if one == null:
				one = OnFoot.new()
				one.was_at = Vector2.INF
				afoot[id] = one
			if OS.has_environment("MEET"):
				_remember_him(agent, history)
			var walked := one.was_at.distance_to(agent.position) < 10.0
			var still := one.was_at.distance_to(agent.position) < 0.2
			one.was_at = agent.position
			var on_a_road := Tile.is_road(map.tile_at(map.world_to_tile(agent.position)))
			one.stood = one.stood + STEP if still and not on_a_road and _stands_at_a_curb(agent) else 0.0
			if one.stood > 0.0:
				var street := agent.lane().corridor_index()
				var ahead_of := GiveWay.box_index(map.lattice().cross_streets(agent.travelling_vertically()),
						agent.lane().position_along(), agent.lane().direction())
				var lit := signals.is_signalled(Vector2i(street, ahead_of) if agent.travelling_vertically() else Vector2i(ahead_of, street))
				var kind_of := "red" if lit else "wait"
				found[kind_of] = maxf(found[kind_of] as float, one.stood)
			if OS.has_environment("MEET") and one.stood >= 12.0 and fmod(one.stood, 6.0) < STEP:
				_say_why_he_stands(agent, signals)
			if not on_a_road:
				one.is_on_the_road = false
				continue
			var vertical := agent.travelling_vertically()
			var crossed := agent.lane().corridor_crossed()
			var junction := Vector2i(agent.lane().corridor_index(), crossed) if vertical else Vector2i(crossed, agent.lane().corridor_index())
			var is_lit := crossed >= 0 and signals.is_signalled(junction)
			if not one.is_on_the_road:
				one.is_on_the_road = true
				one.came_on_foot = walked
				one.set_out_on_red = is_lit and not vertical and not signals.walk_is_open(junction)
				found["over"] += 1.0
			for car in cars:
				var pair := Vector2i(id, car.get_instance_id())
				var off := agent.position - car.position
				var is_in := off.length_squared() < 10000.0 and _covers(car, off)
				if not is_in:
					met.erase(pair)
					continue
				if met.has(pair):
					continue
				met[pair] = true
				var why := _why(signals, one, agent, car, junction, is_lit)
				found[why] += 1.0
				if OS.has_environment("MEET"):
					print("MEET %d day %d %s %.1f s %s at %s: walks %s %.0f, car at %s heads %s %.0f turns %s, junction %s" % [city_seed, day, which,
							tick * STEP, why, agent.position.round(), agent.velocity().round(), agent.speed(), car.position.round(),
							car.heading().snappedf(0.01), car.speed(), car.is_turning(), junction])
					var his: WaitAtTheCurb = (agent.lane().strategy() as WalkerStrategy)._at_the_curb
					print("   HIS road %d is one %s asks in %d at it %s lane %d sidewalk %d vertical %s dir %.0f street %d" % [his._road, his._is_a_road, his._asks_in, his._is_at_it,
							agent.lane().lane_index(), his._ground.sidewalk_of(agent.lane().lane_index()), vertical, agent.lane().direction(), agent.lane().corridor_index()])
					print("   his last ticks: %s" % [" | ".join(history[id] as Array)])
					print("   he: out %s way %s ahead %.0f; the car's last ticks: %s" % [his._set_out, his._way != null, his._to_the_curb(agent.lane().position_along()),
							" | ".join(history[car.get_instance_id()] as Array)])
	took.sort()
	found["ms"] = took[floori(took.size() * 0.5)]
	print("WHO %d day %d %s %s: %s" % [city_seed, day, which, at, found])
	crowd.clear()
	her.free()
	return found

## What each car did in its last ticks, for a `MEET` line.
func _remember(car: CrowdAgent, history: Dictionary[int, Array]) -> void:
	var rules: CarStrategy = car.lane().strategy() as CarStrategy
	if not history.has(car.get_instance_id()):
		history[car.get_instance_id()] = []
	var last := history[car.get_instance_id()]
	last.append("%s v%.0f off%.0f J%s room%.0f w%s" % [car.position.round(), car.speed(), car.distance_to_junction(), car.junction_ahead(),
			rules._room_before_people, rules.waits_for_people()])
	if last.size() > 60:
		last.pop_front()

func _remember_him(walker: CrowdAgent, history: Dictionary[int, Array]) -> void:
	var his: WaitAtTheCurb = (walker.lane().strategy() as WalkerStrategy)._at_the_curb
	if not history.has(walker.get_instance_id()):
		history[walker.get_instance_id()] = []
	var last := history[walker.get_instance_id()]
	last.append("%s v%s vertical %s out %s stands %s place %d" % [walker.position.round(), walker.velocity().round(), walker.lane().is_vertical(), his._set_out, his._stands, his._place])
	if last.size() > 60:
		last.pop_front()

## And not in the line before a checkpoint, or anywhere else.
func _stands_at_a_curb(walker: CrowdAgent) -> bool:
	var his: WaitAtTheCurb = (walker.lane().strategy() as WalkerStrategy)._at_the_curb
	return his != null and his.holds()

func _say_why_he_stands(walker: CrowdAgent, signals: TrafficSignals) -> void:
	var at: WaitAtTheCurb = (walker.lane().strategy() as WalkerStrategy)._at_the_curb
	var way := at._way
	var blockers := ""
	if way != null:
		for car: CrowdAgent in at._gap._at.get(way.junction(), []):
			if at._gap._over.look(car, way) and not at._gap._leaves_the_way(car, way, at._gap._is_the_cars_right(way)) or at._gap._turns_round_on_it(car, way):
				blockers += " [car %s v %.0f off %.0f stood %.0f turn %s waits %s]" % [car.position.round(), car.speed(), car.distance_to_junction(),
						car.lane().strategy().has_stood_before_the_junction(), car.is_turning(), car.lane().strategy().waits_for_people()]
	print("WAITS %s at %s up %s dir %.0f, place %d, settled %s, before him %s, aside %.1f, claims %s, lit %s, out %s stands %s goes %.1f yields %.1f asks %d blocked %d ahead %.1f red %s:%s" % [walker.name, walker.position.round(),
			walker.lane().is_vertical(), walker.lane().direction(), at._place, at._settled, at._curbs.has_somebody_before(at._curb, at._place),
			at._aside_left, way.has_waited() if way != null else -1.0, way != null and signals.is_signalled(way.junction()), at._set_out, at._stands, at._goes,
			(walker.lane().strategy() as WalkerStrategy)._yield_left, at._asks_in, walker.lane().blocked_in(), at._to_the_curb(walker.lane().position_along()),
			at._curbs.is_red(walker.lane().is_vertical(), at._road, walker.lane().corridor_index()), blockers])

func _why(signals: TrafficSignals, one: OnFoot, walker: CrowdAgent, car: CrowdAgent, junction: Vector2i, is_lit: bool) -> String:
	var turn := car.lane().turn()
	if not one.came_on_foot or junction.x < 0 or junction.y < 0 or turn != null and turn.junction_box().x < 0:
		return "f"
	if car.speed() < 1.0:
		return "e"
	if not is_lit:
		return "c"
	if walker.travelling_vertically():
		return "g"
	if one.set_out_on_red:
		return "a"
	if car.is_turning() or not car.lane().is_vertical() or car.lane().has_just_turned_in():
		return "b"
	return "d" if not signals.walk_is_open(junction) else "f"

func _count_a_stand(crowd: Crowd, map: CityMap, signals: TrafficSignals, car: CrowdAgent, stood: Dictionary[int, float], found: Dictionary) -> void:
	var id := car.get_instance_id()
	if car.speed() >= 1.0 or car.lane().strategy().is_in_a_pocket() or car.lane().gate_hold() < INF \
			or car.lane().gap_ahead() < 2.0 * _half(car.heading()).x + 40.0 \
			or signals.is_signalled(car.junction_ahead()) and not signals.green_for(car.junction_ahead(), car.lane().is_vertical()):
		stood.erase(id)
		return
	var paint := false
	for px in range(0, int(AT_PAINT), 16):
		paint = paint or map.is_crossing(map.world_to_tile(car.position + car.heading() * (_half(car.heading()).x + px)))
	# One with no room beyond the junction waits for the queue there and not at the crosswalk.
	if not paint or car.distance_to_junction() >= 0.0 and not crowd._can_clear_the_box(car, car.distance_to_junction()):
		return
	var was: float = stood.get(id, 0.0)
	stood[id] = was + STEP
	found["stand"] = maxf(found["stand"] as float, stood[id])
	found["stands"] += float(was < LONG and stood[id] >= LONG)
	if was < LONG and stood[id] >= LONG and OS.has_environment("MEET"):
		var rules: CarStrategy = car.lane().strategy() as CarStrategy
		print("STANDS car at %s heads %s, junction %s %.0f off, holds %.0f, room %.0f, waits for people %s, %.0f s, for her %.0f, turn %s" % [
				car.position.round(), car.heading().snappedf(0.1), car.junction_ahead(), car.distance_to_junction(), car.lane().junction_hold(),
				rules._room_before_people, rules.waits_for_people(), rules.has_stood_before_the_junction(), rules.past_her().room(), car.is_turning()])

func _covers(car: CrowdAgent, off: Vector2) -> bool:
	var half := _half(car.heading())
	return absf(off.dot(car.heading())) < half.x and absf(off.dot(car.heading().orthogonal())) < half.y

func _half(heading: Vector2) -> Vector2:
	if not _car_box.is_empty():
		return Vector2(_car_box[0], _car_box[1])
	return Vector2(_the_car.call("half_length", heading) as float, _the_car.call("half_width", heading) as float)
