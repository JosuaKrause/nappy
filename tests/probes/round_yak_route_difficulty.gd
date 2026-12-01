extends RefCounted
## Measurement probe of the difficulty test on her route: what the scheduler suite's
## difficulty test reads (`tests/route_difficulty.gd`), taken on ten cities (the ramp probe's) for
## every day, planned the way the suite plans a day (`GameDawn` on a fresh city, the suite's rng
## formula on the city's seed). Run with `tools/test.sh probes/round_yak_route_difficulty.gd`. Prints
## `ROUTE city day placed priced paid_an_event share_that_ends_or_pursues`, her route's events of
## the one day, and `ROUTE city act ...` for each act's days added together.

const CITIES: Array[int] = [4242, 77, 1301, 90210, 90241, 90272, 90303, 90334, 2024, 31337]

func run(t: TestRunner) -> void:
	var difficulty := RouteDifficulty.new()
	for city_seed: int in CITIES:
		var map := CityGenerator.generate(city_seed)
		var sites := MastSites.compute(Shipped.rows(), map)
		var acts := {}
		for day in range(1, 15):
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("%d:%d" % [city_seed, day])
			var consumed: Array[String] = []
			var dawn: DawnContext = GameDawn.of(DaySpec.for_day(day), rng, map).masts(sites) \
					.spent(consumed).planned()
			var read := difficulty.reading(dawn.events().placements(), map, dawn.corridor())
			print("ROUTE %d day %d %d %d %.3f %.4f" % [city_seed, day, read.placed(),
					read.priced(), read.paid_an_event(), read.share_that_ends_or_pursues()])
			var act := Tuning.act_for_day(day)
			acts[act] = (acts[act] as RouteDifficulty.Reading).plus(read) if acts.has(act) else read
		for act: int in acts:
			var read: RouteDifficulty.Reading = acts[act]
			print("ROUTE %d act %d %d %d %.3f %.4f" % [city_seed, act, read.placed(),
					read.priced(), read.paid_an_event(), read.share_that_ends_or_pursues()])
	t.check(true, "printed")
