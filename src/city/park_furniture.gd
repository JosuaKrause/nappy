class_name ParkFurniture
extends RefCounted
## **What stands in one park, and where**: its benches and its trees, each where it has a reason to stand by the paths
## *(inbox #2672 in round-heron: "park benches and playgrounds should go next to paths", "right now everything is just
## randomly placed")*. Worked out once, when it is made, from how the park is laid out (`ParkLayout`) and a number drawn from
## the city's seed; `CityMap.park_furniture()` holds one for each park and hands it around, so a park looks the same every
## morning and nobody places a thing of a park a second time.
##
## **In this order, each step keeping off what the earlier ones laid.** A place that breaks a rule is not taken, and nothing is
## moved or thinned afterwards:
##
## 1. The open lawn, the largest round of grass: no bench and no tree stands on it.
## 2. The benches, each on the edge of a path, of the open place or of the sand, and facing it (`ParkLayout.bench_spots()`):
##    first one for the playground, then those round the open place, then along the paths.
## 3. The trees, in groups, by the edges before the middle. A crown hides nothing of a path, the sand, a bench or the open lawn,
##    and hangs over no more than the sidewalk beside the park.
##
## Each kind has a stream of numbers of its own, so a change to the trees moves no bench.

## The trees a block's worth of ground is owed at the most. They hide what is behind them, so a park has fewer where its paths
## leave no room.
const TREES_PER_BLOCK := 10
## Benches in a park of one block, how many each block's worth of ground brings where the paths have room (one at the least), and
## the most.
const FEWEST_BENCHES := 3
const BENCHES_PER_BLOCK := 1.5
const MOST_BENCHES := 12
## How far apart benches along the paths stand where there is room, in a park of one block and in a larger one, and the least
## that is free between any two.
const _APART := 90.0
const _APART_IN_A_LARGE_PARK := 150.0
const BETWEEN_BENCHES := 40.0
## How many orders of picking the benches are tried until a park has its fewest.
const _BENCH_ORDERS := 12
## How many of the benches may stand round the open place, in a park of one block and in a larger one.
const _ROUND_THE_PLACE := 1
const _ROUND_A_LARGE_PLACE := 4
## The way she needs past anything solid, which is the grass between a bench's foot and the park's edge too.
const _HER_WAY := Tuning.PLAYER_BODY_RADIUS * 2.0
## How far from a bench's foot somebody walks past it, and how near it a straight walk may come before it is led round.
const _PAST_A_BENCH := 10.0
const _BESIDE_A_BENCH := 8.0
const _WAYS_ROUND := 4
## How far apart the points are at which a figure is looked for behind the trees.
const _LOOKED_AT := 4.0
## The grass between what is drawn of a bench and what is drawn of anything else.
const ROOM := 4.0

## How many places are tried in looking for the open lawn, and how much of the round found is kept open, in px at the most.
const _PLACES_TRIED := 200.0
const _KEPT_OPEN := 0.6
const _WIDEST_LAWN := 140.0

## The trees of a group: how many, how far from its middle, and how close two trunks may stand.
const _IN_A_GROUP := Vector2i(2, 5)
const _GROUP_REACH := Vector2(58.0, 40.0)
const _BETWEEN_TRUNKS := 34.0
## How far apart the middles of two groups are, and how far in from the park's edge a trunk stands.
const _BETWEEN_GROUPS := 96.0
const _TRUNK_INSET := 16.0
## The share of the groups looked for along the edges, and how far in those reach.
const _BY_THE_EDGE := 0.75
const _EDGE_BAND := 80.0
## How far a crown may hang over the sidewalk beside the park.
const _OVER_THE_SIDEWALK := 24.0
const _GROUP_TRIES := 80
const _TREE_TRIES := 8

## What grows by a park's edge, and what grows farther in, by how often; the pine only by the edge, since its boughs hide most.
const _KINDS_BY_THE_EDGE: Array[StringName] = [&"wood_pine", &"park_oak", &"wood_beech", &"park_maple", &"park_birch"]
const _KINDS_WITHIN: Array[StringName] = [&"park_maple", &"park_birch", &"park_oak", &"park_birch"]
## How often a group has a bush at its foot.
const _BUSHES := 0.4

## One bench: the middle of its foot, and the way it faces (`ParkSeat.SOUTH` and the others).
class Bench extends RefCounted:
	var _at: Vector2
	var _way: StringName

	func _init(at: Vector2, way: StringName) -> void:
		_at = at
		_way = way

	func at() -> Vector2:
		return _at

	func way() -> StringName:
		return _way

	## The ground its foot stands on.
	func foot() -> Rect2:
		var foot := ParkSeat.foot(_way)
		return Rect2(_at + foot.position, foot.size)

	## What it is drawn over, with somebody on it.
	func drawn() -> Rect2:
		var drawn := ParkSeat.drawn(_way)
		return Rect2(_at + drawn.position, drawn.size)

