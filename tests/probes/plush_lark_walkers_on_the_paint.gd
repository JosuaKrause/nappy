extends "res://tests/probes/plush_lark_cars_at_crosswalks.gd"
## **How often the crowd's cars drive through its walkers on a crosswalk**, with her standing at the curb of the one nearest
## her door: a minute a day, real ticks. A meeting is one walker and one car that drives (`Tuning.CAR_STRIKE_MIN_SPEED`),
## from when their ground first overlaps on the road until it no longer does.
##
## A `WALKERS` line a day: `ticks` the walker's middle is in a driving car's strike box, `meetings` how many there are,
## `whole` those in which the middle was in that box and not only an edge, `walkers` and `cars` how many different ones;
## `hers` the meetings on her own crosswalk, `near` those within `Tuning.CAR_ZEBRA_SIGHT` of her; and who came to whom:
## `walker first`, the walker was in the car's lane on the paint before the car's nose came to it, `stood` those of them
## where the car stood within two seconds before, `car first` the walker walked into the car's way or side. `stepped` is
## how many walkers stepped onto a road. Run it with
## `tools/test.sh probes/plush_lark_walkers_on_the_paint.gd`; `CARS_DAY`, `CARS_DAYS` and `CARS_SECONDS` as there, and
## `CARS_ONLY` a place.

class Meeting extends RefCounted:
	var whole := false
	var walker_first := false
	var stood := false
	var hers := false
	var near := false

## Overrides plush_lark_cars_at_crosswalks.run.
func run(t: TestRunner) -> void:
	var window := float(OS.get_environment("CARS_SECONDS")) if OS.has_environment("CARS_SECONDS") else 60.0
	var place := OS.get_environment("CARS_ONLY") if OS.has_environment("CARS_ONLY") else "curb"
	await PhysicsTicks.settle(t)
	var all := DAYS.slice(0, int(OS.get_environment("CARS_DAYS")) if OS.has_environment("CARS_DAYS") else DAYS.size())
	if OS.has_environment("CARS_DAY"):
		all = [DAYS[int(OS.get_environment("CARS_DAY"))]]
	for which: Vector2i in all:
		await _count(t, which, place, window)
	t.check(true, "ran")

func _count(t: TestRunner, which: Vector2i, place: String, window: float) -> void:
	var starts := DayStarts.of_the_run(t, which.x)
	starts.run().header().set_day(which.y)
	starts.start(which.y)
	_city = starts.city()
	_crowd = RunCity.crowd(_city)
	_map = _city.map()
	_her = starts.player()
	RunCity.simulation(_city).meet_her(_her)
	_crowd.let_cars_in()
	_path = _path_for(place)
	_her.global_position = _path[0]
	_next = 0
	_wait = 0.0
	var running := {}
	var over: Array[Meeting] = []
	var walkers := {}
	var cars_met := {}
	var ticks := [0, 0]
	# Every walker on a road, and since which tick it has been in each lane it is in; every car's last standing tick, and
	# the tick its nose came to each walker's place.
	var on_road := {}
	var stood_at := {}
	var ahead_since := {}
	await PhysicsTicks.pass_ticks_faster(t, ceili((WARMUP + window) / STEP), 8, func(ran: int) -> bool:
		_walk_her()
		var cars: Array[CrowdAgent] = []
		var afoot: Array[CrowdAgent] = []
		for agent in _crowd.agents():
			if agent.lane().kind() == CrowdAgent.Kind.CAR:
				cars.append(agent)
				if agent.speed() < Tuning.CAR_STOPPED_SPEED:
					stood_at[agent] = ran
			elif _map.is_crossing(_map.world_to_tile(agent.position)) and Tile.is_road(_map.tile_at(_map.world_to_tile(agent.position))):
				afoot.append(agent)
				if not on_road.has(agent):
					on_road[agent] = ran
					ticks[1] += int(ran * STEP >= WARMUP)
		for agent: CrowdAgent in on_road.keys():
			if agent not in afoot:
				on_road.erase(agent)
		var seen := {}
		for walker in afoot:
			for car in cars:
				var off := walker.position - car.position
				if off.length_squared() > 200.0 * 200.0:
					continue
				var along := off.dot(car.heading())
				var aside := absf(off.dot(car.heading().orthogonal()))
				var pair := [walker, car]
				# Where it stands in the car's lane, ahead of its nose.
				if aside <= Tuning.CAR_STRIKE_HALF_WIDTH + 8.0 and along > Tuning.CAR_STRIKE_HALF_LENGTH + 8.0:
					if not ahead_since.has(pair):
						ahead_since[pair] = ran
				if car.speed() < Tuning.CAR_STRIKE_MIN_SPEED:
					continue
				var edge := absf(along) <= Tuning.CAR_STRIKE_HALF_LENGTH + 8.0 and aside <= Tuning.CAR_STRIKE_HALF_WIDTH + 8.0
				if not edge:
					continue
				seen[pair] = true
				if ran * STEP < WARMUP:
					continue
				var meeting: Meeting = running.get(pair)
				if meeting == null:
					meeting = Meeting.new()
					meeting.walker_first = ahead_since.has(pair)
					meeting.stood = stood_at.has(car) and ran - int(stood_at[car]) <= 60
					meeting.near = car.position.distance_to(_her.global_position) <= Tuning.CAR_ZEBRA_SIGHT
					meeting.hers = walker.position.distance_to(_her.global_position) <= 130.0
					running[pair] = meeting
					over.append(meeting)
					walkers[walker] = true
					cars_met[car] = true
				if _is_under_its_front(car, walker.position):
					meeting.whole = true
					ticks[0] += 1
		for pair: Array in running.keys():
			if not seen.has(pair):
				running.erase(pair)
		for pair: Array in ahead_since.keys():
			if not seen.has(pair) and not on_road.has(pair[0]):
				ahead_since.erase(pair)
		return false)
	var said := {"whole": 0, "walker first": 0, "stood": 0, "car first": 0, "hers": 0, "near": 0}
	for meeting in over:
		said["whole"] += int(meeting.whole)
		said["walker first"] += int(meeting.walker_first)
		said["stood"] += int(meeting.walker_first and meeting.stood)
		said["car first"] += int(not meeting.walker_first)
		said["hers"] += int(meeting.hers)
		said["near"] += int(meeting.near)
	print("WALKERS %d day %d %s: ticks %d, meetings %d %s, walkers %d, cars %d, stepped %d" % [which.x, which.y, place, ticks[0],
			over.size(), JSON.stringify(said), walkers.size(), cars_met.size(), ticks[1]])
	starts.stand_down()

## Whether `at` is under the front half of `car`.
func _is_under_its_front(car: CrowdAgent, at: Vector2) -> bool:
	var local := (at - car.position).rotated(-car.heading().angle())
	return local.x >= 0.0 and local.x <= Tuning.CAR_STRIKE_HALF_LENGTH and absf(local.y) <= Tuning.CAR_STRIKE_HALF_WIDTH
