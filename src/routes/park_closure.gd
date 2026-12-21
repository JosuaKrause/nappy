class_name ParkClosure
extends RoadClosure
## One fenced run of `CityMap.fenced_park_block()`'s edge — the one calm area this run ever physically
## closes, at most once, in act III or later. *(PLAYTEST-140, statement 9: "doing it for one park,
## sure, more towards the later stages of the game once but not for regular".)* Every other used
## area is off the route tree the same way (`CityMap.shut_calm()`) but carries no fence at all: this
## class only ever draws the one area `CityMap.fenced_park_block()` names.
##
## **It is a `RoadClosure` so that it is drawn, and stands in her way, exactly as a closed street's
## barriers do.** `ClosurePlanner.plan_day` hands these to `City` beside the day's street closures,
## and `City._spawn_closure()` stands a line of `ParkFenceMarker` panels, with a
## mounted `park_sign.svg` at the run's midpoint and one static body behind the line — at every point
## `mouth_centres()` answers, lying the way `barrier_runs_across()` says. The kind is `PARK`, which
## like `CORDON` leaves nothing lying anywhere. So the one fenced park reads the way a shut street
## reads, from the pavement beside it, before she has taken a step onto it.
##
## **Which park is fenced is not decided here**: `CityMap._shut_the_spent_calm()` decides it at the
## repaint, from `ClosurePlanner.calm_to_shut()`'s own candidates, and `CityMap.fenced_park_block()` records
## it. This is only the fence around what was decided.
##
## **The fence stands on the calm ground's own edge row, never on the pavement.** A barrier line is
## `Tuning.CLOSURE_BARRIER_DEPTH` deep and stands half of that inside the edge, so the pavement
## beside the park stays exactly as wide as it was and a route that runs along it is untouched.
## **One line covers a whole run, end to end, and no two lines overlap or overshoot one another.**
## `barrier_width()` overrides `RoadClosure`'s own street-width answer with the run's real length, so
## `City._spawn_barrier()` tiles panels across exactly that length rather than a fixed one — a run
## far longer or shorter than a street's mouth still reads as one continuous rail, with no overhang
## past either end of its own ground.
##
## **Where two runs meet at a corner of the area they turn on one shared post.** A run covers its
## own tiles of the edge, corner tiles included, on every side; where the next side's run also
## reaches the same corner tile, each line stops exactly at the corner of the two fence lines
## (half a barrier's depth in from both edges) and one `park_post.svg` stands there. Both
## broadside rails meet the end-on rails at their own elevation above that same ground point.
## End-on, the upper rail hides most of the lower; the two never become parallel ground lines.
## A run that ends anywhere
## else — against a wall, or at an archway's jamb — runs to the end of its own ground and ends on a
## post of its own, inset so the post stays on that ground. See `fence()` and `posts()`.
##
## **An entrance is any tile of the edge with walkable ground outside it.** An open park's lot is
## bordered by pavement all round, so every side is one run; a courtyard's court is walled but for
## the archway, so its one run is exactly where the archway lands, flush with its jambs rather than
## overhanging them.

## The strip of edge a fence stands on, dressed as the street a `RoadClosure` closes — so everything
## that asks a closure about its street (the day's holds, the run log's `street_key()` and
## `street_words()`, the telemetry map's `mouth_rects()`) asks this one without learning a second
## kind of closure.
##
## **Its key is never a real street's.** A lattice key's third component is 0 or 1 for the two
## orientations; this is 2 or 3, so holding it (`DayPlanner` holds every closure's segment) holds
## nothing a car, a walker or a catalogue row ever asks about, and
## `StreetNetwork.by_key()` answers null for it. `a` and `b` are the block that anchors the area,
## which is what a log line naming this closure should point at.
class Edge extends StreetNetwork.Segment:
	## The one-tile strip of the area's edge this fence stands on.
	var run: Rect2i

	func _init(lattice: StreetLattice, anchor: Vector2i, strip: Rect2i, runs_horizontal: bool) -> void:
		super(lattice, anchor, runs_horizontal)
		b = anchor
		run = strip

	## Overrides StreetNetwork.Segment.key.
	func key() -> Vector3i:
		return Vector3i(run.position.x, run.position.y, 2 if horizontal else 3)

	## Overrides StreetNetwork.Segment.tile_rect.
	func tile_rect() -> Rect2i:
		return run

	## Both ends are the strip itself: the fence stands along the whole of it rather than at two
	## mouths.
	##
	## Overrides StreetNetwork.Segment.mouth_rect.
	func mouth_rect(_at_a: bool) -> Rect2i:
		return run

