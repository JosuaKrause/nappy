class_name ReachabilityGrid
extends RefCounted
## The tile graph, contracted into the cells of the streets' lattice (`RouteCells`): a park's
## frontage, a courtyard's one archway and an alley's width as a connection count all fall out of
## the tiles, with no rule of their own.
##
## **A cell is wholly sidewalk, wholly road or wholly block**, since it is one band of the lattice
## each way, so a cell answers for every one of its tiles which street it is on and which part of it.
##
## **A cell contributes one node per 4-connected component of its own walkable tiles.** A sliver
## building with open ground either side of it leaves a cell two components that touch different
## sides, and a whole-cell node would walk straight through a real wall; two tiles that meet only at
## a corner are two components too.
##
## **This is the tile graph contracted, not a coarser approximation of it.** `flood()` with no
## `blocked` tiles agrees with `CityMap.walk_field` exactly, over every seed
## `tests/test_reachability_grid.gd` sweeps — that agreement is the whole of what "contracted" is
## allowed to mean.
##
## **A query may hand in extra blocked tiles** — a candidate closure's barrier, an event's
## obstruction circle — that the grid was not built with. Rebuilding the whole grid per query would
## throw away the point of contracting it, so a query instead treats only the nodes the blocked
## tiles actually lie in at **tile** granularity, falling back to the same tile-by-tile adjacency
## `CityMap.walk_field` uses there, and everything else at the cheaper node granularity. That is
## what keeps a split correct even when nothing at build time could have predicted it: a
## blocked tile can turn one component into two, and a query only has to get
## that right for the handful of nodes the blocking actually reaches.

## Keys above this are a specific tile of a node a query has marked dirty, rather than a node
## id. Comfortably above any node id or flat tile index this project's map sizes produce.
const _TILE_KEY_OFFSET := 1 << 24
const NONE := -1
## Where `flood()` stashes the set of dirty nodes it already built inside the `reached` `Dictionary` it
## returns — see `reaches()`. Below every real key `reached` otherwise carries (a node id or a
## `_TILE_KEY_OFFSET`-based tile key, both `>= 0`), so it can never collide with one.
const _DIRTY_KEY := -2
## The four axis steps `neighbour_keys()` walks a dirty tile's neighbours by — a `const` so the
## array is built once rather than as a fresh literal on every call.
const _NEIGHBOUR_STEPS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]

var _map_size := Vector2i.ZERO
## The cells the tiles are contracted into, the map's own (`CityMap.route_cells()`).
var _cells: RouteCells
## tile flat index -> node id, or -1 where the tile is not walkable.
var _node_of_tile: PackedInt32Array
## node id -> cell coordinate it belongs to.
var _cell_of_node: Array[Vector2i] = []
## node id -> Array of `[neighbour node id, tile in this node, tile in the neighbour]`. Both
## directions of a boundary are stored whenever both exist, deliberately not deduplicated to one
## per node pair — a query that finds one tile of the boundary blocked still has the others.
var _edges: Array = []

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
	grid._cells = map.route_cells()
	var tile_count := map_size.x * map_size.y
	grid._node_of_tile = PackedInt32Array()
	grid._node_of_tile.resize(tile_count)
	grid._node_of_tile.fill(NONE)

	# Where each column and row of cells starts, with the end of the last one behind it: asked of the
	# cells once an axis, since the build reads every cell of the map twice.
	var count := grid._cells.count()
	var columns := PackedInt32Array()
	for cx in count.x + 1:
		columns.append(grid._cells.rect_of(Vector2i(cx, 0)).position.x)
	var rows := PackedInt32Array()
	for cy in count.y + 1:
		rows.append(grid._cells.rect_of(Vector2i(0, cy)).position.y)

	for cy in count.y:
		for cx in count.x:
			var cell := Vector2i(cx, cy)
			var open: Array[Vector2i] = []
			for y in range(rows[cy], rows[cy + 1]):
				for x in range(columns[cx], columns[cx + 1]):
					var tile := Vector2i(x, y)
					if map.passable(tile, ground):
						open.append(tile)
			if open.is_empty():
				continue
			# A cell that is open ground throughout, as nearly every one is, is one piece.
			var area := (columns[cx + 1] - columns[cx]) * (rows[cy + 1] - rows[cy])
			var pieces: Array = [open] if open.size() == area else _pieces_of(open)
			for piece: Array[Vector2i] in pieces:
				var node := grid._edges.size()
				grid._edges.append([])
				grid._cell_of_node.append(cell)
				for tile in piece:
					grid._node_of_tile[tile.y * map_size.x + tile.x] = node
	grid._build_edges(columns, rows)
	return grid

## The 4-connected components of `open`, a cell's walkable tiles in reading order: each a list of
## tiles, the components in the order of their first tiles.
static func _pieces_of(open: Array[Vector2i]) -> Array:
	var left := {}
	for tile in open:
		left[tile] = true
	var pieces: Array = []
	for first in open:
		if not left.erase(first):
			continue
		var piece: Array[Vector2i] = [first]
		var head := 0
		while head < piece.size():
			for step in _NEIGHBOUR_STEPS:
				var beside := piece[head] + step
				if left.erase(beside):
					piece.append(beside)
			head += 1
		pieces.append(piece)
	return pieces

