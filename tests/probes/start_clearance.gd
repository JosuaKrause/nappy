extends RefCounted
## Measurement probe for the start's clearance (`EventScheduler.clearance_around_her()`): **what each
## day places, row by row, and which lethal rows stand within reach of where she steps out**, for
## the runs of seeds `SEEDS`, days `FIRST_DAY` to the last, each day started as the game starts it
## (`DayStarts`). Not a suite: it prints, runs only by name,
##
##     tools/test.sh probes/start_clearance.gd
##
## and is read on main and on a branch to say what a change to the placement moves. Prints, per day
## started, `DAY seed day placed lethal` (the placed plans, and the lethal ones among them),
## `NEAR seed day row d clearance` for each lethal row inside its clearance of her start, and
## `PLAN seed day row x y` for every placed plan, which a diff of two runs reads.

const FIRST_DAY := 4
## Twenty runs, 5000 to 5019, then the two runs the item names.
const SEEDS: Array[int] = [5000, 5001, 5002, 5003, 5004, 5005, 5006, 5007, 5008, 5009, 5010, 5011,
		5012, 5013, 5014, 5015, 5016, 5017, 5018, 5019, 5024, 1234567]

var _seed := 0

func run(t: TestRunner) -> void:
	var last := Tuning.RUN_LENGTH_DAYS
	for seed_value in SEEDS:
		_seed = seed_value
		await DayStarts.play(t, seed_value, last, _read)
	t.check(true, "start clearance probe ran")

func _read(day: int, city: City) -> void:
	if day < FIRST_DAY:
		return
	var start := city.map().stepping_out_position()
	var placed := 0
	var lethal := 0
	for plan in RunCity.events(city).plans():
		if not plan.is_placed():
			continue
		placed += 1
		print("PLAN %d %d %s %d %d" % [_seed, day, plan.row_id(), roundi(plan.placed_at().x),
				roundi(plan.placed_at().y)])
		if not plan.row().ends_the_day():
			continue
		lethal += 1
		var clearance := EventScheduler.clearance_around_her(plan.row())
		var distance := plan.placed_at().distance_to(start)
		if distance <= clearance:
			print("NEAR %d %d %s d=%d clearance=%d" % [_seed, day, plan.row_id(), roundi(distance),
					roundi(clearance)])
	print("DAY %d %d %d %d" % [_seed, day, placed, lethal])
