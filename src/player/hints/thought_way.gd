class_name ThoughtWay
extends RefCounted
## **The way a thought of hers names, and how she goes it**: one of the four screen steps and a manner,
## which is which arrow says it. A value: it is read from a watcher when its cloud goes up (and again only
## when that watcher asks again under its own cloud), and the arrow in the cloud follows from it (`HintSigns.of()`), so no second place works out what the arrow is.
##
## **A way she walks on** (`walk()`) is the slim arrow; **a way back** (`back()`) the U-turn arrow
## (**cues**: "the U-turn blue arrow says *go back that way*"). **An arrow is true or it is not there**
## (inbox #1830 in jolly-llama): `walk()` and `back()` answer `none()` for a direction that is not one of
## the four screen steps, so a way never holds a direction that points nowhere or between two axes.
## A thought that names no way holds `none()`.

## How she goes the way: not at all (the thought names none), on along it, or back.
enum Manner { NONE, WALK, BACK }

## The four screen steps a way can be.
const _STEPS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

var _manner := Manner.NONE
var _direction := Vector2i.ZERO

## Made through `none()`, `walk()` and `back()`, which keep a way true.
func _init(manner := Manner.NONE, direction := Vector2i.ZERO) -> void:
	_manner = manner
	_direction = direction

## The way a thought that names none holds.
static func none() -> ThoughtWay:
	return ThoughtWay.new()

## A way she walks on, `direction` one of the four screen steps; none for anything else.
static func walk(direction: Vector2i) -> ThoughtWay:
	if not _STEPS.has(direction):
		return none()
	return ThoughtWay.new(Manner.WALK, direction)

## A way back, `direction` one of the four screen steps; none for anything else.
static func back(direction: Vector2i) -> ThoughtWay:
	if not _STEPS.has(direction):
		return none()
	return ThoughtWay.new(Manner.BACK, direction)

## The way `direction`, one of the four screen steps, for her heading `heading` (a unit vector): one she walks on,
## or a way back where it lies behind her, her heading turned from it by 135 degrees or more
## (`FarSidewalk.is_headed_from_the_far_side()`'s rule); none for anything else. The heading picks the manner and
## never the direction.
static func going(direction: Vector2i, heading: Vector2) -> ThoughtWay:
	var step := Vector2(direction)
	var against := -heading.dot(step)
	if against > 0.0 and against >= absf(heading.cross(step)) - FarSidewalk.ACROSS_SLACK:
		return back(direction)
	return walk(direction)

## Whether the thought names no way.
func is_none() -> bool:
	return _manner == Manner.NONE

## How she goes the way.
func manner() -> Manner:
	return _manner

## The screen step the way takes; zero for none.
func direction() -> Vector2i:
	return _direction
