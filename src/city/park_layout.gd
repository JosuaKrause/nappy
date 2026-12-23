class_name ParkLayout
extends RefCounted
## **How one park is laid out**: its ways in, the open place near its middle, the paths between them and the playground beside
## a path, and what a thing that comes to stand there has to know of them *(inbox #2672 in round-heron: "park benches and
## playgrounds should go next to paths")*. Worked out once, when it is made, from the park's ground, its ways in and a number
## drawn from the city's seed; `CityMap.park_layout()` holds one for each park and hands it around, so nobody works a park out
## a second time.
##
## **The paths come first, and each step keeps off what the earlier ones laid.** A place that breaks a rule is not taken, and
## nothing is moved afterwards:
##
## 1. The ways in: those handed in (`Entrance`, the gaps of a hedge), or one on each side of an open park. A park no longer than
##    `_ROOMY` either way leaves out its west or its east side, so that one half of its lawn stays whole.
## 2. The open place, near the middle and never at it. What stands in the middle of a park stands at `ParkPaths.meets()`.
## 3. A path from each way in to the open place, straight or swinging aside (`Style`).
## 4. What was asked for the middle (`middle()`). The open place grows until a bench at its edge leaves her way to the foot of what
##    stands there, where the paths and the sand leave that room; where they do not it keeps its size, and the benches round it
##    stand back on the grass (`_before()`). It moves no path and no sand, so what is in a park's middle changes no tile of a city.
## 5. The playground in one of the corners the paths cut the lawn into: its sand borders with one whole side on the edge of a
##    path, just past the open place, along a stretch that is straight. No path ends in the sand, crosses it or runs under it.
##
## **A playground that already lies there** (an authored scene's, or one drawn by hand) stays where it is and a path is laid
## along it. Ground with no room for all of this has no paths, and
## its playground in a corner.

## How the paths run: swinging aside in soft curves where there is room, for gardens and woods, or straight, for squares.
enum Style { SWINGING, STRAIGHT }

## The sand of a playground with the swings alone, in tiles.
const SAND := Vector2i(3, 3)
## A lawn longer than this, in px, has a way in on each side; one deeper and wider than this has room for a large open place.
const _ROOMY := 500.0
## How far from the middle of the lawn the open place may be, as a share of the lawn, and in px at the most.
const _ASIDE := 0.15
const _FARTHEST := 96.0
## The grass between a path or the open place and the lawn's edge, and between a path and the sand it does not border on.
const _FROM_THE_EDGE := 20.0
const _FROM_THE_SAND := 8.0
## The grass between two paths, once they have left the open place.
const _BETWEEN_PATHS := 24.0
## The least straight run of a path: before its first curve, between two, and at the lawn's edge.
const _RUN := 24.0
## How large a share of the lawn a path swings aside at the most, and how many curves one takes to reach a way in handed to it.
const _SWING := 0.2
const _MOST_CURVES := 3
## How far from the middle of a way in handed to it a path may come out: a gap is two tiles wide, and a path with the sand on its
## edge runs beside the tiles' lines and never on one.
const _IN_A_GAP := 12.0
## How far a path's picture is worn away at its edge: the sand reaches that far in, so that it touches the gravel.
const _WORN := 2.0
## The way she needs between what stands in the middle and a bench at the open place's edge.
const _HER_WAY := Tuning.PLAYER_BODY_RADIUS * 2.0
## Half a path's picture, for one running up and one running across.
const _HALF_UP := 20.0
const _HALF_ACROSS := 21.0
## The grass left between a bench's foot and the path or the sand before it, and how far apart the places tried are.
const _BEFORE_A_BENCH := 4.0
const _STEP := 8.0
## How far a bench looks to find the sand on the other side of a path.
const _ACROSS_A_PATH := 72.0
const _SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

