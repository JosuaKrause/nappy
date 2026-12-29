class_name BodyPiece
extends RefCounted
## **One solid piece of a row's body**: the ground it covers as seen on each kind of street, from the
## scene's own middle. A value: nothing changes it once it exists, so every row and copy that holds it
## shares it.
##
## **Almost every row is one piece at the origin** (`whole()`), which is what `BodySpec.pieces()` answers for a
## row that declares none. The list exists for the one scene that leaves real ground open inside its own span: a
## crash is two cars across the road, and a body spanning the whole street would be a wall where the picture
## shows a way through on each sidewalk.
##
## **The pieces are a subset of the body's shape.** `EventDef.validate()` refuses a piece reaching
## past the shape's own reach, so `BodySpec.obstructs_within()` stays an upper bound on every body
## the row puts down, and every planner can read that one disc without knowing pieces exist.
##
## **Two grounds, because a scene has a picture for each kind of street**, and the camera shortens what lies up the
## screen: a car across a street running up is as long as it is, and one across a street running across is not.

## Its middle and its shape on a street running up the screen, and on one running across it.
var _middle_up := Vector2.ZERO
var _shape_up: GroundShape = null
var _middle_across := Vector2.ZERO
var _shape_across: GroundShape = null
## Whether it lies as its street does, along the row's own spine, rather than as it is seen.
var _lies_as_its_street := false

## The one piece of a row that declares none: `shape` at the origin, its spine the row's.
static func whole(shape: GroundShape) -> BodyPiece:
	var made := BodyPiece._made(Vector2.ZERO, shape, Vector2.ZERO, shape)
	made._lies_as_its_street = true
	return made

## A piece solid on the rectangle `up` on a street running up the screen and `across` on one running across it, both as
## seen, from the scene's middle.
static func covering(up: Rect2, across: Rect2) -> BodyPiece:
	return BodyPiece._made(up.get_center(), GroundShape.rect(up.size * 0.5),
			across.get_center(), GroundShape.rect(across.size * 0.5))

## Somebody who stands at `up` on a street running up the screen and at `across` on one running across it, solid
## `radius` round his feet.
static func somebody_at(up: Vector2, across: Vector2, radius: float) -> BodyPiece:
	return BodyPiece._made(up, GroundShape.point(radius), across, GroundShape.point(radius))

static func _made(up: Vector2, shape_up: GroundShape, across: Vector2, shape_across: GroundShape) -> BodyPiece:
	if shape_up == null or shape_across == null:
		push_error("a body piece is made with a shape to collide and cast its shadow as")
	var made := BodyPiece.new()
	made._middle_up = up
	made._shape_up = shape_up
	made._middle_across = across
	made._shape_across = shape_across
	return made

## Where its middle is from the scene's, on a street running up the screen where `runs_up`.
func middle_on(runs_up: bool) -> Vector2:
	return _middle_up if runs_up else _middle_across

## The `GroundShape` it collides and casts its shadow as there.
func shape_on(runs_up: bool) -> GroundShape:
	return _shape_up if runs_up else _shape_across

## Whether its spine is the row's own on its street (`whole()`). Any other lies as it is seen.
func lies_as_its_street() -> bool:
	return _lies_as_its_street

## The furthest it reaches from the scene's own middle, on the worse of the two streets: what `BodySpec.solid_reach()`
## maximises and what `EventDef.validate()` holds inside the body's own reach.
func reach() -> float:
	return maxf(_reach_on(true), _reach_on(false))

func _reach_on(runs_up: bool) -> float:
	var shape := shape_on(runs_up)
	if shape.is_rect():
		return (middle_on(runs_up).abs() + shape.rect_half_extents()).length()
	return middle_on(runs_up).length() + shape.reach()
