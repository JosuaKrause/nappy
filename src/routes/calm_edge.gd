class_name CalmEdge
extends RefCounted
## **The edge of one calm area**: every cell outside it that touches it. A cell is the route tree's
## own unit (`ReachabilityGrid.CELL` tiles square), and it touches the area when one of its tiles is
## 4-adjacent to a tile of the area's calm ground; for a one-block park that is the sixteen sidewalk
## cells along its four sides, and no cell of a junction box, since a box meets the blocks at its
## corners only diagonally. So nobody steps from a box straight onto a park: the first ground that
## touches it is the first sidewalk cell of a street that runs along it.
##
## `touches()` answers a tile, and **an end cell** of a junction is a cell of the edge in or beside that
## junction's box, where a route to the area steps off toward the grass (`end_cells_at()`).
##
## A pure function of the map's tiles and one area's rect, no grid, so a test hands it a hand-drawn
## map. It reads `ReachabilityGrid.CELL` for the cell size and nothing else of the grid.

const _NEIGHBOUR_OFFSETS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP,
		Vector2i.DOWN]

var _cells: Array[Vector2i] = []
var _cell_set := {}
var _street_keys: Array[Vector3i] = []
var _junction_list: Array[Vector2i] = []
var _lattice: StreetLattice

## The edge of the calm area whose rect is `rect` on `map`: every walkable cell outside the rect with
## a tile next to a calm tile of it.
static func of(map: CityMap, rect: Rect2i) -> CalmEdge:
	var edge := CalmEdge.new()
	edge._lattice = map.lattice()
	for tile in map.rect_tiles(rect):
		if not Tile.is_calm(map.tile_at(tile)):
			continue
		for offset in _NEIGHBOUR_OFFSETS:
			var neighbour := tile + offset
			if rect.has_point(neighbour) or not map.is_walkable(neighbour):
				continue
			edge._cell_set[_cell_of(neighbour)] = true
	for cell: Vector2i in edge._cell_set:
		edge._cells.append(cell)
	edge._cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.y < b.y or (a.y == b.y and a.x < b.x))
	edge._find_the_streets_and_junctions(map)
	return edge

## The streets that hold a cell of the edge and the junctions at their ends, with any junction whose
## box holds a cell of the edge (a T on a zone's side), each once, in the edge's cell order.
func _find_the_streets_and_junctions(map: CityMap) -> void:
	var streets := {}
	var junctions := {}
	for cell in _cells:
		var rect := rect_of(cell)
		for tile in map.rect_tiles(rect):
			var junction := map.lattice().junction_at(tile)
			if junction != Vector2i(-1, -1) and not junctions.has(junction):
				junctions[junction] = true
				_junction_list.append(junction)
			var segment := map.street_network().segment_containing(tile)
			if segment == null or not map.has_street(segment.key()) or streets.has(segment.key()):
				continue
			streets[segment.key()] = true
			_street_keys.append(segment.key())
			for end: Vector2i in [segment.a, segment.b]:
				if not junctions.has(end):
					junctions[end] = true
					_junction_list.append(end)

## The cells of the edge, as cell coordinates, in reading order.
func cells() -> Array[Vector2i]:
	return _cells

## The keys of the streets that hold a cell of the edge: for a one-block park the four streets round
## it, for a courtyard none, since its archway touches it from inside the block.
func streets() -> Array[Vector3i]:
	return _street_keys

## The park's junctions: the junctions at the ends of its streets, and any junction whose box holds
## a cell of the edge. A route to the area ends at the first of them it reaches.
func junctions() -> Array[Vector2i]:
	return _junction_list

## Whether the cell holding `tile` is a cell of the edge.
func touches(tile: Vector2i) -> bool:
	return _cell_set.has(_cell_of(tile))

## The cells of the edge in or beside `junction`'s box, as cell coordinates in the edge's order: the
## ground a route reaches the area from at that junction, where it steps off toward the grass.
func end_cells_at(junction: Vector2i) -> Array[Vector2i]:
	var box := _lattice.box_rect(junction)
	var along_x := box.grow_individual(1, 0, 1, 0)
	var along_y := box.grow_individual(0, 1, 0, 1)
	var found: Array[Vector2i] = []
	for cell in _cells:
		var rect := rect_of(cell)
		if rect.intersects(along_x) or rect.intersects(along_y):
			found.append(cell)
	return found

## The tile rect a cell of the edge is.
static func rect_of(cell: Vector2i) -> Rect2i:
	return Rect2i(_origin_of(cell), Vector2i.ONE * ReachabilityGrid.CELL)

static func _origin_of(cell: Vector2i) -> Vector2i:
	return cell * ReachabilityGrid.CELL

## The cell holding `tile`, floored the way the grid floors it.
static func _cell_of(tile: Vector2i) -> Vector2i:
	return Vector2i(floori(float(tile.x) / ReachabilityGrid.CELL),
			floori(float(tile.y) / ReachabilityGrid.CELL))
