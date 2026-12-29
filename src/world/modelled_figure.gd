class_name ModelledFigure
extends RefCounted
## Somebody who is drawn from a model, in every pose he has: the pictures of him, the long shadow of
## each, and which of them the ground he has covered has come to. Whoever moves him decides the pose
## and says which way he faces and how far he has gone; this says which picture that is and where it
## stands.
##
## **One figure is one set of data** (`policeman()`, `robber()`, `guard()`, `shouter()`, `dog_walker()` and the three dogs): the word his files carry, where the ground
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
## where he is. A dog's run has 24 pictures and goes by in that moment's too.

## The baked page every picture of these men is on, whose holder every drawing of one has: a page beside the
## events', since the pictures of their walks do not fit on one with them.
const ATLAS_GROUP := &"men"
## The page the three dogs' pictures are on, held beside the men's: the men's own has no room for them.
const DOGS_ATLAS_GROUP := &"dogs"

## What he is doing, or a dog.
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
	## A dog that sits and waits.
	SITTING,
	## A dog standing up from that.
	RISING,
	## A dog's bark, in the walk, in the run and in the warning.
	WALKING_BARKING,
	RUNNING_BARKING,
	ALERT_BARKING,
	## Walking and shouting at nobody, one hand up beside his head.
	RANTING,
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
	Pose.SITTING: "sit",
	Pose.RISING: "rise",
	Pose.WALKING_BARKING: "walk-bark",
	Pose.RUNNING_BARKING: "sprint-bark",
	Pose.ALERT_BARKING: "alert-bark",
	Pose.RANTING: "rant",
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

## The ground one walk of the old man who shouts covers, in px: shorter steps than the crowd's, one walk a second at his
## own pace; and how many of his walks one rant of his lasts.
const SHUFFLE_CYCLE := 30.0
const RANT_WALKS := 2

## How long the dog that comes at her sits through one breath, takes to stand up, and one round of its warning, in seconds.
const DOG_BREATH := 2.0
const DOG_STANDS_UP := 0.25
const DOG_WARNS := 0.8

## **The two parts of a dog's bound in which it is in the air**, from and to as shares of a cycle: after its hind legs have
## pushed off and after its forelegs have (`GAITS` in `dog.py`, its pictures' own script).
const DOG_FLIES: Array[Vector2] = [Vector2(0.315, 0.47), Vector2(0.795, 1.0)]
## The ground one bound covers, in px across the screen: two a second of the dog that comes at her, and 2.9 of the loose one.
## Their legs cover less, and the rest is flown (`Gait.flying_farther()`).
const CHARGE_CYCLE := Tuning.PURSUER_SPEED / 2.0
const LOOSE_DOG_CYCLE := 56.2
const CHARGING_DOGS_LEGS := 65.12
const LOOSE_DOGS_LEGS := 45.14

