class_name FakeLineRoute
extends TutorialRoute
## A stand-in for a tutorial route, handed to what asks how far her way runs on the route (`SeenThings`, `HerWay`): the
## ground of the line laid in rectangles, each with the way it runs and the step count it starts at, so a
## suite lays a route that turns off a street, or into one, in three calls and builds no city. A helper, not a
## suite: the runner loads only `test_*.gd`.

var _laid := {}
var _counted := {}
var _going := {}

func _init() -> void:
	super(null, StreetNetwork.Segment.new(Lattices.game(), Vector2i(0, 0), true),
			[] as Array[StreetNetwork.Segment], [] as Array[Vector2i], Vector2i.ZERO, Rect2i(), null,
			[] as Array[StreetNetwork.Segment], Rect2i())

## Lays `rect` as the line's ground, running `way`, its steps counted from `first` along it when `along` is
## true and all `first` otherwise.
func lay(rect: Rect2i, first: int, way: Vector2i, along: bool) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var tile := Vector2i(x, y)
			_laid[tile] = true
			_going[tile] = way
			_counted[tile] = first + ((x - rect.position.x if way.x != 0 else y - rect.position.y)
					if along else 0)

## Overrides TutorialRoute.line_ground.
func line_ground() -> Dictionary:
	return _laid

## Overrides TutorialRoute.steps_along.
func steps_along(tile: Vector2i) -> int:
	return _counted.get(tile, -1)

## Overrides TutorialRoute.way_on.
func way_on(tile: Vector2i) -> Vector2i:
	return _going.get(tile, Vector2i.ZERO)
