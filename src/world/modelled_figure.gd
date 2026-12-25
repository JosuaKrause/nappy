class_name ModelledFigure
extends RefCounted
## Somebody who is drawn from a model, in every pose he has: the pictures of him, the long shadow of
## each, and which of them the ground he has covered has come to. Whoever moves him decides the pose
## and says which way he faces and how far he has gone; this says which picture that is and where it
## stands.
##
## **One figure is one set of data** (`policeman()`, `robber()`, `guard()`, `shouter()`): the word his files carry, where the ground
## is on his pictures and on his shadows, his gaits (`Gait`), and the poses he is the same from both sides in. Nothing here asks who he is. A pose is one a figure has pictures of: whoever
## chooses it (`PursuerLook`, `FigureLook`) asks no figure for one that he has not.
##
## **A pose he is the same from both sides in is drawn mirrored going west** (`is_mirrored()`), so the three
## western ways have no picture of their own. In a pose that shows something he has on one side of him, each
## of the eight ways is a picture of its own. **His shadow is never mirrored**: it would fall toward the light
## (`GroundShadow`), so every way has its own.
##
## **A gait's picture is the ground covered, never the time**, as it is for the crowd's walkers
## (`WalkerFigure`): a man who is slowed steps slower, and one who is stopped does not step.
##
## **Walking, he is drawn where the picture that shows belongs** (`off_his_ground()`), as they are, so that a
## foot going sideways stays where it was put down until it lifts (inbox #2499 in plush-beaver), and whoever
## draws him hands the ground of the moment that is drawn (`steps_between_ticks()`, `DrawnStep`). Up and down
## the screen the camera shortens a step, and the foot slides 11 px of it. His runs are drawn on the tick and
## where he is.

## The baked page every picture of these men is on, whose holder every drawing of one has: a page beside the
## events', since the pictures of their walks do not fit on one with them.
const ATLAS_GROUP := &"men"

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
## The pictures of one cycle, two steps, of a man's walk, whether he goes somewhere, holds somebody or comes at
## her slowly, and of its long shadow, which is every other one's; and of a run and its shadow.
const WALK_PICTURES := 32
const WALK_SHADOWS := 16
const RUN_PICTURES := 8
## The ground one cycle of a walk covers, in px: what the men's own legs cover, as the pictures show it from
## the side, whichever way they go. At an officer's 80 px/s it is 2.1 cycles a second.
const WALK_CYCLE := 38.0
## The ground one cycle of a sprint covers, in px: three steps a second at what chases her goes at, the quickness the
## sprint was picked at. *(inbox #2239 in velvet-ferret, the player: "Spring looks better", "*sprint".)* The pictures'
## foot keeps its spot over 86.7 px, so it slides forward by a quarter of the way while it is down.
const SPRINT_CYCLE := 2.0 * Tuning.PURSUER_SPEED / 3.0
## The same of the jog a roadblock's man leaves at, policeman or guard: 2.1 steps a second at that pace, and the
## foot keeps its spot over 121.3 px.
const JOG_CYCLE := Tuning.PURSUER_SPEED / 1.07

