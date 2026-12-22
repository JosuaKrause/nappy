class_name Navigator
extends RefCounted
## **The one way anything that walks or drives across a world moves, bar the crowd's lane step**:
## whoever builds a world builds one over its map (`City.build()`, `InteriorScene.build()`) and
## hands it to every mover — the city to its event manager, its crowd and the resistance, the event
## manager to every figure it makes — rather than fetched. **A navigator holds nothing but its map**,
## so two over one map answer every question alike. A step, a walk down a list of points, a way
## round, a way out and whether a chase reaches somebody (`reaches()`) are all asked of the map's one
## blocked record through the mover's own layers (`Mover`, `WorldMap.passable()`), so a cat, a bike,
## a pursuer, a departing dog, a man walking back to his van and the masked man on the building's
## stairs are all stopped by what stops her.
##
## **Every step is swept**: the tiles the whole step crosses are asked, not only the one it lands
## on, so a long frame cannot carry a chaser through a wall a tile thick. And it keeps the mover's
## body clear: the ground its radius reaches past where it would land, in the way it is going, has
## to be open too.
##
## **The one exception is the crowd's lane step** (`LaneMover`, with `LaneStrategy`): a
## lane-following held step is a different motion model from the navigator's swept step, and it
## stays off the navigator (inbox #1155 in gray-dolphin).
##
## A navigator over open ground (`Navigator.new()`, whose map is `WorldMap.open_ground()`) takes
## every step whole, sees every line clear and walks every way straight: what a data rig with no
## world walks on.

## How far, at most, past where a step lands the ground has to be open, whatever the mover's own
## radius: under half a tile, since every way between solids is a tile wide at least and a walk
## down its middle runs along tile centres, so a wider reach would stop a mover in the middle of a
## way it fits through.
const REACH_LIMIT := Tuning.TILE_SIZE * 0.5 - 1.0
## How many tiles a search for a way (`path()`, `way_out()`) looks at before it gives up: several
## times the tiles in her view, so it gives up only where solids leave no way at all.
const SEARCH_LIMIT := 4096

var _map: WorldMap
## `REACH_LIMIT`, or as much under half of this map's smallest tile where that is smaller.
var _reach_limit := REACH_LIMIT

## A navigator over `map`, or over open ground where none is named.
func _init(map: WorldMap = null) -> void:
	_map = map if map else WorldMap.open_ground()
	_reach_limit = minf(REACH_LIMIT, _map.grid().least_tile() * 0.5 - 1.0)

## The map this navigator walks.
func map() -> WorldMap:
	return _map

## Whether `mover` may stand at the world point `at` (`WorldMap.passable()` of its tile).
func passable_at(at: Vector2, mover: Mover) -> bool:
	return _map.passable(_map.world_to_tile(at), mover)

## Whether the straight line from `from` to `to` crosses only ground `mover` may enter
## (`WorldMap.clear_line()`): the line a pursuer notices her along, lunges along and catches her
## along.
func clear_line(from: Vector2, to: Vector2, mover: Mover, own_tiles := {}) -> bool:
	return _map.clear_line(from, to, mover, own_tiles)

## The ground a sweep over the whole map runs on for `mover` (`WorldMap.ground_for()`).
func ground(mover: Mover) -> PackedInt32Array:
	return _map.ground_for(mover)

# ---------------------------------------------------------------------- steps ---

## **The part of the step `delta` from `from` that `mover` takes**: the whole of it where the swept
## step is open; otherwise the larger of its two axis parts that is, then the smaller, so a mover
## meeting a wall slides along it rather than stopping dead; otherwise nothing. The whole step is
## answered as `delta` itself, so `position += step(...)` lands exactly where the unblocked step
## always did.
##
## **A mover standing on blocked ground may walk off it.** One placed on a day's solid — a figure
## sited on a tile a body later covered, a guard standing in his own band — is asked only about the
## ground's own type until it stands clear, and one inside the ground itself (which a placement
## never does) about nothing, so nothing the world put somewhere can be stuck there.
func step(from: Vector2, delta: Vector2, mover: Mover) -> Vector2:
	if not _map.has_ground() or delta.is_zero_approx():
		return delta
	if _sweep_is_clear(from, delta, mover):
		return delta
	var along_x := Vector2(delta.x, 0.0)
	var along_y := Vector2(0.0, delta.y)
	var first := along_x if absf(delta.x) >= absf(delta.y) else along_y
	var second := along_y if first == along_x else along_x
	for candidate: Vector2 in [first, second]:
		if not candidate.is_zero_approx() and _sweep_is_clear(from, candidate, mover):
			return candidate
	return Vector2.ZERO

