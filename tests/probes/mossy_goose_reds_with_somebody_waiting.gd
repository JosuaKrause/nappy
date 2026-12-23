extends RefCounted
## How many reds of a light for people on foot show her somebody of the crowd who stands at the curb, and what the ones do
## who do not wait; `ms` is the middle tick of the crowd. Not a suite: it prints. She stands at a corner of the main road,
## and the crowd's box is round her. A red counts as showing somebody where one stands on her screen for a second on end or
## longer, and as having one who comes where one walks toward the main road on it: her screen is what the camera shows of the world with her in its middle (`Tuning.VIEW_HALF_EXTENT` each way). A
## `MET` line names each one a car came to on red.
##
## The share of those who wait is the game's own (`Tuning.CROWD_WAITS_AT_RED`); change it there and run it again. All six
## cities on all four days take long; `NAPPY_REDS_DAYS`, `NAPPY_REDS_SEEDS` and `NAPPY_REDS_STREETS` (which of the streets
## that cross the main road) name others, comma between.
##
##     NAPPY_REDS_DAYS=1,8 tools/test.sh probes/mossy_goose_reds_with_somebody_waiting.gd

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 30.0
const SECONDS := 112.0
const SEEDS: Array[int] = [4242, 90210, 1, 17, 2024, 777]
const DAYS: Array[int] = [1, 4, 8, 12]
const STREETS: Array[int] = [5]

func run(t: TestRunner) -> void:
	for day in _chosen("NAPPY_REDS_DAYS", DAYS):
		var sums := {}
		for seed_value in _chosen("NAPPY_REDS_SEEDS", SEEDS):
			for street in _chosen("NAPPY_REDS_STREETS", STREETS):
				var of_city := _watch(t, seed_value, day, street)
				for key: String in of_city:
					sums[key] = float(sums.get(key, 0.0)) + float(of_city[key])
		print("REDS day %d, all: %s" % [day, sums])
	t.check(true, "measured")

func _chosen(named: String, otherwise: Array[int]) -> Array[int]:
	var said := OS.get_environment(named)
	if said.is_empty():
		return otherwise
	var chosen: Array[int] = []
	for one in said.split(","):
		chosen.append(one.to_int())
	return chosen

func _watch(t: TestRunner, seed_value: int, day: int, street: int) -> Dictionary:
	var map := CityGenerator.generate(seed_value, Lattices.game())
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, RunCity.started_run(seed_value), map)
	var signals := city.traffic_signals()
	var at := Vector2i(map.main_road_corridor(), street)
	var box := map.grid().rect_of(map.lattice().box_rect(at))
	var crowd := RunCity.crowd(city)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	crowd.start_day(day, rng, box.get_center())
	var road := map.lattice().streets(true).road_px()
	var over := Rect2(box.get_center().x - road * 0.5, box.position.y, road, box.size.y)
	var her := Vector2(over.position.x - 20.0, over.position.y + 20.0)
	crowd.use_focus(FakeCrowdFocus.new(her))
	var view := Rect2(her - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
	var found := {"reds": 0, "with one who comes": 0, "with somebody": 0, "one until green": 0, "red ticks": 0, "ticks with somebody": 0,
		"standing ticks": 0, "most": 0, "over on green": 0, "over on red": 0, "met by a car on red": 0, "ms": 0.0}
	var took: Array[float] = []
	var stood := {}
	var on_the_road := {}
	var was_at := {}
	var shown := false
	var comes := false
	var last := 0
	var was_red := false
	for tick in int(SECONDS / STEP):
		var began := Time.get_ticks_usec()
		crowd.step(STEP)
		took.append(float(Time.get_ticks_usec() - began) / 1000.0)
		var red := not signals.walk_is_open(at)
		if red and not was_red:
			shown = false
			comes = false
			stood.clear()
		if was_red and not red:
			found["reds"] += 1
			found["with one who comes"] += 1 if comes else 0
			found["with somebody"] += 1 if shown else 0
			found["one until green"] += 1 if last > 0 else 0
		was_red = red
		var standing := 0
		for agent: CrowdAgent in crowd.agents():
			if agent.lane().kind() != CrowdAgent.Kind.WALKER or agent.travelling_vertically():
				continue
			var id := agent.get_instance_id()
			var place := agent.position
			var way := agent.lane().direction()
			if red and view.has_point(place) and absf(place.y - box.get_center().y) < box.size.y * 0.5 \
					and ((over.position.x if way > 0.0 else over.end.x) - place.x) * way > 0.0:
				comes = true
			if red and agent.velocity() == Vector2.ZERO and absf(place.y - box.get_center().y) < box.size.y * 0.5 \
					and minf(absf(place.x - over.position.x), absf(place.x - over.end.x)) < 200.0 and view.has_point(place):
				standing += 1
				stood[id] = float(stood.get(id, 0.0)) + STEP
				if float(stood[id]) >= 1.0:
					shown = true
			else:
				stood.erase(id)
			# One the crowd puts down on the road, in the morning or at the edge of its ground, has not set out on anything.
			var came_on_foot: bool = was_at.has(id) and (was_at[id] as Vector2).distance_to(place) < 10.0
			was_at[id] = place
			if not over.grow(-4.0).has_point(place):
				on_the_road.erase(id)
				continue
			if not on_the_road.has(id):
				on_the_road[id] = red and came_on_foot
				found["over on red" if red else "over on green"] += 1 if came_on_foot else 0
			elif on_the_road[id] and _is_met(crowd, place):
				on_the_road[id] = false
				found["met by a car on red"] += 1
				print("MET day %d seed %d street %d at %.1f s: %s at %s" % [day, seed_value, street, tick * STEP, agent.velocity(), place])
		if red:
			found["red ticks"] += 1
			found["ticks with somebody"] += 1 if standing > 0 else 0
			found["standing ticks"] += standing
			found["most"] = maxi(found["most"] as int, standing)
			last = standing
	took.sort()
	found["ms"] = took[floori(took.size() * 0.5)]
	print("REDS day %d seed %d street %d: %s" % [day, seed_value, street, found])
	city.free()
	return found

## Whether a car that drives has a walker at `place` within its own ground.
func _is_met(crowd: Crowd, place: Vector2) -> bool:
	for car: CrowdAgent in crowd.agents():
		if car.lane().kind() != CrowdAgent.Kind.CAR or car.speed() < 20.0:
			continue
		var off := place - car.position
		var reaches := TheCar.footprint().half_extents(car.heading()) + Vector2(4.0, 4.0)
		if absf(off.dot(car.heading())) < reaches.x and absf(off.dot(car.heading().orthogonal())) < reaches.y:
			return true
	return false
