extends RefCounted
## Measurement probe for striped-kestrel: **which trees the parks of generated cities have**, one line a tree, so that two
## revisions are compared line by line, and how near each other their trunks stand.
##
## Prints, over `CITIES` cities:
##
## - `PT`: a tree: the city, the park's block, which tree it is and where;
## - `PP`: a park: how many blocks' worth of ground it has and how many trees;
## - `PN`: of the pairs of trunks in one park, how many leave less than her way (`ParkLayout.HER_WAY`) between their feet.
##
## Not a suite: it prints rather than asserts, and runs by name:
##
##     tools/test.sh probes/striped_kestrel_park_trees.gd

const CITIES := 24
const SEED := 4200

func run(t: TestRunner) -> void:
	var pairs := 0
	var narrow := 0
	for i in CITIES:
		var map := CityGenerator.generate(SEED + i, StreetLattice.new(CitySizes.of_the_game()))
		for block: Vector2i in map.blocks_with_layouts():
			if map.anchor_of(block) != block or map.starting_purpose(block) != GameEnums.BlockPurpose.PARK \
					or map.park_furniture(block) == null:
				continue
			var feet: Array[Rect2] = []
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
	print("PN %d of %d pairs of trunks leave less than her way" % [narrow, pairs])
	t.check(true, "ran")
