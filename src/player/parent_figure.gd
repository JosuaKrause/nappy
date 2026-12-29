class_name ParentFigure
extends RefCounted
## The run's parent as rendered from their model, in one way of going about: which picture the ground they have
## covered comes to, and where it is drawn. `PushingFigure` is them with the stroller, `CarryingFigure` with the baby
## in their arms, and each says how many ways it is drawn in (`way_facing()`, `way_after()`, `way_name()`): a way is a
## number that only the figure it came from can read.
##
## **Each way they can face is a picture of its own and none is mirrored**: the mother's
## hair is parted on one side, the father's is swept to one side, and the baby lies in the left arm.
##
## **A picture is the ground covered, never the time**, as it is for the crowd's walkers
## (`WalkerFigure`): a parent who is slowed steps slower, and one who is stopped stands.
##
## **A planted parent is drawn where the picture that shows belongs** (`off_their_ground()`), so that a
## foot going sideways stays where it was put down until it lifts: *"only the 32 images going westward
## [...] actually have her feet properly planted"* (inbox #2515), *"I don't think we need to have any
## sliding at all"* (inbox #2499). Everybody is planted walking, and whoever carries the baby running too
## (`is_planted()`), since each cycle is the ground their own legs cover in it. The engine draws them between two
## ticks, and more than one picture goes by in a tick, so the picture is picked for the moment that is drawn
## (`show_between_ticks()`, `DrawnStep`). Up and down the screen the camera shortens a step and the foot slides a
## little (inbox #2515: *"with vertical movement the planting requirements are less strict"*).
##
## **Whoever is held is drawn where they stand**: against a wall or a passer-by the legs go on and the body does not,
## and a picture put on ground nobody covers would tremble there. So the picture is moved by the ground the body went
## (`cover()`), and never by what the legs stepped.

## The share of her walking speed up to which a parent is drawn standing.
const STANDS_UP_TO := 0.05
## The pictures of the walk, evenly spaced over its two steps (`Stride`).
const WALK_PICTURES := 32
## The ground one cycle of two steps covers walking, in px. It is what each model's own legs cover, as the
## pictures show it from the side, so that the foot on the ground can stay there: 2.64 cycles a second for
## her and 2.56 for him, whose legs are longer, at `Tuning.WALK_SPEED`, whichever way they go.
const MOTHERS_WALK_CYCLE := 47.022
const FATHERS_WALK_CYCLE := 48.45

## The folder of the pictures under `art/illustrated/`.
var _folder := ""
## How far below the ground point the pictures end, in px. The ground is in the middle of every picture across.
var _below_the_ground := 0.0
var _walk: Stride
var _run: Stride
## Whether they are planted at a run as they are at a walk.
var _plants_the_run := false
## How much quicker they step than the models' own legs ask, going sideways (x) and up and down the screen
## (y), walking.
var _step_rate := Vector2.ONE
## The cycles of two steps the parent has walked. The walk and the run begin on the same foot, so going from
## one to the other keeps the step.
var _step := DrawnStep.new()
## How far, as seen, a whole cycle takes the body the way it went in the last tick they stepped in: nothing while it is
## held.
var _cycle_ahead := Vector2.ZERO

## The father when `father` and the mother otherwise, out of `folder`, whose pictures end `below_the_ground` px
## under the ground point, with `run` as their run, planted when `plants_the_run`: its cycle is then the ground
## their legs cover in it.
func _init(father: bool, folder: String, below_the_ground: float, run: Stride, plants_the_run: bool) -> void:
	_folder = folder
	_below_the_ground = below_the_ground
	_run = run
	_plants_the_run = plants_the_run
	_walk = Stride.new(WALK_PICTURES, FATHERS_WALK_CYCLE if father else MOTHERS_WALK_CYCLE)

## Has them step `rate` times as quickly when they walk, sideways (x) and up and down the screen (y), as
## `--step-rate` asks: 1 is the rate their own legs ask, and on a diagonal both count.
func step_at(rate: Vector2) -> void:
	_step_rate = rate

## Puts the parent at the start of a step.
func restart() -> void:
	_step.restart()

## Moves them on by `moved`, the way their legs are seen to go in one tick, at a run when `runs`, while the body went
## `went`: the same in the open, nothing against a wall, and along it where it slides. They step
## by the ground `moved` covers (`travel`, `GroundRule.travel()`), as quickly up the screen as across it, and are drawn off
## their own place by px as seen (`off_their_ground()`), along `went` and by no more than the legs' own ground, since a
## bump can carry the body further than they step. **Whether they run is
## `Stroller`'s answer** (`Stroller.run_excess_ratio()`), here and wherever a method takes `runs`, and never
## worked out here from a speed: so the running pictures show wherever running costs, and a walk, at a
## slant too, always shows the walk's, each on its own ground.
func cover(moved: Vector2, went: Vector2, runs: bool, travel: UnshortenedGround) -> void:
	var paced := moved if runs else moved * _step_rate
	var stepped := travel.length(paced) / (_run if runs else _walk).ground()
	if stepped > 0.0:
		var gone := travel.length(went)
		_cycle_ahead = went * minf(1.0, travel.length(moved) / gone) / stepped if gone > 0.0 else Vector2.ZERO
	_step.take(stepped)

## Shows the step as it is `into_the_tick`, 0 to 1, from the last tick but one to the last, which is where
## the engine draws a body it interpolates.
func show_between_ticks(into_the_tick: float) -> void:
	_step.show_between_ticks(into_the_tick)

## Whether a parent at `speed`, a share of her walking speed, is planted: moving at a walk, or at a run that
## is planted. What is drawn of them then changes from one drawn frame to the next and not only with a tick.
func is_planted(speed: float, runs: bool) -> bool:
	return speed > STANDS_UP_TO and (_plants_the_run or not runs)

## The picture of the run or of the walk that the ground covered has come to: in the frame that is drawn where
## the gait is planted, and otherwise as of the last tick.
func frame(runs: bool) -> int:
	if not runs:
		return _walk.picture_at(_step.shown())
	return _run.picture_at(_step.shown() if _plants_the_run else _step.at_the_tick())

## How far from where they are the parent at `speed` is drawn, and what goes with them, in px: planted, to
## the ground the picture shown belongs on, along the way they go and never further than half a picture's
## ground, and otherwise, or held where they stand, nothing.
func off_their_ground(speed: float, runs: bool) -> Vector2:
	if not is_planted(speed, runs):
		return Vector2.ZERO
	return _cycle_ahead * (_run if runs else _walk).to_its_picture(_step.shown())

## Where the middle of the picture's lower edge stands from where they are, at `speed`, in px.
func foot(speed: float, runs: bool) -> Vector2:
	return off_their_ground(speed, runs) + Vector2(0.0, _below_the_ground)

## The way drawn for a parent put down facing `heading`, with no way drawn before it.
func way_facing(_heading: Vector2) -> int:
	return 0

## The way drawn for a parent who faces `heading` and was drawn the way `current`: held at the boundary between two, so
## that nothing flickers there.
func way_after(current: int, _heading: Vector2) -> int:
	return current

## The name the pictures of a way carry.
func way_name(_way: int) -> String:
	return ""

## The region of the parent facing `sector` at `speed`, a share of her walking speed.
func parent_picture(sector: int, speed: float, runs: bool) -> String:
	var way := way_name(sector)
	if speed <= STANDS_UP_TO:
		return "illustrated/%s/stand_%s" % [_folder, way]
	return "illustrated/%s/%s_%s_%d" % [_folder, "run" if runs else "walk", way, frame(runs)]
