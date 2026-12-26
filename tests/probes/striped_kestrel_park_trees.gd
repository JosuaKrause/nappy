extends RefCounted
## Measurement probe for striped-kestrel: **which trees the parks of generated cities have**, one line a tree, so that two
## revisions are compared line by line, and how near each other their trunks stand.
##
## Prints, over `CITIES` cities:
##
## - `PT`: a tree: the city, the park's block, which tree it is and where;
## - `PP`: a park: how many blocks' worth of ground it has and how many trees;
## - `PN`: of the pairs of trunks in one park, how many leave less than her way (`ParkLayout.HER_WAY`) between their feet;
## - `PL`: how long it takes to lay out the things of all parks of a city, the least and the most of the cities, and of the
##   largest park of all the cities, each the middle one of `TIMES` layings.
##
## Not a suite: it prints rather than asserts, and runs by name:
##
##     tools/test.sh probes/striped_kestrel_park_trees.gd

const CITIES := 24
const SEED := 4200
const TIMES := 9

func run(t: TestRunner) -> void:
	var pairs := 0
	var narrow := 0
	var cities := PackedFloat64Array()
	var largest := 0.0
	var largest_took := 0.0
	for i in CITIES:
		var map := CityGenerator.generate(SEED + i, StreetLattice.new(CitySizes.of_the_game()))
		for block: Vector2i in map.blocks_with_layouts():
			if map.anchor_of(block) != block or map.starting_purpose(block) != GameEnums.BlockPurpose.PARK \
					or map.park_furniture(block) == null:
				continue
			var feet: Array[Rect2] = []
			var area := map.layout_of(block).open_ground().get_area()
			if area >= largest:
				var took := _took(map, [block])
				largest_took = took if area > largest else maxf(largest_took, took)
				largest = area
			var trees := map.park_furniture(block).trees()
			for tree in trees:
				var kind := tree.thing()
				print("PT %d %s %s %s" % [i, block, kind, tree.at()])
				var covers: Rect2 = ParkThings.FEET[kind]
				feet.append(Rect2(tree.at() + covers.position, covers.size))
			var ground := map.layout_of(block).open_ground().size
			print("PP %d %s %.1f %d" % [i, block, ground.x * ground.y / 120.0, trees.size()])
			for one in feet.size():
				for other in one:
					pairs += 1
					narrow += int(feet[one].grow(ParkLayout.HER_WAY).intersects(feet[other]))
		var parks: Array[Vector2i] = []
		for block: Vector2i in map.blocks_with_layouts():
			if map.anchor_of(block) == block and map.starting_purpose(block) == GameEnums.BlockPurpose.PARK:
				parks.append(block)
		cities.append(_took(map, parks))
	print("PN %d of %d pairs of trunks leave less than her way" % [narrow, pairs])
	cities.sort()
	print("PL all parks of a city %.0f to %.0f ms, the largest park (%d tiles) %.0f ms" % [cities[0], cities[-1], largest, largest_took])
	t.check(true, "ran")

## How long it takes to lay out what stands in the parks of `blocks`, in ms, as the map does the first time each is asked.
func _took(map: CityMap, blocks: Array[Vector2i]) -> float:
	var times := PackedFloat64Array()
	for turn in TIMES:
		var began := Time.get_ticks_usec()
		for block in blocks:
			var park := map.park_layout(block)
			if park == null:
				continue
			var open := map.layout_of(block).open_ground()
			var size := map.lattice().block_size()
			ParkFurniture.new(park, hash("park_furniture:%d:%d:%d" % [map.city_seed(), block.x, block.y]),
					float(open.get_area()) / float(size.x * size.y), park.laid_out() if map.layout_of(block).has_playground() else null)
		times.append((Time.get_ticks_usec() - began) / 1000.0)
	times.sort()
	return times[TIMES / 2]
