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
## The turn between her heading and a step, in degrees, from which the step lies behind her: a diagonal back.
const _BEHIND_DEGREES := 135.0
## How far short of `_BEHIND_DEGREES` a turn still counts, for the float noise of a heading turned to a diagonal.
const _NOISE_DEGREES := 0.5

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
## or a way back where it lies behind her, her heading turned from it by 135 degrees or more; none for anything else.
## The heading picks the manner and never the direction.
##
## **`standing` is the way an arrow already says**, none where there is none: where it takes this step, its manner
## holds until her heading is past the line by `EightDirection.HYSTERESIS_DEGREES`, the hold her own picture turns
## with, so an arrow does not go back and forth while she walks along the line.
static func going(direction: Vector2i, heading: Vector2, standing := ThoughtWay.none()) -> ThoughtWay:
	var from := _BEHIND_DEGREES
	if standing.direction() == direction:
		from += -EightDirection.HYSTERESIS_DEGREES if standing.manner() == Manner.BACK \
				else EightDirection.HYSTERESIS_DEGREES
	var turned := rad_to_deg(absf(heading.angle_to(Vector2(direction))))
	if heading != Vector2.ZERO and turned >= from - _NOISE_DEGREES:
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
