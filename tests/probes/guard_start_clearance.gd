extends "res://tests/test_resistance_traps.gd"
## **Measurement, not a suite**: how far the robber a chalk mark sets at dawn stands from where she
## steps out, over cities and days 6 to the last. Prints `GUARD seed day distance clearance`. Runs only by
## name: `tools/test.sh probes/guard_start_clearance.gd`.

const CITY_SEEDS := 40

## Overrides test_resistance_traps.run.
func run(t: TestRunner) -> void:
	var clearance := EventScheduler.clearance_around_her(Shipped.rows().mark_guard())
	for city_seed in range(1, CITY_SEEDS + 1):
		for day in range(6, Tuning.RUN_LENGTH_DAYS + 1):
			var started := _start_a_guarded_target_day(t, day, city_seed)
			var director: ResistanceDirector = started[0]
			var guard: EventInstance = started[2]
			if guard:
				print("GUARD %d %d %.1f %.1f" % [city_seed, day,
						guard.global_position.distance_to(_city.map().stepping_out_position()), clearance])
			director.free()
	_free_city()
	t.check(true, "measured")
