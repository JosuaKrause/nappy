class_name DogWalkerLook
extends DogLook
## The man who walks his dog: he, the dog ahead of him the way he goes and a little to his right, and the leash from
## his right hand to its collar, both drawn from their models.
##
## The leash is drawn because it is the mechanic: what makes a dog walker worth crossing the street for is the span
## the two own, and a span one cannot see is a span one walks into.
##
## **The dog goes its own way round a corner.** Where he turns, it comes round to the place ahead of him over the
## ground he covers meanwhile (`COMES_ROUND`), facing the way it goes there and stepping by the ground it covers
## itself. All of it follows his ground and never a clock, so a paused game holds it.

## How far ahead of him the dog walks, in px of a street running across, which the camera shortens the other ways;
## and how far to his right for each of `EightDirection`'s sectors, so that he never hides it.
const AHEAD := 27.0
const ASIDE: Array[float] = [4.0, 5.0, 9.0, 4.0, 4.0, 9.0, 14.0, 9.0]
## How many px the dog moves round him for every one he walks, until it is ahead of him again.
const COMES_ROUND := 2.0
## How much further into its walk the dog is than he, in px, so that the two do not step as one.
const OUT_OF_STEP := 2.5

var _man := ModelledFigure.dog_walker()
var _dog := ModelledFigure.walked_dog()
var _his_legs := ModelledFigure.Legs.new()
var _its_legs := ModelledFigure.Legs.new()

## Where the dog stands from him, the ground it has covered, the way it faces and the ground he had covered then, as
## they were last drawn; the ground is `INF` before the first.
var _dog_at := Vector2.ZERO
var _dogs_ground := 0.0
var _dogs_sector := 0
var _his_ground := INF

## Where his dog walks from him while he goes the way of `sector`.
static func _beside_him(sector: int) -> Vector2:
	var way := EightDirection.way(sector)
	return way * AHEAD * ModelledFigure.ground_seen(sector) + Vector2(-way.y, way.x) * ASIDE[sector]

## The box about his feet that his dog, its long shadow and the leash are drawn in, whichever way he goes and while
## the dog comes round.
static func box() -> Rect2:
	var dog := ModelledFigure.walked_dog()
	var its := dog.box().merge(dog.shadow_box())
	var whole := Rect2()
	for sector in ASIDE.size():
		whole = whole.merge(Rect2(its.position + _beside_him(sector), its.size))
	return whole

## Overrides EventLook._front_box.
func _front_box() -> Rect2:
	return box()

## Overrides EventLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	select_view(event.facing_now())
	var walking := ModelledFigure.Pose.WALKING
	var ground := _ground_drawn(_man, walking)
	_bring_the_dog_along(ground)
	ground = _his_legs.ground(ground, _view_sector)
	var its_ground := _its_legs.ground(_dogs_ground, _dogs_sector)
	var its_pose := ModelledFigure.Pose.WALKING_BARKING if _barks() else walking
	_cast_modelled(canvas, _man, walking, _view_sector, ground)
	_cast_modelled(canvas, _dog, walking, _dogs_sector, its_ground, _dog_at, 9.0)
	# Back to front, the leash over the one further up the screen and under the nearer one.
	var dog_is_nearer := _dog_at.y > 0.0
	if not dog_is_nearer:
		_draw_modelled(canvas, _dog, its_pose, _dogs_sector, its_ground, _dog_at)
	else:
		_draw_modelled(canvas, _man, walking, _view_sector, ground)
	_draw_the_leash(canvas, ground, its_ground)
	if dog_is_nearer:
		_draw_modelled(canvas, _dog, its_pose, _dogs_sector, its_ground, _dog_at)
	else:
		_draw_modelled(canvas, _man, walking, _view_sector, ground)

func _draw_the_leash(canvas: CanvasItem, ground: float, its_ground: float) -> void:
	var on_the_ground := Vector2(0.0, -current_bob())
	var hand := Leash.HAND[_view_sector] + _man.off_his_ground(ModelledFigure.Pose.WALKING, _view_sector, ground)
	var collar := _dog_at + Leash.WALKED_COLLAR[_dogs_sector] \
			+ _dog.off_his_ground(ModelledFigure.Pose.WALKING, _dogs_sector, its_ground)
	Leash.draw_held(canvas, on_the_ground + hand, on_the_ground + collar)

## Takes the dog to where it is once he has covered `ground`: along with him, and where he has turned, round to its
## place ahead of him. A second ask for the same ground changes nothing, so his rim shows what he does.
func _bring_the_dog_along(ground: float) -> void:
	var its_place := _beside_him(_view_sector)
	if _his_ground == INF:
		_dog_at = its_place
		_dogs_sector = _view_sector
		_dogs_ground = ground + OUT_OF_STEP
		_his_ground = ground
		return
	var walked := ground - _his_ground
	_his_ground = ground
	if walked <= 0.0:
		# The same moment, or a new route that began again: the dog stays where it is.
		return
	var was := _dog_at
	_dog_at = _dog_at.move_toward(its_place, walked * COMES_ROUND)
	if _dog_at == was:
		_dogs_sector = _view_sector
		_dogs_ground += walked
		return
	var moved := event.facing_now() * walked + _dog_at - was
	_dogs_ground += moved.length()
	if moved.length() > 0.0:
		_dogs_sector = EightDirection.update(_dogs_sector, moved)
