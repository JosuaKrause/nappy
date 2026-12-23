class_name ParkKit
extends RefCounted
## **The park bench from four sides and who sits on it, as pictures**: the name of each, and the point of it that lies on
## the ground under the middle of the bench. The pictures are `art/illustrated/park-benches/` (`docs/GRAPHICS.md`, "The
## park's people"), and the long shadows are beside everybody else's.
##
## **Data, with no scene and no choice**: the pictures are named and never loaded, and nothing draws them yet. Where a bench
## stands and which way it faces is the park's layout's, and the step that lays one is
## docs/todo/2026-12-22-minty-ibis/benches-trees-and-people.md.
##
## **They are laid in one order**: the bench, the coat in the person's color, the hands and legs, the head, and what of the
## bench stands before the person. Under them lies one shadow of the bench and the person together. Who sits facing south
## is `ParkPersonLook`'s, on the same ground point, and nothing of the bench stands before them.
##
## The numbers are the render's (`places.json` beside the pictures), and the suite holds this table to them.

const _PICTURES := "illustrated/park-benches/%s"
const _SHADOWS := "illustrated/long-shadows/bench_%s"

## Where the middle of the bench lies on the ground, on every picture of the bench, of who sits there and of a shadow, in px
## from the top left corner.
const BENCH_GROUND := Vector2(25.0, 34.0)
const SITTER_GROUND := Vector2(21.0, 24.0)
const SHADOW_GROUND := Vector2(36.0, 15.0)

## The sides who sits is seen from here. South is `ParkPersonLook`'s.
const SIDES: Array[StringName] = [ParkPersonLook.EAST, ParkPersonLook.WEST, ParkPersonLook.NORTH]

# Where the middle of the head is from the ground point, in px, facing east and away from the viewer. Facing west it is
# east's to the other side.
const _HEAD_FACING_EAST: Dictionary[StringName, Vector2] = {
	&"rests": Vector2(-3.0, -21.0), &"leans": Vector2(5.0, -20.0), &"crosses": Vector2(-3.0, -21.0),
	&"to_lean_1": Vector2(-1.0, -22.0), &"to_lean_2": Vector2(1.0, -21.0), &"to_lean_3": Vector2(3.0, -21.0),
	&"to_cross_1": Vector2(-3.0, -21.0), &"to_cross_2": Vector2(-3.0, -21.0), &"to_cross_3": Vector2(-3.0, -21.0),
}
const _HEAD_FACING_NORTH: Dictionary[StringName, Vector2] = {
	&"rests": Vector2(0.0, -20.0), &"leans": Vector2(0.0, -23.0), &"crosses": Vector2(0.0, -20.0),
	&"to_lean_1": Vector2(0.0, -21.0), &"to_lean_2": Vector2(0.0, -22.0), &"to_lean_3": Vector2(0.0, -23.0),
	&"to_cross_1": Vector2(0.0, -20.0), &"to_cross_2": Vector2(0.0, -20.0), &"to_cross_3": Vector2(0.0, -20.0),
}

## The whole bench, facing `way`.
static func bench(way: StringName) -> StringName:
	return StringName(_PICTURES % "bench_%s" % way)

## What of the bench stands before who sits on it: the near arm rest from a side, the back rest from behind. Nothing does
## from the front, and there the name is empty.
static func before_the_sitter(way: StringName) -> StringName:
	return &"" if way == ParkPersonLook.SOUTH else StringName(_PICTURES % "bench_%s_before" % way)

## The coat of who sits facing `way` in `pose`, in grays for a tint. `up` is with the chest up, which there is a picture of
## in the three ways of sitting and not on the way between them.
static func coat(way: StringName, pose: StringName, up: bool) -> StringName:
	var breath := "_in" if up and not ParkPersonClock.is_on_the_way(pose) else ""
	return StringName(_PICTURES % "sitter_%s_%s%s_coat" % [way, pose, breath])

## The hands, legs and shoes of `who`.
static func trim(way: StringName, pose: StringName, who: StringName) -> StringName:
	return StringName(_PICTURES % "sitter_%s_%s_trim_%s" % [way, pose, who])

## The head of `who`, a grown-up, looking as `look` says (`ParkPersonClock.look()`). From behind no blink shows. From a
## side it is the head they stand with.
static func head(way: StringName, who: StringName, look: StringName) -> StringName:
	if way != ParkPersonLook.NORTH:
		return StringName("illustrated/park-people/head_%s_%s_%s" % [way, who, look])
	var seen := ParkPersonClock.AHEAD if look == ParkPersonClock.EYES_SHUT else look
	return StringName(_PICTURES % "head_north_%s_%s" % [who, seen])

## Where the middle of the head is from the ground point in `pose`, in px, the chest down.
static func head_at(way: StringName, pose: StringName) -> Vector2:
	if way == ParkPersonLook.NORTH:
		return _HEAD_FACING_NORTH[pose]
	var east := _HEAD_FACING_EAST[pose]
	return Vector2(-east.x, east.y) if way == ParkPersonLook.WEST else east

## The long shadow of the bench facing `way`, with somebody on it in `pose`, or alone where `pose` is empty. On the way
## between two ways of sitting it is that of the nearest pose there is one of, as `ParkPersonLook.cast_on()` has it.
static func shadow(way: StringName, pose: StringName) -> StringName:
	if pose == &"":
		return StringName(_SHADOWS % way)
	var seated := pose
	if ParkPersonClock.is_on_the_way(pose):
		seated = ParkPersonClock.LEANS if pose.begins_with("to_lean") else ParkPersonClock.RESTS
	return StringName(_SHADOWS % "%s_%s" % [way, seated])
