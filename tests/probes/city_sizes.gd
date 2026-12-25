extends RefCounted
## **Which sizes a city can be laid out on** (`CitySizes`), printed: for each choice of settings, over a number of
## seeds, how many attempts the generator needed, how many seeds got no city that keeps every guarantee, why the
## attempts were refused, and how far her doorstep is from calm ground. Not a suite: it prints rather than asserts.
##
##     CITY_SEEDS=20 tools/test.sh probes/city_sizes.gd
##     CITY_SIZES="block=10x13;block=14x14,tile=48x48" CITY_SEEDS=20 tools/test.sh probes/city_sizes.gd
##
## A choice is the settings' own words (`CitySizes.SETTINGS`) with a comma between two settings and a plus sign for
## the comma inside one (`streets-up=80+128`); choices are parted by semicolons. Without `CITY_SIZES` it measures the
## corners of the ranges.
##
## **`CITY_DAYS=1,9,14` plans those days too** on every city that came out, as the game does (its route tree, region wall,
## closures and seals), and prints on how many the calm areas she can still reach from home are fewer than the least a
## day may leave (`ClosurePlanner.MIN_CALM_AREAS_REACHABLE`), as `CITY_SIZES_DAYS`.
##
## Per choice one `CITY_SIZES_OF` line (`cities` that keep every guarantee of the seeds asked, `attempts` a seed on
## average and at most, `walk` the least and the mean walk to calm ground in tiles and the mean in px) and one
## `CITY_SIZES_WHY` line for each reason an attempt was refused, its numbers written as `#`.

const CORNERS := [
	"",
	"block=10x13", "block=12x12", "block=14x14", "block=10x14", "block=14x10",
	"tile=28x28", "tile=48x48", "tile=28x48", "tile=48x28",
	"block=14x14,tile=28x28", "block=14x14,tile=48x48", "block=10x13,tile=48x28",
	"house-rows=4", "house-rows=4,archways=2", "block=10x13,house-rows=4,archways=2",
	"block=12x12,house-rows=4,archways=2", "block=14x14,house-rows=6,archways=2",
	"streets-up=64+64,streets-across=64+64", "streets-up=96+208,streets-across=96+208",
]

var _days: Array[int] = []

func run(t: TestRunner) -> void:
	for day in OS.get_environment("CITY_DAYS").split(",", false):
		_days.append(int(day))
	var seeds := 20
	if OS.get_environment("CITY_SEEDS") != "":
		seeds = int(OS.get_environment("CITY_SEEDS"))
	var choices: Array = CORNERS
	if OS.get_environment("CITY_SIZES") != "":
		choices = Array(OS.get_environment("CITY_SIZES").split(";"))
	for choice: String in choices:
		_measure(choice, seeds)
	t.check(true, "printed")

static func sizes_of(choice: String) -> CitySizes:
	var asked := {}
	for part in choice.split(",", false):
		asked[part.get_slice("=", 0)] = part.get_slice("=", 1).replace("+", ",")
	return CitySizes.read(asked)

func _measure(choice: String, seeds: int) -> void:
	var sizes := sizes_of(choice)
	if sizes.refusal() != "":
		print("CITY_SIZES_OF %s refused: %s" % [choice, sizes.refusal()])
		return
	var lattice := StreetLattice.new(sizes)
	var numbers := RegEx.create_from_string("-?\\d+")
	var why := {}
	var good := 0
	var attempts := 0
	var most := 0
	var walks: Array[int] = []
	var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
	var planned := 0
	var short_of_calm := 0
	for i in seeds:
		for attempt in CityGenerator.MAX_ATTEMPTS:
			var map := CityGenerator._attempt(1000 + i * 7919 + attempt, lattice)
			var problem := CityGenerator._validate(map)
			attempts += 1
			most = maxi(most, attempt + 1)
			if problem == "":
				good += 1
				walks.append(map.home_to_nearest_calm())
				for day in _days:
					planned += 1
					short_of_calm += int(_calm_reached_on(rows, map.copy(), day, i)
							< ClosurePlanner.MIN_CALM_AREAS_REACHABLE)
				break
			var reason := numbers.sub(problem, "#", true)
			why[reason] = int(why.get(reason, 0)) + 1
	var sum := 0
	for walk in walks:
		sum += walk
	var mean := float(sum) / maxf(1.0, walks.size())
	print("CITY_SIZES_OF '%s' cities %d of %d, attempts %.1f a seed, at most %d, walk least %d mean %.0f tiles %.0f px"
			% [choice, good, seeds, float(attempts) / seeds, most, walks.min() if good > 0 else -1, mean,
			mean * (sizes.tile().x + sizes.tile().y) * 0.5])
	if planned > 0:
		print("CITY_SIZES_DAYS '%s' %d days planned, %d leave her fewer calm areas than a day may" % [choice, planned,
				short_of_calm])
	for reason: String in why:
		print("CITY_SIZES_WHY '%s' x%d %s" % [choice, int(why[reason]), reason])

## How many calm areas she can walk to from home on `day` of `map`, once its closures, its region wall and its seals are
## planned and stand.
func _calm_reached_on(rows: EventCatalogue, map: CityMap, day: int, i: int) -> int:
	var spec := DaySpec.for_day(day)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	map.repaint(state)
	var tree := RouteTree.for_day(map, day, null)
	var region_plan := RegionPlanner.plan_day(rows, map, spec, tree)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("city_sizes:%d:%d" % [i, day])
	map.close_streets(ClosurePlanner.plan_day(rows, map, spec, rng, tree, region_plan))
	SealPlanner.plan_day(rows, map, spec, tree, rng, {}, map.held_streets())
	var home := ClosurePlanner.home_street(map)
	var reached := 0
	for area in ClosurePlanner.calm_areas(map):
		reached += int(map.street_network().route_count(home, area.access, map.blocked_segments(), 1) > 0)
	return reached
