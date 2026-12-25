class_name WalkerLook
extends AgentLook
## A walker's picture: one of the city's ordinary people (`WalkerFigure`) in a coat tinted per walker,
## walking by the ground it covers and standing with both feet down when it covers none, with a small
## motion of its own (`StandingMotion`).

## How far a walker's picture is counted as reaching, in px: this far either side of where it stands
## and this far north of it. The body and the head, one answer whatever the stride is doing: a
## striding shoe or a swinging hand reaches up to 4px wider, and a shoe up to 7px south.
const HALF_WIDTH := 9.0
const HEIGHT := 38.0

## Below this speed a walker's heading is too close to zero to mean a facing, so it holds whatever
## it was last drawn as rather than chattering on the residual few px/s `WalkerStrategy._yield_factor()`
## and float noise leave in it. Well under `Tuning.PEDESTRIAN_SPEED`'s floor (46px/s), so only an
## actually-stopped walker (a give-way, a queue, a halt) reads as idle.
const IDLE_SPEED := 5.0

## The ground of one tick up to which a walker has taken no step, in px: a tenth of what the slowest of them
## walks in it.
const NO_STEP := 0.15

## For how many ticks somebody on their way who gets no further (a figure or a barrier holds their step back)
## stays in the middle of the step they were in, before they put both feet down: a fifth of a second. **This is
## what keeps somebody held and let go in turn from flickering** between the walking and the standing pictures:
## held for less than that they walk on slowly, and between one standing and the next lies at least that long.
const WAITS_IN_MID_STEP := 6

## The person drawn: the walk they keep and how far into it they are.
var _figure := WalkerFigure.new()
## What they do while they stand.
var _motion := StandingMotion.new()
## Whether they are drawn walking or standing, as `_face()` last worked out, or as a step nobody saw says.
var _walking := false
## For how many ticks no step has been taken.
var _held_for := 0
## The heading the sector drawn was last worked out for.
var _heading := Vector2.INF
## The ground of the last step taken off the screen that the sector has not been turned by yet, zero for none.
var _unseen_step := Vector2.ZERO

## Overrides AgentLook.dress.
func dress(roll: int) -> void:
	_figure.take_walk(roll)
	_motion.take_seed(roll)

## A placement starts the walk afresh, which keeps it deterministic for a given seed, the same
## reason `Stroller.reset_at()` zeroes its own walk for a new day.
##
## Overrides AgentLook.restart.
func restart() -> void:
	_figure.restart()
	_motion.begin()
	_held_for = 0
	_unseen_step = Vector2.ZERO

## Takes the steps for `covered`, **the ground this tick truly took the walker over** and never the ground it
## asked for: a figure or a barrier may hold a step back, and legs that went on for it would run on the spot.
## **Their legs do what the way they face makes of it**: stepping aside they step for that ground too, pushed
## back by a figure they step backward, and pushed square to the way they face they are moved with no step.
## Her own bump is no step either: it puts them beside her before the tick's step, and the sidestep they
## take from there is one. Not idempotent, so it runs once per tick rather than from the drawing, which a halo
## ring calls several times a frame.
##
## Overrides AgentLook.advance.
func advance(covered: Vector2) -> void:
	var ground := covered.dot(EightDirection.way(view))
	_figure.cover(ground)
	_held_for = 0 if absf(ground) > NO_STEP else _held_for + 1
	if not _walking:
		_motion.run_on(1.0 / Engine.physics_ticks_per_second)

## **Nobody sees their legs, so no stride is taken**: what is kept is whether they step, and the way of
## their last step, which is the way they face once they stop (`_face()`). Working the facing out on
## every tick off the screen is most of what drawing the crowd would cost there. Their stride and what
## they do while they stand (`StandingMotion`) pause here and go on from where they were last seen.
##
## Overrides AgentLook.advance_unseen.
func advance_unseen(covered: Vector2) -> void:
	if covered.length_squared() <= NO_STEP * NO_STEP:
		_held_for += 1
		return
	_held_for = 0
	_walking = true
	_unseen_step = covered

## A walker walks in more pictures than there are ticks to show them (`WalkerFigure.FRAMES`).
##
## Overrides AgentLook.changes_between_ticks.
func changes_between_ticks() -> bool:
	return _walking

