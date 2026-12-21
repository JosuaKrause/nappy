class_name EventDoorQueue
extends RefCounted
## **A figure queueing at a checkpoint hut as a walker does**: the same four states the crowd's
## walkers have at a hut (`WalkerStrategy.DoorState`: walking, waiting, inspection, emerging) over the
## same hut state (`WalkerDoorHold`: one inside at a time, the line behind), so he waits behind the
## walkers who committed before him, is let in when he is at the front and nobody is inside, is not
## drawn for `WalkerStrategy.WALKER_DOOR_HOLD_SECONDS`, and comes out the far side, carrying a cooldown
## that keeps the same hut from taking him twice.
##
## **He is always held** where a walker's answer is rolled (held, passes, turns back): he is going
## to work, through the door, and an ordinary walker's holds are the roll's. He never refuses a long
## line (`WALKER_DOOR_QUEUE_MAX`): there is nowhere else on his way.
##
## **The hut he stands in the line of is given back on every way out** (`let_go()`, asked when the
## instance leaves the tree, a way out of the world as much as the end of the inspection is), since a
## hut left occupied by a figure no longer there never takes anybody again (the **crowd-traffic**
## skill).
##
## A hut is in front of him as it is in front of a walker, by the one question both ask
## (`WalkerDoorHold.in_front_of()`): within the lookahead along his heading, near his line, and in a
## corridor, so the guard at an alley mouth he only walks past never holds him.

enum State { WALKING, WAITING, INSIDE, EMERGING }

var _figure: EventInstance.Figure
var _holds: DoorHolds
var _state := State.WALKING
## The hut he has committed to, or null.
var _hut: WalkerDoorHold = null
var _inside_left := 0.0
## How far short of the hut he stopped, along his heading.
var _short_of_it := 0.0

## Handed the figure it holds and where the day's huts are.
func _init(figure: EventInstance.Figure, holds: DoorHolds) -> void:
	_figure = figure
	_holds = holds

## **Whether the figure stands still this tick**, waiting its turn or inside a hut; false where it
## walks on. Called once a tick, before its route is walked.
func holds_still(delta: float) -> bool:
	match _state:
		State.WALKING:
			return _look_at_the_hut_ahead()
		State.WAITING:
			return _wait_for_a_turn()
		State.INSIDE:
			_inspect(delta)
			return true
		_:
			_leave_the_hut_behind()
			return false

## Gives back any claim on a hut, whatever state it is in.
func let_go() -> void:
	if _hut != null:
		_hut.release(_figure.as_node())
	_hut = null
	_state = State.WALKING

## Commits to the hut in front and stops at its own place in the line.
func _look_at_the_hut_ahead() -> bool:
	var hut := _hut_ahead()
	if hut != _hut and _hut != null:
		_hut.release(_figure.as_node())
	_hut = hut
	if hut == null:
		return false
	hut.join(_figure.as_node())
	var along := _along(hut)
	if along > _stop_distance(hut):
		return false
	_short_of_it = along
	_state = State.WAITING
	return true

## Waits at the front for the hut to empty, then goes in.
func _wait_for_a_turn() -> bool:
	if _hut.admit(_figure.as_node()):
		_state = State.INSIDE
		_inside_left = WalkerStrategy.WALKER_DOOR_HOLD_SECONDS
		_figure.goes_inside(_hut.stands_at())
	return true

func _inspect(delta: float) -> void:
	_inside_left -= delta
	if _inside_left > 0.0:
		return
	_hut.release(_figure.as_node())
	var heading := _heading()
	_figure.comes_out(_hut.stands_at() + heading * WalkerStrategy.WALKER_DOOR_STOP_DISTANCE)
	# His route goes on from the far side: the way to the hut and the way past it are behind him.
	_figure.walk_on(_short_of_it + WalkerStrategy.WALKER_DOOR_STOP_DISTANCE)
	_state = State.EMERGING

## Out of the hut's area, he is walking again and the hut is forgotten.
func _leave_the_hut_behind() -> void:
	if _hut == null or _figure.place().distance_to(_hut.stands_at()) \
			> WalkerStrategy.WALKER_DOOR_COOLDOWN_RADIUS:
		_hut = null
		_state = State.WALKING

## The nearest hut in front of him: ahead within the lookahead (`WalkerDoorHold.seen_from()`), near
## his line.
func _hut_ahead() -> WalkerDoorHold:
	var heading := _heading()
	var vertical := absf(heading.y) > absf(heading.x)
	var found: WalkerDoorHold = null
	var nearest := INF
	for hut in _holds.huts():
		var along := hut.in_front_of(_figure.place(), heading, vertical,
				minf(nearest, hut.seen_from()))
		if along == INF:
			continue
		nearest = along
		found = hut
	return found

## How far along his heading the hut is.
func _along(hut: WalkerDoorHold) -> float:
	return (hut.stands_at() - _figure.place()).dot(_heading())

## Where he stops short of the hut: beside it at the front, one spacing further back for each in
## front of him.
func _stop_distance(hut: WalkerDoorHold) -> float:
	return WalkerStrategy.WALKER_DOOR_STOP_DISTANCE \
			+ float(maxi(0, hut.place_of(_figure.as_node()))) * WalkerStrategy.WALKER_DOOR_QUEUE_SPACING

func _heading() -> Vector2:
	var heading := _figure.heading()
	return heading.normalized() if heading != Vector2.ZERO else Vector2.RIGHT
