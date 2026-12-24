class_name EventCarBerth
extends RefCounted
## **How an event's car goes past her at the curb**: how far over inside its lane it keeps (`LaneBerth`), and how fast it
## goes. The car that drives says both once a tick (`EventCarDriving.note_the_pose()`), and what walks its route drives by
## them (`EventRouteWalk`); each is handed this one object, so neither has to be handed the other.
##
## **A step taken back takes back what it drove here too** (`note()`, `take_back()`), so a car that stands slides nowhere.

var _over := LaneBerth.new()
var _pace := INF
var _wanted := INF
## Both as the step was proposed.
var _over_was := LaneBerth.new()
var _pace_was := INF

## Notes both as its event's step is proposed.
func note() -> void:
	_over_was = _over.as_it_is()
	_pace_was = _pace

## The step was taken back: it is as far over as before, and stands, so it sets off no faster than it is to go.
func take_back() -> void:
	_over = _over_was.as_it_is()
	_pace = minf(_pace_was, _wanted)

## It is to keep `by` px over from here on.
func keep(by: float) -> void:
	_over.keep(by)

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

## How far from its route's line it is, heading along `heading`.
func beside(heading: Vector2) -> Vector2:
	return LaneBerth.toward_the_middle(heading) * _over.over()

## Lays `length` px of its route's line from `from` along `heading` into `way`, as far over as it is by then.
func lay(way: DrivenWay, from: Vector2, heading: Vector2, length: float) -> void:
	_over.lay(way, from, heading, length)

## How fast it comes back to its own speed, in px/s²: the crowd's cars' (`CarStrategy.CAR_ACCELERATE`).
const SPEEDS_UP := CarStrategy.CAR_ACCELERATE
