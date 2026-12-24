class_name HerCrossing
extends RefCounted
## **One crosswalk near her, as ground she may go over**: where it is, from when she has the right to it, and whether she
## wants to cross there. `CrosswalkWish` works it out once a tick from where she stands, how she walks and her light, and
## `WayPastHer` asks a vehicle's own way against it. It is about her alone: no vehicle and no way is known here.

var _paint: Rect2
var _ground: Rect2
var _hers_in: float
var _wants: bool
var _is_on_it: bool
var _runs_up: bool

## The crosswalk's own `paint`; the road she may go over there, as far along the street as she is while she walks it
## (`ground`), over a street that `runs_up` the screen or across it; the seconds until she has the right to it (`hers_in`, `INF` for never); whether she wants to
## cross there; and whether she is on its road or walks to it, as against standing at the curb.
func _init(paint: Rect2, ground: Rect2, runs_up: bool, hers_in: float, wants: bool, is_on_it: bool) -> void:
	_paint = paint
	_ground = ground
	_runs_up = runs_up
	_hers_in = hers_in
	_wants = wants
	_is_on_it = is_on_it

func ground() -> Rect2:
	return _ground

## The crosswalk alone, without the road beside it she comes to as she cuts a corner.
func paint() -> Rect2:
	return _paint

## The same with all of `her` on it as far along the street as she is, while she walks it or walks to it: her stroller past
## its end is in the way of a vehicle that has only just left it.
func ground_with(her: HerGround) -> Rect2:
	if not _is_on_it:
		return _ground
	var along := Vector2.DOWN if _runs_up else Vector2.RIGHT
	var whole := _ground
	for circle in her.circles():
		var middle := nearest_to(Vector2(circle.x, circle.y)) * (Vector2.ONE - along) + Vector2(circle.x, circle.y) * along
		whole = whole.expand(middle - along * circle.z).expand(middle + along * circle.z)
	return whole

func runs_up() -> bool:
	return _runs_up

## In how many seconds she has the right to it against a vehicle: at once against one that `turns_onto_it` out of another
## street, which has no light of its own there and gives no whole horn.
func seconds_until_hers(turns_onto_it: bool) -> float:
	return 0.0 if turns_onto_it else _hers_in

func wants_to_cross() -> bool:
	return _wants

func steps_out() -> bool:
	return _is_on_it

## Where on it the place nearest `from` is.
func nearest_to(from: Vector2) -> Vector2:
	return from.clamp(_ground.position, _ground.end)
