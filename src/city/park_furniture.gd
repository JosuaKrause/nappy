class_name ParkFurniture
extends RefCounted
## **What stands in one park, and where**: its playground's pieces, its middle, its benches, its trash cans, flower beds,
## lamps and trees, each where it has a reason to stand by the paths
## *(inbox #2672 in round-heron: "park benches and playgrounds should go next to paths", "right now everything is just
## randomly placed")*. Worked out once, when it is made, from how the park is laid out (`ParkLayout`) and a number drawn from
## the city's seed; `CityMap.park_furniture()` holds one for each park and hands it around, so a park looks the same every
## morning and nobody places a thing of a park a second time.
##
## **In this order, each step keeping off what the earlier ones laid.** A place that breaks a rule is not taken, and nothing is
## moved or thinned afterwards:
##
## 1. The playground's pieces, each where the playground has it (`Playground.pieces()`), and what the layout has made room for in
##    the middle of the open place (`ParkLayout.middle()`): a fountain, a statue, a round bed or nothing.
## 2. The open lawn, the largest round of grass: nothing stands on it.
## 3. The benches, each on the edge of a path, of the open place or of the playground, and facing it (`ParkLayout.bench_spots()`):
##    first those round a middle with something in it, then one for the playground and round a large one one more on every side
##    with room, then those round an empty open place, then
##    along the paths.
## 4. The lamps, beside a path and well apart: one by the way to the playground, one inside each way in, one by the open place, and in a large park more all along;
##    in a park with room for none of these, one nearer its edge.
## 5. A trash can at the end of every second bench.
## 6. The flower beds, beside a path.
## 7. The trees, in groups, by the edges before the middle. A crown hides nothing of a path, the playground, the open lawn or anything
##    that stands before it in this list, and hangs over no more than the sidewalk beside the park. Her way is free between any two trunks.
##
## **Her way (`ParkLayout.HER_WAY`) stays free past everything solid** (`_solids`): the playground's pieces, the middle, the benches,
## the trash cans, the beds and the trees' trunks. A trash can and its bench are one thing to walk round. A lamp stops nobody, and
## nor does a crown *(inbox #2846 in gentle-sparrow: "the new trees maybe we should add a small collision", "at the base")*. To the
## park's edge a trunk leaves less than her way, since the ground goes on there.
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
## that is free between any two, but for the last bench a park is owed, which leaves her way.
const _APART := 90.0
const _APART_IN_A_LARGE_PARK := 150.0
const BETWEEN_BENCHES := 40.0
## The trash can's name among what stands here (`Standing.thing()`).
const BIN := &"bin"
## How many orders of picking the benches are tried until a park has its fewest.
const _BENCH_ORDERS := 40
## How many of the benches may stand round the open place, in a park of one block and in a larger one.
const _ROUND_THE_PLACE := 1
const _ROUND_A_LARGE_PLACE := 4
## How many benches a large playground has round it, on a side each.
const _ROUND_A_LARGE_PLAYGROUND := 3
## How many benches stand round an open place with something in its middle, which come first.
const _ROUND_A_MIDDLE := 2
## How far from the gravel a bed and a lamp stand, and a trash can from the end of its bench.
const _BED_OFF := 8.0
const _LAMP_OFF := 6.0
const _BIN_OFF := 4.0
## The most flower beds a park has, a bed for each block's worth of ground until then.
const _MOST_BEDS := 4
## How far apart two lamps are at the least.
const _BETWEEN_LAMPS := 190.0
## How far in from the park's edge the one lamp may stand of a park that would have none farther in, since it stops nobody, and how
## far from the gravel it is tried, one after the other.
const _LAST_LAMP_FROM_THE_EDGE := 10.0
const _LAST_LAMP_OFF: Array[float] = [_LAMP_OFF, 14.0, 22.0, 30.0]
## How high the lantern on its shaft is, from the top of its picture.
const _LANTERN := 24.0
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

