class_name WalkerLook
extends AgentLook
## A walker's picture: one of the city's ordinary people (`WalkerFigure`) in a coat tinted per walker,
## walking by the ground it covers and standing with both feet down when it stops.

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

## The person drawn: the walk they keep and how far into it they are.
var _figure := WalkerFigure.new()
## Whether they are drawn walking or standing, as `picture()` last answered, which every tick asks.
var _walking := false

## Overrides AgentLook.dress.
func dress(roll: int) -> void:
	_figure.take_walk(roll)

## A placement starts the walk afresh, which keeps it deterministic for a given seed, the same
## reason `Stroller.reset_at()` zeroes its own walk for a new day.
##
## Overrides AgentLook.restart.
func restart() -> void:
	_figure.restart()

## Adds the ground this tick covered: `velocity()`, the along-lane speed the crowd already stops to zero
## at a give-way, a queue or a light, and across the lane what the steering did, so that somebody who
## steps aside takes steps for it. Not idempotent, so it runs once per tick rather than from the drawing,
## which a halo ring calls several times a frame.
##
## Overrides AgentLook.advance.
func advance(moving: Vector2, delta: float) -> void:
	_figure.cover(_agent.steering_added_to(moving) * delta)

## A walker walks in more pictures than there are ticks to show them (`WalkerFigure.FRAMES`).
##
## Overrides AgentLook.changes_between_ticks.
func changes_between_ticks(moving: Vector2) -> bool:
	return moving.length() > IDLE_SPEED

## Overrides AgentLook.show_between_ticks.
func show_between_ticks(into_the_tick: float) -> void:
	_figure.show_between_ticks(into_the_tick)

## The frame to draw at `along`, a `velocity()` the caller already holds: the walk's own while it
## moves, and both feet down once it has stopped *(PLAYTEST-65: "when stopping movement the animation
## should always go to the together frame")*.
func frame_at(along: Vector2) -> int:
	return WalkerFigure.STANDING if along.length() <= IDLE_SPEED else _figure.walking_frame()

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
## held through the boundary and the idle speed, the mirror, and the frame of the walk. One
## `velocity()` serves the frame and the sector, since nothing between them moves it, and
## `draw_body()` and `cast_on()` draw what this last answered, the walk brought on to where it is shown
## (`show_between_ticks()`). A placement leaves no cross-lane steering running, so the heading is
## exactly along the new lane axis, a sector centre 45 degrees clear of its neighbours and twice the
## hold's reach, and the ordinary update replaces the sector drawn before with no reset.
##
## Overrides AgentLook.picture.
func picture(moving: Vector2) -> Vector3i:
	var third := frame_at(moving)
	_walking = third != WalkerFigure.STANDING
	view = EightDirection.update(view, heading_at(moving), IDLE_SPEED)
	return Vector3i(view, 1 if flipped() else 0, third)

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
	return _figure.walking_frame() if _walking else WalkerFigure.STANDING
