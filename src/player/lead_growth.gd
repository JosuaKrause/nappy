class_name LeadGrowth
extends RefCounted
## **The part of her camera's lead that grows the longer she keeps going one way** (*inbox #2728 in
## silver-bunny, the player: "in general we can let the camera smoothly move so she can see more ahead of
## her"*). It is told the way she walks on each tick and says how much further to lead her.
##
## What it keeps is one vector: its direction is the way she has been going, its length how long she
## has gone that way, from none to the whole at `WHOLE_AFTER`. The lead it gives is nothing up to
## `BEGINS_AFTER`, then grows along a curve flat at both ends, so it starts and ends without a kink.
##
## A turn or a stop changes nothing for `HOLD_SECONDS`, so a step round somebody or a tap leaves the
## picture still. After that, what does not lie the way she goes drains away while what does builds,
## which carries the lead from the old way over to the new one; standing, all of it drains.

## Seconds of going one way after which the lead first moves, and after which it is whole: 46 and 276 px of her
## walk (0.37 and 2.2 s). Worked from her walk as the rest of the lead's eases are, so that the picture reaches
## as far ahead of her after the same ground whatever her pace, and what comes at her is in it no later.
const BEGINS_AFTER := 46.0 / Tuning.WALK_SPEED
const WHOLE_AFTER := 276.0 / Tuning.WALK_SPEED
## Seconds in which a way she no longer goes drains from whole to none: 138 px of her walk (1.1 s), so that a
## turn too swings the picture over in the same ground.
const LETS_GO_IN := 138.0 / Tuning.WALK_SPEED
## Seconds she may go another way, or stand, before anything drains. A time and no ground of hers: how long a tap
## or a short stop of the player's lasts.
const HOLD_SECONDS := 0.4
## How far off the way she has been going still counts as going it, in radians: a joystick's jitter.
const SAME_WAY := PI / 18.0

## The most it adds, in px: across the screen, down it and up it.
var _across: float
var _down: float
var _up: float
## The way she has been going, as long as she has gone it: 0 to 1 of `WHOLE_AFTER`.
var _going := Vector2.ZERO
## Seconds since she last went that way.
var _off_for := 0.0

func _init(across := 0.0, down := 0.0, up := 0.0) -> void:
	_across = across
	_down = down
	_up = up

## One tick of `delta` seconds in which she walks `way` (a unit vector on the screen), or stands
## (`Vector2.ZERO`).
func step(way: Vector2, delta: float) -> void:
	var goes_on := way != Vector2.ZERO \
			and (_going == Vector2.ZERO or absf(_going.angle_to(way)) <= SAME_WAY)
	_off_for = 0.0 if goes_on else _off_for + delta
	if not goes_on and _off_for < HOLD_SECONDS:
		return
	var drain := delta / LETS_GO_IN
	var along := _going.dot(way)
	var aside := (_going - way * along).move_toward(Vector2.ZERO, drain)
	if way != Vector2.ZERO:
		along = move_toward(along, 0.0, drain) if along < 0.0 \
				else minf(along + delta / WHOLE_AFTER, 1.0)
	_going = (way * along + aside).limit_length(1.0)

## The lead it adds now, in px on the screen.
func offset() -> Vector2:
	var share := smoothstep(BEGINS_AFTER / WHOLE_AFTER, 1.0, _going.length())
	if share <= 0.0:
		return Vector2.ZERO
	return _whole(_going.normalized(), _across, _down, _up) * share

## The furthest it leads her going `way` (unit), at the longest reach a run may ask for: what everything that
## asks where her view can come to adds to the rest of the lead (`Stroller.longest_lead_for()`).
static func furthest_for(way: Vector2) -> Vector2:
	return _whole(way, Tuning.CAMERA_LEAD_GROWS_ACROSS_MOST, Tuning.CAMERA_LEAD_GROWS_DOWN,
			Tuning.CAMERA_LEAD_GROWS_UP)

static func _whole(way: Vector2, across: float, down: float, up: float) -> Vector2:
	return Vector2(way.x * across, way.y * (down if way.y > 0.0 else up))

## Forgets the way she was going, for a camera put down on her anew.
func reset() -> void:
	_going = Vector2.ZERO
	_off_for = 0.0