## One way into a park: the side of the lawn it is on, and where along that side its middle lies, in px of the city; INF where
## the path may come out wherever it does.
class Entrance extends RefCounted:
	var _side: Vector2i
	var _at: float

	func _init(side: Vector2i, at := INF) -> void:
		_side = side
		_at = at

	func side() -> Vector2i:
		return _side

	func at() -> float:
		return _at

	## How far aside of `from` a path has to come out, INF where that is its own choice.
	func aside_of(from: Vector2) -> float:
		return _at - (from.x if _side.x == 0 else from.y) if is_finite(_at) else INF

var _grid: TileGrid
var _tiles: Rect2i
var _lawn: Rect2
var _style: Style
var _rng := RandomNumberGenerator.new()
var _ways_in: Array[Entrance] = []
## The size of the sand, and the sand itself once it lies, in tiles.
var _sand_size: Vector2i
var _sand := Rect2i()
var _paths := ParkPaths.new()
## What stands in the middle (`middle()`).
var _middle := &""
## The ground of the gravel and the sand.
var _taken: Array[Rect2] = []

## The park on `tiles` of `grid`, drawn from `number`, with `ways_in` (none for an open park), its paths of `style` and a
## playground of `sand` tiles. Where a playground already lies at `lies` the paths are laid along it instead. `middle` is what
## should stand in the open place, one of `ParkThings.FEET`, or nothing.
func _init(grid: TileGrid, tiles: Rect2i, number: int, ways_in: Array[Entrance] = [], style := Style.SWINGING, sand := SAND,
		lies := Rect2i(), middle := &"") -> void:
	_grid = grid
	_tiles = tiles
	_lawn = grid.rect_of(tiles)
	_style = style
	_sand_size = sand
	_rng.seed = number
	_ways_in = ways_in if not ways_in.is_empty() else _open_sides()
	# Near the middle, and on a small lawn wherever there is room.
	if not _lay(Rect2i(), _ASIDE) and not _lay(Rect2i(), 1.0):
		var alone := Rect2i(tiles.position + Vector2i.ONE, sand)
		_sand = alone if tiles.grow(-1).encloses(alone) else Rect2i()
	if lies.has_area() and _sand != lies:
		_paths = ParkPaths.new()
		_sand = lies
		_lay(lies, 1.0)
	if middle != &"" and _paths.place() != &"":
		_make_room_for(middle)
	_taken.append_array(_paths.ground())
	if _sand.has_area():
		_taken.append(grid.rect_of(_sand))

## The paths, none where the ground has no room for them.
func paths() -> ParkPaths:
	return _paths

## What stands in the middle of the open place, at `ParkPaths.meets()`, by its name in `ParkThings.FEET`; empty for nothing.
func middle() -> StringName:
	return _middle

## The playground's sand in tiles, empty where the ground has no room for one.
func sand() -> Rect2i:
	return _sand

## Whether no gravel and no sand lies under `ground`.
func is_clear(ground: Rect2) -> bool:
	for taken in _taken:
		if taken.intersects(ground):
			return false
	return true

## The park's ground, in px.
func lawn() -> Rect2:
	return _lawn

## The ground of the playground, in px.
func sand_ground() -> Rect2:
	return _grid.rect_of(_sand)

## How far from `at` the nearest gravel or sand lies.
func clear_round(at: Vector2) -> float:
	var nearest := INF
	for taken in _taken:
		nearest = minf(nearest, at.distance_to(at.clamp(taken.position, taken.end)))
	return nearest

## A place a bench may stand: the middle of its foot, the way it faces, and what lies before it.
class BenchSpot extends RefCounted:
	var _at: Vector2
	var _way: StringName
	var _by_the_place: bool
	var _at_the_sand: bool

	func _init(at: Vector2, way: StringName, by_the_place: bool, at_the_sand: bool) -> void:
		_at = at
		_way = way
		_by_the_place = by_the_place
		_at_the_sand = at_the_sand

	func at() -> Vector2:
		return _at

	func way() -> StringName:
		return _way

	## Whether the open place lies before it.
	func is_by_the_place() -> bool:
		return _by_the_place

	## Whether who sits there looks at the playground, before them or across a path.
	func looks_at_the_sand() -> bool:
		return _at_the_sand

