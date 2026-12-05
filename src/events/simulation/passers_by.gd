class_name PassersBy
extends RefCounted
## **The crowd's passers-by, as the man a van lets out asks for them**: two questions cross from the
## events to the crowd, and the crowd answers both, so an event reads nothing of the crowd but through
## this seam (plaid-raven #884: between the crowd and an event figure only the crowd moves). The crowd's
## walkers are recycled as she moves, so a passer-by a man takes is not an event's own figure until the
## frame the crowd gives it up.
##
## It holds the two `Callable`s the composition root hands it (`use()`), after the events exist, and
## answers nobody without them, as a world with no crowd (the escape, a rig) does:
##
## - `nearest()`: where the nearest walker stands who is on a sidewalk, not held at a checkpoint hut and
##   whose picture is wholly inside the rect asked, within a radius of a point; `Vector2.INF` for none;
## - `take()`: the crowd gives that walker up and answers it, or null.
##
## It asks the provider on every question and keeps no answer, so one handed in after the first
## question is the one the next question reaches.

## A rect that holds every picture, for asking where a walker already chosen stands now, in her view or
## out of it (`EventGrab` keeps hold of the one he runs at when it leaves her view).
const ANYWHERE := Rect2(Vector2(-1.0e7, -1.0e7), Vector2(2.0e7, 2.0e7))

var _nearest := Callable()
var _take := Callable()

## Hands in where the two questions are answered: `nearest` is a `func(to: Vector2, within: float,
## inside: Rect2) -> Vector2` and `take` a `func(at: Vector2, within: float) -> PasserBy`, the crowd's own.
func use(nearest: Callable, take: Callable) -> void:
	_nearest = nearest
	_take = take

## Where the nearest passer-by within `within` of `to` stands, whose whole picture is inside `inside`
## (her view, as a world rect); `Vector2.INF` for nobody.
func nearest(to: Vector2, within: float, inside: Rect2) -> Vector2:
	if not _nearest.is_valid():
		return Vector2.INF
	var found: Vector2 = _nearest.call(to, within, inside)
	return found

## The passer-by the crowd gives up, the nearest to `at` within `within`, or null for nobody.
func take(at: Vector2, within: float) -> PasserBy:
	if not _take.is_valid():
		return null
	var taken: PasserBy = _take.call(at, within)
	return taken
