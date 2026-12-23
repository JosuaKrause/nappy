class_name CalmEdge
extends RefCounted
## **The edge of one calm area**: the ground outside it that touches it, **its ways in** and where a
## route to it ends. A cell is the route tree's own unit (`RouteCells`, a band of the streets'
## lattice), and it touches the area when one of its tiles is 4-adjacent to ground of the area; for a
## one-block park that is the sidewalk cells along its four sides, and no cell of a junction box,
## since a box meets the blocks at its corners only diagonally. So nobody steps from a box straight
## onto a park: the first ground that touches it is the first sidewalk cell of a street that runs
## along it.
##
## **Everybody who asks where a calm area can be entered asks this**: the day's tree
## (`RouteTree`), the tutorial route (`TutorialRoute`), the streets an area is entered from
## (`ClosurePlanner.CalmArea.access`), the regions, which keep the streets round an area together
## (`RegionPlanner`), and the fence that shuts a park (`ParkClosure`), which the police cordon tapes
## along. The map makes one for each area and hands it out (`CityMap.calm_edge()`).
##
## **Two things are told apart.** The *edge* is all of the ground along the area's sides, whether or
## not she can step in from it: `cells()`, `frontage()`, `streets()`, `junctions()` and `touches()`,
## which keep every other route off a park's streets. A *way in* (`ways_in()`) is a stretch of it she
## can step in from: a tile of the area she can stand on with ground outside it she can stand on
## (`CityMap.is_walkable()`, which knows what is solid in the city as built). So an open park has one,
## its whole edge; a court has one at each archway; and an area with something solid along its sides
## would have one at each opening. Nothing here asks which of these an area is.
##
## **It reads only what never changes in a run**: the area's rect, which ground can be walked and which
## streets the city has, never what a block is that day, so one edge serves every day (**city**: no purpose change moves a
## walkable tile). It keeps no map, so a test hands it a hand-drawn one.

const _NEIGHBOUR_OFFSETS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP,
		Vector2i.DOWN]
## The sides in the order she would walk round the area, clockwise from the north-west corner.
const _ROUND: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

## One straight stretch of a way in along one side of the area: the area's own tiles she steps onto,
## as a strip one tile deep. Where the way in goes on round a corner of the area, the stretch says at
## which of its ends.
class Opening extends RefCounted:
	var _outward: Vector2i
	var _strip: Rect2i
	var _start_turns := false
	var _end_turns := false

	func _init(out: Vector2i, tiles: Rect2i) -> void:
		_outward = out
		_strip = tiles

	## The step out of the area from it.
	func outward() -> Vector2i:
		return _outward

	## The area's own tiles along it, a strip one tile deep.
	func strip() -> Rect2i:
		return _strip

	## Whether the way in goes on round the corner at its west or north end.
	func start_turns_a_corner() -> bool:
		return _start_turns

	## Whether the way in goes on round the corner at its east or south end.
	func end_turns_a_corner() -> bool:
		return _end_turns

	## Goes on round the corner at the end a walk clockwise round the area leaves it by (`leaving`)
	## or comes to it by.
	func _turn(leaving: bool) -> void:
		var clockwise_is_forward := _outward == Vector2i.UP or _outward == Vector2i.RIGHT
		if leaving == clockwise_is_forward:
			_end_turns = true
		else:
			_start_turns = true

## One way in: the stretches of the area's sides that are one opening, joined round the corners.
class Entrance extends RefCounted:
	var _openings: Array[Opening] = []

	func _init(openings: Array[Opening]) -> void:
		_openings = openings

	## Its stretches on the side `out` faces, from west to east or north to south.
	func openings_on(out: Vector2i) -> Array[Opening]:
		var found: Array[Opening] = []
		for opening in _openings:
			if opening.outward() == out:
				found.append(opening)
		found.sort_custom(func(a: Opening, b: Opening) -> bool:
			return _is_read_before(a.strip().position, b.strip().position))
		return found

	## Its first tile in reading order.
	func _first_tile() -> Vector2i:
		var first := _openings[0].strip().position
		for opening in _openings:
			if _is_read_before(opening.strip().position, first):
				first = opening.strip().position
		return first

	static func _is_read_before(a: Vector2i, b: Vector2i) -> bool:
		return a.y < b.y or (a.y == b.y and a.x < b.x)

var _rect: Rect2i
var _frontage: Array[Vector2i] = []
var _cells: Array[Vector2i] = []
var _cell_set := {}
var _street_keys: Array[Vector3i] = []
var _junction_list: Array[Vector2i] = []
## The junctions round the area that a street of the city reaches: those a route can come to.
var _come_to := {}
var _ways_in: Array[Entrance] = []
## Side -> the cells in front of a way in on that side, in the edge's order.
var _in_front := {}
var _lattice: StreetLattice
var _route_cells: RouteCells