## Where `mover` ends up going from `from` toward `to` in one step: `to` itself where the step is
## open (`step()`), else wherever the slide takes it.
func move_to(from: Vector2, to: Vector2, mover: Mover) -> Vector2:
	var wanted := to - from
	var taken := step(from, wanted, mover)
	return to if taken == wanted else from + taken

## Whether the whole step from `from` by `delta` is open to `mover`, its body's reach past the
## landing point included: see `step()`.
func _sweep_is_clear(from: Vector2, delta: Vector2, mover: Mover) -> bool:
	var start := _map.world_to_tile(from)
	var asked := mover
	if not _map.passable(start, mover):
		var built := Mover.new(mover.layers_blocked() & ~Mover.LEFT_FROM_INSIDE)
		if not _map.passable(start, built):
			return true
		asked = built
	var reach := minf(mover.body_reach(), _reach_limit)
	var to := from + delta
	if reach > 0.0:
		to += delta.normalized() * reach
	return _map.step_is_clear(from, to, asked)

# ---------------------------------------------------------------------- walks ---

## What one walk down a list of points did (`walk()`).
class Walked:
	extends RefCounted
	## Where the walker stands at the end of it.
	var at := Vector2.ZERO
	## The points not yet reached, in order.
	var points := PackedVector2Array()
	## The way it was last walking toward a point it did not reach, or zero where every step reached
	## its point.
	var heading := Vector2.ZERO
	## The way it was last walking toward any point, reached or not, or zero where it walked toward
	## none.
	var toward := Vector2.ZERO
	## How far it went.
	var travelled := 0.0
	## How much of the distance it was given is left: the points ran out first, or it was stopped.
	var left := 0.0
	## Whether a solid stopped it short of a point with nothing at all taken.
	var stopped := false

## **Walks `distance` px down `points` from `from`**, dropping each point as it is reached, each
## step through `step()`. A step a solid shortens slides and ends the walk for this frame; one it
## refuses whole ends it with `stopped` set, and the caller decides whether to find another way.
func walk(from: Vector2, points: PackedVector2Array, distance: float,
		mover: Mover) -> Walked:
	var walked := Walked.new()
	walked.at = from
	walked.left = distance
	while walked.left > 0.0 and not points.is_empty():
		var toward := points[0] - walked.at
		var length := toward.length()
		if length > 0.001:
			walked.toward = toward / length
		if length > walked.left:
			var heading := toward.normalized()
			var wanted := heading * walked.left
			var taken := step(walked.at, wanted, mover)
			walked.heading = heading
			if taken == wanted:
				walked.at += wanted
				walked.travelled += walked.left
				walked.left = 0.0
				break
			_walked_short(walked, taken)
			break
		var taken := step(walked.at, toward, mover)
		if taken != toward:
			walked.heading = toward.normalized() if length > 0.0 else walked.heading
			_walked_short(walked, taken)
			break
		walked.at = points[0]
		walked.left -= length
		walked.travelled += length
		points.remove_at(0)
	walked.points = points
	return walked

## A walk a solid cut short at `taken`: it slides as far as that, and is over for this frame.
func _walked_short(walked: Walked, taken: Vector2) -> void:
	if taken.is_zero_approx():
		walked.stopped = true
		return
	walked.at += taken
	walked.travelled += taken.length()
	walked.left = 0.0

