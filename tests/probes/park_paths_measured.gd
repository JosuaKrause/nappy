extends RefCounted
## How many parks of generated cities have paths, which round place, how many sides are joined, and what working them out
## costs: forty cities on each of two block sizes. Run by name (`tools/test.sh probes/park_paths_measured.gd`); prints only.

const FIRST_SEED := 100
const CITIES := 40

func run(_t: TestRunner) -> void:
	for sizes: Dictionary in [{}, {"block": "10x12"}]:
		var counts := {}
		var bare: Array[String] = []
		var worst := 0
		var spent := 0
		var parks := 0
		for city_seed in range(FIRST_SEED, FIRST_SEED + CITIES):
			var map := CityGenerator.generate(city_seed, StreetLattice.new(CitySizes.read(sizes)))
			for block: Vector2i in map.blocks_with_plans():
				var layout := map.layout_of(block)
				if map.starting_purpose(block) != GameEnums.BlockPurpose.PARK or not layout.has_open_ground():
					continue
				var started := Time.get_ticks_usec()
				var paths := ParkPaths.of_park(map, block)
				var took := Time.get_ticks_usec() - started
				parks += 1
				spent += took
				worst = maxi(worst, took)
				var big := layout.open_ground().get_area() > map.lattice().block_size().x * map.lattice().block_size().y
				var out := paths.runs().filter(func(way: ParkPaths.Way) -> bool: return not way.ends_at_the_sand()).size()
				for name: String in ["%s place=%s" % ["big" if big else "one", paths.place()],
						"%s sides=%d" % ["big" if big else "one", out],
						"%s sand=%s" % ["big" if big else "one", layout.has_playground()]]:
					counts[name] = counts.get(name, 0) + 1
				if paths.place() == &"":
					bare.append("%d %s sand=%s" % [city_seed, block, layout.has_playground()])
		counts.sort()
		print("PARKS %s: %d, %s, mean %.1f ms, worst %.1f ms, bare: %s" % [sizes, parks, counts, spent / 1000.0 / parks,
				worst / 1000.0, bare])
