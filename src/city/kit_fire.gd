class_name KitFire
extends RefCounted
## **The fire in the openings of a front put together from `CityKit`**: for each part that burns the loop of
## pictures it burns with (`Loop`), and where the part's ground point lies on them. The pictures are
## `art/illustrated/front-fire/` (`docs/GRAPHICS.md`, "The fire in the new fronts").
##
## **Data, with no scene and no choice**: the pictures are named and never loaded. Which windows burn, with which
## flame, and in what order they are drawn is the house's fire's, and the step that draws one has it in
## docs/todo/2026-12-14-sandy-penguin/plan.md (section 13).
##
## **A loop is laid with its point on the ground point of the part it burns in**, over the whole part: the light on
## the wall, the burnt frame, the fire in the room and the flame are one picture. The burnt frame has the low soot
## of a floor under the roof's ledge, since a fire's own smoke stands where the rest would be, so **one loop serves
## a window on every floor**, that of a house of one floor among them, and one behind a fire escape's landing, over which
## the escape is laid again. A window of a ground floor burns with the same loops and has its bars laid over them
## (`bars()`).
##
## The models' own numbers lie beside the pictures (`places.json`), and the suite holds this table to them.

## How many pictures a loop has. The last goes on into the first.
const FRAMES := 8

const _FOLDER := "illustrated/front-fire/"

## How a window burns: with one of two tall flames, which rise over the window of the floor above, with a small one
## that stays inside its bay and a little to the east of it, or only in the room.
enum Flame { TALL, TALL_TOO, SMALL, INSIDE }

## A loop: the name its pictures share, and the point on each that is put in place.
class Loop extends RefCounted:
	var _name := ""
	var _point := Vector2.ZERO
	var _frames := FRAMES

	func _init(name: String, point: Vector2, frames := FRAMES) -> void:
		_name = name
		_point = point
		_frames = frames

	## The region of picture number `frame`, counted round the loop.
	func picture(frame: int) -> StringName:
		return StringName(_FOLDER + _name + ("_%d" % posmod(frame, _frames) if _frames > 1 else ""))

	## How many pictures it has: one where it stands still.
	func frames() -> int:
		return _frames

	## Where the ground point of what burns lies on every one of its pictures, in px from the top left corner.
	func ground_point() -> Vector2:
		return _point

const _FLAMES: Dictionary[Flame, String] = {
	Flame.TALL: "a", Flame.TALL_TOO: "b", Flame.SMALL: "c", Flame.INSIDE: "alight",
}
const _WINDOW_POINTS: Dictionary[Flame, Vector2] = {
	Flame.TALL: Vector2(-1.0, 149.0), Flame.TALL_TOO: Vector2(-1.0, 149.0), Flame.SMALL: Vector2(-1.0, 99.0),
	Flame.INSIDE: Vector2(-1.0, 71.0),
}
const _TALL_WINDOW_POINTS: Dictionary[Flame, Vector2] = {
	Flame.TALL: Vector2(-1.0, 140.0), Flame.TALL_TOO: Vector2(-1.0, 140.0), Flame.SMALL: Vector2(-1.0, 90.0),
	Flame.INSIDE: Vector2(-1.0, 70.0),
}

## A window of `CityKit.window()`, a tall one or any other.
static func window(tall: bool, flame: Flame) -> Loop:
	if tall:
		return Loop.new("window_tall_" + _FLAMES[flame], _TALL_WINDOW_POINTS[flame])
	return Loop.new("window_" + _FLAMES[flame], _WINDOW_POINTS[flame])

## The bars of a ground floor's window, black before the fire: one picture, over the loop of the window.
static func bars() -> Loop:
	return Loop.new("bars", Vector2(-19.0, 52.0), 1)

## A house's door, whichever `CityKit.door()` it is.
static func door() -> Loop:
	return Loop.new("door", Vector2(0.0, 143.0))

## A shop, whatever it sells and however it stands (`CityKit.shop()`).
static func shop() -> Loop:
	return Loop.new("shop", Vector2(0.0, 143.0))

## What is open between the two columns of `CityKit.portico()`: the hall burning behind its doors. The portico itself
## stands before it and is no part of the loop.
static func porch() -> Loop:
	return Loop.new("porch", Vector2(-40.0, 55.0))

## A burning hole in the roof, with its smoke. Its point is the middle of the hole.
static func roof() -> Loop:
	return Loop.new("roof", Vector2(33.0, 91.0))