## **A way from `from` to `to` round whatever stands between**: tile centres from the tile after
## `from`'s to the tile before `to`'s, then `to` itself, by a breadth-first search over the tiles
## `mover` may stand on, square steps only, so each leg stays on the two tiles it joins, never
## entering a tile of `avoid`. Empty when `to`'s tile is not reached within `SEARCH_LIMIT` tiles,
## and empty as well when the two share a tile, since there is no way to lay: a caller tells the
## two apart by asking whether `from` and `to` share a tile.
##
## **`near` above zero ends it beside `to`** rather than on it: at the first tile whose centre is
## within `near` of `to`, that tile's centre last and `to` left out — the way up to somebody whose
## own body takes the ground they stand on, which no way can end on. Empty, too, when `from`'s own
## tile is already within `near`.
func path(from: Vector2, to: Vector2, mover: Mover, avoid := Rect2i(),
		near := 0.0) -> PackedVector2Array:
	return _path_to(from, to, mover, avoid, near, -1)

## **`path()` where it is no longer than `longest` px, searched no further than that**: the way
## `path()` gives when its length (the sum of its legs) is at most `longest`; where it is longer, empty
## or `path()`'s own way, which a caller that cares tells by its length. A caller that wants the way
## only while it is shorter than another (`ParkCordon._lay()`) is answered without the search going
## on past the tiles such a way could reach: a way of `n` tiles is at least `n - 2` tile steps long,
## so no tile more than `longest / TileGrid.least_tile() + 3` steps from `from` is gone on from (the last step
## is room for the rounding of the lengths).
func _path_within(from: Vector2, to: Vector2, mover: Mover, avoid: Rect2i,
		longest: float) -> PackedVector2Array:
	return _path_to(from, to, mover, avoid, 0.0, floori(longest / _map.grid().least_tile()) + 3)

## **The way from `from` to `to` outside `avoid`, or along `inner`** (`avoid` less its outer ring, so
## the ring is ground the second way may use) where that is shorter by more than `slack` px or the
## only way. The way along `inner` is asked first and the way outside only as far as it could still
## be the one taken (`_path_within()`): a way outside that is longer than the other by more than
## `slack` is never given. A way exactly `slack` longer is the way outside. `inner` the same as
## `avoid` asks the way outside alone. What a walker that must keep off a rect, but may cut along its
## edge where going round is far longer, is laid by (`ParkCordon._lay()`).
func path_round(from: Vector2, to: Vector2, mover: Mover, avoid: Rect2i, inner: Rect2i,
		slack: float) -> PackedVector2Array:
	if inner == avoid:
		return path(from, to, mover, avoid)
	var by_the_edge := path(from, to, mover, inner)
	if by_the_edge.is_empty():
		return path(from, to, mover, avoid)
	var longest := _length_of(by_the_edge) + slack
	var outside := _path_within(from, to, mover, avoid, longest)
	return by_the_edge if outside.is_empty() or _length_of(outside) > longest else outside

