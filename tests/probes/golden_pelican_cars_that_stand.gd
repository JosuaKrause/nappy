extends "res://tests/probes/m152_car_jumps.gd"
## Measurement probe for golden-pelican, the crowd's cars at real size: whether a car stands for good before a lane the day
## has shut close past a junction, where the camera sees it.
##
## For each city of `SEEDS` (six) on days 11 and 13 it finds the lanes of both kinds of street that are shut within the
## first five tiles past a junction, watches `PLACES` (8) of each kind for a minute with the camera there, and prints every
## car on her screen that stood longer than `LONG` seconds with no car, light, box, gate or event figure in front of it, and
## how many reversed where they stood. Nobody stands on these streets.
##
##     SEEDS=31337,4242 tools/test.sh probes/golden_pelican_cars_that_stand.gd

const LONG := 20.0
const STEP_OF := 1.0 / 30.0

func run(t: TestRunner) -> void:
	var said := OS.get_environment("SEEDS")
	var most := OS.get_environment("PLACES").to_int() if OS.has_environment("PLACES") else 8
	var all := [0, 0, 0, 0]
	for word in (said if said != "" else "31337,5150,4242,7,1001,90210").split(",", false):
		var city_seed := word.to_int()
		var map := CityGenerator.generate(city_seed, Lattices.game())
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, RunCity.started_run(RUN_SEED), map)
		for day: int in [11, 13]:
			_begin(city, map, city_seed, day)
			for vertical: bool in [true, false]:
				for place: Vector2 in ([Vector2(176, 4976)] if day == 11 else [Vector2(784, 4352)]) if OS.has_environment("ONLY") else _shut_past_a_junction(map, vertical).slice(0, most):
					var found := _look_at(city, city_seed, day, place)
					all[0] += 1
					for i in 3:
						all[i + 1] += found[i]
		city.free()
	print("STAND in all: %d places, %d cars stood longer than %.0f s with nothing in front, %d sealed in, %d reversed where they stood"
			% [all[0], all[1], LONG, all[2], all[3]])
	t.check(true, "ran")

func _begin(city: City, map: CityMap, city_seed: int, day: int) -> void:
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	var closures := RandomNumberGenerator.new()
	closures.seed = hash("m152-closures:%d:%d" % [city_seed, day])
	city.start_day(state, day, closures)
	var events := RandomNumberGenerator.new()
	events.seed = hash("m152-events:%d:%d" % [city_seed, day])
	var consumed: Array[String] = []
	RunCity.events(city).start_day(DaySpec.for_day(day), events, consumed)

## Where a lane is shut first within five tiles past a junction, by a body that stands in it.
func _shut_past_a_junction(map: CityMap, vertical: bool) -> Array[Vector2]:
	var street := map.lattice().streets(vertical)
	var crossing := map.lattice().cross_streets(vertical)
	var layer := Mover.in_a_lane(vertical, Mover.CLOSED)
	var places: Array[Vector2] = []
	for corridor in 12:
		for junction in 12:
			for way: float in [1.0, -1.0]:
				var line := CrowdLanes.lane_centre(street, corridor, CrowdLanes.road_lane(street, way))
				var from := crossing.end_px(junction) if way > 0.0 else crossing.start_px(junction)
				for row in 5:
					var at := CarTurn.world(vertical, from + way * (row + 0.5) * Tuning.TILE_SIZE, line)
					var tile := map.world_to_tile(at)
					if not map.in_bounds(tile) or not Tile.is_road(map.tile_at(tile)):
						break
					if not map.passable(tile, layer):
						places.append(at)
						break
	return places

## How many cars on her screen stood for good, stood sealed in, and reversed where they stood, in a minute at `place`.
func _look_at(city: City, city_seed: int, day: int, place: Vector2) -> Array[int]:
	var crowd := RunCity.crowd(city)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d:%s" % [city_seed, day, place])
	crowd.start_day(day, rng, place)
	crowd.set_gates(city.streets().region_plan().gate_states())
	crowd.use_focus(FakeCrowdFocus.new(place))
	var stood: Dictionary[int, float] = {}
	var pointed: Dictionary[int, Vector2] = {}
	var found: Array[int] = [0, 0, 0]
	for tick in ceili(60.0 / STEP_OF):
		crowd.step(STEP_OF)
		for car: CrowdAgent in crowd.agents():
			if car.lane().kind() != CrowdAgent.Kind.CAR:
				continue
			var id := car.get_instance_id()
			var off := (car.position - place).abs()
			if off.x > Tuning.VIEW_HALF_EXTENT.x or off.y > Tuning.VIEW_HALF_EXTENT.y:
				stood.erase(id)
				pointed.erase(id)
				continue
			if pointed.has(id) and pointed[id].dot(car.heading()) < -0.5:
				found[2] += 1
				print("STAND seed %d day %d: reversed where it stood at %s, heading %s, near %s, refused %s" % [city_seed, day, car.position, car.heading(), place,
						(car.lane().strategy() as CarStrategy)._turn_refusals])
			pointed[id] = car.heading()
			var drives := car.speed() >= 1.0
			if drives or _something_is_in_front_of(car):
				stood[id] = 0.0
				continue
			var was: float = stood.get(id, 0.0)
			stood[id] = was + STEP_OF
			if was < LONG and stood[id] >= LONG:
				var sealed := car.lane().strategy().is_in_a_pocket()
				found[1 if sealed else 0] += 1
				print("STAND seed %d day %d: at %s, heading %s, near %s, since %.0f s%s, nowhere to turn %s, on a street %s" % [city_seed, day, car.position,
						car.heading(), place, tick * STEP_OF - LONG, ", sealed in" if sealed else "", car.lane().strategy().has_nowhere_to_turn(), car.lane().stands_on_a_street()])
				print("REFUSED ", (car.lane().strategy() as CarStrategy)._turn_refusals)
				_drawn(city.map(), car.position)
	return found

func _drawn(map: CityMap, at: Vector2) -> void:
	var here := map.world_to_tile(at)
	for y in range(here.y - 7, here.y + 8):
		var line := ""
		for x in range(here.x - 12, here.x + 13):
			var tile := Vector2i(x, y)
			var up := not map.passable(tile, Mover.in_a_lane(true, Mover.CLOSED))
			var across := not map.passable(tile, Mover.in_a_lane(false, Mover.CLOSED))
			var road := map.in_bounds(tile) and Tile.is_road(map.tile_at(tile))
			line += "@" if tile == here else ("#" if up and across else "|" if up else "-" if across else "." if road else " ")
		print("MAP ", line)

func _something_is_in_front_of(car: CrowdAgent) -> bool:
	var lane := car.lane()
	return lane.gap_ahead() < TheCar.least_gap(car.heading()) + 60.0 or lane.junction_hold() < INF or lane.gate_hold() < INF \
			or lane.strategy().road_before_a_figure() < INF
