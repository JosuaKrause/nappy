extends RefCounted
## How the old game's cars drive: a day of a city begun as the game begins it, its crowd made, and stepped by the crowd's
## own step with the picture and the crowd's box going a written way (`walks.gd`, which says that way and the ground of a
## day). `crates/crowd/src/cars/tests/old_game.rs` makes the same crowd, its keeper's whole step included, and holds each
## car to these at every step.
##
## **Given and not asked**: the ground a day shuts and the bodies on it, the booms and the huts.
##
## **Asked**: of each car after each step its place, its lane, its pace, how it moves on the picture, what is before it and
## how fast that goes, what it waits for (a junction, a boom, people), how long it has stood, its turn with how far it is in
## it, and the box it holds. Of all walkers where they are, in one number, so that a difference which began with one of them
## shows as that.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const CityFile := preload("../facts/city_file.gd")
const Answers := preload("../base/asking.gd").Answers
const Walks := preload("walks.gd")
const STEP := 1.0 / 30.0


## One run. `has_all` keeps every car's numbers of every step; without it a step has one number made of them all.
class Run:
	extends RefCounted
	var name := ""
	var city_seed := 0
	var day := 1
	## How many cars, 0 for as many as the day has.
	var cars := 0
	var has_walkers := false
	var steps := 0
	var has_all := true

	func _init(called: String, seed_value: int, on: int, count: int, walkers: bool, length: int, all: bool) -> void:
		name = called
		city_seed = seed_value
		day = on
		cars = count
		has_walkers = walkers
		steps = length
		has_all = all


func record(root: Node, folder: String, is_large: bool) -> void:
	var runs: Array[Run] = []
	if is_large:
		runs.append(Run.new("one-4242-1", 4242, 1, 1, false, 1800, true))
		for seed_value: int in [4242, 4245, 4247]:
			for day: int in [1, 5, 9]:
				runs.append(Run.new("cars-%d-%d" % [seed_value, day], seed_value, day, 0, false, 1800, true))
				runs.append(Run.new("day-%d-%d" % [seed_value, day], seed_value, day, 0, true, 1800, true))
		# A car meets somebody on the very step another car lets him go on. No file of `facts` has this city.
		runs.append(Run.new("day-4248-3", 4248, 3, 0, true, 900, true))
		_keep_the_city(4248, folder)
	else:
		runs.append(Run.new("one-4242-1", 4242, 1, 1, false, 600, true))
		runs.append(Run.new("cars-4247-5", 4247, 5, 0, false, 900, false))
		runs.append(Run.new("day-4242-1", 4242, 1, 0, true, 900, false))
		runs.append(Run.new("day-4245-9", 4245, 9, 0, true, 900, false))
	var only := OS.get_environment("ONLY")
	for run in runs:
		if only == "" or run.name.begins_with(only):
			_drive(root, run, folder)


func _keep_the_city(seed_value: int, folder: String) -> void:
	var writer := CityFile.new()
	var file := FileAccess.open(folder.path_join("city-%d.json" % seed_value), FileAccess.WRITE)
	file.store_string(writer.written(writer.made(seed_value), seed_value))


func _drive(root: Node, run: Run, folder: String) -> void:
	var o := Answers.new()
	var walks := Walks.new()
	var map := CityFile.new().made(run.city_seed)
	var city: City = RunCity.new_city(CITY_SCENE)
	root.add_child(city)
	var view := Walks.MovingView.new()
	var builder := RunCity.new_builder(map.lattice())
	builder.use_the_crowds_screen(view, CrowdTiming.new())
	RunCity.build(city, RunCity.started_run(run.city_seed), map, builder)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), run.day)
	var closures := RandomNumberGenerator.new()
	closures.seed = hash("crowd-closures:%d:%d" % [run.city_seed, run.day])
	city.start_day(state, run.day, closures)
	var crowd := RunCity.crowd(city)
	var at := map.doorstep_world_position()
	view.look_at(at)
	var focus := FakeCrowdFocus.new(at)
	crowd.use_focus(null)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("crowd-cars:%d:%d" % [run.city_seed, run.day])
	var draws_from := rng.seed
	var of_the_day := Tuning.crowd_cars(Tuning.act_for_day(run.day))
	var many := run.cars if run.cars > 0 else of_the_day
	var walkers_by := 1.0 if run.has_walkers else 0.0
	var cars_by := float(many) / float(of_the_day)
	crowd.start_day(run.day, rng, at, true, false, false, walkers_by, cars_by)
	var gates := city.streets().region_plan().gate_states()
	crowd.set_gates(gates)
	crowd.use_focus(focus)

	o.whole(run.city_seed)
	o.whole(run.day)
	o.whole(run.steps)
	o.yes(run.has_all)
	walks._ground(o, map, city.streets(), city._roads_dug_up(city.streets().closures()))
	o.whole(crowd.door_holds().size())
	for hut in crowd.door_holds():
		o.place(hut.stands_at())
	o.whole(gates.size())
	for gate in gates:
		o.place(gate.ground_point())
		o.yes(gate.holds_cars())
	o.place(at)
	o.whole(draws_from)
	o.number(walkers_by)
	o.number(cars_by)
	crowd._sort_by_kind()
	var walkers := crowd._walkers.duplicate()
	var cars := crowd._cars.duplicate()
	assert(cars.size() == many)
	o.whole(walkers.size())
	o.whole(cars.size())
	_write(o, walks, walkers, cars, run.has_all)
	for step in range(1, run.steps + 1):
		at = walks._her_next_place(at, map, step, run.steps)
		view.look_at(at)
		focus.move_to(at)
		o.place(at)
		crowd.step(STEP)
		_write(o, walks, walkers, cars, run.has_all)
	var file := FileAccess.open(folder.path_join(run.name + ".drive"), FileAccess.WRITE)
	file.store_buffer(o.bytes.data_array)
	file.close()
	print("%s: %d walkers, %d cars, %d steps, %d bytes" % [run.name, walkers.size(), cars.size(), run.steps,
			o.bytes.data_array.size()])
	city.free()


func _write(o: Answers, walks: Walks, walkers: Array, cars: Array, has_all: bool) -> void:
	var on_foot := Answers.new()
	for walker: CrowdAgent in walkers:
		on_foot.place(walker.position)
		on_foot.whole(walker.lane_key())
		on_foot.number(walker.speed())
	o.whole(walks._in_one(on_foot))
	var all := o if has_all else Answers.new()
	for car: CrowdAgent in cars:
		_car(all, car)
	if not has_all:
		o.whole(walks._in_one(all))


func _car(o: Answers, car: CrowdAgent) -> void:
	var lane := car.lane()
	var strategy: CarStrategy = lane.strategy()
	o.place(car.position)
	o.whole(car.lane_key())
	o.number(car.speed())
	o.place(car.velocity())
	o.number(lane.gap_ahead())
	o.number(lane.leader_speed())
	o.number(lane.junction_hold())
	o.number(lane.gate_hold())
	o.yes(strategy.waits_for_people())
	o.yes(strategy.has_its_turn())
	o.number(strategy.has_stood_before_the_junction())
	var held := car.box_held()
	o.cell(Vector2i(held.x, held.y))
	o.whole(held.z & 3)
	var turn := lane.turn()
	o.yes(turn != null)
	if turn != null:
		o.cell(turn.junction_box())
		o.whole(car.turn_lane_key())
		o.number(turn.length())
		o.number(turn.distance_travelled())
		o.number(lane.turn_run_up())