## The edge of the calm area whose rect is `rect` on `map`.
static func of(map: CityMap, rect: Rect2i) -> CalmEdge:
	var edge := CalmEdge.new()
	edge._rect = rect
	edge._lattice = map.lattice()
	edge._route_cells = map.route_cells()
	edge._find_the_ground(map)
	edge._find_the_streets_and_junctions(map)
	edge._find_the_junctions_a_route_comes_to(map)
	edge._find_the_ways_in(map)
	return edge

## The walkable ground outside the area next to ground of it. What stands on the area's own tile is
## not asked, since a side that is shut is a side all the same.
func _find_the_ground(map: CityMap) -> void:
	var seen := {}
	for tile in _rim():
		if not Tile.is_walkable(map.tile_at(tile)):
			continue
		for offset in _NEIGHBOUR_OFFSETS:
			var neighbour := tile + offset
			if _rect.has_point(neighbour) or seen.has(neighbour) or not map.is_walkable(neighbour):
				continue
			seen[neighbour] = true
			_frontage.append(neighbour)
			_cell_set[_route_cells.cell_of(neighbour)] = true
	for cell: Vector2i in _cell_set:
		_cells.append(cell)
	_cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.y < b.y or (a.y == b.y and a.x < b.x))

## The area's outermost tiles in reading order, each once: no other tile of it has a neighbour
## outside.
func _rim() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y in range(_rect.position.y, _rect.end.y):
		var is_a_side := y == _rect.position.y or y == _rect.end.y - 1
		var step := 1 if is_a_side else maxi(1, _rect.size.x - 1)
		for x in range(_rect.position.x, _rect.end.x, step):
			found.append(Vector2i(x, y))
	return found

## The streets that hold a cell of the edge and the junctions at their ends, with any junction whose
## box holds a cell of the edge (a T on a zone's side), each once, in the edge's cell order.
func _find_the_streets_and_junctions(map: CityMap) -> void:
	var streets := {}
	var junctions := {}
	for cell in _cells:
		var rect := _route_cells.rect_of(cell)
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

## The junctions round the area that have a street, whether or not they are of `_junction_list`: an
## archway can open straight into the box of a junction no street of the area leads to. Those from the
## one the area's north-west tile is counted from to the one past its far corner: any other is a block
## or more away, further than a way in reaches.
func _find_the_junctions_a_route_comes_to(map: CityMap) -> void:
	var first := _lattice.streets_before(_rect.position)
	var last := _lattice.streets_before(_rect.end) + Vector2i.ONE
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var junction := Vector2i(x, y)
			for street in map.street_network().at_junction(junction):
				if map.has_street(street.key()):
					_come_to[junction] = true
					break

## The ways in: each side cut into the stretches she can step in along, and the stretches that meet at
## a corner of the area put together.
func _find_the_ways_in(map: CityMap) -> void:
	var round_the_area: Array[Opening] = []
	for out in _ROUND:
		var on_it := _openings_of(map, out)
		_in_front[out] = _cells_in_front_of(on_it)
		if out == Vector2i.DOWN or out == Vector2i.LEFT:
			on_it.reverse()
		round_the_area.append_array(on_it)
	var count := round_the_area.size()
	var goes_on: Array[bool] = []
	for i in count:
		goes_on.append(_meet_at_a_corner(round_the_area[i], round_the_area[(i + 1) % count]))
	# The walk round starts where one way in ends, so none is cut in two; a way in with no end is the
	# whole edge, and any start will do.
	var first := goes_on.find(false) + 1
	var together: Array[Opening] = []
	for k in count:
		var i := (first + k) % count
		together.append(round_the_area[i])
		if not goes_on[i] or k == count - 1:
			_ways_in.append(Entrance.new(together))
			together = []
	_ways_in.sort_custom(func(a: Entrance, b: Entrance) -> bool:
		return Entrance._is_read_before(a._first_tile(), b._first_tile()))

## The stretches of the side `out` faces that she can step in along, from west to east or north to
## south. Every side is read whole, corner tiles included: a corner tile is on both of its sides.
func _openings_of(map: CityMap, out: Vector2i) -> Array[Opening]:
	var found: Array[Opening] = []
	var along := Vector2i(absi(out.y), absi(out.x))
	var side := _side(out)
	var length: int = maxi(side.size.x, side.size.y)
	var start := -1
	for i in range(0, length + 1):
		var tile := side.position + along * i
		var is_open := i < length and map.is_walkable(tile) and map.is_walkable(tile + out)
		if is_open and start < 0:
			start = i
		elif not is_open and start >= 0:
			found.append(Opening.new(out, Rect2i(side.position + along * start,
					Vector2i.ONE + along * (i - start - 1))))
			start = -1
	return found

