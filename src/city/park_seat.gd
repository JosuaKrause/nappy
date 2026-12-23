class_name ParkSeat
extends RefCounted
## **The ground a park bench takes, for each way it may face**: what the model lays benches by. The pictures are `ParkKit`'s,
## and so is the ground point all of this is measured from, the middle of the bench.
##
## The feet are the render's (`covers` in `art/illustrated/park-benches/places.json`), and the suite holds them to it.

const SOUTH := &"south"
const EAST := &"east"
const WEST := &"west"
const NORTH := &"north"

## The ways a bench may face, each with its direction on the ground.
const FACES: Dictionary[StringName, Vector2] = {
	SOUTH: Vector2.DOWN, EAST: Vector2.RIGHT, WEST: Vector2.LEFT, NORTH: Vector2.UP,
}
const _FEET: Dictionary[StringName, Rect2] = {
	SOUTH: Rect2(-24.0, -6.8, 48.0, 12.0), EAST: Rect2(-10.5, -15.4, 18.6, 30.8),
	WEST: Rect2(-8.1, -15.4, 18.6, 30.8), NORTH: Rect2(-24.0, -5.2, 48.0, 12.0),
}
const _DRAWN: Dictionary[StringName, Rect2] = {
	SOUTH: Rect2(-25.0, -31.0, 50.0, 37.0), EAST: Rect2(-13.0, -34.0, 28.0, 50.0),
	WEST: Rect2(-15.0, -34.0, 28.0, 50.0), NORTH: Rect2(-25.0, -31.0, 50.0, 37.0),
}

## The ground the foot of the bench facing `way` stands on: what she walks round.
static func foot(way: StringName) -> Rect2:
	return _FEET[way]

## What the bench facing `way` is drawn over, with somebody on it.
static func drawn(way: StringName) -> Rect2:
	return _DRAWN[way]
