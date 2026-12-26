extends RefCounted
## `CarFreeStart` on its own: handed rectangles for the route, for the ground the cars come in on and for the ground of the
## crossing she sees one come to first, and callables that record what it asks of the crowd, so no city or crowd is built.
## The route's geometry (`for_route()`) is held on a route laid by hand, which needs no map.

var _held := 0
var _let_in := 0
var _waits := 0
## What was last asked of the cars that come by, `null` while nothing was.
var _another: Variant = null

func _hold() -> void:
	_held += 1

func _release() -> void:
	_let_in += 1

func _wait() -> void:
	_waits += 1

func _send_by(another: bool) -> void:
	_another = another

func _start(route: Array[Rect2], come_in: Array[Rect2], waits: Array[Rect2] = [], before: Array[Rect2] = [],
		over: Array[Rect2] = []) -> CarFreeStart:
	_held = 0
	_let_in = 0
	_waits = 0
	_another = null
	return CarFreeStart.new(route, come_in, 400.0, _hold, _release,
			CarFreeStart.AtTheCrossing.new(waits, before, over, _wait, _send_by))

func run(t: TestRunner) -> void:
	var route: Array[Rect2] = [Rect2(0, 0, 1000, 100)]
	var come_in: Array[Rect2] = [Rect2(1000, 0, 500, 100)]

	var start := _start(route, come_in)
	start.watch_her(Vector2(10, 50))
	t.check(_held == 1 and _let_in == 0, "the first tick of play holds the cars, once")
	start.watch_her(Vector2(500, 50))
	start.watch_her(Vector2(600, 450))
	t.check(_held == 1 and _let_in == 0,
			"on the route, or less than a block off it, the cars stay held")

	start.watch_her(Vector2(1200, 50))
	t.check(_let_in == 1, "on the ground they come in on the cars are let in")
	start.watch_her(Vector2(10, 50))
	start.watch_her(Vector2(2000, 2000))
	t.check(_held == 1 and _let_in == 1,
			"they are let in once, for good: back on the route holds nothing again")

	start = _start(route, come_in)
	start.watch_her(Vector2(300, 100 + 399))
	t.check(_let_in == 0, "just under a block from the route is still held")
	start.watch_her(Vector2(300, 100 + 400))
	t.check(_let_in == 1, "a block from the route lets the cars in")

	start = _start(route, come_in)
	start.watch_her(Vector2(-300, -300))
	t.check(_let_in == 1, "a block off the route's end counts the same: it is a distance")

	start = _start(route, come_in)
	start.hold_now()
	t.check(_held == 1, "a start with no title in front of it holds at once")
	start.watch_her(Vector2(10, 50))
	t.check(_held == 1, "and holds only once")

	_test_one_waits_before_the_cars_are_let_in(t)
	_test_the_route_it_is_made_for(t)
	_test_the_next_street_over(t)
	_test_it_holds_for_the_citys_own_block(t)
	_test_it_holds_by_the_px_of_the_players_streets(t)

## **One car is to wait from the ground named for it, once; before the crossing it drives and another is to follow it, and once she
## has stepped off the curb none is**, though the ground she is over it on lies in part before it; back before it,
## one is again. **Turned back onto the ground one waits from, a second is to wait**, once, and further back none is. The others stay
## held all the while, and once they are let in nothing more is asked for that crossing.
func _test_one_waits_before_the_cars_are_let_in(t: TestRunner) -> void:
	var route: Array[Rect2] = [Rect2(0, 0, 1000, 100)]
	var waits: Array[Rect2] = [Rect2(300, 0, 700, 100)]
	var before: Array[Rect2] = [Rect2(500, 0, 100, 100)]
	var over: Array[Rect2] = [Rect2(550, 0, 450, 100)]
	var come_in: Array[Rect2] = [Rect2(800, 0, 200, 100)]
	var start := _start(route, come_in, waits, before, over)
	start.watch_her(Vector2(200, 50))
	t.check(_waits == 0 and _another == null, "before that ground none waits")
	start.watch_her(Vector2(350, 50))
	start.watch_her(Vector2(400, 50))
	t.check(_waits == 1 and _another == null, "on it one car waits, asked for once, and does not drive yet")
	start.watch_her(Vector2(580, 50))
	t.check(_another == true, "before the crossing it drives, and another is to follow it")
	start.watch_her(Vector2(650, 50))
	t.check(_another == false, "once she is off that curb none follows")
	start.watch_her(Vector2(520, 50))
	t.check(_another == true, "back at it one does again")
	t.check(_let_in == 0 and _waits == 1, "and the others are held all the while")
	_another = null
	start.watch_her(Vector2(900, 50))
	start.watch_her(Vector2(520, 50))
	t.check(_let_in == 1 and _another == null, "once the cars are let in nothing more is asked for that crossing")

	start = _start(route, come_in, waits, before, over)
	start.watch_her(Vector2(520, 50))
	t.check(_waits == 1 and _another == true, "she who comes there from elsewhere has one come at once")

	# Before the crossing, then back the way she came: the ground there is neither before it nor over it.
	start = _start(route, come_in, waits, before, over)
	start.watch_her(Vector2(350, 50))
	start.watch_her(Vector2(520, 50))
	start.watch_her(Vector2(450, 50))
	start.watch_her(Vector2(350, 50))
	t.check(_waits == 2, "turned back, a second car is asked to wait, once (%d)" % (_waits - 1))
	start.watch_her(Vector2(200, 50))
	start.watch_her(Vector2(100, 50))
	t.check(_waits == 2, "and further back none is (%d in all)" % _waits)
	start.watch_her(Vector2(350, 50))
	t.check(_waits == 2, "come again, that one still waits")
	start.watch_her(Vector2(520, 50))
	t.check(_waits == 2 and _another == true and _let_in == 0, "and before the crossing it drives, with the others held")

	# From before the crossing straight off that street, as round the corner of its junction.
	start.watch_her(Vector2(200, 50))
	t.check(_another == false and _waits == 2, "gone from the crossing by another way, none follows and none is to wait")
	start.watch_her(Vector2(350, 50))
	t.check(_waits == 3, "until she is on the ground one waits from again")