## Clearance from an open end to its post's center, keeping the foot and outline on the
## run's own ground. The renderer ends the rails at the post without shortening collision.
const POST_HALF := 4.6

## The calm area this fence belongs to, as the tile rect of its calm ground.
var _area := Rect2i()
## Which way is out of the area from this run — the direction the pavement is in.
var _outward := Vector2i.ZERO
## Where the line starts and ends along its run, in world pixels on the run's own axis (x for a
## north or south edge, y for a west or east one). The run's own tiles, except at an end that turns
## a corner onto the next side's run, which stops at the corner of the two fence lines instead.
var _from_along := 0.0
var _to_along := 0.0
## Whether each end turns a corner onto the next side's run (`fence()`).
var _joined_start := false
var _joined_end := false
## Where the tiles of the lattice this fence stands on lie in px.
var _grid: TileGrid

func _init(lattice: StreetLattice, anchor: Vector2i, calm_rect: Rect2i, strip: Rect2i, out: Vector2i,
		start_turns := false, end_turns := false) -> void:
	super(RoadClosure.Kind.PARK, Edge.new(lattice, anchor, strip, out.y != 0))
	_area = calm_rect
	_outward = out
	_joined_start = start_turns
	_joined_end = end_turns
	_grid = lattice.grid()
	var horizontal := out.y != 0
	var along := _grid.axis(not horizontal)
	_from_along = along.start_of(strip.position.x if horizontal else strip.position.y)
	_to_along = along.start_of(strip.end.x if horizontal else strip.end.y)
	if _joined_start:
		_from_along = _line(calm_rect, Vector2i.LEFT if horizontal else Vector2i.UP)
	if _joined_end:
		_to_along = _line(calm_rect, Vector2i.RIGHT if horizontal else Vector2i.DOWN)

## Which way is out of the area from this run, a unit step toward the pavement: the side of the area
## the run is on, which day 12's cordon matches its own stretches against and the city's rails sit
## inside of.
func outward() -> Vector2i:
	return _outward

## Whether the run's start (its west or north end) turns a corner onto the next side's run, so its
## line stops on the shared corner post rather than on a post `POST_HALF` in from an open end.
func start_turns_a_corner() -> bool:
	return _joined_start

## Whether the run's end (its east or south end) turns a corner onto the next side's run, as
## `start_turns_a_corner()` asks of the start.
func end_turns_a_corner() -> bool:
	return _joined_end

## Every fence a shut calm area needs: one per run of its edge that has walkable ground outside it,
## each told which of its ends turns a corner onto the next side's run. The two runs at a corner
## are joined when both reach its corner tile, which is the same question asked from either side.
static func fence(map: CityMap, block: Vector2i) -> Array[ParkClosure]:
	var found: Array[ParkClosure] = []
	var rect := ClosurePlanner.calm_area_rect(map, block)
	var runs := {}
	for out: Vector2i in SIDES:
		runs[out] = _entrance_runs(map, rect, out)
	var first := rect.position
	var last := rect.end - Vector2i.ONE
	for out: Vector2i in SIDES:
		var horizontal := out.y != 0
		var row: int = first.y if out == Vector2i.UP else last.y
		var column: int = first.x if out == Vector2i.LEFT else last.x
		for strip: Rect2i in runs[out]:
			var start_corner := Vector2i(first.x, row) if horizontal else Vector2i(column, first.y)
			var end_corner := Vector2i(last.x, row) if horizontal else Vector2i(column, last.y)
			var start_side := Vector2i.LEFT if horizontal else Vector2i.UP
			var end_side := Vector2i.RIGHT if horizontal else Vector2i.DOWN
			var start_turns := strip.has_point(start_corner) \
					and _any_covers(runs[start_side], start_corner)
			var end_turns := strip.has_point(end_corner) and _any_covers(runs[end_side], end_corner)
			found.append(ParkClosure.new(map.lattice(), block, rect, strip, out, start_turns,
					end_turns))
	return found

## The four sides, the west and east first. **The order is load-bearing for the drawing**: `City`
## spawns closures in this order, and y-sorting breaks a tie by the order nodes were added, so an
## end-on column's nearest panel, whose feet share the south run's y, is drawn behind that run's
## rails and its corner post rather than over them.
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

static func _any_covers(strips: Array[Rect2i], tile: Vector2i) -> bool:
	for strip in strips:
		if strip.has_point(tile):
			return true
	return false

