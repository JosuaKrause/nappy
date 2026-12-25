class_name CarFreeStart
extends RefCounted
## Day 1's car-free start: no new car comes into the crowd's box from the moment play begins until
## she is two thirds of the way along the street before the tutorial's second crossing, the delivery van's, or is a block's shorter side
## (`for_route()`) from the tutorial route's streets, which on square blocks is
## where the next street over begins, whichever comes first
## (`docs/MECHANICS.md`, "The car-free start"). **One car waits before that crossing out of her sight from when she comes
## onto the street before it** (`Crowd.wait_with_a_car_at()`), so that it drives as she comes and she sees it. Simulation
## layer, ticked once a tick with her position by the crowd it was handed to (`Crowd.use_car_free_start()`).
##
## **The first tick holds the cars**: the crowd is handed her, and so ticks this, only when play
## begins, while the title is up over a crowd already driving, so the title keeps today's density
## and none is near her door when play begins. A morning that starts without a title is held from
## the start (`hold_now()`). **It lets them in once, for good**, so a player who comes back to the
## route finds the cars still driving. It keeps no state a save needs: on a resumed day 1 the same
## two questions, asked of where she stands, give the same answer.
##
## The route is handed as rectangles in world pixels, so a test needs no city.

var _route: Array[Rect2]
var _where_they_come_in: Array[Rect2]
var _block: float
var _hold_cars: Callable
var _let_cars_in: Callable
var _where_one_waits: Array[Rect2]
var _wait_with_one: Callable
var _holding := false
var _one_waits := false
var _over := false

## `route` is the ground of the doorstep's street and the lesson streets; `where_they_come_in` the
## ground before the second crossing and past it, where the cars are let in; `block` how
## far from `route` she may be before they are; `where_one_waits` the ground from which on one car waits
## before that crossing. The three callables take nothing.
func _init(route: Array[Rect2], where_they_come_in: Array[Rect2], block: float,
		hold_cars: Callable, let_cars_in: Callable, where_one_waits: Array[Rect2], wait_with_one: Callable) -> void:
	_route = route
	_where_they_come_in = where_they_come_in
	_block = block
	_hold_cars = hold_cars
	_let_cars_in = let_cars_in
	_where_one_waits = where_one_waits
	_wait_with_one = wait_with_one

## The start for day 1's `route` through a city on `lattice`: the cars are let in once she stands on
## the ground the route says (`TutorialRoute.ground_where_the_cars_come_in()`) or is a block
## from the route's streets, its shorter side where the two differ, in px: the near sidewalk of the next street over, or a block down a side street.
## One waits before the second crossing from `TutorialRoute.ground_where_a_car_waits_for_her()` on.
static func for_route(route: TutorialRoute, lattice: StreetLattice, hold_cars: Callable,
		let_cars_in: Callable, wait_with_one: Callable) -> CarFreeStart:
	var ground: Array[Rect2] = [lattice.grid().rect_of(route.doorstep_street().run_rect())]
	for segment in route.lesson_streets():
		ground.append(lattice.grid().rect_of(segment.run_rect()))
	var come_in: Array[Rect2] = []
	for rect in route.ground_where_the_cars_come_in():
		come_in.append(lattice.grid().rect_of(rect))
	var waits: Array[Rect2] = []
	for rect in route.ground_where_a_car_waits_for_her():
		waits.append(lattice.grid().rect_of(rect))
	return CarFreeStart.new(ground, come_in, minf(lattice.up().start_px(1) - lattice.up().end_px(0),
			lattice.across().start_px(1) - lattice.across().end_px(0)),
			hold_cars, let_cars_in, waits, wait_with_one)

## Holds the cars now rather than on the first tick: a morning with no title in front of it.
func hold_now() -> void:
	if _holding or _over:
		return
	_holding = true
	_hold_cars.call()

## One tick of play, with where she stands.
func watch_her(at: Vector2) -> void:
	if _over:
		return
	hold_now()
	if not _one_waits and _on_any(_where_one_waits, at):
		_one_waits = true
		_wait_with_one.call()
	if _on_any(_where_they_come_in, at) or _distance_to_the_route(at) >= _block:
		_over = true
		_let_cars_in.call()

func _on_any(rects: Array[Rect2], at: Vector2) -> bool:
	for rect in rects:
		if rect.has_point(at):
			return true
	return false

## Her straight-line distance from the nearest rectangle of the route.
func _distance_to_the_route(at: Vector2) -> float:
	var nearest := INF
	for rect in _route:
		var dx := maxf(maxf(rect.position.x - at.x, at.x - rect.end.x), 0.0)
		var dy := maxf(maxf(rect.position.y - at.y, at.y - rect.end.y), 0.0)
		nearest = minf(nearest, sqrt(dx * dx + dy * dy))
	return nearest