## **One gait as pictures**: how many there are of him and of his shadow, the ground a cycle covers, and
## whether he is drawn on the ground of the picture that shows. A figure rendered in other numbers hands its
## own.
class Gait:
	var _pictures: Stride
	var _shadows: Stride
	var _keeps_the_foot_down: bool
	## How many pictures on the mirrored picture is from the one that shows going the other way.
	var _mirrored_on: int

	func _init(pictures: int, shadows: int, ground: float, keeps_the_foot_down: bool) -> void:
		_pictures = Stride.new(pictures, ground)
		_shadows = Stride.new(shadows, ground)
		_keeps_the_foot_down = keeps_the_foot_down
		_mirrored_on = _pictures.pictures_of_a_step()

	## This gait for somebody whose arms do something of their own over it: **mirrored he goes on in the same
	## picture**, so that nothing he does with them jumps as he turns round.
	func going_on_as_he_turns() -> Gait:
		_mirrored_on = 0
		return self

	static func walk() -> Gait:
		return Gait.new(WALK_PICTURES, WALK_SHADOWS, WALK_CYCLE, true)

	## A run that covers `ground` px a cycle. In 8 pictures, half of one is 7 px of ground or
	## more, so a man drawn on the ground of each would jump along.
	static func run(ground: float) -> Gait:
		return Gait.new(RUN_PICTURES, RUN_PICTURES, ground, false)

	func pictures() -> Stride:
		return _pictures

	func shadows() -> Stride:
		return _shadows

	## The picture drawn mirrored where `picture` shows going the other way.
	func mirrored(picture: int) -> int:
		return (picture + _mirrored_on) % _pictures.pictures()

	func keeps_the_foot_down() -> bool:
		return _keeps_the_foot_down

	## How far on from where he is, once `ground` px are covered, the picture of `stride` that shows then belongs,
	## in px along the way he goes.
	func ahead(stride: Stride, ground: float) -> float:
		return stride.to_its_picture(ground / stride.ground()) * stride.ground() if _keeps_the_foot_down else 0.0

	## The furthest `ahead()` ever is, either way: half of what one picture of `stride` is shown for.
	func furthest_ahead(stride: Stride) -> float:
		return 0.5 * stride.ground() / stride.pictures() if _keeps_the_foot_down else 0.0

## The word every file of his carries.
var _name := ""
## How far below the ground he stands on his pictures end, in px: a foot that lands toward the viewer is
## lower on the screen than he is. The ground is in the middle of the picture across.
var _below_the_ground := 0.0
## Where on the canvas of his shadows the ground he stands on is, in px.
var _ground_on_the_shadow := Vector2.ZERO
## Each pose that is a gait.
var _gaits: Dictionary[Pose, Gait] = {}
## The poses he is the same from both sides in.
var _same_from_both_sides: Array[Pose] = []

func _init(word: String, below_the_ground: float, ground_on_the_shadow: Vector2,
		gaits: Dictionary[Pose, Gait], same_from_both_sides: Array[Pose] = []) -> void:
	_name = word
	_below_the_ground = below_the_ground
	_ground_on_the_shadow = ground_on_the_shadow
	_gaits = gaits
	_same_from_both_sides = same_from_both_sides

## **The policeman on foot** (`art/illustrated/policeman/`). His pictures are 44x50 with the ground at
## (22, 43) and his shadows 49x32 with it at (35, 6), which the render writes beside them
## (`pictures.json` in `docs/evidence/quiet-puffin-policeman-in-game-2026-12-14/`).
##
## At a jog he leaves a roadblock, as the guard who stands there later does.
static func policeman() -> ModelledFigure:
	return ModelledFigure.new("policeman", 7.0, Vector2(35.0, 6.0), {
		Pose.WALKING: Gait.walk(),
		Pose.RUNNING: Gait.run(SPRINT_CYCLE),
		Pose.HOLDING: Gait.walk(),
		Pose.JOGGING: Gait.run(JOG_CYCLE),
	})

## **The robber** (`art/illustrated/robber/`). His pictures are 46x50 with the ground at (23, 43) and his
## shadows 49x32 with it at (35, 6), which the render writes beside them (`pictures.json` in
## `docs/evidence/quiet-puffin-robber-in-game-2026-12-15/`).
##
## Nothing about him is on one side but the bag he runs away with; he reaches with the near hand, so his reach changes arms with the mirror.
static func robber() -> ModelledFigure:
	return ModelledFigure.new("robber", 7.0, Vector2(35.0, 6.0), {
		Pose.WALKING: Gait.walk(),
		Pose.RUNNING: Gait.run(SPRINT_CYCLE),
		Pose.CREEPING: Gait.walk(),
		Pose.FLEEING: Gait.run(SPRINT_CYCLE),
	}, [Pose.STANDING, Pose.ALERT, Pose.LUNGING, Pose.WALKING, Pose.RUNNING, Pose.CREEPING])

