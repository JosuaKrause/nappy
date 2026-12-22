class_name DrawnStep
extends RefCounted
## How far somebody drawn from a model has walked, at their last tick and in the frame that is drawn: what
## picks the picture of their step.
##
## **The engine draws a body it interpolates between its last two ticks**, and in a walk of many pictures
## more than one goes by in a tick. So the picture is picked for the moment that is drawn, or the foot in it
## would run ahead of the ground the body is drawn on. Whoever moves the figure says what each tick covered
## (`take()`), and whoever draws it says how far into the tick the frame is (`show_between_ticks()`, with
## `into_the_tick()`).
##
## It counts in whatever its owner's gait does: px of ground, or shares of a cycle where one figure goes from
## one gait to another in mid-step (`PushingFigure`). `Stride` answers the picture for either.

## What was covered up to the last tick, what the last tick covered of it, and what is covered in the frame
## that is drawn.
var _covered := 0.0
var _last_tick := 0.0
var _shown := 0.0

## Puts them at the start of a step.
func restart() -> void:
	_covered = 0.0
	_last_tick = 0.0
	_shown = 0.0

## Takes them on by `covered` in one tick; under nothing, back by it.
func take(covered: float) -> void:
	_last_tick = covered
	_covered += covered
	_shown = _covered

## Shows the step as it is `into`, 0 to 1, from the last tick but one to the last.
func show_between_ticks(into: float) -> void:
	_shown = between_ticks(_covered, _last_tick, into)

## What they have covered as of their last tick, for a gait that changes with a tick alone.
func at_the_tick() -> float:
	return _covered

## What they have covered in the frame that is drawn.
func shown() -> float:
	return _shown

## What is covered `into`, 0 to 1, from the last tick but one to the last, of `covered` in all, `last_tick` of
## it in the last tick: for whoever draws a body that counts its own ground (`EventInstance`).
static func between_ticks(covered: float, last_tick: float, into: float) -> float:
	return covered - last_tick * (1.0 - into)

## How far into the way from its last tick but one to its last the engine draws `body` in this frame, 0 to 1:
## all of it where the body is not interpolated.
static func into_the_tick(body: Node) -> float:
	return Engine.get_physics_interpolation_fraction() if body.is_physics_interpolated_and_enabled() else 1.0
