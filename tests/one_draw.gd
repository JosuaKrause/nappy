class_name OneDraw
extends RefCounted
## **One draw from a `ViewBag` as a unit's draw makes it**, for the suites that need a marble and
## nothing about the unit: marbles come up until one is accepted and taken, or the empty event ends
## the draw. Plain state and one function; the unit's own draw is `MarbleDrawJob`.

## The marble drawn from `bag` among those `accepts` (the marble, a bool) says yes to, each weighed by
## `scale` (the marble, a weight).
static func from(bag: ViewBag, accepts: Callable, scale: Callable) -> String:
	while true:
		var marble := bag.come_up(scale)
		if marble == ViewBag.EMPTY:
			return marble
		if accepts.call(marble):
			bag.take()
			return marble
		bag.refuse()
	return ViewBag.EMPTY
