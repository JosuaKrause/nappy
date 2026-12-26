class_name TrashKit
extends RefCounted
## **The garbage sacks and the litter, as pictures**: which there are, where the ground point lies on each and on its
## long shadow, and the ground each covers. The pictures are `art/illustrated/garbage/`, rendered from models
## (`docs/GRAPHICS.md`, "Garbage sacks and litter"), and their long shadows are beside them, so that a day with no
## garbage holds none of it.
##
## **A heap has two pictures**, one along a wall that runs across the screen and one along a wall that runs up it
## (`heap()`), and so has what the wind drifts together. No picture is mirrored, since each shadow falls one way.
##
## Data, with no scene: the pictures are named and never loaded here.

## The page the pictures are on.
const ATLAS_GROUP := &"garbage"

const SACK_FULL := &"sack_a"
const SACK_SUNK := &"sack_b"
const SACK_TORN := &"sack_torn"
const TWO_SACKS := &"sacks_two"
const SMALL_HEAP := &"heap_small"
const HEAP_WITH_BOARDS := &"heap_boards"
const LARGE_HEAP := &"heap_large"

const _PICTURES := "illustrated/garbage/%s"
const _SHADOWS := "illustrated/garbage/%s_shadow"

## What each of the sacks and heaps is: how large its picture is, where its ground point lies on the picture and on its
## shadow, the ground it covers from there, and how far from the wall that point stands so that its back leans on it.
const _STANDING: Dictionary[StringName, Array] = {
	&"sack_a": [Vector2(21.0, 30.0), Vector2(10.0, 23.0), Vector2(16.0, 6.0), Rect2(-8.0, -5.0, 16.0, 9.0), 11.0],
	&"sack_b": [Vector2(23.0, 24.0), Vector2(12.0, 16.0), Vector2(13.0, 7.0), Rect2(-9.0, -6.0, 17.0, 12.0), 11.0],
	&"sack_torn": [Vector2(22.0, 33.0), Vector2(11.0, 22.0), Vector2(14.0, 8.0), Rect2(-8.0, -7.0, 16.0, 16.0), 11.0],
	&"sacks_two": [Vector2(35.0, 32.0), Vector2(17.0, 24.0), Vector2(23.0, 6.0), Rect2(-14.0, -5.0, 29.0, 12.0), 15.0],
	&"heap_small_across": [Vector2(50.0, 39.0), Vector2(24.0, 27.0), Vector2(29.0, 8.0), Rect2(-21.0, -7.0, 44.0, 17.0), 14.0],
	&"heap_small_up": [Vector2(34.0, 47.0), Vector2(19.0, 31.0), Vector2(24.0, 15.0), Rect2(-16.0, -14.0, 27.0, 29.0), 16.0],
	&"heap_boards_across": [Vector2(50.0, 39.0), Vector2(25.0, 27.0), Vector2(32.0, 8.0), Rect2(-22.0, -7.0, 44.0, 17.0), 14.0],
	&"heap_boards_up": [Vector2(36.0, 41.0), Vector2(22.0, 31.0), Vector2(24.0, 15.0), Rect2(-16.0, -15.0, 26.0, 22.0), 16.0],
	&"heap_large_across": [Vector2(87.0, 56.0), Vector2(38.0, 38.0), Vector2(47.0, 10.0), Rect2(-36.0, -10.0, 82.0, 26.0), 20.0],
	&"heap_large_up": [Vector2(37.0, 74.0), Vector2(19.0, 43.0), Vector2(29.0, 24.0), Rect2(-16.0, -23.0, 31.0, 52.0), 17.0],
}

## **What she cannot walk through of a heap she cannot step over**, from its ground point: the sacks and the chair, and not the
## few things spilled before them, which lie flat. Only the large heap is one, as high as her shoulder.
const _SOLID: Dictionary[StringName, Array] = {
	&"heap_large_across": [Rect2(-36.0, -10.0, 62.0, 19.0), Rect2(26.0, -10.0, 19.0, 10.0)],
	&"heap_large_up": [Rect2(-16.0, -23.0, 31.0, 42.0), Rect2(-16.0, 19.0, 14.0, 6.0)],
}

## Whether garbage lies and stands in the city on `day`: from the day it begins to fall apart.
static func is_out_on(day: int) -> bool:
	return Tuning.degradation_for(day) > 0.0

## The picture of the heap `size` (`SMALL_HEAP`, `HEAP_WITH_BOARDS`, `LARGE_HEAP`) along a wall that runs up the
## screen where `runs_up`, and across it where not.
static func heap(size: StringName, runs_up: bool) -> StringName:
	return StringName("%s_%s" % [size, "up" if runs_up else "across"])

## The region of the picture `thing`, a sack, a heap or a piece of litter.
static func picture(thing: StringName) -> StringName:
	return StringName(_PICTURES % thing)

## The region of the long shadow of the sack or heap `thing`.
static func shadow(thing: StringName) -> StringName:
	return StringName(_SHADOWS % thing)

## Where the ground point lies on the picture of the sack or heap `thing`, in px from its top left corner.
static func ground_point(thing: StringName) -> Vector2:
	return _STANDING[thing][1]

## The box of the picture of the sack or heap `thing` round its ground point, which is taller than the ground it covers.
static func picture_box(thing: StringName) -> Rect2:
	return Rect2(-ground_point(thing), _STANDING[thing][0])

## The same on its shadow.
static func shadow_ground_point(thing: StringName) -> Vector2:
	return _STANDING[thing][2]

## The ground the sack or heap `thing` covers, from its ground point.
static func covers(thing: StringName) -> Rect2:
	return _STANDING[thing][3]

## What stops her of the sack or heap `thing`, from its ground point: empty for all but the large heap.
static func solid(thing: StringName) -> Array[Rect2]:
	var found: Array[Rect2] = []
	found.assign(_SOLID.get(thing, []))
	return found

## How far from the wall it leans on its ground point stands, in px.
static func from_the_wall(thing: StringName) -> float:
	return _STANDING[thing][4]
