class_name ParentFigure
extends RefCounted
## The run's parent as rendered from their model, in one way of going about: which picture the ground they have
## covered comes to, and where it is drawn. `PushingFigure` is them with the stroller, `CarryingFigure` with the baby
## in their arms.
##
## **Each of the eight ways they can face is a picture of its own and none is mirrored**: the mother's
## hair is parted on one side, the father's is swept to one side, and the baby lies in the left arm.
##
## **A picture is the ground covered, never the time**, as it is for the crowd's walkers
## (`WalkerFigure`): a parent who is slowed steps slower, and one who is stopped stands.
##
## **Walking, they are drawn where the picture that shows belongs** (`off_their_ground()`), so that a
## foot going sideways stays where it was put down until it lifts: *"only the 32 images going westward
## [...] actually have her feet properly planted"* (inbox #2515). The engine draws them between two ticks,
## and more than one picture goes by in a tick, so the picture is picked for the moment that is drawn
## (`show_between_ticks()`, `DrawnStep`). Up and down the screen the camera shortens a step and the foot slides a little
## (the same note: *"with vertical movement the planting requirements are less strict"*).

## The share of her walking speed up to which a parent is drawn standing.
const STANDS_UP_TO := 0.05
## The pictures of the walk, evenly spaced over its two steps (`Stride`).
const WALK_PICTURES := 32
## The ground one cycle of two steps covers walking, in px. It is what each model's own legs cover, as the
## pictures show it from the side, so that the foot on the ground can stay there: 1.96 cycles a second for
## her and 1.90 for him, whose legs are longer, at `Tuning.WALK_SPEED`, whichever way they go.
const MOTHERS_WALK_CYCLE := 47.022
const FATHERS_WALK_CYCLE := 48.45

## The folder of the pictures under `art/illustrated/`.
var _folder := ""
## How far below the ground point the pictures end, in px. The ground is in the middle of every picture across.
var _below_the_ground := 0.0
var _walk: Stride
var _run: Stride
## How much quicker they step than the models' own legs ask, going sideways (x) and up and down the screen
## (y), walking.
var _step_rate := Vector2.ONE
## The cycles of two steps the parent has walked. The walk and the run begin on the same foot, so going from
## one to the other keeps the step.
var _step := DrawnStep.new()
## How far, as seen, a whole cycle takes them the way they went in the last tick that took them anywhere.
var _cycle_ahead := Vector2.ZERO

## The father when `father` and the mother otherwise, out of `folder`, whose pictures end `below_the_ground` px
## under the ground point, with `run` as their run.
func _init(father: bool, folder: String, below_the_ground: float, run: Stride) -> void:
	_folder = folder
	_below_the_ground = below_the_ground
	_run = run
	_walk = Stride.new(WALK_PICTURES, FATHERS_WALK_CYCLE if father else MOTHERS_WALK_CYCLE)

## Has them step `rate` times as quickly when they walk, sideways (x) and up and down the screen (y), as
## `--step-rate` asks: 1 is the rate their own legs ask, and on a diagonal both count.
func step_at(rate: Vector2) -> void:
	_step_rate = rate

## Puts the parent at the start of a step.
func restart() -> void:
	_step.restart()

## Moves them on by `moved`, the way they are seen to go in one tick, at a run when `runs`. They step
## by the ground that covers (`travel`, `GroundRule.travel()`), as quickly up the screen as across it, and are drawn off
## their own place by px as seen (`off_their_ground()`). **Whether they run is
## `Stroller`'s answer** (`Stroller.run_excess_ratio()`), here and wherever a method takes `runs`, and never
## worked out here from a speed: so the running pictures show wherever running costs, and a walk, at a
## slant too, always shows the walk's, each on its own ground.
func cover(moved: Vector2, runs: bool, travel: UnshortenedGround) -> void:
	var paced := moved if runs else moved * _step_rate
	var stepped := travel.length(paced) / (_run if runs else _walk).ground()
	if stepped > 0.0:
		_cycle_ahead = moved / stepped
	_step.take(stepped)

## Shows the walk as it is `into_the_tick`, 0 to 1, from the last tick but one to the last, which is where
## the engine draws a body it interpolates.
func show_between_ticks(into_the_tick: float) -> void:
	_step.show_between_ticks(into_the_tick)

## Whether a parent at `speed`, a share of her walking speed, walks, so that what is drawn of them changes
## from one drawn frame to the next and not only with a tick.
static func walks(speed: float, runs: bool) -> bool:
	return speed > STANDS_UP_TO and not runs

## The picture of the run or of the walk that the ground covered has come to.
func frame(runs: bool) -> int:
	return _run.picture_at(_step.at_the_tick()) if runs else _walk.picture_at(_step.shown())

## How far from where they are the parent at `speed` is drawn, and what goes with them, in px: walking, to
## the ground the picture shown belongs on, along the way they go and never further than half a picture's
## ground, and otherwise nothing.
func off_their_ground(speed: float, runs: bool) -> Vector2:
	return _cycle_ahead * _walk.to_its_picture(_step.shown()) if walks(speed, runs) else Vector2.ZERO

## Where the middle of the picture's lower edge stands from where they are, at `speed`, in px.
func foot(speed: float, runs: bool) -> Vector2:
	return off_their_ground(speed, runs) + Vector2(0.0, _below_the_ground)

## The region of the parent facing `sector` at `speed`, a share of her walking speed.
func parent_picture(sector: int, speed: float, runs: bool) -> String:
	var way := GroundShadow.WAYS[sector]
	if speed <= STANDS_UP_TO:
		return "illustrated/%s/stand_%s" % [_folder, way]
	return "illustrated/%s/%s_%s_%d" % [_folder, "run" if runs else "walk", way, frame(runs)]