## The trees of a group: how many, and how far from its middle. How close two of them stand is her way between their trunks.
const _IN_A_GROUP := Vector2i(2, 5)
const _GROUP_REACH := Vector2(58.0, 40.0)
## How far apart the middles of two groups are, and how far in from the park's edge a trunk stands.
const _BETWEEN_GROUPS := 96.0
const _TRUNK_INSET := 16.0
## The share of the groups looked for along the edges, and how far in those reach.
const _BY_THE_EDGE := 0.75
const _EDGE_BAND := 80.0
## How far a crown or a lantern may hang over the sidewalk beside the park.
const _OVER_THE_SIDEWALK := 24.0
const _GROUP_TRIES := 80
## How many places are tried for each tree of a group. Her way between two trunks refuses most places, and with fewer tries a
## park is left with fewer trees than it has room for.
const _TREE_TRIES := 32

## What grows by a park's edge, and what grows farther in, by how often; the pine only by the edge, since its boughs hide most.
const _KINDS_BY_THE_EDGE: Array[StringName] = [&"wood_pine", &"park_oak", &"wood_beech", &"park_maple", &"park_birch"]
const _KINDS_WITHIN: Array[StringName] = [&"park_maple", &"park_birch", &"park_oak", &"park_birch"]
## How often a group has a bush at its foot.
const _BUSHES := 0.4

## One thing that stands: the middle of its foot, and what it is, by its name in `ParkThings.FEET`, or `BIN`.
class Standing extends RefCounted:
	var _at: Vector2
	var _thing: StringName

	func _init(at: Vector2, thing: StringName) -> void:
		_at = at
		_thing = thing

	func at() -> Vector2:
		return _at

	func thing() -> StringName:
		return _thing

	## The ground its foot stands on.
	func foot() -> Rect2:
		return _foot_of(_thing, _at)

	## The ground the foot of a `thing` at `at` stands on, which a tree's try asks before there is a tree.
	static func _foot_of(thing: StringName, at: Vector2) -> Rect2:
		var foot: Rect2 = ParkBin.FOOT if thing == BIN else ParkThings.FEET[thing]
		return Rect2(at + foot.position, foot.size)

	## Whether it is too high for whoever chases her to run over: a fountain, a statue and a slide. He runs between the swings'
	## legs.
	func stops_a_chaser() -> bool:
		return _thing == &"fountain" or _thing == &"statue" or _thing == &"slide"

	## The tiles of `grid` its foot covers, as what a day stands covers its own (`GroundShape.tiles_under()`); its foot is wider
	## than deep.
	func tiles_under(grid: TileGrid) -> Array[Vector2i]:
		var ground := foot()
		return GroundShape.segment((ground.size.x - ground.size.y) * 0.5, ground.size.y * 0.5).tiles_under(grid, ground.get_center())

	## The ground somebody walks round: its foot, and with it what stands so near that nobody goes between.
	func walked_round() -> Rect2:
		return foot()

	## What it is drawn over.
	func drawn() -> Rect2:
		var drawn := ParkBin.drawn() if _thing == BIN else ParkThings.drawn(_thing)
		return Rect2(_at + drawn.position, drawn.size)

## One bench: the middle of its foot, and the way it faces (`ParkSeat.SOUTH` and the others).
class Bench extends Standing:
	var _way: StringName
	var _with := Rect2()

	func _init(at: Vector2, way: StringName) -> void:
		super(at, &"bench")
		_way = way

	func way() -> StringName:
		return _way

	## Overrides ParkFurniture.Standing.foot.
	func foot() -> Rect2:
		var foot := ParkSeat.foot(_way)
		return Rect2(_at + foot.position, foot.size)

	## Puts a trash can with the foot `can` at its end.
	func stand_beside(can: Rect2) -> void:
		_with = can

	## Overrides ParkFurniture.Standing.walked_round.
	func walked_round() -> Rect2:
		return foot().merge(_with) if _with.has_area() else foot()

	## What it is drawn over, with somebody on it.
	##
	## Overrides ParkFurniture.Standing.drawn.
	func drawn() -> Rect2:
		var drawn := ParkSeat.drawn(_way)
		return Rect2(_at + drawn.position, drawn.size)

## One tree, `thing()` which of `ParkThings.TREES` it is: its foot is its trunk's, and everybody walks under its crown.
class Planted extends Standing:
	## Overrides ParkFurniture.Standing.drawn.
	func drawn() -> Rect2:
		var drawn := ParkThings.tree_drawn(_thing)
		return Rect2(_at + drawn.position, drawn.size)

