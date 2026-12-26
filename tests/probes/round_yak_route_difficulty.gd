extends RefCounted
## Measurement probe of the difficulty reading on her route (`tests/route_difficulty.gd`): the share of the
## events on her route that hunt at the top heat's rung, which the scheduler's suite once held as a rise of
## act IV over act I, and the price of a pass, taken on ten cities for every day, planned the way the
## scheduler's suite plans a day (`GameDawn` on a fresh city, the suite's rng formula on the city's seed).
## Run with `tools/test.sh probes/round_yak_route_difficulty.gd`.
## Prints, for her route's events of the one day (`ROUTE city day ...`) and of each act's days added together
## (`ROUTE city act ...`): `placed priced paid_an_event share_that_ends_or_pursues share_that_hunts`; and
## `CITY city day placed`, every non-ambient event the day placed anywhere in the city.
##
## **It is a measurement, not a test**: a share has no expected result to fail on. The rule it stood in for,
## which rows the acts offer, is `tests/test_events_scheduler.gd`'s
## (`_test_the_late_days_offer_the_top_rungs_hunters`). **Its figures are stale when any of these
## changes**: the catalogue's rows, their days and weights, the declared density (`PlacementDensity`), the
## role-by-view weights (`EventScheduler`), what makes a row a hunter (`Shipped.is_on_the_lethal_rung()`),
## the dawn's phases, the route tree (`RouteTree`, `Corridor`) or the city generator. The last figures are
## in `docs/evidence/gentle-otter-events-measurements-2026-12-13/`.

const CITIES: Array[int] = [4242, 77, 1301, 90210, 90241, 90272, 90303, 90334, 2024, 31337]

func run(t: TestRunner) -> void:
	var difficulty := RouteDifficulty.new()
	for city_seed: int in CITIES:
		var map := CityGenerator.generate(city_seed, Lattices.game())
		var sites := MastSites.compute(Shipped.rows(), map)
		var acts := {}
		for day in range(1, 15):
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("%d:%d" % [city_seed, day])
			var consumed: Array[String] = []
			var dawn: DawnContext = GameDawn.of(DaySpec.for_day(day), rng, map).masts(sites) \
					.spent(consumed).planned()
			var events := dawn.events().placements()
			var read := difficulty.reading(events, map, dawn.corridor(), true)
			print("ROUTE %d day %d %s" % [city_seed, day, _line(read)])
			var placed := 0
			for plan in events:
				if not plan.row().is_ambient() and plan.is_placed():
					placed += 1
			print("CITY %d day %d %d" % [city_seed, day, placed])
			var act := Tuning.act_for_day(day)
			acts[act] = (acts[act] as RouteDifficulty.Reading).plus(read) if acts.has(act) else read
		for act: int in acts:
			print("ROUTE %d act %d %s" % [city_seed, act, _line(acts[act] as RouteDifficulty.Reading)])
	t.check(true, "printed")

func _line(read: RouteDifficulty.Reading) -> String:
	return "%d %d %.3f %.4f %.4f" % [read.placed(), read.priced(), read.paid_an_event(),
			read.share_that_ends_or_pursues(), read.share_that_hunts()]
