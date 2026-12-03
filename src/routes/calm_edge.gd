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

## The edge of the calm area whose rect is `rect` on `map`: every walkable cell outside the rect with
## a tile next to a calm tile of it.
static func of(map: CityMap, rect: Rect2i) -> CalmEdge:
	var edge := CalmEdge.new()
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
	return edge

## Whether the cell holding `tile` is a cell of the edge.
func touches(tile: Vector2i) -> bool:
	return _cell_set.has(_cell_of(tile))

## The cells of the edge in or beside `junction`'s box, as cell coordinates in the edge's order: the
## ground a route reaches the area from at that junction, where it steps off toward the grass.
func end_cells_at(junction: Vector2i) -> Array[Vector2i]:
	var box := Rect2i(junction * CityMap.period(),
			Vector2i(Tuning.STREET_WIDTH, Tuning.STREET_WIDTH))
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