## Overrides AgentLook.show_between_ticks.
func show_between_ticks(into_the_tick: float) -> void:
	_figure.show_between_ticks(into_the_tick)

## Whether somebody headed `heading` (`heading_at()`) stands: both feet down once they have stopped
## *(PLAYTEST-65: "when stopping movement the animation should always go to the together frame")*, at once
## when they stop of themselves and after `WAITS_IN_MID_STEP` when they are held.
func _stands_at(heading: Vector2) -> bool:
	return heading.length() <= IDLE_SPEED or _held_for > WAITS_IN_MID_STEP

## The walker's heading this frame, for `along`, a `velocity()` the caller already holds: its
## along-lane velocity plus whatever its steering is doing across the lane right now, which swings a
## walker rounding a corner, or nudged aside by `step_aside()`, onto a diagonal view a moment before
## its lane assignment turns. The cross term is the steering target (`_lane_centre + _detour`) minus
## where the walker is, signed and capped at `LaneMover.STEER_SPEED`, the rate the mover steers at
## while it has not arrived. Zero once it has arrived with no detour running, which a stopped walker
## always has, since `WalkerStrategy._yield_factor()` zeroes the along term then.
func heading_at(along: Vector2) -> Vector2:
	return _agent.steering_added_to(along)

## What the walker draws at `moving`, its `velocity()`: the sector, advanced from the heading and
## held through the boundary and the idle speed, the mirror, and the frame of the walk or of the motion
## they stand with, which begins anew with every stop. One
## `velocity()` serves the frame and the sector, since nothing between them moves it, and
## `draw_body()` and `cast_on()` draw what this last answered, the walk brought on to where it is shown
## (`show_between_ticks()`). A placement leaves no cross-lane steering running, so the heading is
## exactly along the new lane axis, a sector centre 45 degrees clear of its neighbours and twice the
## hold's reach, and the ordinary update replaces the sector drawn before with no reset.
##
## Overrides AgentLook.picture.
func picture(moving: Vector2) -> Vector3i:
	_face(moving)
	return Vector3i(view, 1 if flipped() else 0, _frame())

## **Only somebody who stands is worked out off the screen**: one who stands may be turned to the road they
## are about to cross, which no step says. Whoever steps is faced by their step when they are next asked.
##
## Overrides AgentLook.goes_unseen.
func goes_unseen() -> void:
	if _held_for > 0:
		_face(_agent.velocity())

## Turns the sector and says whether they walk, at `moving`, their `velocity()`, after the last step
## nobody saw.
func _face(moving: Vector2) -> void:
	if _unseen_step != Vector2.ZERO:
		view = EightDirection.update(view, _unseen_step * Engine.physics_ticks_per_second, IDLE_SPEED)
		_unseen_step = Vector2.ZERO
		_heading = Vector2.INF
	var heading := heading_at(moving)
	if heading != _heading:
		# The same heading asked for again leaves the sector where it is, so it is asked once.
		_heading = heading
		view = EightDirection.update(view, heading, IDLE_SPEED)
	var stands := _stands_at(heading)
	if stands and _walking:
		_motion.begin()
	_walking = not stands

## A walker's picture rises north of its position: it overhangs a north edge by its full height and a
## south edge by a striding shoe at most, and half its width either side. The larger of the two is kept
## for both edges of the axis, so one number clears whichever edge a placement is beside.
##
## Overrides AgentLook.entry_clearance.
func entry_clearance(vertical: bool) -> float:
	return HEIGHT if vertical else HALF_WIDTH

## Overrides AgentLook.palette.
func palette() -> Array:
	return Palette.COATS

## Overrides AgentLook.draw_body.
func draw_body(canvas: CanvasItem) -> void:
	_figure.draw_on(canvas, _agent.picture_region, view, _frame(), _agent.clothing_colour())

## Overrides AgentLook.cast_on.
func cast_on(shadow: GroundShadow) -> void:
	_figure.cast_on(shadow, view, _frame())

func _frame() -> int:
	if _walking:
		return _figure.walking_frame()
	return WalkerFigure.standing_frame(_motion.weight(), _motion.breathes_out(), _motion.look())
