extends RefCounted
## **A city on other sizes than the game's** (`CitySizes`): at the ends of what a run may be started on, a generated city
## keeps every guarantee the generator asks of the game's (`CityGenerator.validation_problems()`), its buildings cover the
## ground nobody walks on once and no more, and an archway lets her through. The guarantees themselves, seed by seed, are
## `tests/test_generator.gd`'s; how many attempts a seed takes at each size is `tests/probes/city_sizes.gd`'s to print.

const SEEDS := [1000, 8919]
const SIZES: Array[Dictionary] = [
	{"block": "10x13"},
	{"block": "14x10", "tile": "28x48", "house-rows": "4", "archways": "2"},
	{"block": "10x14", "tile": "48x28", "house-rows": "6", "streets-up": "64,64", "streets-across": "96,208"},
	{"block": "14x14", "tile": "28x28", "archways": "2"},
]

func run(t: TestRunner) -> void:
	for asked in SIZES:
		var lattice := Lattices.asked_for(asked)
		var archways := 0
		for seed_value: int in SEEDS:
			var map := CityGenerator.generate(seed_value, lattice)
			var where := "%s, seed %d" % [asked, seed_value]
			var problems := CityGenerator.validation_problems(map)
			t.check(problems.is_empty(), "%s: every guarantee holds (%s)" % [where, problems])
			_check_the_ground_is_covered_once(t, map, where)
			archways += _check_the_archways_let_her_through(t, map, where)
		t.check(archways > 0, "%s: some court had an archway to ask" % [asked])

func _check_the_ground_is_covered_once(t: TestRunner, map: CityMap, where: String) -> void:
	var covered := {}
	var twice := 0
	for lot in map.building_lots() + map.front_yard_lots():
		for tile in map.rect_tiles(lot):
			twice += int(covered.has(tile))
			covered[tile] = true
	t.check(twice == 0 and covered.size() == map.tiles_of_type(GameEnums.TileType.BUILDING).size(),
			"%s: the buildings and her front yards cover every solid tile once (%d twice)" % [where, twice])

## How many archways the city has, each at least her body wide with room to push the pram.
func _check_the_archways_let_her_through(t: TestRunner, map: CityMap, where: String) -> int:
	var found := 0
	for block: Vector2i in map.blocks_with_layouts():
		for archway in (map.layout_of(block) as BlockLayout).passage_rects():
			found += 1
			var ground := map.tile_rect_to_world(archway)
			var opens_up_or_down := map.is_walkable(archway.position + Vector2i.UP) \
					and map.is_walkable(Vector2i(archway.position.x, archway.end.y))
			var wide := ground.size.x if opens_up_or_down else ground.size.y
			t.check(wide >= 2.0 * Tuning.PLAYER_BODY_RADIUS + 4.0,
					"%s: archway %s of block %s is %.0f px wide" % [where, archway, block, wide])
	return found