## The edges over the right and the lower side of every cell, the cells' columns and rows starting
## where `columns` and `rows` say.
func _build_edges(columns: PackedInt32Array, rows: PackedInt32Array) -> void:
	for cy in rows.size() - 1:
		var below := rows[cy + 1]
		for cx in columns.size() - 1:
			var right := columns[cx + 1]
			for y in range(rows[cy], below):
				_maybe_edge(Vector2i(right - 1, y), Vector2i(right, y))
			for x in range(columns[cx], right):
				_maybe_edge(Vector2i(x, below - 1), Vector2i(x, below))

## Records both directions of one boundary tile-pair, whenever both tiles are walkable. Not
## deduplicated against the cell's other boundary tile-pairs on the same side — see `_edges` on
## why a query needs each kept separately.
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

## The cell a node belongs to.
func cell_of(node: int) -> Vector2i:
	return _cell_of_node[node]

## A tile of a node's cell, for translating a route back to the streets it touches. Any tile
## does, since `StreetNetwork.segment_containing` answers the same way for every tile of one cell.
func any_tile_of(node: int) -> Vector2i:
	return _cells.rect_of(cell_of(node)).position

## The base neighbours of a node: `[neighbour node id, tile in this node, tile in the neighbour]`
## for every boundary tile pair. Used by `RouteTree`'s own walk, which grows on the grid as it is —
## today's closures are never in it, because the tree is grown before they are chosen.
func neighbours(node: int) -> Array:
	return _edges[node]

# ---------------------------------------------------------------------- queries ---

## The nodes a query's blocked tiles lie in, which are the ones it may not answer for whole. A blocked
## tile nobody can stand on is in none, and shuts nothing.
func _dirty_nodes(blocked: Dictionary) -> Dictionary:
	var dirty := {}
	for tile: Vector2i in blocked:
		var node := node_at(tile)
		if node != NONE:
			dirty[node] = true
	return dirty

## The key a tile answers to for this query: its base node id where the query leaves its node
## alone, or a key naming the tile itself where the node is dirty — a node at least one
## blocked tile of this query lies in, and therefore not safe to answer for at the cached, unblocked
## resolution.
func _key_of(tile: Vector2i, blocked: Dictionary, dirty: Dictionary) -> int:
	if blocked.has(tile):
		return NONE
	var node := node_at(tile)
	if node < 0:
		return NONE
	if dirty.has(node):
		return _TILE_KEY_OFFSET + tile.y * _map_size.x + tile.x
	return node

## The query keys beside `key` that `blocked` leaves open, `dirty` being the nodes it touches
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
		var there: int = edge[0]
		if dirty.has(there):
			var neighbour := _key_of(edge[2] as Vector2i, blocked, dirty)
			if neighbour != NONE:
				found.append(neighbour)
		else:
			found.append(there)
	return found

## Every tile reached from `sources`, as the set of query keys a caller hands to `reaches()`.
## `blocked` is on top of the day's own walkable tiles, never instead of them — a closure's
## barrier, an event's obstruction circle, whatever the caller is asking "what if this were gone"
## about.
##
## **Carries its own set of dirty nodes home with it**, stashed under `_DIRTY_KEY`, for `reaches()` to
## read: every caller (`ClosurePlanner._area_is_reached`, `CityMap`'s closed-street check,
## `EventScheduler`) asks it in a loop with the `blocked` set given here. `_DIRTY_KEY` is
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
	var dirty := _dirty_nodes(blocked)
	var seeds: Array[int] = []
	for source: Vector2i in sources:
		var key := _key_of(source, blocked, dirty)
		if key != NONE:
			seeds.append(key)
	return ReachabilityFlood.new(self, blocked, dirty, seeds)

## `reached`, a flood's keys, with the dirty nodes it was made over stashed beside them
## (`_DIRTY_KEY`): what `reaches()` reads. Answers `reached` itself.
func sealed(reached: Dictionary, dirty: Dictionary) -> Dictionary:
	reached[_DIRTY_KEY] = dirty
	return reached

## Whether `tile` is in a `reached` set `flood()` returned for the **same** `blocked` dictionary.
## Reads the dirty nodes `flood()` already worked out and stashed in `reached` rather than
## working `_dirty_nodes(blocked)` out again — the whole point of a caller being required to pass
## back the same `blocked` it flooded with is that the two can never disagree, so there is nothing
## a fresh computation here could catch that trusting `reached`'s own could not.
func reaches(tile: Vector2i, blocked: Dictionary, reached: Dictionary) -> bool:
	var dirty: Dictionary = reached.get(_DIRTY_KEY, {})
	var key := _key_of(tile, blocked, dirty)
	return key != NONE and reached.has(key)
