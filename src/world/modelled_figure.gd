class_name ModelledFigure
extends RefCounted
## Somebody who is drawn from a model, in every pose he has: the pictures of him, the long shadow of
## each, and which of them the ground he has covered has come to. Whoever moves him decides the pose
## and says which way he faces and how far he has gone; this says which picture that is and where it
## stands.
##
## **One figure is one set of data** (`policeman()`, `robber()`, `guard()`): the word his files carry, where the ground
## is on his pictures and on his shadows, the ground one cycle of each gait covers, and the poses he is the
## same from both sides in. Nothing here asks who he is. A pose is one a figure has pictures of: whoever
## chooses it (`PursuerLook`, `FigureLook`) asks no figure for one that he has not.
##
## **A pose he is the same from both sides in is drawn mirrored going west** (`is_mirrored()`), so the three
## western ways have no picture of their own. In a pose that shows something he has on one side of him, each
## of the eight ways is a picture of its own. **His shadow is never mirrored**: it would fall toward the light
## (`GroundShadow`), so every way has its own.
##
## **A gait's picture is the ground covered, never the time**, as it is for the crowd's walkers
## (`WalkerFigure`): a man who is slowed steps slower, and one who is stopped does not step.

## What he is doing. From `WALKING` on, each is a gait.
enum Pose {
	## Standing, with nothing to do: the policeman's and the guard's arms are down, the robber's hands are in
	## his coat.
	STANDING,
	## Standing and warning her, before he goes for her: the policeman's palm is raised and so is the guard's,
	## the robber holds both hands out low.
	ALERT,
	## At her, reaching for her.
	LUNGING,
	## Walking somewhere.
	WALKING,
	## Running after somebody.
	RUNNING,
	## Walking with one hand on somebody beside him.
	HOLDING,
	## Coming at her slowly, both hands out.
	CREEPING,
	## Running away with what he took under his left arm, looking back.
	FLEEING,
	## Leaving at an easy run, with nobody to catch.
	JOGGING,
}

## The word each pose carries in the name of its pictures.
const WORDS: Dictionary[Pose, String] = {
	Pose.STANDING: "stand",
	Pose.ALERT: "alert",
	Pose.LUNGING: "lunge",
	Pose.WALKING: "walk",
	Pose.RUNNING: "sprint",
	Pose.HOLDING: "hold",
	Pose.CREEPING: "creep",
	Pose.FLEEING: "flee",
	Pose.JOGGING: "jog",
}
## The pictures each gait of the three men below is rendered in, and how many of them are one of its two
## steps. A figure rendered in more hands each of its gaits its own number (`Stride`).
const STEP_FRAMES := 4
const FRAMES := 2 * STEP_FRAMES

## The word every file of his carries.
var _name := ""
## How far below the ground he stands on his pictures end, in px: a foot that lands toward the viewer is
## lower on the screen than he is. The ground is in the middle of the picture across.
var _below_the_ground := 0.0
## Where on the canvas of his shadows the ground he stands on is, in px.
var _ground_on_the_shadow := Vector2.ZERO
## The pictures of each pose that is a gait, and the ground one cycle of its two steps covers.
var _strides: Dictionary[Pose, Stride] = {}
## The poses he is the same from both sides in.
var _same_from_both_sides: Array[Pose] = []

func _init(word: String, below_the_ground: float, ground_on_the_shadow: Vector2,
		strides: Dictionary[Pose, Stride], same_from_both_sides: Array[Pose] = []) -> void:
	_name = word
	_below_the_ground = below_the_ground
	_ground_on_the_shadow = ground_on_the_shadow
	_strides = strides
	_same_from_both_sides = same_from_both_sides

## **The policeman on foot** (`art/illustrated/policeman/`). His pictures are 44x50 with the ground at
## (22, 43) and his shadows 49x32 with it at (35, 6), which the render writes beside them
## (`pictures.json` in `docs/evidence/quiet-puffin-policeman-in-game-2026-12-14/`).
##
## His run takes the ground its foot keeps its spot over, 3 steps a second at the 130px/s of a chase. His
## walk takes the crowd's own (`WalkerFigure.CYCLE`), 3 steps a second at an officer's 80px/s, which is more
## than his legs reach, so a foot slides a little, most going north and south.
static func policeman() -> ModelledFigure:
	return ModelledFigure.new("policeman", 7.0, Vector2(35.0, 6.0), {
		Pose.WALKING: Stride.new(FRAMES, 54.0),
		Pose.RUNNING: Stride.new(FRAMES, 86.7),
		Pose.HOLDING: Stride.new(FRAMES, 54.0),
	})

## **The robber** (`art/illustrated/robber/`). His pictures are 46x50 with the ground at (23, 43) and his
## shadows 49x32 with it at (35, 6), which the render writes beside them (`pictures.json` in
## `docs/evidence/quiet-puffin-robber-in-game-2026-12-15/`).
##
## His runs and his slow walk at her take the ground their foot keeps its spot over, and the walk he leaves
## at the crowd's (`WalkerFigure.CYCLE`), as the policeman's does. Nothing about him is on one side but the
## bag he runs away with; he reaches with the near hand, so his reach changes arms with the mirror.
static func robber() -> ModelledFigure:
	return ModelledFigure.new("robber", 7.0, Vector2(35.0, 6.0), {
		Pose.WALKING: Stride.new(FRAMES, 54.0),
		Pose.RUNNING: Stride.new(FRAMES, 86.7),
		Pose.CREEPING: Stride.new(FRAMES, 38.0),
		Pose.FLEEING: Stride.new(FRAMES, 86.7),
	}, [Pose.STANDING, Pose.ALERT, Pose.LUNGING, Pose.WALKING, Pose.RUNNING, Pose.CREEPING])

