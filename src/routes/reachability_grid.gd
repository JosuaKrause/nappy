class_name ReachabilityGrid
extends RefCounted
## The tile graph, contracted into two-tile-square cells: the reachability answer everything in
## this file used to ask by hand — a park's frontage, a courtyard's one archway, an alley's width
## as a connection count — falls out of the tiles instead.
##
## See docs/TODO.md, M69, "The cell is two tiles square, not three" and "A cell is not one node —
## its contents decide which of its sides connect". Two tiles because two divides `BLOCK_SIZE` (8),
## `STREET_WIDTH` (6) and their period (14) exactly, so every cell is wholly street or wholly block;
## three divides none of them.
##
## **A cell contributes one node per 4-connected component of its own walkable tiles.** A cell
## holds four tiles, so a sliver building with open ground either side of it touches two sides and
## not four, and a whole-cell node would walk straight through a real wall. Sixteen masks, and only
## the two diagonal ones (`NW+SE`, `NE+SW`) split into two components that do not connect to each
## other.
##
## **This is the tile graph contracted, not a coarser approximation of it.** `flood()` with no
## `blocked` tiles agrees with `CityMap.walk_field` exactly, over every seed
## `tests/test_reachability_grid.gd` sweeps — that agreement is the whole of what "contracted" is
## allowed to mean.
##
## **A query may hand in extra blocked tiles** — a candidate closure's barrier, an event's
## obstruction circle — that the grid was not built with. Rebuilding the whole grid per query would
## throw away the point of contracting it, so a query instead treats only the cells the blocked
## tiles actually touch at **tile** granularity, falling back to the same tile-by-tile adjacency
## `CityMap.walk_field` uses there, and everything else at the cheaper cell granularity. That is
## what keeps a diagonal split correct even when nothing at build time could have predicted it: a
## blocked tile can turn a cell that started as one component into two, and a query only has to get
## that right for the handful of cells the blocking actually reaches.

## Local tile slots within a cell.
const _NW := 0
const _NE := 1
const _SW := 2
const _SE := 3
## Which pairs of local slots are 4-adjacent. `NW`-`SE` and `NE`-`SW` are the two diagonals and are
## deliberately absent: they are the two masks that split into two components.
const _ADJACENT_LOCAL := [[_NW, _NE], [_NW, _SW], [_NE, _SE], [_SW, _SE]]

## Every tile's offset from its cell's origin, in slot order.
const _SLOT_OFFSET: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]

const CELL := 2

## Keys above this are a specific tile inside a cell a query has marked dirty, rather than a node
## id. Comfortably above any node id or flat tile index this project's map sizes produce.
const _TILE_KEY_OFFSET := 1 << 24
const NONE := -1
## Where `flood()` stashes the dirty-cell set it already built inside the `reached` `Dictionary` it
## returns — see `reaches()`. Below every real key `reached` otherwise carries (a node id or a
## `_TILE_KEY_OFFSET`-based tile key, both `>= 0`), so it can never collide with one.
const _DIRTY_KEY := -2
## The four axis steps `neighbour_keys()` walks a dirty tile's neighbours by — a `const` so the
## array is built once rather than as a fresh literal on every call.
const _NEIGHBOUR_STEPS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]

var _map_size := Vector2i.ZERO
var _cells := Vector2i.ZERO
## tile flat index -> node id, or -1 where the tile is not walkable.
var _node_of_tile: PackedInt32Array
## node id -> cell coordinate it belongs to.
var _cell_of_node: Array[Vector2i] = []
## node id -> Array of `[neighbour node id, tile in this node, tile in the neighbour]`. Both
## directions of a boundary are stored whenever both exist, deliberately not deduplicated to one
## per node pair — a query that finds one of the two tiles blocked still has the other.
var _edges: Array = []

## The sixteen-entry lookup from a cell's walkable mask to its components, each a list of local
## slots. Each `build()` makes its own, a local it reads and drops — it depends on nothing but the
## geometry of a 2x2 square.
static func _components_by_mask() -> Array:
	var table: Array = []
	for mask in 16:
		table.append(_compute_components(mask))
	return table

static func _compute_components(mask: int) -> Array:
	var present: Array[int] = []
	for slot in 4:
		if mask & (1 << slot) != 0:
			present.append(slot)
	var assigned := {}
	var components: Array = []
	for start in present:
		if assigned.has(start):
			continue
		var component: Array[int] = []
		var stack: Array[int] = [start]
		assigned[start] = true
		while not stack.is_empty():
			var slot: int = stack.pop_back()
			component.append(slot)
			for pair: Array in _ADJACENT_LOCAL:
				var other := -1
				if pair[0] == slot:
					other = pair[1]
				elif pair[1] == slot:
					other = pair[0]
				if other >= 0 and present.has(other) and not assigned.has(other):
					assigned[other] = true
					stack.append(other)
		components.append(component)
	return components