## The world coordinate of the fence line on `rect`'s `out` side, across that side: half a
## barrier's depth inside the area's edge. A y for a north or south side, an x for a west or east.
func _line(rect: Rect2i, out: Vector2i) -> float:
	var world := _grid.rect_of(rect)
	var inset := Tuning.CLOSURE_BARRIER_DEPTH * 0.5
	if out == Vector2i.UP:
		return world.position.y + inset
	if out == Vector2i.DOWN:
		return world.end.y - inset
	if out == Vector2i.LEFT:
		return world.position.x + inset
	return world.end.x - inset

## The runs of `rect`'s edge on the `out` side that open onto walkable ground outside it, each as a
## one-tile strip. Every side is scanned whole, corner tiles included: a corner tile belongs to both
## of its sides' runs, and `fence()` is what makes the two meet there rather than cross.
static func _entrance_runs(map: CityMap, rect: Rect2i, out: Vector2i) -> Array[Rect2i]:
	var runs: Array[Rect2i] = []
	var horizontal := out.y != 0
	var length: int = rect.size.x if horizontal else rect.size.y
	var start := -1
	for i in range(0, length + 1):
		var open := false
		if i < length:
			var tile := _edge_tile(rect, out, i)
			open = map.is_walkable(tile) and map.is_walkable(tile + out)
		if open and start < 0:
			start = i
		elif not open and start >= 0:
			var first := _edge_tile(rect, out, start)
			runs.append(Rect2i(first, Vector2i(i - start, 1) if horizontal
					else Vector2i(1, i - start)))
			start = -1
	return runs

## The `i`th tile of `rect`'s edge on the `out` side.
static func _edge_tile(rect: Rect2i, out: Vector2i, i: int) -> Vector2i:
	if out == Vector2i.UP:
		return Vector2i(rect.position.x + i, rect.position.y)
	if out == Vector2i.DOWN:
		return Vector2i(rect.position.x + i, rect.end.y - 1)
	if out == Vector2i.LEFT:
		return Vector2i(rect.position.x, rect.position.y + i)
	return Vector2i(rect.end.x - 1, rect.position.y + i)

## How long this fence's one line is: from `_from_along` to `_to_along`, in pixels — never a
## street's width. Overrides `RoadClosure.barrier_width()`, which `City._spawn_barrier()` reads
## instead of assuming a street's width; see the class doc.
##
## Overrides RoadClosure.barrier_width.
func barrier_width() -> float:
	return _to_along - _from_along

## Where the one line of barrier stands: the middle of its span, across it half a barrier's depth
## inside the area's edge. One point is the whole of it — `barrier_width()` already says how wide
## `City._spawn_barrier()` draws it, so nothing here has to split a long run into several.
##
## Overrides RoadClosure.mouth_centres.
func mouth_centres(_map: CityMap) -> Array[Vector2]:
	var found: Array[Vector2] = [_point((_from_along + _to_along) * 0.5)]
	return found

## The posts this run ends on (`RoadClosure.posts()`). A corner two runs turn on has one post, and
## the north or south run owns it, so the west or east run only stands posts at ends that turn no
## corner. An open end's post stands `POST_HALF` in from the end, on the run's own ground.
##
## Overrides RoadClosure.posts.
func posts(_map: CityMap) -> Array[Vector2]:
	var found: Array[Vector2] = []
	var horizontal := _outward.y != 0
	var ends := rail_ends()
	if horizontal or not _joined_start:
		found.append(ends[0])
	if horizontal or not _joined_end:
		found.append(ends[1])
	return found

## Where the fence's rails start and end: on the post at each end, the corner a joined end turns on
## or `POST_HALF` in from an open end, the start first. One pair of points for the posts
## (`posts()`) and the rails' slices (`City._spawn_barrier()`), so the rail's last slice and the
## post it ends on stand on the same point and not on two sums of one length.
func rail_ends() -> PackedVector2Array:
	return PackedVector2Array([
		_point(_from_along if _joined_start else _from_along + POST_HALF),
		_point(_to_along if _joined_end else _to_along - POST_HALF)])

## The point `along` pixels down this run's axis, on its fence line.
func _point(along: float) -> Vector2:
	var across := _line(_area, _outward)
	return Vector2(along, across) if _outward.y != 0 else Vector2(across, along)

## The middle of the shut area — nothing is lying there, but `DevRig`'s `closure:<n>` spawn reads the
## line from here out through a fence to stand her on the pavement looking at it.
##
## Overrides RoadClosure.cause_centre.
func cause_centre(map: CityMap) -> Vector2:
	return map.tile_rect_to_world(_area).get_center()

## A fence along a north or south edge runs left to right across the screen; one along a west or
## east edge runs down it. The opposite of a street's, whose barrier lies across the street.
##
## Overrides RoadClosure.barrier_runs_across.
func barrier_runs_across() -> bool:
	return _outward.y != 0