var _layout: ParkLayout
var _lots: float
var _open_lawn_at: Vector2
var _open_lawn_reach := 0.0
var _benches: Array[Bench] = []
var _trees: Array[Planted] = []
## The playground, null where the park has none, and its pieces.
var _playground: Playground
var _pieces: Array[Standing] = []
## What stands in the middle, null for nothing.
var _middle: Standing = null
var _bins: Array[Standing] = []
var _beds: Array[Standing] = []
var _lamps: Array[Standing] = []
## Everything that stops her.
var _solids: Array[Standing] = []
## What everything placed later keeps off: the pictures of the pieces, the middle and the benches,
## and the room of the children at the playground.
var _drawn: Array[Rect2] = []

## The things of the park laid out as `layout`, drawn from `number`; `lots` is how many blocks' worth of ground it has, and
## `playground` its playground, null where it has none.
func _init(layout: ParkLayout, number: int, lots: float, playground: Playground) -> void:
	_layout = layout
	_lots = maxf(1.0, lots)
	_playground = playground
	if playground != null:
		for piece in playground.pieces():
			_pieces.append(Standing.new(piece.at(), piece.thing()))
	_solids.append_array(_pieces)
	for piece in _pieces:
		_drawn.append(piece.drawn())
	if playground != null:
		for spot in playground.children() + playground.at_the_swings():
			_drawn.append(spot.room())
	if layout.middle() != &"":
		_middle = Standing.new(layout.paths().meets(), layout.middle())
		_solids.append(_middle)
	_find_the_open_lawn()
	_stand_the_benches(_stream("benches", number))
	_stand_the_lamps(_stream("lamps", number))
	_stand_the_bins()
	_lay_the_beds(_stream("beds", number))
	_plant_the_trees(_stream("trees", number))

func benches() -> Array[Bench]:
	return _benches

## The playground, whose pieces are among `others()`; null for a park without one.
func playground() -> Playground:
	return _playground

## The playground's pieces, among `others()` too.
func pieces() -> Array[Standing]:
	return _pieces

## What stands beside the benches and the trees: the playground's pieces, the middle, the trash cans, the beds and the lamps.
func others() -> Array[Standing]:
	var found: Array[Standing] = []
	found.append_array(_pieces)
	if _middle != null:
		found.append(_middle)
	found.append_array(_bins + _beds + _lamps)
	return found

## Everything that stops her: the playground's pieces, the middle, the benches, the trash cans, the beds and the trees' trunks.
func solids() -> Array[Standing]:
	return _solids

func trees() -> Array[Planted]:
	return _trees

## The trees that stand clear of a fence `depth` px deep round the park's edge.
func trees_within_a_fence(depth: float) -> Array[Planted]:
	var inside := _layout.lawn().grow(-_TRUNK_INSET - depth)
	var found: Array[Planted] = []
	found.assign(_trees.filter(func(tree: Planted) -> bool: return inside.has_point(tree.at())))
	return found

## What is drawn of everything that stands here, with the room of the children at the playground, and of a lamp the ground of its foot: its shaft hides
## nobody.
func pictures() -> Array[Rect2]:
	var found: Array[Rect2] = []
	found.assign(_drawn)
	for tree in _trees:
		found.append(tree.drawn())
	for lamp in _lamps:
		found.append(lamp.foot().grow(ROOM))
	return found

## Whether what is drawn over `ground` stands clear of the gravel, the playground and everything that stands here.
func is_free(ground: Rect2) -> bool:
	return _layout.is_clear(ground) and not pictures().any(func(drawn: Rect2) -> bool: return drawn.intersects(ground))

## Whether something solid `reach` px to each side of `at` leaves her way between itself and everything solid that stands
## here; what has no body, `reach` zero, narrows no way and only stands off it. A lamp narrows none either, and nothing stands on
## one.
func leaves_her_way(at: Vector2, reach: float) -> bool:
	return _solids.all(func(thing: Standing) -> bool:
				return not thing.foot().grow(reach + ParkLayout.HER_WAY if reach > 0.0 else _PAST_A_BENCH).has_point(at)) \
			and _lamps.all(func(lamp: Standing) -> bool: return not lamp.foot().grow(reach + _PAST_A_BENCH).has_point(at))

