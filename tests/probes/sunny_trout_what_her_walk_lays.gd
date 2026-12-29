extends "res://tests/test_resistance_neighbor_walks.gd"
## Measurement for what her own walk lays and is sent, beside another checkout: day 3's fire, a chase ahead of her, whoever
## comes toward her. Not a suite: it prints rather than asserts. Each day is planned and begun as a played day is (the
## neighbor leaves for work, the units round her door draw), and she walks the day's longest route out and home, up to
## `WALK_FOR` seconds, with the manager's own tick running and nobody of the crowd about.
##
## `FROM` and `TO` are the cities, over days 1 to 14. A line `LAID city day second row tile` for each event that had no
## place at dawn and is given one while she walks, `SENT city day second row tile` for each that comes into the world with
## no plan of the day's behind it, and `OWED city day row` for each that still has no place at the end.
##
##     FROM=1 TO=10 tools/test.sh probes/sunny_trout_what_her_walk_lays.gd

const Walks := preload("res://tests/probes/m179_fire_on_her_way.gd")
const A_TICK := 1.0 / 30.0
const WALK_FOR := 240.0

## The ticks walked and the reads of the clock, which the draws ahead of her are budgeted on: counted, so that how busy
## the machine is changes nothing.
var _ticks := 0
var _reads := 0

## Overrides test_resistance_neighbor_walks.run.
func run(t: TestRunner) -> void:
	for seed_value in range(int(OS.get_environment("FROM")), int(OS.get_environment("TO")) + 1):
		for day in range(1, 15):
			_morning_neighbor(t, day, seed_value)
			_walk_the_day(t, day, seed_value)
			_free_the_directors()
	_free_city()
	t.check(true, "ran")

func _walk_the_day(t: TestRunner, day: int, seed_value: int) -> void:
	var events := RunCity.events(_city)
	var walks := Walks.new()
	var route := walks._out_and_back(_city, day)
	if route.size() < 2:
		print("LAID %d %d no route" % [seed_value, day])
		return
	var her := walks._walker(t, route[0])
	events.use_player(her)
	events.use_clock(_a_read_later, func() -> int: return _ticks)
	var unplaced: Array[EventPlan] = []
	for plan in events.plans():
		if not plan.is_placed():
			unplaced.append(plan)
	var known := {}
	for instance in events.instances():
		known[instance.get_instance_id()] = true
	var time := 0.0
	var next := 1
	while next < route.size() and time < WALK_FOR:
		var toward := route[next] - her.global_position
		if toward.length() <= Tuning.WALK_SPEED * A_TICK:
			next += 1
			continue
		her.velocity = toward.normalized() * Tuning.WALK_SPEED
		her.global_position += her.velocity * A_TICK
		events._physics_process(A_TICK)
		time += A_TICK
		_ticks += 1
		for plan in events.plans():
			if not plan.is_placed() and not unplaced.has(plan):
				unplaced.append(plan)
		for plan: EventPlan in unplaced.duplicate():
			if plan.is_placed():
				unplaced.erase(plan)
				print("LAID %d %d %.0f %s %s" % [seed_value, day, time, plan.row_id(),
						_city.map().world_to_tile(plan.placed_at())])
		for instance in events.instances():
			if known.has(instance.get_instance_id()):
				continue
			known[instance.get_instance_id()] = true
			if _has_a_plan(events, instance):
				continue
			print("SENT %d %d %.0f %s %s" % [seed_value, day, time, instance.row_id(),
					_city.map().world_to_tile(instance.global_position)])
	for plan in unplaced:
		print("OWED %d %d %s" % [seed_value, day, plan.row_id()])
	events.use_player(null)
	her.free()

## A clock that is 100 microseconds further each time it is read.
func _a_read_later() -> int:
	_reads += 1
	return _reads * 100

## Whether a plan of the day's stands where `instance` has come into the world, of its row.
func _has_a_plan(events: EventManager, instance: EventInstance) -> bool:
	for plan in events.plans():
		if plan.is_placed() and plan.row_id() == instance.row_id() \
				and plan.placed_at().distance_to(instance.global_position) < 200.0:
			return true
	return false
