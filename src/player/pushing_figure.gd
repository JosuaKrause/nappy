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
## **Walking, the two are drawn where the picture that shows belongs** (`off_their_ground()`), so that a
## foot going sideways stays where it was put down until it lifts: *"only the 32 images going westward
## [...] actually have her feet properly planted"* (inbox #2515). The engine draws them between two ticks,
## and more than one picture goes by in a tick, so the picture is picked for the moment that is drawn
## (`show_between_ticks()`). Up and down the screen the camera shortens a step and the foot slides a little
## (the same note: *"with vertical movement the planting requirements are less strict"*).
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
## The pictures of the walk and of the run, each evenly spaced over the gait's two steps (`Stride`).
const WALK_PICTURES := 32
const RUN_PICTURES := 8
## The ground one cycle of two steps covers, in px. Walking, it is what each model's own legs cover, as the
## pictures show it from the side, so that the foot on the ground can stay there: 1.96 cycles a second for
## her and 1.90 for him, whose legs are longer, at `Tuning.WALK_SPEED`, whichever way they go. Running, it
## is the 2.2 a second the run is posed for.
const MOTHERS_WALK_CYCLE := 47.022
const FATHERS_WALK_CYCLE := 48.45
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
var _walk: Stride
var _run := Stride.new(RUN_PICTURES, RUN_CYCLE)
## How much quicker they step than the models' own legs ask, going sideways (x) and up and down the screen
## (y), walking.
var _step_rate := Vector2.ONE
## How far into the cycle of two steps the parent is, 0 to 1. The walk and the run begin on the same
## foot, so going from one to the other keeps the step.
var _step := 0.0
## The share of a cycle the last tick took them on by, and the ground a whole one covers the way they went.
var _stepped := 0.0
var _cycle_ahead := Vector2.ZERO
## How far into the cycle the walk is in the frame that is drawn: `_step`, or between the last tick's and it.
var _shown := 0.0
## The ground the stroller has rolled over, in px, wrapped where its wheels start over
## (`RollingWheels.CYCLE`).
var _rolled := 0.0

func _init(father: bool) -> void:
	_parent = "father" if father else "mother"
	_walk = Stride.new(WALK_PICTURES, FATHERS_WALK_CYCLE if father else MOTHERS_WALK_CYCLE)

## Has them step `rate` times as quickly when they walk, sideways (x) and up and down the screen (y), as
## `--step-rate` asks: 1 is the rate their own legs ask, and on a diagonal both count.
func step_at(rate: Vector2) -> void:
	_step_rate = rate

## Puts the parent at the start of a step, and the wheels with them.
func restart() -> void:
	_step = 0.0
	_stepped = 0.0
	_shown = 0.0
	_rolled = 0.0

## Moves the two on by `moved` px as seen in one tick, at `speed` as a share of her walking speed. `of_ground` is how many
## px of ground each px seen is: over 1 where ground up the screen is walked slower than it is seen
## (`GroundRule.travel()`), so that she steps as quickly up the screen as across it.
func cover(moved: Vector2, speed: float, of_ground := 1.0) -> void:
	if _runs(speed):
		_stepped = moved.length() * of_ground / _run.ground()
	else:
		_stepped = maxf((moved * _step_rate).length() * of_ground * _LEAST_OF_THE_GROUND,
				_sideways_steps(moved * _step_rate, of_ground)) / _walk.ground()
	if _stepped > 0.0:
		_cycle_ahead = moved / _stepped
	_step = fposmod(_step + _stepped, 1.0)
	_shown = _step
	_rolled = fposmod(_rolled + moved.length() * of_ground, RollingWheels.CYCLE)

## The least they step on a slant, as a share of what the ground they cover asks.
const _LEAST_OF_THE_GROUND := 0.7

## The ground their steps go by when they are seen to move by `moved`: whichever of the eight ways they are drawn in, what
## keeps the foot from sliding sideways, so that on a slant it slides up or down the screen alone, where the
## player minds it less (inbox #2515). Straight up and down, all the ground they cover.
static func _sideways_steps(moved: Vector2, of_ground: float) -> float:
	var steepness := absf(atan2(moved.y, absf(moved.x)))
	if steepness > PI * 3.0 / 8.0:
		return moved.length() * of_ground
	return absf(moved.x) * (sqrt(2.0) if steepness > PI / 8.0 else 1.0)

## Shows the walk as it is `into_the_tick`, 0 to 1, from the last tick but one to the last, which is where
## the engine draws a body it interpolates.
func show_between_ticks(into_the_tick: float) -> void:
	_shown = fposmod(_step - _stepped * (1.0 - into_the_tick), 1.0)

## Whether a parent at `speed` walks, so that what is drawn of them changes from one drawn frame to the next
## and not only with a tick.
static func walks(speed: float) -> bool:
	return speed > STANDS_UP_TO and not _runs(speed)

static func _runs(speed: float) -> bool:
	return speed >= RUNS_FROM

## The picture of the gait at `speed` that the ground covered has come to.
func frame(speed: float) -> int:
	return _run.picture_at(_step) if _runs(speed) else _walk.picture_at(_shown)

## How far from where they are the parent at `speed` and the stroller are both drawn, in px: walking, to
## the ground the picture shown belongs on, along the way they go and never further than half a picture's
## ground, and otherwise nothing.
func off_their_ground(speed: float) -> Vector2:
	return _cycle_ahead * _walk.to_its_picture(_shown) if walks(speed) else Vector2.ZERO

## The region of the parent facing `sector` at `speed`, a share of her walking speed.
func parent_picture(sector: int, speed: float) -> String:
	var way := GroundShadow.WAYS[sector]
	if speed <= STANDS_UP_TO:
		return "illustrated/%s/stand_%s" % [_parent, way]
	return "illustrated/%s/%s_%s_%d" % [_parent, "run" if _runs(speed) else "walk", way, frame(speed)]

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