## Builds the grid from a day's tiles. Cheap enough to do once a day: every cell is a handful of
## `passable` lookups and the edges are found once, not searched per query.
##
## **A tile is ground in it where `mover` may stand** (`CityMap.passable()`), `Mover.lattice()`
## when none is named: the city as built, a precinct's posts included, so every flood over it sees
## the row shut the way her body does. `Mover.ground()` builds the lattice as the tile types lay
## it, which is what `RouteTree` grows on: the tree plans the permanent lattice, and a route that
## crosses a mouth's row is a detour by the pavement inside the same junction box, which the street
## it runs along keeps open for every closure (`ClosurePlanner` excludes the tree's streets). What a
## day puts down is never built in: a query hands it in as `blocked` tiles.
static func build(map: CityMap, mover: Mover = null) -> ReachabilityGrid:
	var ground := mover if mover else Mover.lattice()
	var grid := ReachabilityGrid.new()
	var map_size := map.size_in_tiles()
	grid._map_size = map_size
	grid._cells = map_size / CELL
	var components_by_mask := _components_by_mask()
	var tile_count := map_size.x * map_size.y
	grid._node_of_tile = PackedInt32Array()
	grid._node_of_tile.resize(tile_count)
	grid._node_of_tile.fill(NONE)

	for cy in grid._cells.y:
		for cx in grid._cells.x:
			var cell := Vector2i(cx, cy)
			var origin := cell * CELL
			var mask := 0
			var tiles: Array[Vector2i] = []
			for slot in 4:
				var tile := origin + _SLOT_OFFSET[slot]
				tiles.append(tile)
				if map.passable(tile, ground):
					mask |= 1 << slot
			for component: Array[int] in components_by_mask[mask]:
				var node := grid._edges.size()
				grid._edges.append([])
				grid._cell_of_node.append(cell)
				for slot in component:
					var tile: Vector2i = tiles[slot]
					grid._node_of_tile[tile.y * map_size.x + tile.x] = node
	grid._build_edges()
	return grid

func _build_edges() -> void:
	for cy in _cells.y:
		for cx in _cells.x:
			var origin := Vector2i(cx, cy) * CELL
			if cx + 1 < _cells.x:
				_maybe_edge(origin + Vector2i(1, 0), origin + Vector2i(2, 0))
				_maybe_edge(origin + Vector2i(1, 1), origin + Vector2i(2, 1))
			if cy + 1 < _cells.y:
				_maybe_edge(origin + Vector2i(0, 1), origin + Vector2i(0, 2))
				_maybe_edge(origin + Vector2i(1, 1), origin + Vector2i(1, 2))

## Records both directions of one boundary tile-pair, whenever both tiles are walkable. Not
## deduplicated against the cell's other boundary tile-pair, if it has one — see the class doc on
## why a query needs both kept separately.
func _maybe_edge(a: Vector2i, b: Vector2i) -> void:
	var na := node_at(a)
	var nb := node_at(b)
	if na < 0 or nb < 0:
		return
	(_edges[na] as Array).append([nb, a, b])
	(_edges[nb] as Array).append([na, b, a])

# ------------------------------------------------------------------------ base ---

func node_count() -> int:
	return _edges.size()

## The node a tile belongs to, or `NONE` when the tile is not walkable or out of bounds.
func node_at(tile: Vector2i) -> int:
	if tile.x < 0 or tile.y < 0 or tile.x >= _map_size.x or tile.y >= _map_size.y:
		return NONE
	return _node_of_tile[tile.y * _map_size.x + tile.x]

## The cell a node belongs to. Any tile of it resolves the same cell, since a cell is never split
## across a segment or a block boundary — see docs/TODO.md, "The cell is two tiles square".
func cell_of(node: int) -> Vector2i:
	return _cell_of_node[node]

## A tile belonging to a node, for translating a route back to the streets it touches. Any tile
## does, since `StreetNetwork.segment_containing` answers the same way for every tile of one cell.
func any_tile_of(node: int) -> Vector2i:
	return cell_of(node) * CELL

## The base neighbours of a node: `[neighbour node id, tile in this node, tile in the neighbour]`
## for every boundary tile pair. Used by `RouteTree`'s own walk, which grows on the grid as it is —
## today's closures are never in it, because the tree is grown before they are chosen.
func neighbours(node: int) -> Array:
	return _edges[node]

# ---------------------------------------------------------------------- queries ---

## `>> 1` rather than `tile / CELL`: plain integer division truncates toward zero, which disagrees
## with `floori(float(x) / CELL)` for a negative coordinate exactly at `-1` (truncates to cell `0`;
## floors to cell `-1`) — and `_dirty_cells()` calls this on a caller's raw `blocked` tiles, which
## are not guaranteed in-bounds the way a tile that already survived `node_at()` is. A bitwise
## shift is an exact floor division for any integer, tied to `CELL` being a power of two the way
## every other constant in this file (`_SLOT_OFFSET`'s four entries, the sixteen masks) is already
## tied to `CELL == 2`.
##
## Flooring and truncating differ only at negative tiles, which lie outside the map. A cell that
## only adds dirty cells changes what a query costs, never its answer: a dirty cell is answered at
## tile resolution, which agrees with its node's answer for every tile of it. (A cell that left a
## blocked tile's own cell out of the dirty set would ignore the block.)
func _cell_of_tile(tile: Vector2i) -> Vector2i:
	return Vector2i(tile.x >> 1, tile.y >> 1)