## The sum of the legs of `points`, in px.
static func _length_of(points: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
	return total

## `path()`, its search going no deeper than `deepest` tile steps from `from` (none for a negative
## one).
func _path_to(from: Vector2, to: Vector2, mover: Mover, avoid: Rect2i, near: float,
		deepest: int) -> PackedVector2Array:
	if not _map.has_ground():
		return PackedVector2Array([to])
	var goal := _map.world_to_tile(to)
	var found := _search(_map.world_to_tile(from), mover, avoid,
			func(tile: Vector2i) -> bool: return tile == goal \
					or (near > 0.0 and _map.tile_to_world(tile).distance_to(to) <= near),
			deepest)
	if found.is_empty():
		return found
	if _map.world_to_tile(found[found.size() - 1]) == goal:
		found[found.size() - 1] = to
	return found

## **A way out of her sight**: tile centres from `from`'s tile to the nearest tile `mover` may stand
## on more than `beyond` and a tile from `her`, by the same search as `path()`, never entering a tile
## of `avoid`. Empty when none is found within `SEARCH_LIMIT` tiles.
func way_out(from: Vector2, her: Vector2, beyond: float, mover: Mover,
		avoid := Rect2i()) -> PackedVector2Array:
	if not _map.has_ground():
		return PackedVector2Array()
	var far := beyond + Tuning.TILE_SIZE
	return _search(_map.world_to_tile(from), mover, avoid,
			func(tile: Vector2i) -> bool: return _map.tile_to_world(tile).distance_to(her) > far)

## The tile centres from `start` (not included) to the first tile `arrived` answers true for, by a
## breadth-first search over the tiles `mover` may stand on outside `avoid`; the start itself always
## counts as standing ground. Empty when none is found within `SEARCH_LIMIT` tiles, or when `start`
## is already one. **`deepest`** (none while negative) is how many steps from `start` a tile may be:
## a tile that deep is asked `arrived` but not gone on from, so the search ends one ring sooner and the
## way it finds, where it finds one, is the way the search without it finds.
func _search(start: Vector2i, mover: Mover, avoid: Rect2i, arrived: Callable,
		deepest := -1) -> PackedVector2Array:
	var came_from: Dictionary[Vector2i, Vector2i] = {start: start}
	var queue: Array[Vector2i] = [start]
	var head := 0
	var depth := 0
	var ring_end := 1
	while head < queue.size() and head < SEARCH_LIMIT:
		if head == ring_end:
			depth += 1
			ring_end = queue.size()
		var tile := queue[head]
		head += 1
		if arrived.call(tile):
			var way := PackedVector2Array()
			while tile != start:
				way.insert(0, _map.tile_to_world(tile))
				tile = came_from[tile]
			return way
		if deepest >= 0 and depth >= deepest:
			continue
		for offset: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			var next := tile + offset
			if not came_from.has(next) and _map.passable(next, mover) \
					and not avoid.has_point(next):
				came_from[next] = tile
				queue.append(next)
	return PackedVector2Array()

## **A way for `mover` to follow somebody round the buildings between them** (`ChaseWay`), seeing
## along `sight`: made once by a pursuer that walks round buildings to her (the roadblock's posted
## guard, from the start; day 13's task guard, when he is set on her from a city away), and kept by
## it.
func way_to(mover: Mover, sight: Mover) -> ChaseWay:
	return ChaseWay.new(self, mover, sight)

# -------------------------------------------------------------------- chases ---

## How finely `reaches()` walks a chase, in px: an eighth of a tile, finer than a chase's own step
## at 30 frames a second (175.5px/s, about 5.9px).
const REACH_STEP := Tuning.TILE_SIZE / 8.0

## **Whether the chase `mover` takes from `from` reaches somebody standing at `to`** within `limit`
## px of ground: walked the way `EventPursuit` walks a pursuer at her, straight at her and sliding
## along walls (`step()`), stopped by what stops her, never stuck against a wall and never taking a
## step `avoid` refuses (`func(from: Vector2, to: Vector2) -> bool`, true for a step it may not
## take; empty for none — a siting's region wall and doors, `SpawnSiting`). **Stuck includes
## creeping**: a slide along a wall met nearly square-on keeps only the sliver of the step that runs
## along it, so a step that keeps under a quarter of its length is a mover standing at the wall, not
## one coming round it.
##
## **The straight chase is the one a start is sited for.** Every pursuer sent at her from a start
## chases straight; only the roadblock's posted guard and day 13's task guard walk round buildings
## (`way_to()`), and both are in the world already when they come for her, so no start is sited for
## their way.
func reaches(from: Vector2, to: Vector2, mover: Mover, limit: float,
		avoid := Callable()) -> bool:
	var at := from
	var walked := 0.0
	while walked <= limit:
		var toward := to - at
		if toward.length() <= REACH_STEP:
			return true
		var moved := step(at, toward.normalized() * REACH_STEP, mover)
		if moved.length() < REACH_STEP * 0.25 \
				or (avoid.is_valid() and bool(avoid.call(at, at + moved))):
			return false
		at += moved
		walked += moved.length()
	return false

# --------------------------------------------------------------------- routes ---

## **A route cut to the ground `mover` can walk it on**, checked before it is accepted rather than
## found out by the walker: every leg kept whole while the swept step down it is open, and the first
## that is not cut at the farthest point it reaches, the rest dropped. Empty when the route's first
## point is not ground the mover may stand on.
func trim(route: PackedVector2Array, mover: Mover) -> PackedVector2Array:
	if route.is_empty() or not _map.has_ground():
		return route
	if not passable_at(route[0], mover):
		return PackedVector2Array()
	var shut := _first_shut_leg(route, mover)
	var kept := route.slice(0, shut)
	if shut < route.size():
		var from := route[shut - 1]
		var reach := _farthest_along(from, route[shut] - from, mover)
		if reach > 0.0:
			kept.append(from + (route[shut] - from) * reach)
	return kept

## **The index of the first leg of `route` whose swept step is not open to `mover`**, the leg
## ending at `route[index]`, or `route.size()` where every leg is open: the one place that decides
## which leg of a route a solid stops, for `trim()`, which cuts it, and `keeps_whole()`, which only
## asks whether there is one. The route starts on ground the mover may stand on.
func _first_shut_leg(route: PackedVector2Array, mover: Mover) -> int:
	for i in range(1, route.size()):
		var from := route[i - 1]
		if not _sweep_is_clear(from, route[i] - from, mover):
			return i
	return route.size()

## **Whether `trim()` keeps a first leg of `route`**: two points or more of what it hands back, which
## is all a caller asking only whether a route can be walked at all reads of the cut. `trim()` keeps
## the leg whole where its whole sweep is open and otherwise cuts it at the largest share
## `_farthest_along()` finds open, keeping a leg only where that share is above zero, so the leg
## is kept exactly when the whole sweep or one of the shares that search tries in turn (a half, a
## quarter, down to the last of at most a pixel) is open. Asked here for the shortest share first,
## a sweep of at most a pixel and the body's reach, which is open wherever the mover stands in the clear, so
## the answer is nearly always one short sweep rather than the leg's whole length and then the
## search's every step; where it is not open, each of the others is asked in turn, so the answer is
## `trim()`'s whatever the ground. A route of fewer than two points keeps none.
func keeps_a_leg(route: PackedVector2Array, mover: Mover) -> bool:
	if not _map.has_ground():
		return route.size() >= 2
	if route.size() < 2 or not passable_at(route[0], mover):
		return false
	var from := route[0]
	var leg := route[1] - from
	var length := leg.length()
	var share := 1.0
	while share * length > 1.0:
		share *= 0.5
	if _sweep_is_clear(from, leg * share, mover):
		return true
	while share < 1.0:
		share *= 2.0
		if _sweep_is_clear(from, leg * share, mover):
			return true
	return false

## **Whether `trim()` keeps `route` whole**: every leg open (`_first_shut_leg()`), or only the last
## shut and cut by `_farthest_along()` within the tolerance of `Vector2.is_equal_approx()` of its end.
## A caller asking only that reads nothing of where a cut route ends, so a route with a shut leg
## before the last is answered without the search for the farthest open share `trim()` makes of
## it, which is the whole of the cost of a refusal. The last leg's cut is kept so that the answer
## is `trim()`'s for every route; the search stops 0.5 to 1px short of a leg's end, so on a map
## of ordinary size it never answers whole. A route of no point is whole, and a world with no
## ground keeps every route.
func keeps_whole(route: PackedVector2Array, mover: Mover) -> bool:
	if route.is_empty() or not _map.has_ground():
		return true
	if not passable_at(route[0], mover):
		return false
	var shut := _first_shut_leg(route, mover)
	if shut == route.size():
		return true
	if shut < route.size() - 1:
		return false
	var from := route[shut - 1]
	var leg := route[shut] - from
	var reach := _farthest_along(from, leg, mover)
	return reach > 0.0 and (from + leg * reach).is_equal_approx(route[shut])

## The largest share of `leg` from `from` whose swept step is open to `mover`, to within a
## pixel: a shorter step down the same line asks a prefix of the same ground, so the open share is
## one interval from zero and a halving search finds its end.
func _farthest_along(from: Vector2, leg: Vector2, mover: Mover) -> float:
	var low := 0.0
	var high := 1.0
	var length := leg.length()
	while (high - low) * length > 1.0:
		var middle := (low + high) * 0.5
		if _sweep_is_clear(from, leg * middle, mover):
			low = middle
		else:
			high = middle
	return low
