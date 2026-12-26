class_name LooseDogLook
extends DogLook
## The dog nobody holds, running, drawn from its model, and the leash it drags: from its collar past its legs to the
## ground, and along the ground behind it.
##
## Read against `DogWalkerLook`, which draws the leash tight between two bodies: that is the span it owns and the
## reason to cross the street. Here the same leash trails behind one body, and the difference between the two
## pictures is the whole event.
##
## **What lies on the ground lies where the dog ran** (`EventTrail`), so it follows it round a corner late. Each bound
## swings the part that hangs, and so what lies behind snakes by as much, less and less toward its end. All of it is
## the ground covered, so a paused game holds it.

## How many places the part on the ground is laid through, and how far apart they are in px. With the loop at its end
## it reaches as far back as the row trails (`LookSpec.trails_behind()`).
const PLACES := 9
const APART := 2.0
## How far to either side a bound swings the leash, in px.
const SWINGS := 2.0

var _dog := ModelledFigure.loose_dog()
var _legs := ModelledFigure.Legs.new()
var _trail: EventTrail

## Handed, as its event is set up, what every look is handed and the ground the event covered.
func _init(owner: EventInstance, look: LookSpec, body: BodySpec, drawer: EventDrawer,
		skip_draw: bool, drawn_view: DrawnView, trail: EventTrail) -> void:
	super(owner, look, body, drawer, skip_draw, drawn_view)
	_trail = trail

## The box about its feet the leash is drawn in, whichever way the dog came: `trails` px all round.
static func box(trails: float) -> Rect2:
	return Rect2(-trails, -trails, trails * 2.0, trails * 2.0)

## Overrides EventLook._front_box.
func _front_box() -> Rect2:
	return box(_look.trails_behind())

## Overrides EventLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	select_view(event.facing_now())
	var running := ModelledFigure.Pose.RUNNING
	# Never starts again with a new route, as the distance along one does.
	var ran := DrawnStep.between_ticks(_trail.ground_covered(), event.covered_in_the_last_tick(), _into_the_tick) \
			if _trail != null else _ground_drawn(_dog, running)
	var covered := _legs.ground(ran, _view_sector)
	var bound := TAU * _dog.into_a_cycle(running, _view_sector, covered)
	var on_the_ground := Vector2(0.0, -current_bob())
	_cast_modelled(canvas, _dog, running, _view_sector, covered)
	var lies := _lies_along(bound)
	for i in lies.size():
		lies[i] += on_the_ground
	Leash.draw_lying(canvas, lies)
	_draw_modelled(canvas, _dog, ModelledFigure.Pose.RUNNING_BARKING if _barks() else running, _view_sector, covered)
	var collar := Leash.LOOSE_COLLAR[_view_sector] - Vector2(0.0, Leash.RUNNING_BOB * sin(bound + 0.3))
	Leash.draw_hanging(canvas, _view_sector, on_the_ground + collar, lies[0], lies[0].direction_to(lies[1]))

## The places the part on the ground lies through, from the dog: from where it comes down beside the hind legs, onto
## the line the dog ran. `bound` is how far into its bounds the dog is, in radians.
func _lies_along(bound: float) -> PackedVector2Array:
	var comes_down := Leash.ON_THE_GROUND[_view_sector]
	var way := EightDirection.way(_view_sector)
	var first := maxf(-comes_down.dot(way), 0.0)
	var beside := comes_down + way * first
	var lies := PackedVector2Array()
	for k in PLACES:
		var back := first + k * APART
		var left := 1.0 - float(k) / PLACES
		var swing := SWINGS * left * sin(bound - TAU * k * APART / _dog.ground_a_cycle(ModelledFigure.Pose.RUNNING, _view_sector))
		lies.append(_ran_past(back) + beside * left + way.orthogonal() * swing)
	return lies

## Where the dog was `back` px of ground ago, from where it is: straight behind it with no trail.
func _ran_past(back: float) -> Vector2:
	if _trail == null:
		return -event.facing_now() * back
	return _trail.place_back(back) - event.global_position
