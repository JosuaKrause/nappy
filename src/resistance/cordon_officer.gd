class_name CordonOfficer
extends Node2D
## One of day 12's cordon officers (`ParkCordon`), drawn as the policeman on foot
## (`ModelledFigure.policeman()`): walking by the ground he covers while he walks, stepping between two ticks
## as the crowd's walkers do, and standing with a small motion while he stands (`StandingMotion`), over the long shadow of the same pose. Never his run or his lunge: those are the chase, and
## these men chase nobody.
##
## **A figure, not an event.** He is not in the catalogue, carries no field, no caret and no
## badge, and is moved by `ParkCordon` rather than by anything of his own; `EventPictures.icon_for()`
## and the one-picture-per-row rule are about catalogue rows, which he is not.
##
## **One who puts the barrier up carries its poles** (`carry_poles()`): the bundle under one arm, and the other
## arm drops them and fetches the next (`DroppingArm`) while his legs and his shadow go on as in his plain walk.
## He goes along a park's four sides, so he turns by quarters: the way he takes in a single step round a corner
## turns him to neither side.

## The radius of the oval under him while the library draws shadows as polygons.
const SHADOW := 7.0

var _figure := ModelledFigure.policeman()
var _heading := Vector2.DOWN
var _sector := EightDirection.nearest(Vector2.DOWN)
## The ground he has covered, in px.
var _step := DrawnStep.new()
var _moving := false
## What he does while he stands, by waits of his own, how long he has been out, in seconds, and the picture of it he was last
## drawn in (`ModelledFigure.standing_step()`).
var _motion := StandingMotion.new()
var _out_for := 0.0
var _stood_in := 0
## What he carries, his arm that drops it and the arm's state as last drawn; null for one with free hands.
var _carried: CarriedPoles = null
var _arm: DroppingArm = null
var _arm_was := CarriedPoles.HOLDING
## Where he was at the last tick but one and at the last, which the engine draws him between.
var _stood_at := Vector2.ZERO
var _stands_at := Vector2.ZERO

## Has him carry the barrier's poles, with the barrier going up at his right (`true`) or his left and his hand
## where `places` has it; once, before he enters the tree.
func carry_poles(the_line_is_at_his_right: bool, places: HandPlaces) -> void:
	_carried = CarriedPoles.new(the_line_is_at_his_right, places)
	_arm = DroppingArm.new()

func _ready() -> void:
	# Moved on the physics tick by `ParkCordon` (the resistance's `tick()`), so he is drawn
	# interpolated between two ticks as she is, and walks as smoothly as she does. Placed before he
	# is added, so drawn from where he stands rather than gliding in from the origin.
	reset_physics_interpolation()
	_stood_at = position
	_stands_at = position
	_motion.take_seed(hash(position))
	_shadow = GroundShadow.under(self, _atlas)
	_cast_shadow()

## The baked atlas pages he is drawn from (`AtlasLibrary`): the city's, handed by the cordon that
## stands him up; an officer nobody handed one makes his own when he first enters the tree.
var _atlas: AtlasLibrary = null

## Hands this the atlas library its pictures are read from, once, before it enters the tree.
func use_atlas(library: AtlasLibrary) -> void:
	_atlas = library

func _enter_tree() -> void:
	if _atlas == null:
		_atlas = AtlasLibrary.new()
	_atlas.acquire(ModelledFigure.ATLAS_GROUP)
	if _carried:
		_atlas.acquire(CarriedPoles.ATLAS_GROUP)

## His long shadow, drawn from the shadow page (`GroundShadow`) as a child, or null while the
## library draws shadows as polygons (`--polygon-shadows`) and he fills an oval of his own.
var _shadow: GroundShadow = null

func _exit_tree() -> void:
	_atlas.release(ModelledFigure.ATLAS_GROUP)
	if _carried:
		_atlas.release(CarriedPoles.ATLAS_GROUP)

## This tick's walk: the way he faces, how far he moved, and how long the tick is, which the arm of one who
## carries poles goes on by while he stands.
func walk(heading: Vector2, moved: float, delta := 0.0) -> void:
	_stood_at = _stands_at
	_stands_at = position
	var was_moving := _moving
	_moving = moved > 0.01
	if _moving:
		_heading = heading
		_step.take(moved)
	var sector := _quarter(_heading) if _carried else EightDirection.update(_sector, _heading)
	if _arm:
		_arm.follow(moved if _moving else 0.0, delta)
	if _moving or was_moving or sector != _sector:
		_sector = sector
		# On the way he is left to `_process()`, or each tick would be drawn twice.
		if not _moving:
			_cast_shadow()
			queue_redraw()

