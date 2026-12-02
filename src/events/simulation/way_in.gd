class_name WayIn
extends RefCounted
## **The way a figure takes to a door it goes in at**, and what the door is: the interface
## `EventInstance.go_in_at()` hands the route walk (`EventRouteWalk`), as `WayOn` is the one it
## is handed for a route worked out as it goes. A figure is walked a way to the door, is given a way
## again from where it stands where ground shuts on the one it has, goes in where its route ends on
## the door's ground, and steps into the doorway before it is gone.
##
## This base is a door nowhere: no ground is the door and no way leads there. What it is a door
## at, and how a way is found over the day's ground, is the implementation's (`StationWay`).

## Whether `at` is on the ground in front of the door: where a figure whose route ends goes in.
func is_at_the_door(_at: Vector2) -> bool:
	return false

## **A way from `from` to the door**, as the points of a route from `from` on, over the ground as it
## stands now; empty where none is found. Asked again of a figure a step refused, so it has to cost
## little: an implementation bounds what one ask may spend.
func way_from(_from: Vector2) -> PackedVector2Array:
	return PackedVector2Array()

## The point in the doorway a figure at the door `at` steps to before it is gone, or `Vector2.INF`
## for a door it is gone at without a step.
func into_the_door(_at: Vector2) -> Vector2:
	return Vector2.INF
