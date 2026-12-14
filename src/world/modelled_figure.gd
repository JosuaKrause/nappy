class_name ModelledFigure
extends RefCounted
## Somebody who is drawn from a model, in every pose he has: the pictures of him, the long shadow of
## each, and which of them the ground he has covered has come to. Whoever moves him decides the pose
## and says which way he faces and how far he has gone; this says which picture that is and where it
## stands.
##
## **One figure is one set of data** (`policeman()`): the word his files carry, where the ground is on his
## pictures and on his shadows, and the ground one cycle of each gait covers. Nothing here asks who he is.
## The poses are the policeman's: a man who has others, or another way to leave, adds them here and where
## the pose is chosen (`PursuerLook`).
##
## **Each of the eight ways he can face is a picture of its own and none is mirrored**: he carries things on
## one side of him, and a mirrored shadow would fall toward the light (`GroundShadow`).
##
## **A gait's picture is the ground covered, never the time**, as it is for the crowd's walkers
## (`WalkerFigure`): a man who is slowed steps slower, and one who is stopped does not step.

## What he is doing. The last three are gaits.
enum Pose {
	## Standing with his arms down.
	STANDING,
	## Standing with one hand raised, palm out: what he does before he goes for her.
	ALERT,
	## At her, one arm reaching for her.
	LUNGING,
	## Walking somewhere.
	WALKING,
	## Running after somebody.
	RUNNING,
	## Walking with one hand on somebody beside him.
	HOLDING,
}

## The word each pose carries in the name of its pictures.
const WORDS: Dictionary[Pose, String] = {
	Pose.STANDING: "stand",
	Pose.ALERT: "alert",
	Pose.LUNGING: "lunge",
	Pose.WALKING: "walk",
	Pose.RUNNING: "sprint",
	Pose.HOLDING: "hold",
}
## The pictures of one gait, evenly spaced over its two steps.
const FRAMES := 8

## The word every file of his carries.
var _name := ""
## How far below the ground he stands on his pictures end, in px: a foot that lands toward the viewer is
## lower on the screen than he is. The ground is in the middle of the picture across.
var _below_the_ground := 0.0
## Where on the canvas of his shadows the ground he stands on is, in px.
var _ground_on_the_shadow := Vector2.ZERO
## The ground one cycle of two steps covers, in px, for each pose that is a gait.
var _cycles: Dictionary[Pose, float] = {}

func _init(word: String, below_the_ground: float, ground_on_the_shadow: Vector2,
		cycles: Dictionary[Pose, float]) -> void:
	_name = word
	_below_the_ground = below_the_ground
	_ground_on_the_shadow = ground_on_the_shadow
	_cycles = cycles

## **The policeman on foot** (`art/illustrated/policeman/`). His pictures are 44x50 with the ground at
## (22, 43) and his shadows 49x32 with it at (35, 6), which the render writes beside them
## (`pictures.json` in `docs/evidence/quiet-puffin-policeman-in-game-2026-12-14/`).
##
## His run takes the ground its foot keeps its spot over, 3 steps a second at the 130px/s of a chase. His
## walk takes the crowd's own (`WalkerFigure.CYCLE`), 3 steps a second at an officer's 80px/s, which is more
## than his legs reach, so a foot slides a little, most going north and south.
static func policeman() -> ModelledFigure:
	return ModelledFigure.new("policeman", 7.0, Vector2(35.0, 6.0), {
		Pose.WALKING: 54.0,
		Pose.RUNNING: 86.7,
		Pose.HOLDING: 54.0,
	})

## The picture of him in `pose` facing `sector` (`EightDirection`'s) after `ground` px.
func picture(pose: Pose, sector: int, ground: float) -> String:
	return "illustrated/%s/%s" % [_name, _file(pose, sector, _frame(pose, ground))]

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
	return pose * FRAMES + _frame(pose, ground)

## Whether he is in the passing half of a step, one leg by the other, rather than the half with his feet
## apart: true twice a cycle, for whoever is drawn beside him and has two pictures to step with.
func is_passing(pose: Pose, ground: float) -> bool:
	return _frame(pose, ground) % 4 >= 2

## The picture of a gait that `ground` px have come to, each shown from half a picture before its own place in
## the cycle to half a picture after it; 0 for a pose that is none.
func _frame(pose: Pose, ground: float) -> int:
	if not _cycles.has(pose):
		return 0
	return int(fposmod(ground, _cycles[pose]) / _cycles[pose] * FRAMES + 0.5) % FRAMES

## The long shadow of what `picture()` answers for the same three.
func _shadow_picture(pose: Pose, sector: int, ground: float) -> StringName:
	return StringName("illustrated/long-shadows/%s_%s" % [_name, _file(pose, sector, _frame(pose, ground))])

## The name of one picture of him, and of its shadow, without its folder.
func _file(pose: Pose, sector: int, frame: int) -> String:
	var file := "%s_%s" % [WORDS[pose], GroundShadow.WAYS[sector]]
	return "%s_%d" % [file, frame] if _cycles.has(pose) else file