## One tree: the middle of its foot, and which of `ParkThings.TREES` it is.
class Planted extends RefCounted:
	var _at: Vector2
	var _kind: StringName

	func _init(at: Vector2, kind: StringName) -> void:
		_at = at
		_kind = kind

	func at() -> Vector2:
		return _at

	func kind() -> StringName:
		return _kind

	## What it is drawn over.
	func drawn() -> Rect2:
		var drawn := ParkThings.tree_drawn(_kind)
		return Rect2(_at + drawn.position, drawn.size)

var _layout: ParkLayout
var _lots: float
var _open_lawn_at: Vector2
var _open_lawn_reach := 0.0
var _benches: Array[Bench] = []
var _trees: Array[Planted] = []
## What everything placed later keeps off: the swing's picture, and the benches'.
var _drawn: Array[Rect2] = []

## The things of the park laid out as `layout`, drawn from `number`; `lots` is how many blocks' worth of ground it has, and
## `swing` what the swing frame is drawn over, empty where there is none.
func _init(layout: ParkLayout, number: int, lots: float, swing: Rect2) -> void:
	_layout = layout
	_lots = maxf(1.0, lots)
	if swing.has_area():
		_drawn.append(swing)
	_find_the_open_lawn()
	_stand_the_benches(_stream("benches", number))
	_plant_the_trees(_stream("trees", number))

func benches() -> Array[Bench]:
	return _benches

func trees() -> Array[Planted]:
	return _trees

## The trees that stand clear of a fence `depth` px deep round the park's edge.
func trees_within_a_fence(depth: float) -> Array[Planted]:
	var inside := _layout.lawn().grow(-_TRUNK_INSET - depth)
	var found: Array[Planted] = []
	found.assign(_trees.filter(func(tree: Planted) -> bool: return inside.has_point(tree.at())))
	return found

## What is drawn of everything that stands here, the swing frame among it.
func pictures() -> Array[Rect2]:
	var found: Array[Rect2] = []
	found.assign(_drawn)
	for tree in _trees:
		found.append(tree.drawn())
	return found

## Whether what is drawn over `ground` stands clear of the gravel, the sand and everything that stands here.
func is_free(ground: Rect2) -> bool:
	return _layout.is_clear(ground) and not pictures().any(func(drawn: Rect2) -> bool: return drawn.intersects(ground))

## Whether something solid `reach` px to each side of `at` leaves her way between itself and every bench; what has no body, `reach`
## zero, narrows no way and only stands off the benches.
func leaves_her_way(at: Vector2, reach: float) -> bool:
	return _benches.all(func(bench: Bench) -> bool:
		return not bench.foot().grow(reach + _HER_WAY if reach > 0.0 else _PAST_A_BENCH).has_point(at))

## **How much of a figure the trees hide**, from 0 to 1: the share of `figure`, how wide and how high somebody is drawn, standing
## with their feet at `at`, that lies behind the trees nearer the viewer. Read at a point every `_LOOKED_AT` px.
func hidden_behind_the_trees(at: Vector2, figure: Vector2) -> float:
	var seen := Rect2(at - figure * Vector2(0.5, 1.0), figure)
	var before: Array[Planted] = []
	before.assign(_trees.filter(func(tree: Planted) -> bool: return tree.at().y > at.y and tree.drawn().intersects(seen)))
	if before.is_empty():
		return 0.0
	var points := (figure / _LOOKED_AT).ceil()
	var hidden := 0
	for row in int(points.y):
		for column in int(points.x):
			var point := seen.position + (Vector2(column, row) + Vector2.ONE * 0.5) * figure / points
			if before.any(func(tree: Planted) -> bool: return ParkThings.tree_covers(tree.kind(), point - tree.at())):
				hidden += 1
	return hidden / (points.x * points.y)

## **The walk from `from` to `to` led round the benches**: the points to go by, `to` the last of them. Who sits gets up to the
## front of their own bench first, so nobody walks through a back rest. Asked for people the navigator does not know a bench of,
## since it reads the ground tile by tile and a bench is a third of a tile deep.
func way_round_the_benches(from: Vector2, to: Vector2) -> PackedVector2Array:
	return _led_round(from, to, _WAYS_ROUND)

