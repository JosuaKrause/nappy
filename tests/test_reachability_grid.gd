extends RefCounted
## `ReachabilityGrid`: the tile graph contracted into two-tile cells.
##
## The one property that matters is agreement with `CityMap.walk_field`: the grid is the tile
## graph contracted, so any tile it answers differently for is a defect in the contraction rather
## than a design choice. Everything else here is what makes that agreement possible — the mask
## table, and a query's ability to see a blocked tile the grid was not built with.

const SEEDS := 12
const BASE_SEED := 61030

func run(t: TestRunner) -> void:
	var maps: Array[CityMap] = []
	for i in SEEDS:
		maps.append(CityGenerator.generate(BASE_SEED + i * 17, Lattices.game()))
	_test_the_mask_table(t)
	_test_the_grid_agrees_with_walk_field(t, maps)
	_test_every_walkable_tile_has_a_node(t, maps)
	_test_a_sliver_building_is_not_walked_through(t)
	_test_a_query_sees_a_blocked_tile_the_grid_was_not_built_with(t, maps)
	_test_a_diagonal_split_is_two_components(t)
	_test_reaches_uses_the_dirty_set_flood_already_built(t)
	_test_a_flood_taken_a_step_at_a_time_holds_what_a_whole_flood_does(t, maps)

# ------------------------------------------------------------------- the mask ---

## Sixteen masks, read off a grid built over a map that is exactly one cell. Fourteen are zero or
## one component; the two diagonals — `NW+SE` (bit 0 and bit 3, mask 9) and `NE+SW` (bit 1 and bit
## 2, mask 6) — are two components that do not connect to each other, because a diagonal pair of
## tiles shares no edge. A component is a node, so the grid's `node_count()` is the component count
## and `node_at()` says which component each tile is in.
func _test_the_mask_table(t: TestRunner) -> void:
	var counts := {
		0: 0, 1: 1, 2: 1, 3: 1, 4: 1, 5: 1, 6: 2, 7: 1,
		8: 1, 9: 2, 10: 1, 11: 1, 12: 1, 13: 1, 14: 1, 15: 1,
	}
	var slot_tiles: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
	for mask in 16:
		var map := _map_of(Vector2i(2, 2), GameEnums.TileType.BUILDING)
		for slot in 4:
			if mask & (1 << slot) != 0:
				map.set_tile(slot_tiles[slot], GameEnums.TileType.SIDEWALK)
		var grid := ReachabilityGrid.build(map)
		t.check(grid.node_count() == counts[mask],
				"mask %d has %d component(s) (got %d)" % [mask, counts[mask], grid.node_count()])
		var nodes := {}
		for slot in 4:
			var node := grid.node_at(slot_tiles[slot])
			t.check((node >= 0) == (mask & (1 << slot) != 0),
					"mask %d: slot %d is in a component exactly when it is walkable" % [mask, slot])
			if node >= 0:
				nodes[node] = true
		t.check(nodes.size() == counts[mask],
				"mask %d: the walkable slots fall into %d component(s) (got %d)"
				% [mask, counts[mask], nodes.size()])

# ------------------------------------------------------------ agreement with tiles ---

## The property the whole class exists for: with nothing blocked, flooding the grid from the
## doorstep reaches exactly the tiles `CityMap.walk_field` does. Checked both ways — nothing the
## tile flood reaches is missed, and nothing extra is claimed — over every seed generated above,
## which is what makes this a sweep rather than a single example.
func _test_the_grid_agrees_with_walk_field(t: TestRunner, maps: Array[CityMap]) -> void:
	var checked := 0
	for map in maps:
		var grid := ReachabilityGrid.build(map)
		var from := map.world_to_tile(map.doorstep_world_position())
		var field := map.walk_field(from)
		var reached := grid.flood([from])
		for y in map.size_in_tiles().y:
			for x in map.size_in_tiles().x:
				var tile := Vector2i(x, y)
				var walked := map.reaches(field, tile)
				var gridded := grid.reaches(tile, {}, reached)
				t.check(walked == gridded,
						"seed %d: %s agrees between walk_field (%s) and the grid (%s)"
						% [map.city_seed(), tile, walked, gridded])
				checked += 1
	t.check(checked > SEEDS * 100 * 100, "the sweep actually covered the maps (%d tiles)" % checked)