## The side he goes along going `heading`: the one he is on while he goes nearly that way or half way to the next.
func _quarter(heading: Vector2) -> int:
	if _sector % 2 == 0 and heading.dot(EightDirection.way(_sector)) > 0.6 * heading.length():
		return _sector
	var along := Vector2(signf(heading.x), 0.0) if absf(heading.x) > absf(heading.y) else Vector2(0.0, signf(heading.y))
	return EightDirection.nearest(along)

# ------------------------------------------------------------------ the poles ---

## Whether he carries poles and the next one is in his hand, ready to drop.
func has_a_pole_ready() -> bool:
	return _arm != null and _arm.is_ready()

## His hand opens over a pole's place; `another` says whether there is one more to fetch.
func let_go(another: bool) -> void:
	_arm.let_go(another)

## Where the engine draws him in this frame, in the world.
func drawn_at() -> Vector2:
	return _stood_at.lerp(_stands_at, DrawnStep.into_the_tick(self))

## Where the hand that drops the poles is in this frame, in the world.
func hand() -> Vector2:
	return drawn_at() + _off() + _carried.hand(_sector, _arm.state(), _number())

## Where the tape runs to in that hand: to the fastening of the pole in it, as upright as he holds it.
func tape_in_hand() -> Vector2:
	var state := _arm.state()
	var up := (CordonPole.HOUSING - CordonPole.GRIP) * CarriedPoles.how_far_out(state)
	return hand() - Vector2(0.0, up if CarriedPoles.has_a_pole(state) else 0.0)

## Whether that hand is in front of him while he is seen from behind.
func hides_his_hand() -> bool:
	return CarriedPoles.is_hidden_by_him(_sector, _arm.state())

## The picture of his walk he is in, as `CarriedPoles` numbers them.
func _number() -> int:
	return _figure.frame(ModelledFigure.Pose.WALKING, _step.shown()) if _moving else CarriedPoles.STANDING

## How far from where he is the picture he is in is drawn.
func _off() -> Vector2:
	return _figure.off_his_ground(_pose(), _sector, _step.shown())

# ----------------------------------------------------------------- drawing ---

## **While he walks he is drawn anew in every drawn frame**, in the picture of the step that belongs where the
## engine draws him now, as the crowd's walkers are (`CrowdAgent._process()`). While he stands he is drawn anew when his
## motion has come to another picture; one who carries poles stands as he is, since he has no other picture with them.
func _process(delta: float) -> void:
	if _arm and _arm.state() != _arm_was:
		_arm_was = _arm.state()
		queue_redraw()
	_out_for += maxf(delta, 0.0)
	_motion.follow(not _moving, _out_for)
	if not _moving:
		var stands := _figure.standing_step(_sector, _motion)
		if stands != _stood_in and _carried == null:
			_stood_in = stands
			queue_redraw()
		return
	_step.show_between_ticks(DrawnStep.into_the_tick(self))
	_cast_shadow()
	queue_redraw()

func _pose() -> ModelledFigure.Pose:
	return ModelledFigure.Pose.WALKING if _moving else ModelledFigure.Pose.STANDING

func _cast_shadow() -> void:
	if _shadow == null:
		return
	_shadow.begin_cast()
	_figure.cast_on(_shadow, _pose(), _sector, _step.shown())
	_shadow.end_cast()

func _draw() -> void:
	if _shadow == null:
		draw_colored_polygon(GroundShape.point(SHADOW).shadow_outline(Vector2.ZERO), Palette.SHADOW)
	if _carried:
		_draw_him_carrying()
		return
	var pose := _pose()
	var ground := _step.shown()
	Sprites.draw_standing(self, _atlas.region(StringName(_figure.picture(pose, _sector, ground, _motion))),
			_figure.off_his_ground(pose, _sector, ground) + _figure.foot(), Vector2.ZERO,
			_figure.is_mirrored(pose, _sector))

func _draw_him_carrying() -> void:
	var off := _off()
	var number := _number()
	var state := _arm.state()
	Sprites.draw_standing(self, _atlas.region(_carried.him(_sector, number)), off + _figure.foot())
	var arm := _atlas.region(_carried.arm(_sector, state, number))
	draw_texture_rect(arm, Rect2(off + _carried.corner(_sector, state), arm.get_size()), false)