## **Where a bench may stand**, on every side: with its front to the edge of a straight length of path, of the open place or of
## the sand, its back to the lawn, and on none of them.
func bench_spots() -> Array[BenchSpot]:
	var found: Array[BenchSpot] = []
	for way: StringName in ParkSeat.FACES:
		var face: Vector2 = ParkSeat.FACES[way]
		var foot := ParkSeat.foot(way)
		var along := Vector2(absf(face.y), absf(face.x))
		var half := foot.size.dot(along) * 0.5
		# From the middle of the foot to its front, and from its front to where the gravel begins.
		var front := maxf((foot.position * face).dot(Vector2.ONE), (foot.end * face).dot(Vector2.ONE)) + _BEFORE_A_BENCH
		var from := _lawn.position.dot(along) + half
		for step in floori((_lawn.size.dot(along) - 2.0 * half) / _STEP) + 1:
			var here := from + step * _STEP
			for before in _before(face, along, here, half):
				var at := (along * here + face.abs() * before.x - face * front).round()
				if is_clear(Rect2(at + foot.position, foot.size)):
					found.append(BenchSpot.new(at, way, before.y == _Before.PLACE, before.y == _Before.SAND
							or before.y == _Before.PATH and _sand_lies_across(at, face, along)))
	return found

## Where something with the foot `foot` may stand `off` px beside `way`: along each of its straight lengths, on both sides, a place
## every `_STEP` px that is on no gravel and no sand.
func beside(way: ParkPaths.Way, foot: Rect2, off: float) -> Array[Vector2]:
	var found: Array[Vector2] = []
	var along := Vector2(way.toward()).abs()
	var over := Vector2.ONE - along
	for run in way.straights():
		var room := run.size.dot(along) - foot.size.dot(along)
		for step in floori(room / _STEP) + 1 if room >= 0.0 else 0:
			var here := run.position.dot(along) - foot.position.dot(along) + step * _STEP
			for at_side: float in [run.position.dot(over) - off - foot.end.dot(over), run.end.dot(over) + off - foot.position.dot(over)]:
				var at := along * here + over * at_side
				if is_clear(Rect2(at + foot.position, foot.size)):
					found.append(at)
	return found

## What a bench has before it.
enum _Before { PATH, PLACE, SAND }

## The edges a bench facing `face` may stand at whose middle is `here` along `along` and which is `half` long to each side: each
## where the edge lies the way the bench faces, and what it is the edge of (`_Before`).
func _before(face: Vector2, along: Vector2, here: float, half: float) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for way in _paths.runs():
		if Vector2(way.toward()).dot(face) == 0.0:
			for run in way.straights():
				if here - half >= run.position.dot(along) and here + half <= run.end.dot(along):
					found.append(Vector2(_edge_toward(run, -face), _Before.PATH))
	if _paths.place() != &"":
		var rim: Vector2 = ParkPaths.PLACES[_paths.place()]
		var off := absf(here - _paths.meets().dot(along))
		# With most of it before the place, at its shoulder where a path leaves on that side.
		if off - half < rim.dot(along) * 0.85:
			var out := absf(face.dot(rim)) * sqrt(1.0 - (maxf(off - half, 0.0) / rim.dot(along)) ** 2)
			if _middle != &"":
				out = maxf(out, absf(face.dot(ParkThings.FEET[_middle].size)) * 0.5 + _HER_WAY - _BEFORE_A_BENCH)
			found.append(Vector2(_paths.meets().dot(face.abs()) - (face.x + face.y) * out, _Before.PLACE))
	if _sand.has_area():
		var sand_there := _grid.rect_of(_sand)
		if here - half >= sand_there.position.dot(along) and here + half <= sand_there.end.dot(along):
			found.append(Vector2(_edge_toward(sand_there, -face), _Before.SAND))
	return found

