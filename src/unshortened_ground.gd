class_name UnshortenedGround
extends RefCounted
## **The ground as it lies, before the camera shortens it**: the camera looks down at the city at a slant, so
## ground running up the screen is seen at `UP_THE_SCREEN` of its length while ground running across it is seen
## whole. A place in the world is a place as seen (a tile is as high on the screen as it is wide), so a shape that
## is round or square on the ground is worked out here and shown by `seen()`: a car's turn is a circle here and an
## ellipse on the screen (`CarTurn`).
##
## Arithmetic only, the same for every place: a point is stretched about the map's top edge, so only
## differences between two points are lengths on the ground.

## How much of its length ground running away from the camera is seen at.
const UP_THE_SCREEN := 0.643

## A place or a way as seen, on the ground.
static func of_seen(seen_at: Vector2) -> Vector2:
	return Vector2(seen_at.x, seen_at.y / UP_THE_SCREEN)

## A place or a way on the ground, as seen.
static func seen(on_the_ground: Vector2) -> Vector2:
	return Vector2(on_the_ground.x, on_the_ground.y * UP_THE_SCREEN)

## How long `length`, seen running up the screen where `vertical` and across it otherwise, is on the ground.
static func length_of_seen(vertical: bool, length: float) -> float:
	return length / UP_THE_SCREEN if vertical else length

## How long `length` on the ground is seen, running up the screen where `vertical` and across it otherwise.
static func seen_length(vertical: bool, length: float) -> float:
	return length * UP_THE_SCREEN if vertical else length