func _dirty_cells(blocked: Dictionary) -> Dictionary:
	var dirty := {}
	for tile: Vector2i in blocked:
		dirty[_cell_of_tile(tile)] = true
	return dirty

## The key a tile answers to for this query: its base node id where the query leaves its cell
## alone, or a key naming the tile itself where the cell is dirty — a cell touched by at least one
## blocked tile of this query, and therefore not safe to answer for at the cached, unblocked
## resolution.
func _key_of(tile: Vector2i, blocked: Dictionary, dirty: Dictionary) -> int:
	if blocked.has(tile):
		return NONE
	var node := node_at(tile)
	if node < 0:
		return NONE
	if dirty.has(_cell_of_tile(tile)):
		return _TILE_KEY_OFFSET + tile.y * _map_size.x + tile.x
	return node

## The query keys beside `key` that `blocked` leaves open, `dirty` being the cells it touches
## (`flood()`'s own). What a flood walks by (`ReachabilityFlood`).
func neighbour_keys(key: int, blocked: Dictionary, dirty: Dictionary) -> Array[int]:
	var found: Array[int] = []
	if key >= _TILE_KEY_OFFSET:
		var flat := key - _TILE_KEY_OFFSET
		var tile := Vector2i(flat % _map_size.x, flat / _map_size.x)
		for offset in _NEIGHBOUR_STEPS:
			var neighbour := _key_of(tile + offset, blocked, dirty)
			if neighbour != NONE:
				found.append(neighbour)
		return found
	for edge: Array in _edges[key]:
		var tile_there: Vector2i = edge[2]
		if dirty.has(_cell_of_tile(tile_there)):
			var neighbour := _key_of(tile_there, blocked, dirty)
			if neighbour != NONE:
				found.append(neighbour)
		else:
			found.append(edge[0] as int)
	return found

## Every tile reached from `sources`, as the set of query keys a caller hands to `reaches()`.
## `blocked` is on top of the day's own walkable tiles, never instead of them — a closure's
## barrier, an event's obstruction circle, whatever the caller is asking "what if this were gone"
## about.
##
## **Carries its own dirty-cell set home with it**, stashed under `_DIRTY_KEY` — see `reaches()`,
## which used to recompute `_dirty_cells(blocked)` from scratch on every single call even though
## every caller (`ClosurePlanner._area_is_reached`, `CityMap`'s closed-street check,
## `EventScheduler`) loops it with the exact `blocked` set already given here. `_DIRTY_KEY` is
## negative, so it can never collide with a real node id or tile key, both of which are `>= 0`.
func flood(sources: Array, blocked: Dictionary = {}) -> Dictionary:
	var taken := begin_flood(sources, blocked)
	taken.finish()
	return taken.reached()

## **The flood `flood()` makes, not yet taken a step of** (`ReachabilityFlood`): the same keys
## reached over the same `blocked` tiles whichever way it is run, whole or a few keys at a time.
## `blocked` is read as it stands at each step, so the caller leaves it as it is until the flood is
## done or dropped.
func begin_flood(sources: Array, blocked: Dictionary = {}) -> ReachabilityFlood:
	var dirty := _dirty_cells(blocked)
	var seeds: Array[int] = []
	for source: Vector2i in sources:
		var key := _key_of(source, blocked, dirty)
		if key != NONE:
			seeds.append(key)
	return ReachabilityFlood.new(self, blocked, dirty, seeds)

## `reached`, a flood's keys, with the dirty cells it was made over stashed beside them
## (`_DIRTY_KEY`): what `reaches()` reads. Answers `reached` itself.
func sealed(reached: Dictionary, dirty: Dictionary) -> Dictionary:
	reached[_DIRTY_KEY] = dirty
	return reached

## Whether `tile` is in a `reached` set `flood()` returned for the **same** `blocked` dictionary.
## Reads the dirty-cell set `flood()` already computed and stashed in `reached` rather than
## recomputing `_dirty_cells(blocked)` again — the whole point of a caller being required to pass
## back the same `blocked` it flooded with is that the two can never disagree, so there is nothing
## a fresh computation here could catch that trusting `reached`'s own could not.
func reaches(tile: Vector2i, blocked: Dictionary, reached: Dictionary) -> bool:
	var dirty: Dictionary = reached.get(_DIRTY_KEY, {})
	var key := _key_of(tile, blocked, dirty)
	return key != NONE and reached.has(key)