## **How much of a figure is hidden behind the trees and what stands in the middle**, from 0 to 1: the share of `figure`, how wide and how high somebody is drawn, standing
## with their feet at `at`, that lies behind those nearer the viewer. A
## fountain and a statue hide all their pictures lie over. Read at a point every `_LOOKED_AT` px.
func share_hidden(at: Vector2, figure: Vector2) -> float:
	var seen := Rect2(at - figure * Vector2(0.5, 1.0), figure)
	var before: Array[Planted] = []
	before.assign(_trees.filter(func(tree: Planted) -> bool: return tree.at().y > at.y and tree.drawn().intersects(seen)))
	var middle := _middle.drawn() if _middle != null and _middle.at().y > at.y else Rect2()
	if before.is_empty() and not middle.intersects(seen):
		return 0.0
	var points := (figure / _LOOKED_AT).ceil()
	var hidden := 0
	for row in int(points.y):
		for column in int(points.x):
			var point := seen.position + (Vector2(column, row) + Vector2.ONE * 0.5) * figure / points
			if middle.has_point(point) or before.any(func(tree: Planted) -> bool: return ParkThings.tree_covers(tree.thing(), point - tree.at())):
				hidden += 1
	return hidden / (points.x * points.y)

## **The walk from `from` to `to` led round what stands here**: the points to go by, `to` the last of them. Who sits gets up to the
## front of their own bench first, so nobody walks through a back rest. Asked for people the navigator does not know these
## things of, since it reads the ground tile by tile and a bench is a third of a tile deep.
func way_round_what_stands(from: Vector2, to: Vector2) -> PackedVector2Array:
	return _led_round(from, to, _WAYS_ROUND)

## `way_round_what_stands()`, the walk to a bench's corner led round the others in its turn, `deep` times at the most.
func _led_round(from: Vector2, to: Vector2, deep: int) -> PackedVector2Array:
	var way := PackedVector2Array()
	var at := from
	for _thing in _solids.size() + 1:
		var next := _first_between(at, to)
		if next == null or deep == 0:
			break
		if next.walked_round().has_point(at):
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

## The solid thing nearest `from` that the straight walk to `to` comes too near, one `to` itself lies in left out; null for none.
func _first_between(from: Vector2, to: Vector2) -> Standing:
	var first: Standing = null
	for bench in _solids:
		if bench.thing() == BIN or bench.walked_round().has_point(to) or not _comes_near(bench, from, to):
			continue
		if first == null or from.distance_squared_to(bench.at()) < from.distance_squared_to(first.at()):
			first = bench
	return first

## Whether the straight walk from `from` to `to` comes nearer `thing` than somebody walks by it; a walk that begins or ends right
## beside it may go anywhere but over it.
static func _comes_near(thing: Standing, from: Vector2, to: Vector2) -> bool:
	var foot := thing.walked_round()
	# A walk whose own box stays clear of the foot comes near none of its edges, and most do.
	if not Rect2(from, to - from).abs().grow(_BESIDE_A_BENCH + 1.0).intersects(foot):
		return false
	if foot.has_point(from):
		return true
	var near := foot.grow(_BESIDE_A_BENCH)
	var corners := _corners_of(foot if near.has_point(from) or near.has_point(to) else near)
	for number in corners.size():
		if Geometry2D.segment_intersects_segment(from, to, corners[number], corners[(number + 1) % corners.size()]) != null:
			return true
	return false

## A step out of `thing` for somebody within its foot: to the front of a bench, south of anything else.
static func _in_front_of(thing: Standing) -> Vector2:
	var bench := thing as Bench
	var ahead := ParkSeat.FACES[bench.way() if bench != null else ParkSeat.SOUTH]
	var foot := thing.foot()
	return foot.get_center() + ahead * (absf(ahead.dot(foot.size)) * 0.5 + _PAST_A_BENCH)

