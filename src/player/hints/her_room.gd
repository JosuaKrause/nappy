class_name HerRoom
extends RefCounted
## **Whether she gets along a straight line with the stroller**: her own circle and the pram's in front of it, the two
## that stop her (`Stroller`), clear the whole way of everything solid that stands in the world, a bench or a tree's trunk
## as much as a dumpster or a wall. What an arrow that says "walk this way" is asked before it does (`WayHome`), from where
## she stands to the pixel. It asks the bodies themselves (the world's physics), as her own steps do, so no list of what
## may stand in her way is kept here.
##
## A district door's hut is nothing in her way: it takes her in and lets her out behind.

## How much narrower than she is the line is looked at, in px, so that what only touches her side does not shut it.
const _SLACK := 1.0
## The most bodies looked at on a line.
const _MOST := 16

## Takes nothing and answers the `PhysicsDirectSpaceState2D` of the world she walks; asked within a physics tick.
var _space: Callable
var _shape := CapsuleShape2D.new()

func _init(space: Callable) -> void:
	_space = space

## Whether nothing solid stops her or the pram on her way from `at` for `px` pixels along `step`, a screen step.
func is_clear(at: Vector2, step: Vector2i, px: float) -> bool:
	var along := Vector2(step)
	return _is_swept_clear(at, along, px, Tuning.PLAYER_BODY_RADIUS - _SLACK) \
			and _is_swept_clear(at + along * Tuning.PLAYER_BODY_RADIUS, along, px, Stroller.PRAM_BODY_RADIUS - _SLACK)

## Whether a circle of `radius` meets nothing on its way from `from` for `px` pixels: what it sweeps is a capsule.
func _is_swept_clear(from: Vector2, along: Vector2, px: float, radius: float) -> bool:
	_shape.radius = radius
	_shape.height = px + radius * 2.0
	var asked := PhysicsShapeQueryParameters2D.new()
	asked.shape = _shape
	asked.transform = Transform2D(along.angle() - PI * 0.5, from + along * px * 0.5)
	var space: PhysicsDirectSpaceState2D = _space.call()
	for met in space.intersect_shape(asked, _MOST):
		var body: Node = met["collider"]
		if body is Stroller:
			continue
		var event := body.get_parent() as EventInstance
		if event == null or not event.inspects_her():
			return false
	return true
