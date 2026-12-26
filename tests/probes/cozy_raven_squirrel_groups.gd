extends RefCounted
## **How many groups of squirrels a day stands, against the parks she has not used** (cozy-raven):
## the design's "groups a day should be the count of unused parks", measured on generated cities.
## Not a suite: it prints rather than asserts. Run by name:
##
##     tools/test.sh probes/cozy_raven_squirrel_groups.gd
##
## For each seed the city is generated (`CityGenerator.generate()`), its calm areas read with
## none used (`CalmAreas.of()`, a run's first act before she settles anywhere), and the ambient
## phase run alone on day 1 (`DawnAmbient`). A park is a calm area with park grass in it; a park
## that gets no group prints its calm ground's size and what its tiles inside the inset are.
## `SQ_GROUP` lines give each group's tile and world point on the first seed, the walk a capture
## needs. The count is the same on every day of the row's days, since only the tile is drawn on
## the day's stream.

const SEEDS: Array[int] = [4242, 77, 1, 9001, 23, 5, 31337, 4216201080]
const DAY := 1

func run(_t: TestRunner) -> void:
	var parks_total := 0
	var groups_total := 0
	for seed_value in SEEDS:
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var calm := CalmAreas.of(map)
		var context := DawnContext.new(Shipped.rows(), DaySpec.for_day(DAY), seed_value, map,
				RouteSource.new(), calm, null, Callable())
		context.use_the_run([], [], 0)
		DawnAmbient.new().run(context)
		var by_block := {}
		for plan in context.events().placements():
			if plan.row_id() != "squirrels":
				continue
			var tile := map.world_to_tile(plan.placed_at())
			for block in calm.blocks():
				if calm.rect_of(block).has_point(tile):
					by_block[block] = int(by_block.get(block, 0)) + 1
			if seed_value == SEEDS[0]:
				print("SQ_GROUP seed %d tile %s at %s" % [seed_value, tile, plan.placed_at()])
		var parks := 0
		for block in calm.blocks():
			var rect := calm.rect_of(block)
			var grass := 0
			for tile in map.rect_tiles(rect):
				if map.tile_at(tile) == GameEnums.TileType.PARK:
					grass += 1
			if grass == 0:
				continue
			parks += 1
			if not by_block.has(block):
				var inner := {}
				for tile in map.rect_tiles(rect.grow(-DawnAmbient.SQUIRRELS_INSET_TILES)):
					var kind: String = GameEnums.TileType.keys()[map.tile_at(tile)]
					inner[kind] = int(inner.get(kind, 0)) + 1
				print("SQ_NONE seed %d park %s calm ground %s tiles, %d of them grass; inside the inset %s"
						% [seed_value, block, rect.size, grass, inner])
		var groups := 0
		for block: Vector2i in by_block:
			groups += int(by_block[block])
		print("SQ_SEED %d parks %d groups %d" % [seed_value, parks, groups])
		parks_total += parks
		groups_total += groups
	print("SQ_TOTAL seeds %d parks %d groups %d" % [SEEDS.size(), parks_total, groups_total])