## **One gait as pictures**: how many there are of him and of his shadow, the ground a cycle covers, and
## whether he is drawn on the ground of the picture that shows. A figure rendered in other numbers hands its
## own.
class Gait:
	var _pictures: Stride
	var _shadows: Stride
	var _keeps_the_foot_down: bool
	## How many pictures on the mirrored picture is from the one that shows going the other way.
	var _mirrored_on: int
	## Whether a cycle covers less of the map up and down the screen (`as_the_camera_sees_it()`).
	var _as_seen := false
	## Whether his picture is picked for the moment that is drawn (`drawn_between_ticks()`).
	var _between_ticks := false
	## The parts of a cycle in which nobody's paw is down, each from and to as shares of it, and how much ground a px of
	## what the legs cover is in them (`flying_farther()`); and what the legs cover in a cycle, in px.
	var _flights: Array[Vector2] = []
	var _flies := 1.0
	var _legs_cover := 0.0

	func _init(pictures: int, shadows: int, ground: float, keeps_the_foot_down: bool) -> void:
		_pictures = Stride.new(pictures, ground)
		_shadows = Stride.new(shadows, ground)
		_keeps_the_foot_down = keeps_the_foot_down
		_between_ticks = keeps_the_foot_down
		_mirrored_on = _pictures.pictures_of_a_step()

	## This gait for somebody whose arms do something of their own over it: **mirrored he goes on in the same
	## picture**, so that nothing he does with them jumps as he turns round.
	func going_on_as_he_turns() -> Gait:
		_mirrored_on = 0
		return self

	## This gait whose cycle covers the ground its legs cover **as the camera shows it**: less of the map up and down the
	## screen than across it (`ModelledFigure.ground_seen()`), so that a foot stays where it was put down whichever way he goes.
	func as_the_camera_sees_it() -> Gait:
		_as_seen = true
		return self

	## This gait, a run of so many pictures that more than one goes by in a tick: the picture is that of the moment that is
	## drawn, as a walk's is.
	func drawn_between_ticks() -> Gait:
		_between_ticks = true
		return self

	func is_drawn_between_ticks() -> bool:
		return _between_ticks

	## This gait, made for legs that cover less in a cycle than it does: **whoever runs faster flies farther**. All that
	## the cycle has over the `legs` px of the pictures is covered in `flights`, the parts of it, from and to, in which no
	## paw is down, so that one that is down still stays where it was put.
	func flying_farther(legs: float, flights: Array[Vector2]) -> Gait:
		var in_the_air := 0.0
		for flight in flights:
			in_the_air += flight.y - flight.x
		_flights = flights
		_legs_cover = legs
		_flies = 1.0 + (_pictures.ground() / legs - 1.0) / in_the_air
		return self

	## How far into a cycle `ground` px have brought him, 0 to 1.
	func into_a_cycle(ground: float) -> float:
		if _flights.is_empty():
			return fposmod(ground / _pictures.ground(), 1.0)
		# In shares of what the legs cover in a cycle, which the flights are `_flies` times as many of.
		var left := fposmod(ground, _pictures.ground()) / _legs_cover
		var share := 0.0
		for flight in _flights:
			if left < flight.x - share:
				return share + left
			left -= flight.x - share
			if left < (flight.y - flight.x) * _flies:
				return flight.x + left / _flies
			left -= (flight.y - flight.x) * _flies
			share = flight.y
		return share + left

	## What is done on the spot, **whose pictures follow the clock**: a round of them takes `seconds`, and whoever draws it
	## hands seconds where the ground of a gait is asked for.
	static func in_place(pictures: int, shadows: int, seconds: float) -> Gait:
		return Gait.new(pictures, shadows, seconds, false).going_on_as_he_turns()

	## How much of the map a px of the ground his legs cover is, going the way of `sector`.
	func share(sector: int) -> float:
		return ModelledFigure.ground_seen(sector) if _as_seen else 1.0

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

## **The ground somebody's legs step by as he turns**, kept by whoever draws him, one for each of his figures whose gaits
## are `Gait.as_the_camera_sees_it()`: a px of the map is more of a step one way than another, so the ground he has covered
## alone would be another place in the step the moment he faces another way. His legs go on from where they were.
class Legs:
	var _sector := -1
	## What is added to the ground he has covered, in px of the way he faces now.
	var _on := 0.0

	## What `picture()` and the rest are asked with for him facing `sector` once he has covered `covered` px. A second ask
	## for the same two changes nothing.
	func ground(covered: float, sector: int) -> float:
		if sector != _sector:
			if _sector >= 0:
				_on = (covered + _on) * ModelledFigure.ground_seen(sector) / ModelledFigure.ground_seen(_sector) - covered
			_sector = sector
		return covered + _on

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
## Whether he has pictures of himself standing with the breath out and the weight on either leg, and with his head turned too
## (`breathing()`, `looking_about()`).
var _breathes := false
var _looks_about := false
## Whether his eyes are seen, and so are seen to shut (`blinking()`).
var _blinks := false

func _init(word: String, below_the_ground: float, ground_on_the_shadow: Vector2,
		gaits: Dictionary[Pose, Gait], same_from_both_sides: Array[Pose] = []) -> void:
	_name = word
	_below_the_ground = below_the_ground
	_ground_on_the_shadow = ground_on_the_shadow
	_gaits = gaits
	_same_from_both_sides = same_from_both_sides

## This figure **with a small motion while he stands** (`StandingMotion`): the breath, and the weight on either leg where it
## shows. It is a picture for each, `stand_on_left_out_south` and so on.
func breathing() -> ModelledFigure:
	_breathes = true
	return self

## `breathing()`, and with his head turned a little to either side now and then. Not a man who faces her while he
## waits, as the robber does: his turning away would say that he is about something.
func looking_about() -> ModelledFigure:
	_looks_about = true
	return breathing()