## The area's own tiles along the side `out` faces.
func _side(out: Vector2i) -> Rect2i:
	var from := _rect.position
	if out == Vector2i.DOWN:
		from.y = _rect.end.y - 1
	elif out == Vector2i.RIGHT:
		from.x = _rect.end.x - 1
	return Rect2i(from, Vector2i(_rect.size.x, 1) if out.y != 0 else Vector2i(1, _rect.size.y))

## Whether `next` goes on round the corner `opening` ends at on a walk clockwise round the area, and
## tells both that they turn it: both reach the corner's tile, which is on both sides.
func _meet_at_a_corner(opening: Opening, next: Opening) -> bool:
	var out := opening.outward()
	var next_side := Vector2i(-out.y, out.x)
	if next.outward() != next_side:
		return false
	var corner := _side(out).intersection(_side(next_side)).position
	if not opening.strip().has_point(corner) or not next.strip().has_point(corner):
		return false
	opening._turn(true)
	next._turn(false)
	return true

## The cells she steps in from along `openings`, in the edge's order.
func _cells_in_front_of(openings: Array[Opening]) -> Array[Vector2i]:
	var set_of_them := {}
	for opening in openings:
		var strip := opening.strip()
		for y in range(strip.position.y, strip.end.y):
			for x in range(strip.position.x, strip.end.x):
				set_of_them[_route_cells.cell_of(Vector2i(x, y) + opening.outward())] = true
	return _those_in(set_of_them)

## The cells of the edge that are keys of `wanted`, in the edge's order.
func _those_in(wanted: Dictionary) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for cell in _cells:
		if wanted.has(cell):
			found.append(cell)
	return found

## The cells of the edge, as cell coordinates, in reading order.
func cells() -> Array[Vector2i]:
	return _cells

## The tiles of the edge that touch the area, those next to its ground, in the reading order of the
## area's tiles they are next to: where a search that walks tiles leaves the area.
func frontage() -> Array[Vector2i]:
	return _frontage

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
	return _cell_set.has(_route_cells.cell_of(tile))

## **The ways in**, in the reading order of their first tiles: one for an open park, its whole edge.
func ways_in() -> Array[Entrance]:
	return _ways_in

## **Where a route to the area that comes to `junction` ends**: the cells she steps in from, as cell
## coordinates in the edge's order. On each side of the area the junction is on, they are the cells in
## front of a way in that lie in or beside the junction's box, so an open park is entered right at the
## corner; and where a side has none there, the nearest one along it. None at a junction that is on
## no side with a way in, and none at one with no street, as in the middle of a lot that took its
## streets in. The junction need not be of `junctions()`.
func end_cells_at(junction: Vector2i) -> Array[Vector2i]:
	if not _come_to.has(junction):
		return []
	var box := _lattice.box_rect(junction)
	var beside := [box.grow_individual(1, 0, 1, 0), box.grow_individual(0, 1, 0, 1)]
	var ends := {}
	for out in _ROUND:
		var in_front: Array[Vector2i] = _in_front[out]
		var is_at_the_box := false
		for cell in in_front:
			var rect := _route_cells.rect_of(cell)
			if rect.intersects(beside[0] as Rect2i) or rect.intersects(beside[1] as Rect2i):
				ends[cell] = true
				is_at_the_box = true
		if not is_at_the_box and not in_front.is_empty() and _is_on_the_side(box, out):
			ends[_nearest_along(in_front, box, out)] = true
	return _those_in(ends)

## Whether a street along the side `out` faces runs through `box` or ends at it: the box holds a tile
## of the line just outside that side, or of its first tile past either end.
func _is_on_the_side(box: Rect2i, out: Vector2i) -> bool:
	var line := _side(out)
	line.position += out
	return box.intersects(line.grow_individual(absi(out.y), absi(out.x), absi(out.y), absi(out.x)))

## The one of `in_front`, never empty, with the shortest walk to it from `box` along the side `out`
## faces, the first of two as near.
func _nearest_along(in_front: Array[Vector2i], box: Rect2i, out: Vector2i) -> Vector2i:
	var axis := 0 if out.y != 0 else 1
	var nearest := in_front[0]
	var least := -1
	for cell in in_front:
		var rect := _route_cells.rect_of(cell)
		var walk := maxi(rect.position[axis] - box.end[axis], box.position[axis] - rect.end[axis])
		if least < 0 or walk < least:
			least = walk
			nearest = cell
	return nearest

## The tile of the area beside `cell`, a cell a route to it ends on, or `(-1, -1)` for a cell that is not
## beside it. It is in another cell than `cell`: a court's archway shares one with the court.
func tile_inside_from(cell: Vector2i) -> Vector2i:
	var rect := _route_cells.rect_of(cell)
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			for offset in _NEIGHBOUR_OFFSETS:
				var neighbour := Vector2i(x, y) + offset
				if _rect.has_point(neighbour) and _route_cells.cell_of(neighbour) != cell:
					return neighbour
	return Vector2i(-1, -1)
