extends RefCounted
## **Where she steps out is clear of every lethal row, on the first frame of every day**: no row that
## ends the day stands inside `EventScheduler.clearance_around_her()` (its whole outer radius plus
## half a tile, the radius its "!!" is raised over her at) of the spot a day puts her down on
## (`CityMap.stepping_out_position()`), so no warning shows on her first frame and a player who
## stands still is not charged.
##
## **A real city and the game's own day start, for a stated reason**: whether a lethal row stands
## near her start is a question about what the dawn and the units drawn round her door placed on a
## generated city, the closures and seals of the day included, which a hand-drawn map or a fake
## planner does not hold. Each seed is a run (`DayStarts`): the city of the run, and every day of it
## started by the real `DayDirector` and read on its first frame, with nothing ticking, the way
## `tests/full_run_rig.gd` starts them.
##
## The seeds are runs whose early days stood a charging dog (the dog that waits where it is put until
## she comes close; placed on the map from day 4, days 1 to 3 place none) near her start: 5024's day 5
## stood one inside its notice radius, 1234567's day 4 did before later city changes moved it, and
## 5009's day 4 stands one just outside its clearance. Every day to the last is read, since the clear
## ground is a rule of every day's dawn.

const SEEDS: Array[int] = [5024, 1234567, 5009]

var _seed := 0
var _t: TestRunner
## How many day starts were read, and how many lethal rows they stood between them.
var _days_read := 0
var _lethal_rows_read := 0

func run(t: TestRunner) -> void:
	_t = t
	for seed_value in SEEDS:
		_seed = seed_value
		await DayStarts.play(t, seed_value, Tuning.RUN_LENGTH_DAYS, _read_the_start)
	t.check(_days_read == SEEDS.size() * Tuning.RUN_LENGTH_DAYS,
			"every day of every seed was read (%d)" % _days_read)
	t.check(_lethal_rows_read > 0,
			"and the days placed lethal rows, so the scan asked something (%d)" % _lethal_rows_read)

## What day `day`'s first frame holds: every placed lethal row measured from where she steps out
## against the clearance its own reach asks.
func _read_the_start(day: int, city: City) -> void:
	_days_read += 1
	var start := city.map().stepping_out_position()
	for plan in RunCity.events(city).plans():
		if not plan.is_placed() or not plan.row().ends_the_day():
			continue
		_lethal_rows_read += 1
		var clearance := EventScheduler.clearance_around_her(plan.row())
		var distance := plan.placed_at().distance_to(start)
		_t.check(distance > clearance,
				"seed %d day %d: '%s' stands %d px from where she steps out, outside its %d px clearance"
				% [_seed, day, plan.row_id(), roundi(distance), roundi(clearance)])