## The corner or the two corners round `thing` that make the shortest walk from `from` to `to`.
static func _round_the_corners(thing: Standing, from: Vector2, to: Vector2) -> PackedVector2Array:
	var corners := _corners_of(thing.walked_round().grow(_PAST_A_BENCH))
	var best := PackedVector2Array()
	var shortest := INF
	for first in corners.size():
		for turn: int in [0, 1, -1]:
			var by := PackedVector2Array([corners[first]])
			if turn != 0:
				by.append(corners[posmod(first + turn, corners.size())])
			if _comes_near(thing, from, by[0]) or _comes_near(thing, by[-1], to):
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
	var inside := _layout.lawn().grow(-ParkLayout.HER_WAY)
	var by_the_playground: Array[Bench] = []
	var by_the_place: Array[Bench] = []
	var by_a_path: Array[Bench] = []
	for spot in _layout.bench_spots():
		var bench := Bench.new(spot.at(), spot.way())
		if not inside.encloses(bench.foot()) or is_on_the_open_lawn(bench.foot()) or _is_drawn_over(bench.drawn()) \
				or not _clears_the_rest(bench):
			continue
		if spot.looks_at_the_playground():
			by_the_playground.append(bench)
		elif spot.is_by_the_place():
			by_the_place.append(bench)
		else:
			by_a_path.append(bench)
	var apart := _APART_IN_A_LARGE_PARK if is_large else _APART
	var owed := maxi(FEWEST_BENCHES, ceili(_lots))
	var anywhere: Array[Bench] = []
	for offered: Array[Bench] in [by_the_place, by_the_playground, by_a_path]:
		anywhere.append_array(offered)
	var before := _drawn.duplicate()
	var most: Array[Bench] = []
	# One order of picking can leave a park fewer than it is owed, where another does not.
	for _order in _BENCH_ORDERS:
		_benches.clear()
		_drawn.assign(before)
		if _middle != null:
			_take_the_straightest(rng, by_the_place, _ROUND_A_LARGE_PLACE if is_large else _ROUND_A_MIDDLE)
		_stand_round_the_playground(rng, by_the_playground)
		if _middle == null:
			_take(rng, by_the_place, mini(wanted, _benches.size() + (_ROUND_A_LARGE_PLACE if is_large else _ROUND_THE_PLACE)),
					BETWEEN_BENCHES)
		_take(rng, by_a_path, wanted, apart)
		# Whatever is still owed stands wherever a bench can.
		_take(rng, anywhere, owed, BETWEEN_BENCHES)
		_take(rng, anywhere, owed, ParkLayout.HER_WAY)
		if _benches.size() > most.size():
			most.assign(_benches)
		if most.size() >= owed:
			break
	_benches = most
	_drawn.assign(before)
	if _middle != null:
		_drawn.append(_middle.drawn())
	for bench in _benches:
		_drawn.append(bench.drawn())
		_solids.append(bench)

## One bench of `offered` for the playground, or one on each side of a large one, as many as there is room for.
func _stand_round_the_playground(rng: RandomNumberGenerator, offered: Array[Bench]) -> void:
	if _pieces.size() <= 1:
		_take(rng, offered, _benches.size() + 1, BETWEEN_BENCHES)
		return
	var until := _benches.size() + _ROUND_A_LARGE_PLAYGROUND
	for way: StringName in ParkSeat.FACES:
		var on_this_side: Array[Bench] = []
		on_this_side.assign(offered.filter(func(bench: Bench) -> bool: return bench.way() == way))
		_take(rng, on_this_side, mini(until, _benches.size() + 1), BETWEEN_BENCHES)

## Stands benches of `offered`, in an order drawn on `rng`, until the park has `until` of them, each `apart` from every other.
func _take(rng: RandomNumberGenerator, offered: Array[Bench], until: int, apart: float) -> void:
	var left: Array[Bench] = []
	left.assign(offered)
	while _benches.size() < until and not left.is_empty():
		var pick := rng.randi_range(0, left.size() - 1)
		var bench: Bench = left[pick]
		left[pick] = left[-1]
		left.pop_back()
		_take_one(bench, apart)

