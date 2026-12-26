class_name EventCarBerth
extends RefCounted
## **How an event's car goes past her at the curb**: how far over inside its lane it keeps (`LaneBerth`), and how fast it
## goes. The car that drives says both once a tick (`EventCarDriving.note_the_pose()`), and what walks its route drives by
## them (`EventRouteWalk`); each is handed this one object, so neither has to be handed the other.
##
## **A step taken back takes back what it drove here too** (`note()`, `take_back()`), so a car that stands slides nowhere.

var _over := LaneBerth.new()
## The way it faces, and 1 for one in the lane of that way, -1 for one that has turned round in its lane: a car that paces
## before a door goes back in the lane it came in (`faces()`).
var _heading := Vector2.ZERO
var _side := 1.0
var _pace := INF
var _wanted := INF
## Both as the step was proposed.
var _over_was := LaneBerth.new()
var _pace_was := INF
var _heading_was := Vector2.ZERO
var _side_was := 1.0

## Notes both as its event's step is proposed.
func note() -> void:
	_over_was = _over.as_it_is()
	_pace_was = _pace
	_heading_was = _heading
	_side_was = _side

## The step was taken back: it is as far over as before, and stands, so it sets off no faster than it is to go.
func take_back() -> void:
	_over = _over_was.as_it_is()
	_pace = minf(_pace_was, _wanted)
	_heading = _heading_was
	_side = _side_was

## It is to keep `by` px over from here on.
func keep(by: float) -> void:
	_over.keep(by)

## Heading along `heading` it drives its lane the way the traffic does, or `against_it`: which side of it the middle of the
## road is on. Told of a car on its route's line, since one that is over is on the side it went to.
func lies_in_its_lane(heading: Vector2, against_it: bool) -> void:
	if _over.over() == 0.0:
		_side = 1.0
		_side = _side_facing(heading) * (-1.0 if against_it else 1.0)

## It is to go no faster than `pace` px/s from here on, `INF` for its own speed.
func go_at(pace: float) -> void:
	_wanted = pace

## The px/s it goes at this tick of `delta` seconds, its own `speed` where nothing holds it down: it comes to another pace
## as the crowd's cars do.
func pace(speed: float, delta: float) -> float:
	var now := minf(_pace, speed)
	var wanted := minf(_wanted, speed)
	_pace = move_toward(now, wanted, (Tuning.CAR_BRAKE if wanted < now else SPEEDS_UP) * delta)
	return _pace

## It drives `travel` px.
func drives(travel: float) -> void:
	_over.drives(travel)

## It faces `heading` from here on. Turned round on the spot it is on the same side of its route's line as before.
func faces(heading: Vector2) -> void:
	_side = _side_facing(heading)
	_heading = heading

func _side_facing(heading: Vector2) -> float:
	return -_side if heading.dot(_heading) < -0.99 else _side

## How far from its route's line it is.
func beside() -> Vector2:
	return LaneBerth.toward_the_middle(_heading) * _side * _over.over()

## How far over it will be `travel` px further on if it is to keep `by` px over from here on.
func over_after(travel: float, by: float) -> float:
	var ahead := _over.as_it_is()
	ahead.keep(by)
	for _part in ceili(travel / _DRIVEN_IN):
		ahead.drives(minf(travel, _DRIVEN_IN))
	return ahead.over()

## In parts of how many px it is reckoned: about what one drives in a tick, since it steers a little with each.
const _DRIVEN_IN := 2.0

## Lays `length` px of its route's line from `from` along `heading` into `way`, as far over as it is by then.
func lay(way: DrivenWay, from: Vector2, heading: Vector2, length: float) -> void:
	_over.lay(way, from, heading, length, _side_facing(heading))

## How fast it comes back to its own speed, in px/s²: the crowd's cars' (`CarStrategy.CAR_ACCELERATE`).
const SPEEDS_UP := CarStrategy.CAR_ACCELERATE
