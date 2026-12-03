extends RefCounted
## `CarFreeStart` on its own: handed rectangles for the route and the ground past the crossing
## lesson, and two callables that record what it asks of the crowd, so no city or crowd is built.
## The route's geometry (`for_route()`) is held on a route laid by hand, which needs no map.
##
## **One case builds real generated cities** (`_test_the_tutorial_routes_of_generated_cities`):
## whether the release can fire while she is still on the route is a question about what the
## generator lays (its junction boxes, corners and doorstep street), which a hand-laid route cannot
## answer; `TutorialRoute.on()` is handed the generated map and no city is built.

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
	_test_the_tutorial_routes_of_generated_cities(t)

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
	var home := StreetNetwork.Segment.new(Vector2i(0, 0), true)
	var streets: Array[StreetNetwork.Segment] = []
	for i in 5:
		streets.append(StreetNetwork.Segment.new(Vector2i(i + 1, 0), true))
	var street := streets[2].tile_rect()
	var half := Rect2i(street.position + Vector2i(street.size.x / 2, 0),
			Vector2i(street.size.x - street.size.x / 2, street.size.y))
	var start := CarFreeStart.for_route(_PastRoute.new(home, streets, half), _hold, _release)
	_held = 0
	_let_in = 0
	start.watch_her(Vector2(streets[1].tile_rect().get_center()) * Tuning.TILE_SIZE)
	t.check(_held == 1 and _let_in == 0, "standing on the second lesson street is not past the crossing")
	start.watch_her((Vector2(street.position) + Vector2(1.5, 1.5)) * Tuning.TILE_SIZE)
	t.check(_let_in == 0, "nor is the street's near end, short of what the route says is past it")
	start.watch_her(Vector2(half.get_center()) * Tuning.TILE_SIZE)
	t.check(_let_in == 1, "standing on the ground the route says is past the crossing lets the cars in")

## **The next street over lets the cars in** (inbox #1948 in the chat of 2026-12-03): a row of lesson
## streets runs along the top, the parallel street over lies a block of building below, and a side
## street runs down from a junction on the route. Standing on the route and in its junction boxes
## holds; the near sidewalk of the next street over, and a block down the side street, release.
func _test_the_next_street_over(t: TestRunner) -> void:
	var home := StreetNetwork.Segment.new(Vector2i(0, 0), true)
	var streets: Array[StreetNetwork.Segment] = []
	for i in 5:
		streets.append(StreetNetwork.Segment.new(Vector2i(i + 1, 0), true))
	var far_away := Rect2i(Vector2i(500, 500), Vector2i.ONE)
	var period := float(CityMap.period())
	var block := float(Tuning.BLOCK_SIZE)
	var tile := float(Tuning.TILE_SIZE)
	var start := CarFreeStart.for_route(_PastRoute.new(home, streets, far_away), _hold, _release)
	_held = 0
	_let_in = 0
	start.watch_her(Vector2(2.5 * period, 3.0) * tile)
	start.watch_her(Vector2(2.0 * period + 1.0, 0.5) * tile)
	start.watch_her(Vector2(3.0 * period, 6.5) * tile)
	t.check(_held == 1 and _let_in == 0,
			"on the route's street, in a junction box and just past its mouth, the cars stay held")
	start.watch_her(Vector2(2.5 * period, 6.0 + block - 1.0) * tile)
	t.check(_let_in == 0, "a tile short of a block from the route is still held")

	start = CarFreeStart.for_route(_PastRoute.new(home, streets, far_away), _hold, _release)
	_let_in = 0
	start.watch_her(Vector2(2.5 * period, period + 0.5) * tile)
	t.check(_let_in == 1,
			"standing on the near sidewalk of the next street over lets the cars in")

	start = CarFreeStart.for_route(_PastRoute.new(home, streets, far_away), _hold, _release)
	_let_in = 0
	start.watch_her(Vector2(3.0 * period + 2.0, 6.0 + block - 0.5) * tile)
	t.check(_let_in == 0, "walking down a side street, just short of a block, is still held")
	start.watch_her(Vector2(3.0 * period + 2.0, 6.0 + block + 1.0) * tile)
	t.check(_let_in == 1, "a block down a side street lets the cars in")

## **On the route a generated city lays she never releases the cars before the zebra**: over seeds,
## every tile of the doorstep's street, of the lesson streets, of the line she walks and of the
## junction boxes it passes that is not past the crossing with no cars holds the cars, so the block
## release cannot fire while she is doing what the lessons ask.
func _test_the_tutorial_routes_of_generated_cities(t: TestRunner) -> void:
	var routes := 0
	var tiles_walked := 0
	var released := 0
	for seed_value: int in [1, 2, 3, 4400, 5150, 71717]:
		var map := CityGenerator.generate(seed_value)
		var route := TutorialRoute.on(map)
		if route == null:
			continue
		routes += 1
		var past := route.ground_past_the_crossing_with_no_cars()
		var on_the_route := {}
		for tile: Vector2i in route.line_ground():
			on_the_route[tile] = true
		var streets: Array[StreetNetwork.Segment] = [route.doorstep_street()]
		streets.append_array(route.lesson_streets())
		for segment in streets:
			for tile: Vector2i in map.rect_tiles(segment.tile_rect()):
				on_the_route[tile] = true
		for tile: Vector2i in on_the_route:
			if _inside_any(past, tile):
				continue
			var start := CarFreeStart.for_route(route, _hold, _release)
			_let_in = 0
			start.watch_her((Vector2(tile) + Vector2(0.5, 0.5)) * Tuning.TILE_SIZE)
			tiles_walked += 1
			released += _let_in
	t.check(routes >= 3 and tiles_walked > 100,
			"the sweep reached real routes and their tiles (%d routes, %d tiles)" % [routes, tiles_walked])
	t.check(released == 0, "no tile of the route short of the zebra released the cars (%d did)" % released)

func _inside_any(rects: Array[Rect2i], tile: Vector2i) -> bool:
	for rect in rects:
		if rect.has_point(tile):
			return true
	return false