## Stands benches of `offered` round the middle until the park has `until` of them: those that have it straightest before them
## first, `rng` between those that have it alike.
func _take_the_straightest(rng: RandomNumberGenerator, offered: Array[Bench], until: int) -> void:
	var asides: Dictionary[Bench, float] = {}
	for bench in offered:
		var off := (bench.foot().get_center() - _middle.at()) * (Vector2.ONE - ParkSeat.FACES[bench.way()].abs())
		asides[bench] = absf(off.x + off.y) + rng.randf()
	var straightest: Array[Bench] = []
	straightest.assign(offered)
	straightest.sort_custom(func(one: Bench, other: Bench) -> bool: return asides[one] < asides[other])
	for bench in straightest:
		if _benches.size() == until:
			return
		_take_one(bench, BETWEEN_BENCHES)

## Stands `bench` where it is `apart` from every other and no picture lies over another.
func _take_one(bench: Bench, apart: float) -> void:
	var free := _benches.all(func(other: Bench) -> bool: return not other.foot().grow(apart).intersects(bench.foot()))
	if free and not _is_drawn_over(bench.drawn()):
		_benches.append(bench)
		_drawn.append(bench.drawn())

func _is_drawn_over(ground: Rect2) -> bool:
	return _lies_over(_drawn, ground)

## Whether one of `pictures` lies over `ground` or nearer it than `ROOM`.
static func _lies_over(pictures_of: Array[Rect2], ground: Rect2) -> bool:
	var roomy := ground.grow(ROOM)
	return pictures_of.any(func(other: Rect2) -> bool: return other.intersects(roomy))

## Whether `bench` leaves her way past the playground's pieces and what stands in the middle, and hides nothing of the middle.
func _clears_the_rest(bench: Bench) -> bool:
	return _solids.all(func(thing: Standing) -> bool: return not thing.foot().grow(ParkLayout.HER_WAY).intersects(bench.foot())) \
			and (_middle == null or not _middle.drawn().intersects(bench.drawn()))

# --------------------------------------------------------------- the trash cans, beds and lamps ---

## A trash can at one end of every second bench, where there is room.
func _stand_the_bins() -> void:
	for number in range(1, _benches.size(), 2):
		var bench := _benches[number]
		var ahead := ParkSeat.FACES[bench.way()]
		# The end nearer the viewer before the other one, where the bench stands before the can.
		for along: Vector2 in ([Vector2.DOWN, Vector2.UP] if ahead.y == 0.0 else [Vector2.RIGHT, Vector2.LEFT]):
			var reach := (bench.foot().size + ParkBin.FOOT.size).dot(along.abs()) * 0.5 + _BIN_OFF
			var can := Standing.new((bench.foot().get_center() + along * reach).round(), BIN)
			if _may_stand(can, bench) and not _is_behind_a_lamp(can.drawn()):
				_bins.append(can)
				_solids.append(can)
				bench.stand_beside(can.foot())
				_drawn.append(can.drawn())
				break

## The beds: a long one beside a path that runs across, a round one beside one that runs up, in an order drawn on `rng`.
func _lay_the_beds(rng: RandomNumberGenerator) -> void:
	var offered: Array[Standing] = []
	for way in _layout.paths().runs():
		var thing := &"round_bed" if way.toward().x == 0 else &"long_bed"
		for at in _layout.beside(way, ParkThings.FEET[thing], _BED_OFF):
			offered.append(Standing.new(at.round(), thing))
	while _beds.size() < mini(roundi(_lots), _MOST_BEDS) and not offered.is_empty():
		var bed: Standing = offered.pop_at(rng.randi_range(0, offered.size() - 1))
		if _may_stand(bed) and _layout.is_clear(bed.foot().grow(_BED_OFF - 1.0)) and not _is_behind_a_lamp(bed.drawn()):
			_beds.append(bed)
			_solids.append(bed)
			_drawn.append(bed.drawn())

