extends RefCounted
## gentle-otter: the share of its walls a day keeps from the gatehouse day on, on generated cities: the
## measurement `tests/test_events_scheduler.gd` once held as a tolerance round
## `DaySpec.GATEHOUSE_DAY_WALL_ROW_SHARE`.
## For each city and each day of `DAYS` it plans the day as the game does (`DaySpec.for_day()`) and with
## every wall weighed in full (`wall_row_share` at `1.0`), the suite's way of planning a day (`GameDawn`,
## the rng formula `hash("city:day")`, the city's own mast sites), and counts the placed recurring
## wall-role rows of each. `GENTLE_OTTER_WALLS city C day D full F game G` is one day; `... city C share`
## is the city's kept over full from the gatehouse day on, and `... pooled share` all cities'.
## The hunters' share of the events on her route is `tests/probes/round_yak_route_difficulty.gd`'s.
##
## **It is a measurement, not a test**: the share lands near the setting rather than on it (the bags'
## wall marbles are scaled by it, and a location that would have drawn a wall goes mostly to its empty
## marbles, a few to the rows its ground still accepts), so it has no exact expectation. The rule it stood
## in for, that the dawn hands the spec's share to the bags, is
## `tests/test_events_scheduler.gd`'s (a day whose walls weigh nothing places none), and the bags' own
## scaling is `tests/test_unit_fills.gd`'s. It reads generated cities because a measurement must come from a
## city the generator can produce.
##
## **Its figures are stale when any of these changes**: `DaySpec.GATEHOUSE_DAY_WALL_ROW_SHARE` or
## `Tuning.REGION_WALL_FIRST_DAY`, what makes a row a wall (`EventScheduler.role_for()`,
## `WALL_WORTH_OF_COST`), the declared density (`PlacementDensity`), a row's weight, the bags (`UnitFills`),
## the dawn's phases and rules, or the city generator. Run it again and put the figures in a new folder
## under `docs/evidence/` (the last one is `docs/evidence/gentle-otter-events-measurements-2026-12-13/`).
## Run: tools/test.sh probes/gentle_otter_events_scheduler.gd   (prints GENTLE_OTTER_WALLS lines)

const CITIES: Array[int] = [4242, 77, 1301, 90210, 90241]
const DAYS: Array[int] = [9, 11, 13]

func run(t: TestRunner) -> void:
	var all_full := 0
	var all_game := 0
	for city_seed in CITIES:
		var map := CityGenerator.generate(city_seed)
		var sites := MastSites.compute(Shipped.rows(), map)
		var full_walls := 0
		var game_walls := 0
		for day in DAYS:
			var every_wall := DaySpec.for_day(day)
			every_wall.wall_row_share = 1.0
			var full := _walls_of(_plan(every_wall, map, sites, city_seed, day))
			var game := _walls_of(_plan(DaySpec.for_day(day), map, sites, city_seed, day))
			print("GENTLE_OTTER_WALLS city %d day %d full %d game %d" % [city_seed, day, full, game])
			full_walls += full
			game_walls += game
		print("GENTLE_OTTER_WALLS city %d share %.3f (%d of %d)" % [city_seed,
				float(game_walls) / maxf(1.0, float(full_walls)), game_walls, full_walls])
		all_full += full_walls
		all_game += game_walls
	print("GENTLE_OTTER_WALLS pooled share %.3f (%d of %d), the setting is %.2f" % [
			float(all_game) / maxf(1.0, float(all_full)), all_game, all_full,
			DaySpec.GATEHOUSE_DAY_WALL_ROW_SHARE])
	t.check(true, "printed")

func _plan(spec: DaySpec, map: CityMap, sites: Array[MastSites.Site], city_seed: int,
		day: int) -> Array[EventPlan]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d" % [city_seed, day])
	var consumed: Array[String] = []
	return GameDawn.of(spec, rng, map).masts(sites).spent(consumed).plan().placements()

## How many of `plans` are placed recurring wall-role rows, the rows the bags weigh by the share.
static func _walls_of(plans: Array[EventPlan]) -> int:
	var count := 0
	for plan in plans:
		if plan.role() == GameEnums.BlockerRole.WALL and plan.is_placed() \
				and plan.row().is_of_kind(GameEnums.EventKind.RECURRING):
			count += 1
	return count