## Every walkable tile belongs to some node — a tile the grid drops on the floor would make it
## agree with `walk_field` by accident on any seed that never routes through it.
func _test_every_walkable_tile_has_a_node(t: TestRunner, maps: Array[CityMap]) -> void:
	var map := maps[0]
	var grid := ReachabilityGrid.build(map)
	var missing := 0
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			var tile := Vector2i(x, y)
			if map.is_walkable(tile) and grid.node_at(tile) < 0:
				missing += 1
	t.check(missing == 0, "seed %d: every walkable tile has a node (%d missing)"
			% [map.city_seed(), missing])

# --------------------------------------------------------------------- the sliver ---

## The case the milestone is named for: a one-tile building sliver with open ground on both
## sides. A cell whose mask is a single component would walk straight through it; the grid must
## see two components (or, once neighbours are counted, two islands that only reconnect around
## the sliver) instead.
func _test_a_sliver_building_is_not_walked_through(t: TestRunner) -> void:
	var map := _map_of(Vector2i(8, 4), GameEnums.TileType.SIDEWALK)
	# A wall down the middle column, two tiles tall — a sliver exactly one tile wide.
	for y in 4:
		map.set_tile(Vector2i(4, y), GameEnums.TileType.BUILDING)
	var grid := ReachabilityGrid.build(map)
	var west := grid.flood([Vector2i(0, 0)])
	t.check(not grid.reaches(Vector2i(5, 0), {}, west),
			"a sliver wall is not walked through by the grid")
	t.check(grid.reaches(Vector2i(3, 0), {}, west), "the west side of the sliver is reachable")

# --------------------------------------------------------------------- blocked tiles ---

## A query can hand in tiles the grid never saw at build time and still get the right answer,
## which is what a candidate closure's barrier and an event's obstruction circle both need: the
## grid is built once a day, long before either exists.
func _test_a_query_sees_a_blocked_tile_the_grid_was_not_built_with(t: TestRunner, maps: Array[CityMap]) -> void:
	var map := maps[0]
	var grid := ReachabilityGrid.build(map)
	var home := map.world_to_tile(map.home_tile_rect().position)
	var open := grid.flood([home])
	var far: Vector2i = map.calm_tiles()[0]
	t.check(grid.reaches(far, {}, open), "seed %d: some calm tile is reachable at all"
			% map.city_seed())

	# Wall the home in on all four sides with a fresh blocked set the grid was never built with.
	var blocked := {}
	for offset: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
		blocked[home + offset] = true
	var sealed := grid.flood([home], blocked)
	t.check(not grid.reaches(far, blocked, sealed),
			"seed %d: sealing every tile round the source blocks the query" % map.city_seed())
	# And unrelated to the block, an unblocked query is untouched by having asked a blocked one.
	var reopened := grid.flood([home])
	t.check(grid.reaches(far, {}, reopened),
			"seed %d: a later unblocked query is unaffected by an earlier blocked one"
			% map.city_seed())

## A query's blocking can turn one component into two even though the grid was built with the
## cell as a single component — the diagonal case, produced here by blocking two of a cell's four
## tiles rather than by generation. The map is exactly the one cell, so there is no way round it:
## anything that reconnects NE and SW would have to be the grid seeing them as one component.
func _test_a_diagonal_split_is_two_components(t: TestRunner) -> void:
	var map := _map_of(Vector2i(2, 2), GameEnums.TileType.SIDEWALK)
	var grid := ReachabilityGrid.build(map)
	# Block NW and SE: NE and SW survive and are not adjacent to each other, only diagonal.
	var blocked := {Vector2i(0, 0): true, Vector2i(1, 1): true}
	var reached := grid.flood([Vector2i(1, 0)], blocked)
	t.check(grid.reaches(Vector2i(1, 0), blocked, reached), "NE of the split cell is itself reached")
	t.check(not grid.reaches(Vector2i(0, 1), blocked, reached),
			"and SW is not, because the two surviving corners of the cell do not touch")