## **The guard** of the checkpoints and the roadblocks (`art/illustrated/guard/`). His pictures are 44x50 with
## the ground at (22, 43) and his shadows 51x31 with it at (37, 6), which the render writes beside them
## (`pictures.json` in `docs/evidence/quiet-puffin-guard-in-game-2026-12-15/`).
##
## Nothing about him is on one side: he carries nothing, and he raises, reaches and holds with the hand that is seen.
static func guard() -> ModelledFigure:
	return ModelledFigure.new("guard", 7.0, Vector2(37.0, 6.0), {
		Pose.WALKING: Gait.walk(),
		Pose.RUNNING: Gait.run(SPRINT_CYCLE),
		Pose.HOLDING: Gait.walk(),
		Pose.JOGGING: Gait.run(JOG_CYCLE),
	}, [Pose.STANDING, Pose.ALERT, Pose.LUNGING, Pose.WALKING, Pose.RUNNING, Pose.HOLDING, Pose.JOGGING])

## **The man who walks up and down shouting** (`art/illustrated/shouter/`). His pictures are 46x51 with the
## ground at (23, 44) and his shadows 52x37 with it at (41, 6), which the render writes beside them
## (`pictures/shouter.json` in `docs/evidence/curly-walrus-the-shouting-man-and-the-leaf-blower-2026-12-24/`).
##
## He only walks. **His round is two walks**, since one shout to every walk reads as a machine: 64 pictures and
## 32 shadows over the ground two walks of the crowd's cover. He raises one arm, then throws down both, so going
## west he is mirrored in the same picture.
static func shouter() -> ModelledFigure:
	return ModelledFigure.new("shouter", 7.0, Vector2(41.0, 6.0), {
		Pose.WALKING: Gait.new(64, 32, 69.8, true).going_on_as_he_turns(),
	}, [Pose.WALKING])

## The picture of him in `pose` facing `sector` (`EightDirection`'s) after `ground` px, to be drawn mirrored
## where `is_mirrored()` says so.
##
## **A mirrored gait is half a cycle on**: the right leg of the one picture is the left leg of the other, so
## he takes the same step whether his picture is mirrored or not, and the shadow under it is the same step's.
## A gait that goes on as he turns (`Gait.going_on_as_he_turns()`) is drawn mirrored in the same picture.
func picture(pose: Pose, sector: int, ground: float) -> String:
	var frame := _frame(pose, ground)
	if not is_mirrored(pose, sector):
		return _picture(pose, sector, frame)
	if _gaits.has(pose):
		frame = _gaits[pose].mirrored(frame)
	return _picture(pose, EightDirection.mirror_of(sector), frame)

## Whether `picture()` is drawn mirrored for `sector`: going west, in a pose he is the same from both sides in.
func is_mirrored(pose: Pose, sector: int) -> bool:
	return pose in _same_from_both_sides and EightDirection.is_mirrored(sector)

## Whether what is drawn of him in `pose` changes from one drawn frame to the next while he covers ground, and
## not only with a tick: whoever draws him then draws him anew in every one, with the ground of that moment
## (`DrawnStep`). In every other pose he is handed the ground of the last tick.
func steps_between_ticks(pose: Pose) -> bool:
	return _gaits.has(pose) and _gaits[pose].keeps_the_foot_down()

## How far from where he is he is drawn in `pose` facing `sector` after `ground` px, in px: walking, to the
## ground `picture()`'s answer belongs on, along the way he faces and never further than half a picture's
## ground, and otherwise nothing.
func off_his_ground(pose: Pose, sector: int, ground: float) -> Vector2:
	if not _gaits.has(pose):
		return Vector2.ZERO
	return EightDirection.way(sector) * _gaits[pose].ahead(_gaits[pose].pictures(), ground)

