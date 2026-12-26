extends RefCounted
## What the parks of generated cities have, over the forty cities of seeds 100 to 139 on each of two block sizes and over seeds 1
## to 99 on the game's: how many have paths and a playground beside one, the open place's size, the curves of their ways, how
## many trees, benches and people who stand there are, and what laying a park out costs. Run by name
## (`tools/test.sh probes/park_paths_measured.gd`); prints only.

const FORTY := [100, 140]
const HUNDRED := [1, 100]

func run(_t: TestRunner) -> void:
	_measure(FORTY, {})
	_measure(FORTY, {"block": "10x10"})
	_measure(HUNDRED, {})

func _measure(seeds: Array, sizes: Dictionary) -> void:
	var counts := {}
	var bare: Array[String] = []
	var worst := 0
	var spent := 0
	var parks := 0
	for city_seed in range(int(seeds[0]), int(seeds[1])):
		var map := CityGenerator.generate(city_seed, StreetLattice.new(CitySizes.read(sizes)))
		for block: Vector2i in map.blocks_with_plans():
			var layout := map.layout_of(block)
			if map.starting_purpose(block) != GameEnums.BlockPurpose.PARK or not layout.has_open_ground():
				continue
			var started := Time.get_ticks_usec()
			var park := ParkLayout.new(map.grid(), layout.open_ground(), city_seed * 1000 + block.x * 100 + block.y)
			var took := Time.get_ticks_usec() - started
			park = map.park_layout(block)
			parks += 1
			spent += took
			worst = maxi(worst, took)
			var big := layout.open_ground().get_area() > map.lattice().block_size().x * map.lattice().block_size().y
			var kind := "big" if big else "one"
			_count(counts, "%s parks" % kind)
			_count(counts, "%s place=%s" % [kind, park.paths().place()])
			_count(counts, "%s playground=%s in %d by %d" % [kind, park.playground().size, roundi(park.lawn().size.x), roundi(park.lawn().size.y)])
			if park.paths().place() == &"" or park.playground() != layout.playground_rect():
				bare.append("%d %s" % [city_seed, block])
			for way in park.paths().runs():
				_count(counts, "%s ways" % kind)
				_count(counts, "%s ways that swing" % kind, way.curves())
			var things := map.park_furniture(block)
			_count(counts, "%s trees" % kind, things.trees().size())
			_count(counts, "%s benches" % kind, things.benches().size())
			var benches := things.benches().size()
			var none: Array[Rect2] = []
			for somebody in ParkPeople.placed(map, block, layout, none):
				_count(counts, "%s %s" % [kind, ParkPeople.Pose.find_key(somebody.pose())])
			_count(counts, "%s with no bench" % kind, int(benches == 0))
	counts.sort()
	print("PARKS %s %s: %d, mean %.2f ms, worst %.2f ms, without %d: %s" % [seeds, sizes, parks, spent / 1000.0 / parks,
			worst / 1000.0, bare.size(), bare.slice(0, 12)])
	for name: String in counts:
		print("PARKS   %s: %d" % [name, counts[name]])

func _count(counts: Dictionary, name: String, by := 1) -> void:
	counts[name] = counts.get(name, 0) + by