## This figure with his eyes shut now and then, where they are seen: from the front and the sides, looking ahead.
func blinking() -> ModelledFigure:
	_blinks = true
	return self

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
	}).looking_about().blinking()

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
	}, [Pose.STANDING, Pose.ALERT, Pose.LUNGING, Pose.WALKING, Pose.RUNNING, Pose.CREEPING]).breathing()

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
	}, [Pose.STANDING, Pose.ALERT, Pose.LUNGING, Pose.WALKING, Pose.RUNNING, Pose.HOLDING, Pose.JOGGING]).looking_about()

## **The old man who walks up and down shouting** (`art/illustrated/shouter/`). The sizes and foot points of his pictures and his
## shadows are what `render.py` in `docs/evidence/curly-walrus-the-old-man-who-rants-2026-12-24/` writes beside them.
##
## **He mutters over one walk and rants over two**, each beginning and ending in the same stance, so that either follows the other
## at the end of a walk (`Rant` says which). One hand is up while he rants, so going west he is mirrored in the same picture.
static func shouter() -> ModelledFigure:
	return ModelledFigure.new("shouter", 7.0, Vector2(38.0, 7.0), {
		Pose.WALKING: Gait.new(WALK_PICTURES, WALK_SHADOWS, SHUFFLE_CYCLE, true).going_on_as_he_turns(),
		Pose.RANTING: Gait.new(RANT_WALKS * WALK_PICTURES, RANT_WALKS * WALK_SHADOWS, RANT_WALKS * SHUFFLE_CYCLE, true)
				.going_on_as_he_turns(),
	}, [Pose.WALKING, Pose.RANTING])

## **The man who walks his dog** (`art/illustrated/dog-walker/`), on the bones and the walk of the crowd's people, rendered in
## all eight ways, since his right hand holds the leash. The sizes and foot points of him and of the three dogs are what `pack.py --game`
## in `docs/evidence/curly-walrus-the-dogs-and-the-dog-walker-2026-12-24/` prints.
static func dog_walker() -> ModelledFigure:
	return ModelledFigure.new("dog-walker", 6.0, Vector2(27.0, 6.0), {
		Pose.WALKING: Gait.new(32, 16, 34.91, true).as_the_camera_sees_it(),
	})

## **The dog he walks** (`art/illustrated/walked-dog/`).
static func walked_dog() -> ModelledFigure:
	return ModelledFigure.new("walked-dog", 10.0, Vector2(24.0, 9.0), {
		Pose.WALKING: Gait.new(32, 16, 19.27, true).as_the_camera_sees_it(),
		Pose.WALKING_BARKING: Gait.new(32, 16, 19.27, true).as_the_camera_sees_it(),
	}, [Pose.WALKING, Pose.WALKING_BARKING])

## **The dog that runs loose** (`art/illustrated/loose-dog/`). A bound is not the same half a cycle on, so its mirrored
## picture is the same one.
static func loose_dog() -> ModelledFigure:
	return ModelledFigure.new("loose-dog", 10.0, Vector2(24.0, 9.0), {
		Pose.RUNNING: _bound(LOOSE_DOG_CYCLE, LOOSE_DOGS_LEGS),
		Pose.RUNNING_BARKING: _bound(LOOSE_DOG_CYCLE, LOOSE_DOGS_LEGS),
	}, [Pose.RUNNING, Pose.RUNNING_BARKING])

## **The dog that comes at her** (`art/illustrated/charging-dog/`). What it does on the spot goes by seconds
## (`Gait.in_place()`).
static func charging_dog() -> ModelledFigure:
	return ModelledFigure.new("charging-dog", 13.0, Vector2(33.0, 13.0), {
		Pose.RUNNING: _bound(CHARGE_CYCLE, CHARGING_DOGS_LEGS),
		Pose.JOGGING: Gait.new(24, 12, 41.36, false).as_the_camera_sees_it().drawn_between_ticks(),
		Pose.SITTING: Gait.in_place(8, 1, DOG_BREATH),
		Pose.RISING: Gait.in_place(6, 3, DOG_STANDS_UP),
		Pose.ALERT: Gait.in_place(8, 1, DOG_WARNS),
		Pose.ALERT_BARKING: Gait.in_place(2, 1, DOG_WARNS),
	}, [Pose.RUNNING, Pose.JOGGING, Pose.SITTING, Pose.RISING, Pose.ALERT, Pose.ALERT_BARKING])

## A dog's bound over `ground` px, whose legs cover `legs` of them.
static func _bound(ground: float, legs: float) -> Gait:
	return Gait.new(24, 12, ground, false).as_the_camera_sees_it().going_on_as_he_turns().drawn_between_ticks() \
			.flying_farther(legs, DOG_FLIES)