func _stand_the_lamps(rng: RandomNumberGenerator) -> void:
	if _layout.way_in().has_area():
		var by_the_way: Array[Standing] = []
		for at in _layout.beside_the_way_in(ParkThings.FEET[&"park_lamp"]):
			by_the_way.append(Standing.new(at, &"park_lamp"))
		_stand_the_nearest_lamp(by_the_way, _layout.way_in().get_center())
	var anywhere: Array[Standing] = []
	for way in _layout.paths().runs():
		var by_this: Array[Standing] = []
		for at in _layout.beside(way, ParkThings.FEET[&"park_lamp"], _LAMP_OFF):
			by_this.append(Standing.new(at.round(), &"park_lamp"))
		_stand_the_nearest_lamp(by_this, way.points()[-1])
		anywhere.append_array(by_this)
	_stand_the_nearest_lamp(anywhere, _layout.paths().meets())
	while _lots > 1.5 and not anywhere.is_empty():
		var lamp: Standing = anywhere.pop_at(rng.randi_range(0, anywhere.size() - 1))
		if _may_be_lit(lamp):
			_stand_a_lamp(lamp)
	for off in _LAST_LAMP_OFF:
		if _lamps.is_empty():
			var last: Array[Standing] = []
			for way in _layout.paths().runs():
				for at in _layout.beside(way, ParkThings.FEET[&"park_lamp"], off):
					last.append(Standing.new(at.round(), &"park_lamp"))
			_stand_the_nearest_lamp(last, _layout.paths().meets(), _LAST_LAMP_FROM_THE_EDGE)

## Stands the one of `offered` nearest `to` that may stand there, its foot `from_the_edge` px in from the park's edge at the least.
func _stand_the_nearest_lamp(offered: Array[Standing], to: Vector2, from_the_edge := ParkLayout.HER_WAY) -> void:
	var nearest: Standing = null
	for lamp in offered:
		if (nearest == null or lamp.at().distance_squared_to(to) < nearest.at().distance_squared_to(to)) \
				and _may_be_lit(lamp, from_the_edge):
			nearest = lamp
	if nearest != null:
		_stand_a_lamp(nearest)

func _stand_a_lamp(lamp: Standing) -> void:
	_lamps.append(lamp)

func _may_be_lit(lamp: Standing, from_the_edge := ParkLayout.HER_WAY) -> bool:
	# Its shaft may cross a picture behind it, or the playground; its foot and its lantern may not.
	var lantern := _lantern_of(lamp)
	return _layout.lawn().grow(-from_the_edge).encloses(lamp.foot()) and _layout.lawn().grow(_OVER_THE_SIDEWALK).encloses(lantern) \
			and _layout.is_clear(lamp.foot()) and not is_on_the_open_lawn(lamp.foot()) \
			and not _is_drawn_over(lamp.foot()) and not _is_drawn_over(lantern) and not lantern.intersects(_layout.play_ground()) \
			and _lamps.all(func(other: Standing) -> bool: return other.at().distance_to(lamp.at()) >= _BETWEEN_LAMPS)

static func _lantern_of(lamp: Standing) -> Rect2:
	return Rect2(lamp.drawn().position, Vector2(lamp.drawn().size.x, _LANTERN))

## Whether a lamp's foot or lantern lies over `ground`.
func _is_behind_a_lamp(ground: Rect2) -> bool:
	return _lamps.any(func(lamp: Standing) -> bool:
		return lamp.foot().grow(ROOM).intersects(ground) or _lantern_of(lamp).grow(ROOM).intersects(ground))

## Whether `thing`, which stops her, may stand where it is: on grass, off the open lawn, her way free past the park's edge and
## everything solid, and no picture over another. `beside` is the bench it stands at, which it is one thing with.
func _may_stand(thing: Standing, beside: Bench = null) -> bool:
	var foot := thing.foot()
	if not _layout.lawn().grow(-ParkLayout.HER_WAY).encloses(foot) or not _layout.is_clear(foot) or is_on_the_open_lawn(foot):
		return false
	var over := thing.drawn()
	if _drawn.any(func(other: Rect2) -> bool:
			return other.intersects(over.grow(ROOM)) and (beside == null or other != beside.drawn())):
		return false
	return _solids.all(func(other: Standing) -> bool: return other == beside or not other.foot().grow(ParkLayout.HER_WAY).intersects(foot))

# ---------------------------------------------------------------------------------- the trees ---

