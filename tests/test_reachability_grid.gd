extends RefCounted
## `ReachabilityGrid`: the tile graph contracted into the cells of the streets' lattice.
##
## The one property that matters is agreement with `CityMap.walk_field`: the grid is the tile
## graph contracted, so any tile it answers differently for is a defect in the contraction rather
## than a design choice. Everything else here is what makes that agreement possible — the pieces a
## cell falls into, and a query's ability to see a blocked tile the grid was not built with.
##
## **Everything asked of a city is asked on two lattices**: the game's, whose cells are two tiles a
## side, and one whose streets up the screen have a road of three (`Lattices.seven_up_six_across()`).

const SEEDS := 12
const BASE_SEED := 61030

func run(t: TestRunner) -> void:
	_test_the_mask_table(t)
	_test_a_cell_of_any_size_falls_into_the_pieces_a_walk_finds(t)
	_test_every_tile_of_a_boundary_three_tiles_wide_joins_its_cells(t)
	_test_a_sliver_building_is_not_walked_through(t)
	_test_a_diagonal_split_is_two_components(t)
	_test_reaches_uses_the_dirty_set_flood_already_built(t)
	for lattice: StreetLattice in [Lattices.game(), Lattices.seven_up_six_across(8, 2)]:
		var maps: Array[CityMap] = []
		for i in SEEDS:
			maps.append(CityGenerator.generate(BASE_SEED + i * 17, lattice))
		_test_the_grid_agrees_with_walk_field(t, maps)
		_test_every_walkable_tile_has_a_node(t, maps)
		_test_a_query_sees_a_blocked_tile_the_grid_was_not_built_with(t, maps)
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

## **Every pattern of open tiles a cell can hold, on a cell three tiles wide and on one three tiles
## square**: two tiles of it are in one node exactly where a walk that never leaves the cell joins
## them (`CityMap.walk_field()`, on a map with no other ground). The same is asked of a grid built with
## the cell wholly open and the rest of the pattern handed to the flood as blocked tiles, so a cell is
## split the same way whether the day or a query splits it.
func _test_a_cell_of_any_size_falls_into_the_pieces_a_walk_finds(t: TestRunner) -> void:
	# A road of three tiles up the screen, crossed by one of two, then by one of three.
	for lattice: StreetLattice in [Lattices.seven_up_six_across(8, 2), StreetLattice.new(8, 2, 3, 3)]:
		var cell := Rect2i(Vector2i(lattice.up().road_start(), lattice.across().road_start()),
				Vector2i(lattice.up().road(), lattice.across().road()))
		var tiles: Array[Vector2i] = []
		for y in range(cell.position.y, cell.end.y):
			for x in range(cell.position.x, cell.end.x):
				tiles.append(Vector2i(x, y))
		var whole := _map_of(cell.end, GameEnums.TileType.BUILDING, lattice)
		whole.fill_rect(cell, GameEnums.TileType.SIDEWALK)
		var whole_grid := ReachabilityGrid.build(whole)
		t.check(whole_grid.node_count() == 1, "the open cell %s is one node (%d)" % [cell, whole_grid.node_count()])
		var wrong_nodes := 0
		var wrong_floods := 0
		for mask in 1 << tiles.size():
			var map := _map_of(cell.end, GameEnums.TileType.BUILDING, lattice)
			var blocked := {}
			for i in tiles.size():
				if mask & (1 << i) != 0:
					map.set_tile(tiles[i], GameEnums.TileType.SIDEWALK)
				else:
					blocked[tiles[i]] = true
			var grid := ReachabilityGrid.build(map)
			for from in tiles:
				var open := not blocked.has(from)
				wrong_nodes += 1 if (grid.node_at(from) >= 0) != open else 0
				if not open:
					continue
				var field := map.walk_field(from)
				var reached := whole_grid.flood([from], blocked)
				for to in tiles:
					var walked := map.reaches(field, to)
					wrong_nodes += 1 if (grid.node_at(to) == grid.node_at(from)) != walked else 0
					wrong_floods += 1 if whole_grid.reaches(to, blocked, reached) != walked else 0
		t.check(wrong_nodes == 0, "cell %s: over every pattern of open tiles its nodes are the pieces a walk finds (%d wrong)"
				% [cell, wrong_nodes])
		t.check(wrong_floods == 0, "and a flood round blocked tiles finds the same pieces (%d wrong)" % wrong_floods)

## **Two cells three tiles wide, one above the other, with every pattern of blocked tiles along
## their shared side**: the grid's flood reaches the tiles `CityMap.walk_field()` does. A boundary
## of three tiles has a third tile beside the two a cell of the game's lattice has, and a pair of
## cells with one open tile of it joined is the only case that holds that tile's edge.
func _test_every_tile_of_a_boundary_three_tiles_wide_joins_its_cells(t: TestRunner) -> void:
	var lattice := StreetLattice.new(8, 2, 3, 3)
	var probe := _map_of(lattice.map_tiles(), GameEnums.TileType.BUILDING, lattice)
	var cells := probe.route_cells()
	var column := cells.cell_of(Vector2i(lattice.up().road_start(), 0)).x
	var row := cells.cell_of(Vector2i(0, lattice.across().road_start())).y
	var upper := cells.rect_of(Vector2i(column, row - 1))
	var lower := cells.rect_of(Vector2i(column, row))
	t.check(upper.size.x == 3 and lower.size.x == 3 and upper.end.y == lower.position.y,
			"the two cells are three tiles wide and share a side (%s, %s)" % [upper, lower])
	var shared: Array[Vector2i] = []
	for x in range(upper.position.x, upper.end.x):
		shared.append(Vector2i(x, upper.end.y - 1))
		shared.append(Vector2i(x, lower.position.y))
	var ends: Array[Vector2i] = [upper.position, lower.end - Vector2i.ONE]
	var wrong := 0
	var joined := 0
	for mask in 1 << shared.size():
		var map := _map_of(lower.end, GameEnums.TileType.BUILDING, lattice)
		map.fill_rect(upper, GameEnums.TileType.SIDEWALK)
		map.fill_rect(lower, GameEnums.TileType.SIDEWALK)
		for i in shared.size():
			if mask & (1 << i) == 0:
				map.set_tile(shared[i], GameEnums.TileType.BUILDING)
		var grid := ReachabilityGrid.build(map)
		for from in ends:
			if grid.node_at(from) < 0:
				continue
			var field := map.walk_field(from)
			var reached := grid.flood([from])
			for to in ends:
				var walked := map.reaches(field, to)
				wrong += 1 if grid.reaches(to, {}, reached) != walked else 0
				joined += 1 if walked and from != to else 0
	t.check(wrong == 0, "over every pattern of the shared side the grid reaches what a walk does (%d wrong)" % wrong)
	t.check(joined > 0, "and some pattern joins the two cells (%d)" % joined)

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

## `reaches()` reads back the set of dirty nodes `flood()` stashed in the `reached`
## dictionary it returned instead of rebuilding it from `blocked`. A flood with a blocked tile
## answers the tiles of the blocked tile's node at tile resolution, so `reaches()` has to look them
## up at that resolution too; a `reached` that did not carry the set would look every tile up by its
## node and miss the tile keys the flood stored, calling every tile in the blocked cell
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

## A map of `size` whose every tile is `type`, its cells those of `lattice`.
func _map_of(size: Vector2i, type: GameEnums.TileType, lattice := Lattices.game()) -> CityMap:
	var map := CityMap.new(lattice, size)
	map.fill_rect(Rect2i(Vector2i.ZERO, size), type)
	return map
