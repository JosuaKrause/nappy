class_name CarFreeStart
extends RefCounted
## Day 1's car-free start: no new car comes into the crowd's box from the moment play begins until
## she is past the street of the tutorial's second crossing, the delivery van's, or is a block's shorter side
## (`for_route()`) from the tutorial route's streets, which on square blocks is
## where the next street over begins, whichever comes first
## (`docs/MECHANICS.md`, "The car-free start"). **But at that crossing she sees one car at a time come** (`AtTheCrossing`).
## Simulation layer, ticked once a tick with her position by the crowd it was handed to (`Crowd.use_car_free_start()`).
##
## **The first tick holds the cars**: the crowd is handed her, and so ticks this, only when play
## begins, while the title is up over a crowd already driving, so the title keeps today's density
## and none is near her door when play begins. A morning that starts without a title is held from
## the start (`hold_now()`). **It lets them in once, for good**, so a player who comes back to the
## route finds the cars still driving. It keeps no state a save needs: on a resumed day 1 the same
## two questions, asked of where she stands, give the same answer.
##
## The route is handed as rectangles in world pixels, so a test needs no city.

## **The crossing she learns to look for cars at**, while the others are held: one waits before it out of her sight from when she
## comes onto the street before it (`Crowd.wait_with_a_car_at()`), drives once she is near, and while she is before the crossing
## another comes when it is over (`Crowd.send_cars_by()`). Once she steps off the curb none does. **Turned back onto that street she has
## one wait again**, since the first has driven: put down only once she is near again, it would stand for her below the edge of her
## picture and she would see none come. Off that street nothing more is asked for until she is on it again.
## Handed the ground of each and what to call, so it knows no crowd.
class AtTheCrossing extends RefCounted:
	## What was last asked for on her way to it: nothing, that one waits before it, or that they come by.
	enum _Asked { NOTHING, ONE_WAITS, THEY_COME }

	var _where_one_waits: Array[Rect2]
	var _before_it: Array[Rect2]
	var _over_it: Array[Rect2]
	var _wait_with_one: Callable
	var _send_them_by: Callable
	var _asked := _Asked.NOTHING

	## `wait_with_one` takes nothing, `send_them_by` whether another comes after the one on its way. `over_it` may lie in part
	## on `before_it`, which is asked first.
	func _init(where_one_waits: Array[Rect2], before_it: Array[Rect2], over_it: Array[Rect2], wait_with_one: Callable,
			send_them_by: Callable) -> void:
		_where_one_waits = where_one_waits
		_before_it = before_it
		_over_it = over_it
		_wait_with_one = wait_with_one
		_send_them_by = send_them_by

	func watch_her(at: Vector2) -> void:
		if CarFreeStart._on_any(_before_it, at):
			if _asked == _Asked.NOTHING:
				_wait_with_one.call()
			_asked = _Asked.THEY_COME
			_send_them_by.call(true)
		elif CarFreeStart._on_any(_over_it, at):
			_send_them_by.call(false)
		elif CarFreeStart._on_any(_where_one_waits, at):
			if _asked != _Asked.ONE_WAITS:
				_asked = _Asked.ONE_WAITS
				_wait_with_one.call()
		elif _asked == _Asked.THEY_COME:
			_asked = _Asked.NOTHING
			_send_them_by.call(false)

var _route: Array[Rect2]
var _where_they_come_in: Array[Rect2]
var _block: float
var _hold_cars: Callable
var _let_cars_in: Callable
var _crossing: AtTheCrossing
var _holding := false
var _over := false

## `route` is the ground of the doorstep's street and the lesson streets; `where_they_come_in` the
## ground past the second crossing's street, where the cars are let in; `block` how
## far from `route` she may be before they are; `crossing` what she is shown on the way. `hold_cars` and `let_cars_in` take nothing.
func _init(route: Array[Rect2], where_they_come_in: Array[Rect2], block: float,
		hold_cars: Callable, let_cars_in: Callable, crossing: AtTheCrossing) -> void:
	_route = route
	_where_they_come_in = where_they_come_in
	_block = block
	_hold_cars = hold_cars
	_let_cars_in = let_cars_in
	_crossing = crossing

## The start for day 1's `route` through a city on `lattice`: the cars are let in once she stands on
## the ground the route says (`TutorialRoute.ground_where_the_cars_come_in()`) or is a block
## from the route's streets, its shorter side where the two differ, in px: the near sidewalk of the next street over, or a block down a side street.
## `wait_with_one` and `send_them_by` are the crossing's (`AtTheCrossing`), on the ground the route says for each.
static func for_route(route: TutorialRoute, lattice: StreetLattice, hold_cars: Callable,
		let_cars_in: Callable, wait_with_one: Callable, send_them_by: Callable) -> CarFreeStart:
	var ground: Array[Rect2] = [lattice.grid().rect_of(route.doorstep_street().run_rect())]
	for segment in route.lesson_streets():
		ground.append(lattice.grid().rect_of(segment.run_rect()))
	var crossing := AtTheCrossing.new(_in_px(route.ground_where_a_car_waits_for_her(), lattice),
			_in_px(route.ground_before_the_crossing_with_cars(), lattice),
			_in_px(route.ground_over_the_crossing_with_cars(), lattice), wait_with_one, send_them_by)
	return CarFreeStart.new(ground, _in_px(route.ground_where_the_cars_come_in(), lattice),
			minf(lattice.up().start_px(1) - lattice.up().end_px(0), lattice.across().start_px(1) - lattice.across().end_px(0)),
			hold_cars, let_cars_in, crossing)

static func _in_px(tiles: Array[Rect2i], lattice: StreetLattice) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for rect in tiles:
		rects.append(lattice.grid().rect_of(rect))
	return rects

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
	if _on_any(_where_they_come_in, at) or _distance_to_the_route(at) >= _block:
		_over = true
		_let_cars_in.call()
	else:
		_crossing.watch_her(at)

static func _on_any(rects: Array[Rect2], at: Vector2) -> bool:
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