func _plant_the_trees(rng: RandomNumberGenerator) -> void:
	# The solids' feet, read once: every group picks those near it.
	var taken: Array[Rect2] = []
	for thing in _solids:
		taken.append(thing.foot())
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
		if _plant_a_group(rng, at, _KINDS_BY_THE_EDGE if is_by_the_edge else _KINDS_WITHIN, owed, taken):
			middles.append(at)

## Plants a group round `middle` of one of `kinds`, the park never having more than `owed`. Whether one tree of it stands.
## `taken` holds the feet of everything solid.
##
## Most tries are refused, so what a try can reach is picked out once for the group, the feet, the pictures and the lamps,
## and a try makes its tree only once its trunk has room.
func _plant_a_group(rng: RandomNumberGenerator, middle: Vector2, kinds: Array[StringName], owed: int, taken: Array[Rect2]) -> bool:
	var kind := kinds[rng.randi_range(0, kinds.size() - 1)]
	var many := rng.randi_range(_IN_A_GROUP.x, _IN_A_GROUP.y)
	var bush := rng.randf() < _BUSHES
	var sorts: Array[StringName] = [kind]
	if bush:
		sorts.append(&"bush")
	var reach := _reach_of_a_group(middle, sorts)
	var feet: Array[Rect2] = []
	feet.assign(taken.filter(func(foot: Rect2) -> bool: return foot.intersects(reach.grow(ParkLayout.HER_WAY))))
	var pictured: Array[Rect2] = []
	pictured.assign(_drawn.filter(func(drawn: Rect2) -> bool: return drawn.intersects(reach.grow(ROOM))))
	var lamps: Array[Standing] = []
	lamps.assign(_lamps.filter(func(lamp: Standing) -> bool:
		return lamp.drawn().intersects(reach) or lamp.foot().grow(ROOM).intersects(reach)))
	var inside := _layout.lawn().grow(-_TRUNK_INSET)
	var planted := 0
	for _try in many * _TREE_TRIES:
		if planted == many or _trees.size() == owed:
			break
		var at := (middle + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * _GROUP_REACH).round()
		var named := &"bush" if bush and planted == many - 1 else kind
		var foot := Standing._foot_of(named, at)
		if not inside.has_point(at) or not _leaves_her_way_between(foot, feet):
			continue
		var tree := Planted.new(at, named)
		if _may_be_planted(tree, pictured, lamps):
			_trees.append(tree)
			_solids.append(tree)
			taken.append(foot)
			feet.append(foot)
			planted += 1
	return planted > 0

## The ground every tree of a group round `middle`, of one of `kinds`, stands on and is drawn over, wherever in the group
## it is tried.
static func _reach_of_a_group(middle: Vector2, kinds: Array[StringName]) -> Rect2:
	var covered := ParkThings.tree_drawn(kinds[0])
	for kind in kinds:
		covered = covered.merge(ParkThings.tree_drawn(kind)).merge(ParkThings.FEET[kind])
	# A px more than the group reaches, for the rounding of a place.
	var out := _GROUP_REACH + Vector2.ONE
	return Rect2(middle - out + covered.position, out * 2.0 + covered.size)

static func _leaves_her_way_between(trunk: Rect2, feet: Array[Rect2]) -> bool:
	var her_way := trunk.grow(ParkLayout.HER_WAY)
	for foot in feet:
		if foot.intersects(her_way):
			return false
	return true

## Whether `tree`, whose trunk has room, may stand where it is: what of it is drawn stands clear of `pictured` and hides
## nothing of `lamps`, both picked out for its group, and keeps off the gravel and the open lawn.
func _may_be_planted(tree: Planted, pictured: Array[Rect2], lamps: Array[Standing]) -> bool:
	# A bush's foot reaches a px nearer the viewer than its picture.
	var crown := tree.drawn().merge(tree.foot())
	# A crown behind a lamp hides nothing of it.
	if lamps.any(func(lamp: Standing) -> bool: return lamp.at().y < tree.at().y and lamp.drawn().intersects(crown) \
			or lamp.foot().grow(ROOM).intersects(tree.foot())):
		return false
	return _layout.lawn().grow(_OVER_THE_SIDEWALK).encloses(crown) and _layout.is_clear(crown) and not is_on_the_open_lawn(crown) \
			and not _lies_over(pictured, crown)
