extends RefCounted
## `ParkGroundRule`: what a day stands in a park leaves her way past every bench and stands where no tree hides it, on a
## hand-drawn map of streets with one park laid as the generator lays one. **The park's own things are real** (`ParkFurniture`,
## which the map makes of its lot): the rule is a question to them, and a stand-in would have to answer their geometry. They have
## a suite of their own (`tests/test_park_furniture.gd`). The rows are the shipped ones.

const NONE: Array[EventPlan] = []
const PARK := Vector2i(4, 4)
const HER_WAY := Tuning.PLAYER_BODY_RADIUS * 2.0

func run(t: TestRunner) -> void:
	var map := _map_with_a_park()
	var rule := ParkGroundRule.new(map)
	var lot := map.lot_rect(PARK)
	_test_it_stands_clear_of_the_benches_and_in_sight(t, map, rule, lot)
	_test_the_best_ground_is_offered_first(t, map, rule, lot)
	var beside_the_park := lot.position - Vector2i.ONE
	var musician := Shipped.rows().by_id("busker")
	t.check(map.tile_at(beside_the_park) != GameEnums.TileType.PARK \
			and rule.allows(EventPlan.new(musician, map.tile_to_world(beside_the_park)), beside_the_park, NONE, NONE),
			"on ground that is no park the rule refuses nothing")
	t.check(not rule.reads_the_plans(), "the rule is about the ground alone and reads no plan")

func _map_with_a_park() -> CityMap:
	var map := StreetMap.full()
	var layout := BlockLayout.new()
	layout.carve_open_ground(Lattices.game().block_rect(PARK))
	map.plan_block(PARK, BlockPlan.of(GameEnums.BlockPurpose.PARK))
	map.carve_block(PARK, layout)
	map.fill_rect(Lattices.game().block_rect(PARK), GameEnums.TileType.PARK)
	return map

## The musician, who has a body, and the pigeons, who have none: neither may stand behind a tree, and he keeps her width from
## a bench's foot where they may stand nearer.
func _test_it_stands_clear_of_the_benches_and_in_sight(t: TestRunner, map: CityMap, rule: ParkGroundRule, lot: Rect2i) -> void:
	var park := map.park_furniture(PARK)
	var allowed := {}
	for id: String in ["busker", "pigeon_flock"]:
		var row := Shipped.rows().by_id(id)
		var tight := 0
		var hidden := 0
		allowed[id] = 0
		for tile in map.rect_tiles(lot):
			var at := map.tile_to_world(tile)
			if not rule.allows(EventPlan.new(row, at), tile, NONE, NONE):
				continue
			allowed[id] += 1
			hidden += int(park.share_hidden(at, ParkGroundRule.SOMEBODY) > 0.0)
			for bench in park.benches():
				if row.has_a_body() and at.distance_to(at.clamp(bench.foot().position, bench.foot().end)) < row.obstructs_within() + HER_WAY:
					tight += 1
		t.check(allowed[id] > 0 and allowed[id] < lot.get_area(), "'%s' may stand on some of the park's tiles (%d of %d)" % [id, allowed[id], lot.get_area()])
		t.check(tight == 0, "she passes every bench beside '%s' (%d tiles where not)" % [id, tight])
		t.check(hidden == 0, "no tree hides '%s' (%d tiles where one does)" % [id, hidden])
	t.check(allowed["pigeon_flock"] > allowed["busker"], "what has no body narrows no way (%s)" % [allowed])

## *(The next best place in the same park, never none.)* The first list is what the rule allows; each later one holds the one
## before it and lets a tree hide more; the last leaves out only the ground beside a bench.
func _test_the_best_ground_is_offered_first(t: TestRunner, map: CityMap, rule: ParkGroundRule, lot: Rect2i) -> void:
	var row := Shipped.rows().by_id("busker")
	var tiles := map.rect_tiles(lot)
	var offers := rule.best_first(row, tiles)
	var allowed := tiles.filter(func(tile: Vector2i) -> bool: return rule.allows(EventPlan.new(row, map.tile_to_world(tile)), tile, NONE, NONE))
	t.check(offers[0] == allowed, "the first tiles offered are those the rule allows (%d of %d)" % [offers[0].size(), allowed.size()])
	for number in range(1, offers.size()):
		t.check(offers[number - 1].all(func(tile: Vector2i) -> bool: return offers[number].has(tile)), "each list holds the one before it")
	t.check(offers[-1].size() > offers[0].size(), "and the last more than the first")
	var park := map.park_furniture(PARK)
	var past_the_benches := tiles.filter(func(tile: Vector2i) -> bool: return park.leaves_her_way(map.tile_to_world(tile), row.obstructs_within()))
	t.check(offers.back() == past_the_benches, "and the last leaves out only the ground beside a bench")
	var street: Array[Vector2i] = [lot.position - Vector2i.ONE]
	t.check(rule.best_first(row, street) == [street], "ground that is no park is offered as it is")
