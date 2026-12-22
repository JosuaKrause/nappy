extends RefCounted
## How many parks of generated cities have paths, which round place, how many sides are joined, how many trunks, benches and
## statues are drawn on a path or a round place (which is none), and what working them out costs: forty cities on each of two block sizes. Run by name (`tools/test.sh probes/park_paths_measured.gd`); prints only.

const FIRST_SEED := 100
const CITIES := 40

func run(_t: TestRunner) -> void:
	for sizes: Dictionary in [{}, {"block": "10x12"}]:
		var counts := {}
		var bare: Array[String] = []
		var worst := 0
		var spent := 0
		var parks := 0
		var on_a_path := 0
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
				on_a_path += _on_a_path(map, block, paths)
				if paths.place() == &"":
					bare.append("%d %s sand=%s" % [city_seed, block, layout.has_playground()])
		counts.sort()
		print("PARKS %s: %d, %d things on a path, %s, mean %.1f ms, worst %.1f ms, bare: %s" % [sizes, parks, on_a_path, counts, spent / 1000.0 / parks,
				worst / 1000.0, bare])

## How many of the park's trunks, benches and statues are drawn over the gravel, read off where they stand and how high the
## pictures show them.
func _on_a_path(map: CityMap, block: Vector2i, paths: ParkPaths) -> int:
	if paths.place() == &"":
		return 0
	var layout := map.layout_of(block)
	var trees := ParkTrees.planted(map, block, GameEnums.BlockPurpose.PARK)
	var things: Array[Rect2] = []
	for tree in trees:
		things.append(Sprites.standing_rect(tree.at(), TreePictures.trunk_size(tree.variant(), tree.scale())))
	for somebody in ParkPeople.placed(map, block, layout, ParkPeople.pictures_round(map, layout, trees)):
		if somebody.pose() == ParkPeople.Pose.SITTING:
			things.append(Rect2(somebody.at() - Vector2(16.0, 28.0), Vector2(32.0, 28.0)))
	if layout.has_monument():
		things.append(map.tile_rect_to_world(layout.monument_rect()))
	var found := 0
	for thing in things:
		var nearest := paths.meets().clamp(thing.position, thing.end)
		var covered := ((nearest - paths.meets()) / (ParkPaths.PLACES[paths.place()] as Vector2)).length() < 1.0
		for way in paths.runs():
			var points := way.points()
			for index in range(1, points.size()):
				var run := Rect2(points[index - 1], Vector2.ZERO).expand(points[index])
				covered = covered or (run.grow_individual(20.0, 0.0, 20.0, 0.0) if run.size.x == 0.0
						else run.grow_individual(0.0, 21.0, 0.0, 21.0)).intersects(thing)
		found += int(covered)
	return found
