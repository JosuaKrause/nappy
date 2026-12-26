class_name UnshortenedGround
extends RefCounted
## **The ground before it is shortened up the screen, by one share**: a length running up the screen is seen at the
## share of its length, and one running across it whole. A place in the world is a place as seen (a tile is as high on
## the screen as it is wide), so what is meant to be the same in every direction is worked out here and shown by
## `seen()`: a car's turn is a circle here and an ellipse on the screen (`CarTurn`), and she covers as much ground in a
## second going up as going across while the screen shows her going slower (`Stroller`).
##
## Which share it is built with says what the lengths are of: a run has one for what movers cover and one for what the
## pictures show (`GroundRule`). A share of 1 shortens nothing, and every answer is then the px it was handed, to the bit.
##
## Arithmetic only, the same for every place: a point is stretched about the map's top edge, so only
## differences between two points are lengths on the ground.

## How much of its length ground running up the screen is seen at.
var _up_the_screen: float

func _init(up_the_screen: float) -> void:
	_up_the_screen = up_the_screen

## A place or a way as seen, on the ground.
func of_seen(seen_at: Vector2) -> Vector2:
	return Vector2(seen_at.x, seen_at.y / _up_the_screen)

## A place or a way on the ground, as seen.
func seen(on_the_ground: Vector2) -> Vector2:
	return Vector2(on_the_ground.x, on_the_ground.y * _up_the_screen)

## How long `length_seen`, seen running up the screen where `vertical` and across it otherwise, is on the ground.
func length_of_seen(vertical: bool, length_seen: float) -> float:
	return length_seen / _up_the_screen if vertical else length_seen

## How long `on_the_ground` is seen, running up the screen where `vertical` and across it otherwise.
func seen_length(vertical: bool, on_the_ground: float) -> float:
	return on_the_ground * _up_the_screen if vertical else on_the_ground

## How long a way as seen is on the ground: what a mover that went it has covered, and of a velocity as seen, how much
## ground it covers a second.
func length(way: Vector2) -> float:
	return of_seen(way).length()

## How far a mover heading `heading` on the screen is seen to go for each px of ground it covers: 1 across the screen,
## the share up it, between the two on a diagonal. Exactly 1 for every heading where the share is 1.
func pace(heading: Vector2) -> float:
	return heading.length() / length(heading) if heading != Vector2.ZERO else 1.0

## The heading on the ground of a mover seen heading `heading` on the screen, as long as that is.
func heading_of_seen(heading: Vector2) -> Vector2:
	return of_seen(heading) * pace(heading)

## The heading on the screen of a mover heading `on_the_ground`, as long as that is: `heading_of_seen()` back.
func heading_seen(on_the_ground: Vector2) -> Vector2:
	if on_the_ground == Vector2.ZERO:
		return Vector2.ZERO
	var shown := seen(on_the_ground)
	return shown * (on_the_ground.length() / shown.length())

## Where a mover that covers `covered` px of ground is seen to go, along `heading` on the screen. A heading shorter than
## one covers its own share of them, as a stick held part of the way walks her slower.
func step(heading: Vector2, covered: float) -> Vector2:
	return heading * (covered * pace(heading))