## The box any picture of him can fill about where he is.
func box() -> Rect2:
	var size := Vector2(AtlasTable.baked().native_size(StringName(picture(_a_gait(), 0, 0.0))))
	var furthest := 0.0
	for gait: Gait in _gaits.values():
		furthest = maxf(furthest, gait.furthest_ahead(gait.pictures()))
	return Rect2(Vector2(-size.x * 0.5, _below_the_ground - size.y), size).grow(furthest)

## The box any shadow of him can fill about where he is: what his long shadows reach at most, west and south
## of him.
func shadow_box() -> Rect2:
	var size := Vector2(AtlasTable.baked().native_size(_shadow_picture(_a_gait(), 0, 0.0)))
	var furthest := 0.0
	for gait: Gait in _gaits.values():
		furthest = maxf(furthest, gait.furthest_ahead(gait.shadows()))
	return Rect2(-_ground_on_the_shadow, size).grow(furthest)

## A pose he has, whichever: all his pictures are on one canvas, and so are all his shadows.
func _a_gait() -> Pose:
	return _gaits.keys()[0]

## Where the middle of his picture's bottom edge lies from the ground he stands on.
func foot() -> Vector2:
	return Vector2(0.0, _below_the_ground)

## Casts onto `shadow` the long shadow of him at the moment `picture()` answers for the same three, with him at
## `at` in the frame of whoever owns the shadow. A walk has half as many shadows as pictures, so **the shadow is
## laid on the ground its own picture belongs on**, where its foot is the one he stands on.
func cast_on(shadow: GroundShadow, pose: Pose, sector: int, ground: float,
		at := Vector2.ZERO) -> void:
	var off := Vector2.ZERO
	if _gaits.has(pose):
		off = EightDirection.way(sector) * _gaits[pose].ahead(_gaits[pose].shadows(), ground)
	shadow.cast_picture_more(_shadow_picture(pose, sector, ground), at + off - _ground_on_the_shadow)

## A number that is another one for every other picture of the same way he faces, for whoever redraws him
## only when his picture changes.
func step(pose: Pose, ground: float) -> int:
	return pose + WORDS.size() * _frame(pose, ground)

## Whether he is in the passing half of a step, one leg by the other, rather than the half with his feet
## apart: true twice a cycle, for whoever is drawn beside him and has two pictures to step with.
func is_passing(pose: Pose, ground: float) -> bool:
	if not _gaits.has(pose):
		return false
	var a_step := _gaits[pose].pictures().pictures_of_a_step()
	return 2 * (_frame(pose, ground) % a_step) >= a_step

## Which picture of the gait of `pose` `picture()` is after `ground` px, 0 for a pose that is none: for whoever
## draws him in pictures of their own in the same step.
func frame(pose: Pose, ground: float) -> int:
	return _frame(pose, ground)

## The picture of a gait that `ground` px have come to, each shown from half a picture before its own place in
## the cycle to half a picture after it; 0 for a pose that is none.
func _frame(pose: Pose, ground: float) -> int:
	return _gaits[pose].pictures().picture_after(ground) if _gaits.has(pose) else 0

## The path of one picture of him.
func _picture(pose: Pose, sector: int, frame: int) -> String:
	return "illustrated/%s/%s" % [_name, _file(pose, sector, frame)]

## The long shadow of him in the same pose as `picture()`, of the step nearest to its own, facing `sector`
## itself.
func _shadow_picture(pose: Pose, sector: int, ground: float) -> StringName:
	var frame := _gaits[pose].shadows().picture_after(ground) if _gaits.has(pose) else 0
	return StringName("illustrated/long-shadows/%s_%s" % [_name, _file(pose, sector, frame)])

## The name of one picture of him, and of its shadow, without its folder.
func _file(pose: Pose, sector: int, frame: int) -> String:
	var file := "%s_%s" % [WORDS[pose], GroundShadow.WAYS[sector]]
	return "%s_%d" % [file, frame] if _gaits.has(pose) else file