## The place of the edge of `ground` that lies toward `face`, along the way it faces.
static func _edge_toward(ground: Rect2, face: Vector2) -> float:
	return _edge_of(ground, Vector2i(face))

## Whether the sand lies on the other side of the path that a bench at `at` faces.
func _sand_lies_across(at: Vector2, face: Vector2, along: Vector2) -> bool:
	if not _sand.has_area():
		return false
	var sand_there := _grid.rect_of(_sand)
	var here := at.dot(along)
	return here >= sand_there.position.dot(along) and here <= sand_there.end.dot(along) \
			and sand_there.intersects(Rect2(at, Vector2.ZERO).expand(at + face * _ACROSS_A_PATH))

# --------------------------------------------------------------------------------- the ways in ---

func _open_sides() -> Array[Entrance]:
	var left_out := Vector2i.ZERO
	if maxf(_lawn.size.x, _lawn.size.y) <= _ROOMY:
		left_out = Vector2i.LEFT if _rng.randf() < 0.5 else Vector2i.RIGHT
	var found: Array[Entrance] = []
	for side in _SIDES:
		if side != left_out:
			found.append(Entrance.new(side))
	return found

# --------------------------------------------------------------------------------- the laying ---

## A corner of the lawn the playground may lie in: the way in whose path it borders on, and the side of that path it lies on.
class Plot extends RefCounted:
	var beside: Entrance
	var hand: Vector2i

	func _init(along: Entrance, on: Vector2i) -> void:
		beside = along
		hand = on

## Takes the first open place, size by size, from which a path runs to every way in and a corner has room for the sand, or for
## the sand at `lies` where that has an area; `share` of the lawn is how far from its middle the place may be. Whether there is
## one.
func _lay(lies: Rect2i, share: float) -> bool:
	var corners := _corners(lies.has_area())
	for named in _sizes():
		var rim: Vector2 = ParkPaths.PLACES[named]
		var room := _lawn.grow(-_FROM_THE_EDGE)
		for corner in corners:
			for at in _places(corner, rim, lies, share):
				if not room.encloses(Rect2(at - rim, rim * 2.0)):
					continue
				var sand := lies if lies.has_area() else _sand_beside(at, corner, rim)
				if not sand.has_area() or not lies.has_area() and not _tiles.grow(-1).encloses(sand):
					continue
				var ways := _ways_from(at, rim, corner, _grid.rect_of(sand))
				if ways.size() == _ways_in.size():
					_sand = sand
					_paths = ParkPaths.new(named, at, ways)
					return true
	return false

## The open places tried, the one meant first.
func _sizes() -> Array[StringName]:
	if minf(_lawn.size.x, _lawn.size.y) > _ROOMY:
		return [&"large", &"middle", &"small"]
	if _style == Style.STRAIGHT:
		return [&"middle", &"small"]
	return [&"small"]

## The corners in the order they are tried, drawn from the seed: beside a path that runs up before one that runs across, and on
## the side of it that has a way in, so that the other half of the lawn stays whole;
## on any side (`on_any_side`) for sand that already lies.
func _corners(on_any_side: bool) -> Array[Plot]:
	var up: Array[Plot] = []
	var across: Array[Plot] = []
	for beside in _ways_in:
		var runs_up := beside.side().x == 0
		var hands: Array[Vector2i] = []
		for hand in _SIDES:
			if (hand.x == 0) != runs_up and _ways_in.any(func(other: Entrance) -> bool: return other.side() == hand):
				hands.append(hand)
		if hands.is_empty() or on_any_side:
			hands.assign([Vector2i.LEFT, Vector2i.RIGHT] if runs_up else [Vector2i.UP, Vector2i.DOWN])
		for hand in hands:
			if runs_up:
				up.append(Plot.new(beside, hand))
			else:
				across.append(Plot.new(beside, hand))
	_shuffle(up)
	_shuffle(across)
	return up + across