## `docs/TODO.md`, M124: `reaches()` reads back the dirty-cell set `flood()` stashed in the `reached`
## dictionary it returned instead of rebuilding it from `blocked`. A flood with a blocked tile
## answers the tiles of the blocked tile's cell at tile resolution, so `reaches()` has to look them
## up at that resolution too; a `reached` that did not carry the set would look every tile up by its
## cell's node and miss the tile keys the flood stored, calling every tile in the blocked cell
## unreachable. Asked through the answers only: flood round one blocked tile, ask for the tiles
## of its cell.
func _test_reaches_uses_the_dirty_set_flood_already_built(t: TestRunner) -> void:
	var map := _map_of(Vector2i(4, 4), GameEnums.TileType.SIDEWALK)
	var grid := ReachabilityGrid.build(map)
	var blocked := {Vector2i(2, 2): true}
	var reached := grid.flood([Vector2i(0, 0)], blocked)

	t.check(not grid.reaches(Vector2i(2, 2), blocked, reached), "the blocked tile itself is not reached")
	for tile: Vector2i in [Vector2i(3, 2), Vector2i(2, 3), Vector2i(3, 3)]:
		t.check(grid.reaches(tile, blocked, reached),
				"%s shares the blocked tile's cell and is still reached round it" % tile)
	t.check(grid.reaches(Vector2i(0, 0), blocked, reached), "the source is reached")

	# A `reached` built by hand rather than by flood() -- one node key and no stash -- still answers
	# rather than crashing, treating nothing as dirty: every tile answers at its node's resolution.
	var bare := {grid.node_at(Vector2i(0, 0)): true}
	t.check(grid.reaches(Vector2i(0, 0), blocked, bare),
			"a reached dictionary with no dirty stash at all still answers, rather than crashing")
	t.check(not grid.reaches(Vector2i(3, 3), blocked, bare),
			"and only for the node it holds")

## **A flood taken a few keys at a time reaches exactly what a whole flood does** (`begin_flood()`,
## `ReachabilityFlood`), over the ground a query blocks tiles of: the same keys and the same
## answer for every third tile of the map, and more than one step taken where the flood is large. A
## sweep over the seeds' cities, each with discs of tiles blocked from a seeded draw.
func _test_a_flood_taken_a_step_at_a_time_holds_what_a_whole_flood_does(t: TestRunner,
		maps: Array[CityMap]) -> void:
	var floods := 0
	var stepped_more_than_once := 0
	var differing := 0
	for map in maps:
		var grid := ReachabilityGrid.build(map)
		var from := map.world_to_tile(map.doorstep_world_position())
		var rng := RandomNumberGenerator.new()
		rng.seed = map.city_seed()
		for blocked_discs: int in [0, 3, 12]:
			var blocked := {}
			for _k in blocked_discs:
				var centre := Vector2i(rng.randi_range(0, map.size_in_tiles().x - 1),
						rng.randi_range(0, map.size_in_tiles().y - 1))
				for dy in range(-2, 3):
					for dx in range(-2, 3):
						blocked[centre + Vector2i(dx, dy)] = true
			var whole := grid.flood([from], blocked)
			var stepped := grid.begin_flood([from], blocked)
			var steps := 0
			while not stepped.is_done():
				stepped.advance()
				steps += 1
			var taken := stepped.reached()
			floods += 1
			stepped_more_than_once += 1 if steps > 1 else 0
			var same := taken.size() == whole.size()
			for key: int in whole:
				same = same and taken.has(key)
			for y in range(0, map.size_in_tiles().y, 3):
				for x in range(0, map.size_in_tiles().x, 3):
					var tile := Vector2i(x, y)
					if grid.reaches(tile, blocked, taken) != grid.reaches(tile, blocked, whole):
						same = false
			if not same:
				differing += 1
	t.check(floods > 0 and differing == 0,
			"over %d floods a flood taken a step at a time reaches what a whole one does (%d differ)"
			% [floods, differing])
	t.check(stepped_more_than_once > floods / 2,
			"and most of them took more than one step, so the sweep stepped (%d of %d)"
			% [stepped_more_than_once, floods])

## A map of `size` whose every tile is `type`.
func _map_of(size: Vector2i, type: GameEnums.TileType) -> CityMap:
	var map := CityMap.new(Lattices.game(), size)
	map.fill_rect(Rect2i(Vector2i.ZERO, size), type)
	return map
