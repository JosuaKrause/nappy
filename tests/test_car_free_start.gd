extends RefCounted
## `CarFreeStart` on its own: handed rectangles for the route and the ground past the crossing
## lesson, and two callables that record what it asks of the crowd, so no city or crowd is built.
## The route's geometry (`for_route()`) is held on a route laid by hand, which needs no map.

var _held := 0
var _let_in := 0

func _hold() -> void:
	_held += 1

func _release() -> void:
	_let_in += 1

func _start(route: Array[Rect2], past: Array[Rect2]) -> CarFreeStart:
	_held = 0
	_let_in = 0
	return CarFreeStart.new(route, past, 400.0, _hold, _release)

func run(t: TestRunner) -> void:
	var route: Array[Rect2] = [Rect2(0, 0, 1000, 100)]
	var past: Array[Rect2] = [Rect2(1000, 0, 500, 100)]

	var start := _start(route, past)
	start.watch_her(Vector2(10, 50))
	t.check(_held == 1 and _let_in == 0, "the first tick of play holds the cars, once")
	start.watch_her(Vector2(500, 50))
	start.watch_her(Vector2(600, 450))
	t.check(_held == 1 and _let_in == 0,
			"on the route, or less than a block off it, the cars stay held")

	start.watch_her(Vector2(1200, 50))
	t.check(_let_in == 1, "past the crossing lesson the cars are let in")
	start.watch_her(Vector2(10, 50))
	start.watch_her(Vector2(2000, 2000))
	t.check(_held == 1 and _let_in == 1,
			"they are let in once, for good: back on the route holds nothing again")

	start = _start(route, past)
	start.watch_her(Vector2(300, 100 + 399))
	t.check(_let_in == 0, "just under a block from the route is still held")
	start.watch_her(Vector2(300, 100 + 400))
	t.check(_let_in == 1, "a block from the route lets the cars in")

	start = _start(route, past)
	start.watch_her(Vector2(-300, -300))
	t.check(_let_in == 1, "a block off the route's end counts the same: it is a distance")

	start = _start(route, past)
	start.hold_now()
	t.check(_held == 1, "a start with no title in front of it holds at once")
	start.watch_her(Vector2(10, 50))
	t.check(_held == 1, "and holds only once")

	_test_the_route_it_is_made_for(t)
	_test_the_next_street_over(t)
	_test_it_holds_for_the_citys_own_block(t)
	_test_it_holds_by_the_px_of_the_players_streets(t)

## A route whose ground past the crossing with no cars is the one rect it is handed, as
## `TutorialRoute.ground_past_the_crossing_with_no_cars()` answers it.
class _PastRoute extends TutorialRoute:
	var _past: Rect2i

	func _init(home: StreetNetwork.Segment, streets: Array[StreetNetwork.Segment],
			past: Rect2i) -> void:
		super(null, home, streets, [] as Array[Vector2i], Vector2i.ZERO, Rect2i())
		_past = past

	## Overrides TutorialRoute.ground_past_the_crossing_with_no_cars.
	func ground_past_the_crossing_with_no_cars() -> Array[Rect2i]:
		var rects: Array[Rect2i] = [_past]
		return rects

## **Made for a route, it lets the cars in on the ground the route says is past the crossing**, and
## nowhere else on the route: here the half of the third lesson street away from its start, so its
## near half, the sidewalk she arrives on before the van in the game, holds.
func _test_the_route_it_is_made_for(t: TestRunner) -> void:
	var home := StreetNetwork.Segment.new(Lattices.game(), Vector2i(0, 0), true)
	var streets: Array[StreetNetwork.Segment] = []
	for i in 4:
		streets.append(StreetNetwork.Segment.new(Lattices.game(), Vector2i(i + 1, 0), true))
	var street := streets[2].tile_rect()
	var half := Rect2i(street.position + Vector2i(street.size.x / 2, 0),
			Vector2i(street.size.x - street.size.x / 2, street.size.y))
	var start := CarFreeStart.for_route(_PastRoute.new(home, streets, half), Lattices.game(), _hold, _release)
	_held = 0
	_let_in = 0
	start.watch_her(Lattices.px_at(Vector2(streets[1].tile_rect().get_center())))
	t.check(_held == 1 and _let_in == 0, "standing on the second lesson street is not past the crossing")
	start.watch_her(Lattices.px_at(Vector2(street.position) + Vector2(1.5, 1.5)))
	t.check(_let_in == 0, "nor is the street's near end, short of what the route says is past it")
	start.watch_her(Lattices.px_at(Vector2(half.get_center())))
	t.check(_let_in == 1, "standing on the ground the route says is past the crossing lets the cars in")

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
	var start := CarFreeStart.for_route(_PastRoute.new(home, streets, far_away), Lattices.game(), _hold, _release)
	_held = 0
	_let_in = 0
	start.watch_her(Lattices.px_at(Vector2(2.5 * period, 3.0)))
	start.watch_her(Lattices.px_at(Vector2(2.0 * period + 1.0, 0.5)))
	start.watch_her(Lattices.px_at(Vector2(3.0 * period, 6.5)))
	t.check(_held == 1 and _let_in == 0,
			"on the route's street, in a junction box and just past its mouth, the cars stay held")
	start.watch_her(Lattices.px_at(Vector2(2.5 * period, 6.0 + block - 1.0)))
	t.check(_let_in == 0, "a tile short of a block from the route is still held")

	start = CarFreeStart.for_route(_PastRoute.new(home, streets, far_away), Lattices.game(), _hold, _release)
	_let_in = 0
	start.watch_her(Lattices.px_at(Vector2(2.5 * period, Lattices.across().period() + 0.5)))
	t.check(_let_in == 1,
			"standing on the near sidewalk of the next street over lets the cars in")

	start = CarFreeStart.for_route(_PastRoute.new(home, streets, far_away), Lattices.game(), _hold, _release)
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
		var route := _PastRoute.new(home, streets, Rect2i(Vector2i(500, 500), Vector2i.ONE))
		var start := CarFreeStart.for_route(route, lattice, _hold, _release)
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
	# Past the crossing is a tile of the sidewalk across the lesson street, the last of it and of the block.
	var past := Rect2i(Vector2i(50, 21), Vector2i.ONE)
	for row: Array in [[Vector2(1000, 800 + 319), false], [Vector2(1000, 800 + 321), true], [Vector2(1600, 560 - 319), false],
			[Vector2(1600, 560 - 321), true], [Vector2(1808, 800 - 37), false], [Vector2(1808, 800 - 35), true]]:
		var start := CarFreeStart.for_route(_PastRoute.new(home, streets, past), lattice, _hold, _release)
		_let_in = 0
		start.watch_her(row[0])
		t.check((_let_in == 1) == row[1], "at %s the cars are %s" % [row[0], "let in" if row[1] else "held"])