## `way_round_the_benches()`, the walk to a bench's corner led round the others in its turn, `deep` times at the most.
func _led_round(from: Vector2, to: Vector2, deep: int) -> PackedVector2Array:
	var way := PackedVector2Array()
	var at := from
	for _bench in _benches.size() + 1:
		var next := _first_bench_between(at, to)
		if next == null or deep == 0:
			break
		if next.foot().has_point(at):
			way.append(_in_front_of(next))
		else:
			var corners := _round_the_corners(next, at, to)
			if corners.is_empty():
				break
			way.append_array(_led_round(at, corners[0], deep - 1))
			way.append_array(corners.slice(1))
		at = way[-1]
	way.append(to)
	return way

## The bench nearest `from` that the straight walk to `to` comes too near, one `to` itself lies at left out; null for none.
func _first_bench_between(from: Vector2, to: Vector2) -> Bench:
	var first: Bench = null
	for bench in _benches:
		if bench.foot().grow(_BESIDE_A_BENCH).has_point(to) or not _comes_near(bench, from, to):
			continue
		if first == null or from.distance_squared_to(bench.at()) < from.distance_squared_to(first.at()):
			first = bench
	return first

## Whether the straight walk from `from` to `to` comes nearer `bench` than somebody walks by it; who stands beside it already may
## go anywhere but over it.
static func _comes_near(bench: Bench, from: Vector2, to: Vector2) -> bool:
	var foot := bench.foot()
	if foot.has_point(from):
		return true
	var near := foot.grow(_BESIDE_A_BENCH)
	var corners := _corners_of(foot if near.has_point(from) else near)
	for number in corners.size():
		if Geometry2D.segment_intersects_segment(from, to, corners[number], corners[(number + 1) % corners.size()]) != null:
			return true
	return false

static func _in_front_of(bench: Bench) -> Vector2:
	var ahead := ParkSeat.FACES[bench.way()]
	var foot := bench.foot()
	return foot.get_center() + ahead * (absf(ahead.dot(foot.size)) * 0.5 + _PAST_A_BENCH)

## The corner or the two corners round `bench` that make the shortest walk from `from` to `to`.
static func _round_the_corners(bench: Bench, from: Vector2, to: Vector2) -> PackedVector2Array:
	var corners := _corners_of(bench.foot().grow(_PAST_A_BENCH))
	var best := PackedVector2Array()
	var shortest := INF
	for first in corners.size():
		for turn: int in [0, 1, -1]:
			var by := PackedVector2Array([corners[first]])
			if turn != 0:
				by.append(corners[posmod(first + turn, corners.size())])
			if _comes_near(bench, from, by[0]) or _comes_near(bench, by[-1], to):
				continue
			var length := from.distance_to(by[0]) + by[0].distance_to(by[-1]) + by[-1].distance_to(to)
			if length < shortest:
				shortest = length
				best = by
	return best

static func _corners_of(ground: Rect2) -> PackedVector2Array:
	return PackedVector2Array([ground.position, Vector2(ground.end.x, ground.position.y), ground.end,
			Vector2(ground.position.x, ground.end.y)])

## Whether `ground` reaches onto the open lawn.
func is_on_the_open_lawn(ground: Rect2) -> bool:
	return _open_lawn_at.distance_to(_open_lawn_at.clamp(ground.position, ground.end)) < _open_lawn_reach

