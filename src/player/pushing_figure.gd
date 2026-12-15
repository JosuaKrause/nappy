class_name PushingFigure
extends RefCounted
## The run's parent pushing the stroller, as rendered from their models: which picture of the parent
## and which of the stroller the ground they have covered comes to, where the stroller stands before
## the parent, and which of the two is nearer the viewer.
##
## **Each of the eight ways they can face is a picture of its own and none is mirrored**: the mother's
## hair is parted on one side and the father's is swept to one side.
##
## **A picture is the ground covered, never the time**, as it is for the crowd's walkers
## (`WalkerFigure`): a parent who is slowed steps slower, and one who is stopped stands.
##
## The stroller in these pictures is one solid thing that turns with the parent, both hands where its
## bar is in every one of them: going south the bar is left out and they rest on the hood. The hands
## and the bar meet only where the two pictures show the same way and the stroller stands at that way's
## own place, so the way they are drawn, and never the angle the parent is turning through, is what
## every answer here is asked by.

## The share of her walking speed up to which a parent is drawn standing.
const STANDS_UP_TO := 0.05
## The share of her walking speed from which a parent is drawn running: just over a walk, so that the
## running pictures show wherever running costs (`Stroller.run_excess_ratio()`) and a walk never does.
const RUNS_FROM := 1.1
## The pictures of one gait, evenly spaced over its two steps.
const FRAMES := 8
## The ground one cycle of two steps covers, in px: walking 1.7 cycles a second, the player's pick of
## three ("1.7 (b) looks good", inbox #2214 in woolly-lemur), and running the 2.2 the run is posed for.
const WALK_CYCLE := Tuning.WALK_SPEED / 1.7
const RUN_CYCLE := Tuning.RUN_SPEED / 2.2

## How far below the ground point each figure's pictures end, in px. The ground is in the middle of
## every picture across.
const PARENT_BELOW_THE_GROUND := 6.0
const STROLLER_BELOW_THE_GROUND := 7.0

## Where the ground under the middle of the stroller is from the parent's, in px, for each of
## `EightDirection`'s sectors, as rendered: 27px ahead as the camera of the pictures sees it, and 2px
## up the screen. The camera looks down a little, so wheels on the parent's own line would end under
## the shoes; 2px up, the near ones and the shoes end on one height from the side, as the player asked
## (PLAYTEST-65).
const STROLLER_PLACES: Array[Vector2] = [
	Vector2(27.0, -2.0), Vector2(19.0, 6.0), Vector2(0.0, 10.0), Vector2(-19.0, 6.0),
	Vector2(-27.0, -2.0), Vector2(-19.0, -10.0), Vector2(0.0, -13.0), Vector2(19.0, -10.0),
]

## The folder of the parent's pictures, "mother" or "father".
var _parent := ""
## How far into the cycle of two steps the parent is, 0 to 1. The walk and the run begin on the same
## foot, so going from one to the other keeps the step.
var _step := 0.0
## The ground the stroller has rolled over, in px, wrapped where its wheels start over
## (`RollingWheels.CYCLE`).
var _rolled := 0.0

func _init(father: bool) -> void:
	_parent = "father" if father else "mother"

## Puts the parent at the start of a step, and the wheels with them.
func restart() -> void:
	_step = 0.0
	_rolled = 0.0

## Moves the two on by `ground` px, at `speed` as a share of her walking speed.
func cover(ground: float, speed: float) -> void:
	_step = fposmod(_step + ground / (RUN_CYCLE if speed >= RUNS_FROM else WALK_CYCLE), 1.0)
	_rolled = fposmod(_rolled + ground, RollingWheels.CYCLE)

## The picture of the gait the ground covered has come to, 0 to `FRAMES - 1`, each shown from half a
## picture before its own place in the cycle to half a picture after it.
func frame() -> int:
	return int(_step * FRAMES + 0.5) % FRAMES

## The region of the parent facing `sector` at `speed`, a share of her walking speed.
func parent_picture(sector: int, speed: float) -> String:
	var way := GroundShadow.WAYS[sector]
	if speed <= STANDS_UP_TO:
		return "illustrated/%s/stand_%s" % [_parent, way]
	return "illustrated/%s/%s_%s_%d" % [_parent, "run" if speed >= RUNS_FROM else "walk", way, frame()]

## The region of the stroller facing `sector`, its wheels rolled on by the ground covered as the
## crowd's cars' are (`RollingWheels`): by a third of the way from one spoke to the next in
## `RollingWheels.STEP` px, and not by the road they truly cover, which at a run would take them on by
## more than half a spoke in a tick and read as flicker or as rolling backward. The stroller is drawn
## once a tick and a run covers less than one step in it, so no picture is skipped.
func stroller_picture(sector: int) -> String:
	return RollingWheels.picture(stroller_region(sector), sector, _rolled)

## The region of the stroller facing `sector` with its wheels as they start.
static func stroller_region(sector: int) -> String:
	return "illustrated/stroller/%s" % GroundShadow.WAYS[sector]

## Where the stroller stands before a parent drawn facing `sector`.
static func stroller_place(sector: int) -> Vector2:
	return STROLLER_PLACES[sector]

## Whether the stroller is the farther of the two from the viewer, and so drawn first: going up the
## screen, where it stands higher on it than from the side. Every other way it is drawn over the
## parent, and its pictures leave a gap where each hand is before it.
static func is_stroller_farther(sector: int) -> bool:
	return STROLLER_PLACES[sector].y < STROLLER_PLACES[0].y
