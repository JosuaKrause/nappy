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
	"streets-up=64+64,streets-across=64+64", "streets-up=108+208,streets-across=108+208",
]

func run(t: TestRunner) -> void:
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
	for i in seeds:
		for attempt in CityGenerator.MAX_ATTEMPTS:
			var map := CityGenerator._attempt(1000 + i * 7919 + attempt, lattice)
			var problem := CityGenerator._validate(map)
			attempts += 1
			most = maxi(most, attempt + 1)
			if problem == "":
				good += 1
				walks.append(map.home_to_nearest_calm())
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
	for reason: String in why:
		print("CITY_SIZES_WHY '%s' x%d %s" % [choice, int(why[reason]), reason])