static func _stream(what: String, number: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("park_furniture:%s:%d" % [what, number])
	return rng

# ------------------------------------------------------------------------------ the open lawn ---

func _find_the_open_lawn() -> void:
	var lawn := _layout.lawn()
	var step := maxf(16.0, sqrt(lawn.get_area() / _PLACES_TRIED))
	var widest := 0.0
	for row in floori(lawn.size.y / step):
		for column in floori(lawn.size.x / step):
			var at := lawn.position + Vector2(column + 0.5, row + 0.5) * step
			var reach := minf(_layout.clear_round(at), minf(minf(at.x - lawn.position.x, lawn.end.x - at.x),
					minf(at.y - lawn.position.y, lawn.end.y - at.y)))
			if reach > widest:
				widest = reach
				_open_lawn_at = at
	_open_lawn_reach = minf(widest * _KEPT_OPEN, _WIDEST_LAWN)

# -------------------------------------------------------------------------------- the benches ---

func _stand_the_benches(rng: RandomNumberGenerator) -> void:
	var is_large := _lots > 1.5
	var wanted := clampi(roundi(_lots * BENCHES_PER_BLOCK), FEWEST_BENCHES, MOST_BENCHES)
	var inside := _layout.lawn().grow(-_HER_WAY)
	var by_the_sand: Array[Bench] = []
	var by_the_place: Array[Bench] = []
	var by_a_path: Array[Bench] = []
	for spot in _layout.bench_spots():
		var bench := Bench.new(spot.at(), spot.way())
		if not inside.encloses(bench.foot()) or is_on_the_open_lawn(bench.foot()) or _is_drawn_over(bench.drawn()):
			continue
		if spot.looks_at_the_sand():
			by_the_sand.append(bench)
		elif spot.is_by_the_place():
			by_the_place.append(bench)
		else:
			by_a_path.append(bench)
	var apart := _APART_IN_A_LARGE_PARK if is_large else _APART
	var owed := maxi(FEWEST_BENCHES, ceili(_lots))
	var anywhere: Array[Bench] = []
	for offered: Array[Bench] in [by_the_place, by_the_sand, by_a_path]:
		anywhere.append_array(offered)
	var before := _drawn.duplicate()
	var most: Array[Bench] = []
	# One order of picking can leave a park fewer than it is owed, where another does not.
	for _order in _BENCH_ORDERS:
		_benches.clear()
		_drawn.assign(before)
		_take(rng, by_the_sand, 1, BETWEEN_BENCHES)
		_take(rng, by_the_place, mini(wanted, _benches.size() + (_ROUND_A_LARGE_PLACE if is_large else _ROUND_THE_PLACE)), BETWEEN_BENCHES)
		_take(rng, by_a_path, wanted, apart)
		# Whatever is still owed stands wherever a bench can.
		_take(rng, anywhere, owed, BETWEEN_BENCHES)
		if _benches.size() > most.size():
			most.assign(_benches)
		if most.size() >= owed:
			break
	_benches = most
	_drawn.assign(before)
	for bench in _benches:
		_drawn.append(bench.drawn())

## Stands benches of `offered`, in an order drawn on `rng`, until the park has `until` of them, each `apart` from every other.
func _take(rng: RandomNumberGenerator, offered: Array[Bench], until: int, apart: float) -> void:
	var left: Array[Bench] = []
	left.assign(offered)
	while _benches.size() < until and not left.is_empty():
		var pick := rng.randi_range(0, left.size() - 1)
		var bench: Bench = left[pick]
		left[pick] = left[-1]
		left.pop_back()
		var free := _benches.all(func(other: Bench) -> bool: return not other.foot().grow(apart).intersects(bench.foot()))
		if free and not _is_drawn_over(bench.drawn()):
			_benches.append(bench)
			_drawn.append(bench.drawn())

func _is_drawn_over(ground: Rect2) -> bool:
	var roomy := ground.grow(ROOM)
	return _drawn.any(func(other: Rect2) -> bool: return other.intersects(roomy))

# ---------------------------------------------------------------------------------- the trees ---

func _plant_the_trees(rng: RandomNumberGenerator) -> void:
	var owed := roundi(TREES_PER_BLOCK * _lots)
	var lawn := _layout.lawn()
	var middles: Array[Vector2] = []
	var tries := 0
	while _trees.size() < owed and tries < _GROUP_TRIES * _lots:
		tries += 1
		var at := Vector2(rng.randf_range(lawn.position.x, lawn.end.x), rng.randf_range(lawn.position.y, lawn.end.y))
		var is_by_the_edge := not lawn.grow(-_EDGE_BAND).has_point(at)
		if not is_by_the_edge and rng.randf() < _BY_THE_EDGE:
			continue
		if middles.any(func(other: Vector2) -> bool: return other.distance_to(at) < _BETWEEN_GROUPS):
			continue
		if _plant_a_group(rng, at, _KINDS_BY_THE_EDGE if is_by_the_edge else _KINDS_WITHIN, owed):
			middles.append(at)

## Plants a group round `middle` of one of `kinds`, the park never having more than `owed`. Whether one tree of it stands.
func _plant_a_group(rng: RandomNumberGenerator, middle: Vector2, kinds: Array[StringName], owed: int) -> bool:
	var kind := kinds[rng.randi_range(0, kinds.size() - 1)]
	var many := rng.randi_range(_IN_A_GROUP.x, _IN_A_GROUP.y)
	var bush := rng.randf() < _BUSHES
	var planted := 0
	for _try in many * _TREE_TRIES:
		if planted == many or _trees.size() == owed:
			break
		var at := (middle + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * _GROUP_REACH).round()
		var tree := Planted.new(at, &"bush" if bush and planted == many - 1 else kind)
		if _may_be_planted(tree):
			_trees.append(tree)
			planted += 1
	return planted > 0

func _may_be_planted(tree: Planted) -> bool:
	var lawn := _layout.lawn()
	var crown := tree.drawn()
	return lawn.grow(-_TRUNK_INSET).has_point(tree.at()) and lawn.grow(_OVER_THE_SIDEWALK).encloses(crown) \
			and _layout.is_clear(crown) and not is_on_the_open_lawn(crown) and not _is_drawn_over(crown) \
			and _trees.all(func(other: Planted) -> bool: return other.at().distance_to(tree.at()) >= _BETWEEN_TRUNKS)