## The middles of an open place of `rim` that are tried for `corner`: the path beside the sand has its edge on a tile's line, and
## the place its middle on a tile's. Within `share` of the lawn of its middle, in an order drawn from the seed; where the sand already lies at
## `lies`, along it, the nearest to the lawn's middle first.
func _places(corner: Plot, rim: Vector2, lies: Rect2i, share: float) -> Array[Vector2]:
	var up := corner.beside.side().x == 0
	var far := (_lawn.size * share).min(Vector2.ONE * _FARTHEST)
	var middle := _lawn.get_center()
	var over := PackedFloat64Array()
	var along := PackedFloat64Array()
	var there := _grid.rect_of(lies)
	if lies.has_area():
		over.append(_beside_the_line(_edge_of(there, -corner.hand), corner))
	else:
		var lines := _axis(up)
		for index in _indices(up):
			var at := _beside_the_line(lines.start_of(index), corner)
			if absf(at - (middle.x if up else middle.y)) <= (far.x if up else far.y):
				over.append(at)
	var rows := _axis(not up)
	for index in _indices(not up):
		var at := floorf(rows.middle_of(index))
		if lies.has_area():
			if (_edge_of(there, -corner.beside.side()) - at) * _sign_of(corner.beside.side()) >= _reach(rim, up):
				along.append(at)
		elif absf(at - (middle.y if up else middle.x)) <= (far.y if up else far.x):
			along.append(at)
	var found: Array[Vector2] = []
	for x in over:
		for y in along:
			found.append(Vector2(x, y) if up else Vector2(y, x))
	if lies.has_area():
		found.sort_custom(func(a: Vector2, b: Vector2) -> bool:
			return a.distance_squared_to(middle) < b.distance_squared_to(middle))
	else:
		_shuffle(found)
	return found

## The sand just past the open place of `rim` round `at`, in `corner`, in tiles; empty where the park's tiles end before it.
func _sand_beside(at: Vector2, corner: Plot, rim: Vector2) -> Rect2i:
	var up := corner.beside.side().x == 0
	var position := Vector2i.ZERO
	var across_at := (at.x if up else at.y) + _sign_of(corner.hand) * (_half(up) - _WORN)
	var along_at := (at.y if up else at.x) + _sign_of(corner.beside.side()) * _reach(rim, up)
	for index in _indices(up):
		if is_equal_approx(_axis(up).start_of(index), across_at):
			position[0 if up else 1] = index - (0 if _sign_of(corner.hand) > 0.0 else _sand_size[0 if up else 1])
	var forward := _sign_of(corner.beside.side()) > 0.0
	var best := -1
	for index in _indices(not up):
		var line := _axis(not up).start_of(index)
		if forward and line >= along_at and best < 0 or not forward and line <= along_at:
			best = index
	if best < 0:
		return Rect2i()
	position[1 if up else 0] = best if forward else best - _sand_size[1 if up else 0]
	return Rect2i(position, _sand_size)

## A path from `at` to each way in, the one beside the sand first; fewer where one has no room.
func _ways_from(at: Vector2, rim: Vector2, corner: Plot, sand: Rect2) -> Array[ParkPaths.Way]:
	var found: Array[ParkPaths.Way] = []
	var taken: Array[Rect2] = []
	var order: Array[Entrance] = [corner.beside]
	for way_in in _ways_in:
		if way_in != corner.beside:
			order.append(way_in)
	for way_in in order:
		var side := way_in.side()
		var straight := absf(rim.dot(side))
		var off := sand.grow(_FROM_THE_SAND)
		if way_in == corner.beside:
			straight = absf(_edge_of(sand, side) - at.dot(Vector2(side).abs()))
			# Its own edge touches the sand; what of it the sand may not lie under is all the rest.
			off = sand.grow(-_WORN)
		taken.append(off)
		var way := _way(at, way_in, rim, straight, corner.hand if way_in == corner.beside else Vector2i.ZERO, taken)
		taken.pop_back()
		if way == null:
			break
		found.append(way)
		for ground in _past_the_rim(way, rim).ground():
			taken.append(ground.grow(_BETWEEN_PATHS))
	return found