## A route whose ground the cars come in on is the one rect it is handed, as
## `TutorialRoute.ground_where_the_cars_come_in()` answers it, and so is each ground of the crossing before it.
class _GivenRoute extends TutorialRoute:
	var _come_in: Rect2i
	var _waits: Rect2i
	var _before: Rect2i
	var _over: Rect2i

	func _init(home: StreetNetwork.Segment, streets: Array[StreetNetwork.Segment],
			come_in: Rect2i, waits := Rect2i(), before := Rect2i(), over := Rect2i()) -> void:
		super(null, home, streets, [] as Array[Vector2i], Vector2i.ZERO, Rect2i())
		_come_in = come_in
		_waits = waits
		_before = before
		_over = over

	## Overrides TutorialRoute.ground_where_the_cars_come_in.
	func ground_where_the_cars_come_in() -> Array[Rect2i]:
		var rects: Array[Rect2i] = [_come_in]
		return rects

	## Overrides TutorialRoute.ground_where_a_car_waits_for_her.
	func ground_where_a_car_waits_for_her() -> Array[Rect2i]:
		var rects: Array[Rect2i] = [_waits]
		return rects

	## Overrides TutorialRoute.ground_before_the_crossing_with_cars.
	func ground_before_the_crossing_with_cars() -> Array[Rect2i]:
		var rects: Array[Rect2i] = [_before]
		return rects

	## Overrides TutorialRoute.ground_over_the_crossing_with_cars.
	func ground_over_the_crossing_with_cars() -> Array[Rect2i]:
		var rects: Array[Rect2i] = [_over]
		return rects

## **Made for a route, it does each thing on the ground the route says for it**, and none elsewhere on the route: here each on a lesson
## street of its own.
func _test_the_route_it_is_made_for(t: TestRunner) -> void:
	var home := StreetNetwork.Segment.new(Lattices.game(), Vector2i(0, 0), true)
	var streets: Array[StreetNetwork.Segment] = []
	for i in 5:
		streets.append(StreetNetwork.Segment.new(Lattices.game(), Vector2i(i + 1, 0), true))
	var ground: Array[Rect2i] = []
	for street in streets:
		ground.append(street.tile_rect())
	var start := CarFreeStart.for_route(_GivenRoute.new(home, streets, ground[4], ground[1], ground[2], ground[3]),
			Lattices.game(), _hold, _release, _wait, _send_by)
	_waits = 0
	_held = 0
	_let_in = 0
	_another = null
	var stand := func(i: int) -> void: start.watch_her(Lattices.px_at(Vector2(ground[i].get_center())))
	stand.call(0)
	t.check(_held == 1 and _waits == 0 and _let_in == 0, "standing on the first lesson street holds, and none waits")
	stand.call(1)
	t.check(_waits == 1 and _another == null, "on the ground the route says for it one car waits")
	stand.call(2)
	t.check(_another == true, "before the crossing it says, cars come by")
	stand.call(3)
	t.check(_another == false and _let_in == 0, "over it no other does, and the rest are held")
	stand.call(4)
	t.check(_let_in == 1, "and on the ground it says they come in on they are let in")