## **The guard** of the checkpoints and the roadblocks (`art/illustrated/guard/`). His pictures are 44x50 with
## the ground at (22, 43) and his shadows 51x31 with it at (37, 6), which the render writes beside them
## (`pictures.json` in `docs/evidence/quiet-puffin-guard-in-game-2026-12-15/`).
##
## His two runs take the ground their foot keeps its spot over, the jog the longer of the two, and his walk
## and the walk he leads somebody away at the crowd's (`WalkerFigure.CYCLE`), as the policeman's do. Nothing
## about him is on one side: he carries nothing, and he raises, reaches and holds with the hand that is seen.
static func guard() -> ModelledFigure:
	return ModelledFigure.new("guard", 7.0, Vector2(37.0, 6.0), {
		Pose.WALKING: Stride.new(FRAMES, 54.0),
		Pose.RUNNING: Stride.new(FRAMES, 86.7),
		Pose.HOLDING: Stride.new(FRAMES, 54.0),
		Pose.JOGGING: Stride.new(FRAMES, 121.3),
	}, [Pose.STANDING, Pose.ALERT, Pose.LUNGING, Pose.WALKING, Pose.RUNNING, Pose.HOLDING, Pose.JOGGING])

## The picture of him in `pose` facing `sector` (`EightDirection`'s) after `ground` px, to be drawn mirrored
## where `is_mirrored()` says so.
##
## **A mirrored gait is half a cycle on**: the right leg of the one picture is the left leg of the other, so
## he takes the same step whether his picture is mirrored or not, and the shadow under it is the same step's.
func picture(pose: Pose, sector: int, ground: float) -> String:
	var frame := _frame(pose, ground)
	if not is_mirrored(pose, sector):
		return _picture(pose, sector, frame)
	if _strides.has(pose):
		frame = (frame + _strides[pose].pictures_of_a_step()) % _strides[pose].pictures()
	return _picture(pose, EightDirection.mirror_of(sector), frame)

## Whether `picture()` is drawn mirrored for `sector`: going west, in a pose he is the same from both sides in.
func is_mirrored(pose: Pose, sector: int) -> bool:
	return pose in _same_from_both_sides and EightDirection.is_mirrored(sector)

## The box the canvas of any picture of him fills about the ground he stands on.
func box() -> Rect2:
	var size := Vector2(AtlasTable.baked().native_size(StringName(picture(Pose.STANDING, 0, 0.0))))
	return Rect2(Vector2(-size.x * 0.5, _below_the_ground - size.y), size)

## The box the canvas of any shadow of him fills about the ground he stands on: what his long shadows reach
## at most, west and south of him.
func shadow_box() -> Rect2:
	return Rect2(-_ground_on_the_shadow, Vector2(AtlasTable.baked().native_size(
			_shadow_picture(Pose.STANDING, 0, 0.0))))

## Where the middle of his picture's bottom edge lies from the ground he stands on.
func foot() -> Vector2:
	return Vector2(0.0, _below_the_ground)

## Casts onto `shadow` the long shadow of him in the picture `picture()` answers for the same three, with
## the ground he stands on at `at` in the frame of whoever owns the shadow.
func cast_on(shadow: GroundShadow, pose: Pose, sector: int, ground: float,
		at := Vector2.ZERO) -> void:
	shadow.cast_picture_more(_shadow_picture(pose, sector, ground), at - _ground_on_the_shadow)

## A number that is another one for every other picture of the same way he faces, for whoever redraws him
## only when his picture changes.
func step(pose: Pose, ground: float) -> int:
	return pose + WORDS.size() * _frame(pose, ground)

## Whether he is in the passing half of a step, one leg by the other, rather than the half with his feet
## apart: true twice a cycle, for whoever is drawn beside him and has two pictures to step with.
func is_passing(pose: Pose, ground: float) -> bool:
	if not _strides.has(pose):
		return false
	var a_step := _strides[pose].pictures_of_a_step()
	return 2 * (_frame(pose, ground) % a_step) >= a_step

## The picture of a gait that `ground` px have come to, each shown from half a picture before its own place in
## the cycle to half a picture after it; 0 for a pose that is none.
func _frame(pose: Pose, ground: float) -> int:
	return _strides[pose].picture_after(ground) if _strides.has(pose) else 0

## The path of one picture of him.
func _picture(pose: Pose, sector: int, frame: int) -> String:
	return "illustrated/%s/%s" % [_name, _file(pose, sector, frame)]

## The long shadow of him in the same step of the same pose as `picture()`, facing `sector` itself.
func _shadow_picture(pose: Pose, sector: int, ground: float) -> StringName:
	return StringName("illustrated/long-shadows/%s_%s" % [_name, _file(pose, sector, _frame(pose, ground))])

## The name of one picture of him, and of its shadow, without its folder.
func _file(pose: Pose, sector: int, frame: int) -> String:
	var file := "%s_%s" % [WORDS[pose], GroundShadow.WAYS[sector]]
	return "%s_%d" % [file, frame] if _strides.has(pose) else file