## The path from `at` to `way_in`, straight for `straight` px at the least, on none of `taken`, and never aside toward `not_to`;
## null where there is none.
func _way(at: Vector2, way_in: Entrance, rim: Vector2, straight: float, not_to: Vector2i, taken: Array[Rect2]) -> ParkPaths.Way:
	var side := way_in.side()
	var left := Vector2(side.y, side.x).abs()
	var length := absf(_edge_of(_lawn, side) - at.dot(Vector2(side).abs()))
	for curves in _swings(way_in.aside_of(at), at, side, not_to):
		var needed := straight + _RUN
		for aside in curves:
			needed += float(ParkPaths.CURVES[absi(aside)]) + _RUN
		if needed > length:
			continue
		var from := straight + _RUN + _rng.randi_range(0, floori((length - needed) / _STEP)) * _STEP
		var points := PackedVector2Array([at])
		var here := at + Vector2(side) * from
		for aside in curves:
			points.append(here)
			here += Vector2(side) * float(ParkPaths.CURVES[absi(aside)]) + left * aside
			points.append(here)
			here += Vector2(side) * _RUN
		var last := points[-1]
		points.append(Vector2(last.x, _edge_of(_lawn, side)) if side.x == 0 else Vector2(_edge_of(_lawn, side), last.y))
		var way := ParkPaths.Way.new(points)
		if _has_room(_past_the_rim(way, rim), taken):
			return way
	return null

## Whether `way` runs on none of `taken` and keeps some grass to the lawn's edges beside it.
func _has_room(way: ParkPaths.Way, taken: Array[Rect2]) -> bool:
	var beside := Vector2(way.toward().y, way.toward().x).abs() * _FROM_THE_EDGE
	var inside := _lawn.grow_individual(-beside.x, -beside.y, -beside.x, -beside.y)
	for ground in way.ground():
		if not inside.encloses(ground.intersection(_lawn)):
			return false
		for other in taken:
			if other.intersects(ground):
				return false
	return true

## The curves a path from `at` to `side` is tried with, each a list of how far aside it goes, by px, one after the other: those
## that come out in a gap `aside` px aside with the fewest curves first, or, where that is INF, one curve as wide as the lawn allows, on
## the side the seed draws, and at last none.
func _swings(aside: float, at: Vector2, side: Vector2i, not_to: Vector2i) -> Array[PackedInt32Array]:
	var straight := PackedInt32Array()
	var found: Array[PackedInt32Array] = []
	if is_finite(aside):
		if absf(aside) <= _IN_A_GAP:
			return [straight]
		if _style == Style.STRAIGHT:
			return []
		var open: Array[PackedInt32Array] = [straight]
		for _curve in _MOST_CURVES:
			var next: Array[PackedInt32Array] = []
			for before in open:
				for far: int in ParkPaths.CURVES:
					for hand: int in [-1, 1]:
						var after := before.duplicate()
						after.append(far * hand)
						next.append(after)
						var sum := 0
						for one in after:
							sum += one
						if absf(sum - aside) <= _IN_A_GAP:
							found.append(after)
			open = next
		return found
	if _style == Style.SWINGING:
		var most := _SWING * (_lawn.size.x if side.x == 0 else _lawn.size.y)
		var first := 1 if _rng.randf() < 0.5 else -1
		var fars := ParkPaths.CURVES.keys()
		fars.reverse()
		for far: int in fars:
			for hand: int in [first, -first]:
				if far <= most and hand != roundi(_sign_of(not_to)):
					found.append(PackedInt32Array([far * hand]))
	found.append(straight)
	return found