## **The next street over lets the cars in** (inbox #1948 in the chat of 2026-12-03): a row of lesson
## streets runs along the top, the parallel street over lies a block of building below, and a side
## street runs down from a junction on the route. Standing on the route and in its junction boxes
## holds; the near sidewalk of the next street over, and a block down the side street, release.
func _test_the_next_street_over(t: TestRunner) -> void:
	var home := StreetNetwork.Segment.new(Lattices.game(), Vector2i(0, 0), true)
	var streets: Array[StreetNetwork.Segment] = []
	for i in 5:
		streets.append(StreetNetwork.Segment.new(Lattices.game(), Vector2i(i + 1, 0), true))
	var far_away := Rect2i(Vector2i(500, 500), Vector2i.ONE)
	var period := float(Lattices.up().period())
	# A block is its shorter side here (`CarFreeStart.for_route()`).
	var block := float(mini(Lattices.up().block(), Lattices.across().block()))
	var start := CarFreeStart.for_route(_GivenRoute.new(home, streets, far_away), Lattices.game(), _hold, _release, _wait, _send_by)
	_held = 0
	_let_in = 0
	start.watch_her(Lattices.px_at(Vector2(2.5 * period, 3.0)))
	start.watch_her(Lattices.px_at(Vector2(2.0 * period + 1.0, 0.5)))
	start.watch_her(Lattices.px_at(Vector2(3.0 * period, 6.5)))
	t.check(_held == 1 and _let_in == 0,
			"on the route's street, in a junction box and just past its mouth, the cars stay held")
	start.watch_her(Lattices.px_at(Vector2(2.5 * period, 6.0 + block - 1.0)))
	t.check(_let_in == 0, "a tile short of a block from the route is still held")

	start = CarFreeStart.for_route(_GivenRoute.new(home, streets, far_away), Lattices.game(), _hold, _release, _wait, _send_by)
	_let_in = 0
	start.watch_her(Lattices.px_at(Vector2(2.5 * period, Lattices.across().period() + 0.5)))
	t.check(_let_in == 1,
			"standing on the near sidewalk of the next street over lets the cars in")

	start = CarFreeStart.for_route(_GivenRoute.new(home, streets, far_away), Lattices.game(), _hold, _release, _wait, _send_by)
	_let_in = 0
	start.watch_her(Lattices.px_at(Vector2(3.0 * period + 2.0, 6.0 + block - 0.5)))
	t.check(_let_in == 0, "walking down a side street, just short of a block, is still held")
	start.watch_her(Lattices.px_at(Vector2(3.0 * period + 2.0, 6.0 + block + 1.0)))
	t.check(_let_in == 1, "a block down a side street lets the cars in")

## **How far off lets the cars in is the city's own block**, whatever its streets' widths: a tile short of
## a block below the route's street holds, and a block below it releases.
func _test_it_holds_for_the_citys_own_block(t: TestRunner) -> void:
	for block: int in [8, 12]:
		var lattice := Lattices.seven_up_six_across(block, 2)
		var home := StreetNetwork.Segment.new(lattice, Vector2i(0, 0), true)
		var streets: Array[StreetNetwork.Segment] = [
				StreetNetwork.Segment.new(lattice, Vector2i(1, 0), true)]
		var route := _GivenRoute.new(home, streets, Rect2i(Vector2i(500, 500), Vector2i.ONE))
		var start := CarFreeStart.for_route(route, lattice, _hold, _release, _wait, _send_by)
		var below := Vector2(streets[0].tile_rect().get_center().x, streets[0].tile_rect().end.y)
		_let_in = 0
		start.watch_her((below + Vector2(0.0, block - 1.0)) * Tuning.TILE_SIZE)
		t.check(_let_in == 0, "blocks of %d: a tile short of a block off the route holds" % block)
		start.watch_her((below + Vector2(0.0, block)) * Tuning.TILE_SIZE)
		t.check(_let_in == 1, "blocks of %d: a block off it lets the cars in" % block)

## **On the streets the player chose the route's ground is where its streets are**, and a block is the 320px between
## two of them: along the second street across, which lies from 560 to 800px down and whose block past the third street up
## is from 1504 to 1824 across, with the doorstep street on the block before, from 896 to 1216.
func _test_it_holds_by_the_px_of_the_players_streets(t: TestRunner) -> void:
	var lattice := Lattices.the_players_streets()
	var home := StreetNetwork.Segment.new(lattice, Vector2i(1, 1), true)
	var streets: Array[StreetNetwork.Segment] = [StreetNetwork.Segment.new(lattice, Vector2i(2, 1), true)]
	# They come in on a tile of the sidewalk across the lesson street, the last of it and of the block.
	var come_in := Rect2i(Vector2i(50, 21), Vector2i.ONE)
	for row: Array in [[Vector2(1000, 800 + 319), false], [Vector2(1000, 800 + 321), true], [Vector2(1600, 560 - 319), false],
			[Vector2(1600, 560 - 321), true], [Vector2(1808, 800 - 37), false], [Vector2(1808, 800 - 35), true]]:
		var start := CarFreeStart.for_route(_GivenRoute.new(home, streets, come_in), lattice, _hold, _release, _wait, _send_by)
		_let_in = 0
		start.watch_her(row[0])
		t.check((_let_in == 1) == row[1], "at %s the cars are %s" % [row[0], "let in" if row[1] else "held"])
