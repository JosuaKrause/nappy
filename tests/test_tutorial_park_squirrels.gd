extends RefCounted
## **Day 1's tutorial park always has its group of squirrels** (inbox #2088 in freckled-owl: "put
## some squirrels in the park when the game begins"): on a wide set of generated cities, the dawn's
## ambient phase (`DawnAmbient`) stands one group on the first walk's park, on park grass and well
## inside its calm ground. The park is the generator's own (an eight-tile square with its playground
## in the middle, whose lawn two tiles in is what a group takes where none is three in), the day is
## day 1 and nothing is settled. What the phase does on a hand-drawn map is `test_dawn_ambient.gd`'s.

## How many generated cities the gate runs on.
const SEEDS := 60

func run(t: TestRunner) -> void:
	_test_every_city_has_its_group_in_the_tutorial_park(t)

func _test_every_city_has_its_group_in_the_tutorial_park(t: TestRunner) -> void:
	var missing: Array[int] = []
	var strays := 0
	var off_grass := 0
	var shallow := 0
	for seed_value in range(1, SEEDS + 1):
		var map := CityGenerator.generate(seed_value)
		var block := map.tutorial_ground().park_blocks()[0]
		var rect := ClosurePlanner.calm_area_rect(map, block)
		var context := DawnContext.new(Shipped.rows(), DaySpec.for_day(1), seed_value, map,
				RouteSource.new(), CalmAreas.of(map), null, Callable())
		context.use_the_run([], [], 0)
		DawnAmbient.new().run(context)
		var found := 0
		for plan in context.events().placements():
			if plan.row_id() != "squirrels":
				continue
			var tile := map.world_to_tile(plan.placed_at())
			if not rect.has_point(tile):
				strays += 1
				continue
			found += 1
			if map.tile_at(tile) != GameEnums.TileType.PARK:
				off_grass += 1
			if not rect.grow(-DawnAmbient.SQUIRRELS_LEAST_INSET_TILES).has_point(tile):
				shallow += 1
		if found != 1:
			missing.append(seed_value)
	t.check(missing.is_empty(),
			"every one of %d cities has exactly one group in the tutorial park (not on: %s)"
			% [SEEDS, missing])
	t.check(off_grass == 0, "each stands on park grass (%d did not)" % off_grass)
	t.check(shallow == 0, "and inside the least inset of its calm ground (%d did not)" % shallow)