## How much of the map a px of ground is, going the way of `sector`: the camera looks down at the street from 40 degrees over
## it and so shortens it up and down the screen.
static func ground_seen(sector: int) -> float:
	var way := EightDirection.way(sector)
	return 1.0 / Vector2(way.x, way.y / sin(deg_to_rad(40.0))).length()

## The ground one cycle of `pose` covers on the map, going the way of `sector`, in px.
func ground_a_cycle(pose: Pose, sector: int) -> float:
	return _gaits[pose].pictures().ground() * _gaits[pose].share(sector)

## How far into a cycle of the gait `pose` `picture()` is for the same three, 0 to 1: for whoever draws something that swings
## with it.
func into_a_cycle(pose: Pose, sector: int, ground: float) -> float:
	return _gaits[pose].into_a_cycle(_legs_ground(pose, sector, ground))

## The picture of him in `pose` facing `sector` (`EightDirection`'s) after `ground` px, to be drawn mirrored
## where `is_mirrored()` says so.
##
## **A mirrored gait is half a cycle on**: the right leg of the one picture is the left leg of the other, so
## he takes the same step whether his picture is mirrored or not, and the shadow under it is the same step's.
## A gait that goes on as he turns (`Gait.going_on_as_he_turns()`) is drawn mirrored in the same picture.
##
## **Standing, he is in the picture `stands` has come to**, or in the plain one where nobody says how he stands.
func picture(pose: Pose, sector: int, ground: float, stands: StandingMotion = null) -> String:
	if pose == Pose.STANDING and stands != null:
		return _picture(pose, _sector_drawn(pose, sector), 0, _how_he_stands(sector, stands))
	var frame := _frame(pose, _legs_ground(pose, sector, ground))
	if not is_mirrored(pose, sector):
		return _picture(pose, sector, frame)
	if _gaits.has(pose):
		frame = _gaits[pose].mirrored(frame)
	return _picture(pose, EightDirection.mirror_of(sector), frame)

## The way his picture was rendered in that is drawn for `sector`.
func _sector_drawn(pose: Pose, sector: int) -> int:
	return EightDirection.mirror_of(sector) if is_mirrored(pose, sector) else sector

## What the name of his standing picture says after its pose: which leg the weight is on, whether the breath is out and
## what his head does, of what he has pictures of. **Mirrored, his left is the picture's right.** From the side no weight
## shows, since his hips go away from the viewer.
func _how_he_stands(sector: int, stands: StandingMotion) -> String:
	if not _breathes:
		return ""
	var turned_round := is_mirrored(Pose.STANDING, sector)
	var words := ""
	if stands.weight() != StandingMotion.Weight.ON_BOTH and not _is_from_the_side(sector):
		words += "_on_left" if (stands.weight() == StandingMotion.Weight.ON_LEFT) != turned_round else "_on_right"
	if stands.breathes_out():
		words += "_out"
	if _looks_about and stands.look() != StandingMotion.Look.AHEAD:
		words += "_looks_left" if (stands.look() == StandingMotion.Look.LEFT) != turned_round else "_looks_right"
	elif _is_seen_to_blink(sector, stands):
		words += "_blinks"
	return words

func _is_seen_to_blink(sector: int, stands: StandingMotion) -> bool:
	return _blinks and stands.eyes_shut() and EightDirection.way(sector).y > -0.1

static func _is_from_the_side(sector: int) -> bool:
	return is_zero_approx(EightDirection.way(sector).y)

## A number that is another one for every other picture of him standing the way of `sector`, for whoever redraws him only
## when his picture changes. Below `STANDS_STEP`.
func standing_step(sector: int, stands: StandingMotion) -> int:
	if not _breathes:
		return 0
	var weight := 0 if _is_from_the_side(sector) else int(stands.weight())
	var head := int(stands.look()) if _looks_about else 0
	if head == StandingMotion.Look.AHEAD and _is_seen_to_blink(sector, stands):
		head = _HEAD_WITH_EYES_SHUT
	return (weight * 2 + int(stands.breathes_out())) * (_HEAD_WITH_EYES_SHUT + 1) + head

## The number of a head that looks ahead with its eyes shut, after `StandingMotion.Look`'s; and how many ways of standing
## there are.
const _HEAD_WITH_EYES_SHUT := 3
const STANDS_STEP := 24

## Whether `picture()` is drawn mirrored for `sector`: going west, in a pose he is the same from both sides in.
func is_mirrored(pose: Pose, sector: int) -> bool:
	return pose in _same_from_both_sides and EightDirection.is_mirrored(sector)