## Widens the open place for `middle` to the smallest of `ParkPaths.PLACES` that leaves her way between its foot and a bench at the
## edge, where that one has room, never to a smaller one than was laid, and has it stand there.
func _make_room_for(middle: StringName) -> void:
	_middle = middle
	var foot := ParkThings.FEET[middle].size * 0.5
	var laid: Vector2 = ParkPaths.PLACES[_paths.place()]
	var names := ParkPaths.PLACES.keys()
	names.reverse()
	for named: StringName in names:
		var rim: Vector2 = ParkPaths.PLACES[named]
		var free := rim - foot + Vector2.ONE * _BEFORE_A_BENCH
		if rim.x >= laid.x and minf(free.x, free.y) >= _HER_WAY:
			if named != _paths.place() and _has_room_for_a_place(rim):
				_paths = ParkPaths.new(named, _paths.meets(), _paths.runs())
			break

## Whether an open place of `rim` fits where the paths meet: on the lawn, off the sand, and widening into straight lengths alone.
func _has_room_for_a_place(rim: Vector2) -> bool:
	var at := _paths.meets()
	var wide := Rect2(at - rim, rim * 2.0)
	if not _lawn.grow(-_FROM_THE_EDGE).encloses(wide):
		return false
	var sand := _grid.rect_of(_sand)
	if sand.grow(_FROM_THE_SAND).intersects(wide):
		return false
	return _paths.runs().all(func(way: ParkPaths.Way) -> bool:
		var side := Vector2(way.toward())
		var widens := Rect2(at + rim * side, Vector2.ZERO).expand(at + rim * side + side * ParkPaths.WIDENS)
		var beside := ParkPaths.WIDE * Vector2(side.y, side.x).abs()
		return (way.points()[1] - at).dot(side) >= absf(rim.dot(side)) + ParkPaths.WIDENS \
				and not sand.intersects(widens.grow_individual(beside.x, beside.y, beside.x, beside.y)))

# --------------------------------------------------------------------------------- measures ---

## `way` from the rim of its open place on: what lies inside the place is in no other way's way.
static func _past_the_rim(way: ParkPaths.Way, rim: Vector2) -> ParkPaths.Way:
	var points := way.points().duplicate()
	points[0] += rim * Vector2(way.toward())
	return ParkPaths.Way.new(points)

## How far past the middle of an open place of `rim` the sand begins: past its rim and where it widens into the path.
static func _reach(rim: Vector2, up: bool) -> float:
	return (rim.y if up else rim.x) + ParkPaths.WIDENS

static func _half(up: bool) -> float:
	return _HALF_UP if up else _HALF_ACROSS

## Where the middle of a path runs whose edge toward the corner's sand touches the tiles' line at `line`.
static func _beside_the_line(line: float, corner: Plot) -> float:
	return line - _sign_of(corner.hand) * (_half(corner.beside.side().x == 0) - _WORN)

## The place of the `side` of `ground`, along the way that side faces.
static func _edge_of(ground: Rect2, side: Vector2i) -> float:
	var edge := ground.end if _sign_of(side) > 0.0 else ground.position
	return edge.x if side.x != 0 else edge.y

static func _sign_of(side: Vector2i) -> float:
	return signf(side.x + side.y)

## The tiles' lines a path that runs up (`up`), or one that runs across, lies between.
func _axis(up: bool) -> TileAxis:
	return _grid.columns() if up else _grid.rows()

func _indices(up: bool) -> Array[int]:
	var found: Array[int] = []
	found.assign(range(_tiles.position.x, _tiles.end.x) if up else range(_tiles.position.y, _tiles.end.y))
	return found

## Puts `things` into an order drawn from the park's own number.
func _shuffle(things: Array) -> void:
	for index in range(things.size() - 1, 0, -1):
		var other := _rng.randi_range(0, index)
		var kept: Variant = things[index]
		things[index] = things[other]
		things[other] = kept
