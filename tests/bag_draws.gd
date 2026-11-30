class_name BagDraws
extends RefCounted
## **A `ViewBag` draw taken whole in a test**: the bag's own steps (`begin_draw()`, `next_to_ask()`,
## `take()`, `refuse()`), asked until a marble is taken, in the order a unit's draw asks them
## (`MarbleDraw.Job`, which takes them a piece at a time). `tests/test_marble_draw.gd` holds the two
## to the same marbles, so this is not a second answer to how a unit draws from a bag. A suite that
## holds what the bag draws, or hands a unit's draw a bag to draw from, takes its marbles through this.

## **The marble the bag draws**: `accepts` (the marble, whether the unit takes it) is asked of each
## marble that comes up but the empty one, a refused one is not asked again in the draw, and
## `scale` (the marble, its weight) weighs them; the empty marble where none is left to ask.
static func draw(bag: ViewBag, accepts: Callable, scale: Callable) -> String:
	bag.begin_draw()
	while true:
		var asked: Variant = bag.next_to_ask(scale)
		if asked == null:
			return ViewBag.EMPTY
		var marble: String = asked
		if marble == ViewBag.EMPTY or bool(accepts.call(marble)):
			bag.take(marble)
			return marble
		bag.refuse(marble)
	return ViewBag.EMPTY