## Whether what is drawn of him in `pose` changes from one drawn frame to the next while he covers ground, and
## not only with a tick: whoever draws him then draws him anew in every one, with the ground of that moment
## (`DrawnStep`). In every other pose he is handed the ground of the last tick.
func steps_between_ticks(pose: Pose) -> bool:
	return _gaits.has(pose) and _gaits[pose].is_drawn_between_ticks()

## How far from where he is he is drawn in `pose` facing `sector` after `ground` px, in px: walking, to the
## ground `picture()`'s answer belongs on, along the way he faces and never further than half a picture's
## ground, and otherwise nothing.
func off_his_ground(pose: Pose, sector: int, ground: float) -> Vector2:
	if not _gaits.has(pose):
		return Vector2.ZERO
	var gait := _gaits[pose]
	return EightDirection.way(sector) * gait.ahead(gait.pictures(), _legs_ground(pose, sector, ground)) * gait.share(sector)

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

## What `picture()`'s answer for the same three fills about where he is, drawn at `off_his_ground()`: nothing of the empty
## part of its canvas.
func filled(pose: Pose, sector: int, ground: float) -> Rect2:
	var named := StringName(picture(pose, sector, ground))
	var canvas := Vector2(AtlasTable.baked().native_size(named))
	var part := _drawn_part(named)
	if is_mirrored(pose, sector):
		part.position.x = canvas.x - part.end.x
	part.position += Vector2(-canvas.x * 0.5, _below_the_ground - canvas.y) + off_his_ground(pose, sector, ground)
	return part

## The same of the long shadow `cast_on()` casts.
func shadow_filled(pose: Pose, sector: int, ground: float) -> Rect2:
	var named := _shadow_picture(pose, sector, ground)
	var part := _drawn_part(named)
	part.position += _off_the_shadows_ground(pose, sector, ground) - _ground_on_the_shadow
	return part

## The part of a picture's canvas that is not empty: what its page holds, without the empty pixel the bake keeps round it
## wherever the canvas has one.
static func _drawn_part(named: StringName) -> Rect2:
	var table := AtlasTable.baked()
	var held := Rect2i(table.part_at(named), table.region_rect(named).size)
	var from := Vector2i(1 if held.position.x > 0 else 0, 1 if held.position.y > 0 else 0)
	var size := table.native_size(named)
	var to := Vector2i(1 if held.end.x < size.x else 0, 1 if held.end.y < size.y else 0)
	return Rect2(held.position + from, held.size - from - to)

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
	shadow.cast_picture_more(_shadow_picture(pose, sector, ground),
			at + _off_the_shadows_ground(pose, sector, ground) - _ground_on_the_shadow)

## `off_his_ground()` for the shadow, which has pictures of its own.
func _off_the_shadows_ground(pose: Pose, sector: int, ground: float) -> Vector2:
	if not _gaits.has(pose):
		return Vector2.ZERO
	var gait := _gaits[pose]
	return EightDirection.way(sector) * gait.ahead(gait.shadows(), _legs_ground(pose, sector, ground)) * gait.share(sector)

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
	return _gaits[pose].pictures().picture_at(_gaits[pose].into_a_cycle(ground)) if _gaits.has(pose) else 0

## The ground his legs have covered once he has gone `ground` px over the map the way of `sector`.
func _legs_ground(pose: Pose, sector: int, ground: float) -> float:
	return ground / _gaits[pose].share(sector) if _gaits.has(pose) else ground

## The path of one picture of him.
func _picture(pose: Pose, sector: int, frame: int, how := "") -> String:
	return "illustrated/%s/%s" % [_name, _file(pose, sector, frame, how)]

## The long shadow of him in the same pose as `picture()`, of the step nearest to its own, facing `sector`
## itself.
func _shadow_picture(pose: Pose, sector: int, ground: float) -> StringName:
	var frame := _gaits[pose].shadows().picture_at(into_a_cycle(pose, sector, ground)) if _gaits.has(pose) else 0
	return StringName("illustrated/long-shadows/%s_%s" % [_name, _file(pose, sector, frame)])

## The name of one picture of him, and of its shadow, without its folder; `how` is what stands after its pose.
func _file(pose: Pose, sector: int, frame: int, how := "") -> String:
	var file := "%s%s_%s" % [WORDS[pose], how, GroundShadow.WAYS[sector]]
	return "%s_%d" % [file, frame] if _gaits.has(pose) else file
