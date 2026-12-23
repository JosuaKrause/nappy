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
## the escape is laid again. A window of a ground floor has loops of its own: the fire in the room, the bars before it,
## and before them the flame that licks out between them, in one picture as well.
##
## **Heavy stone stays whole round its fire.** A window with stone laid round it burns with loops that have no frame, no
## sill and no soot of their own, only the light, the room and the flame, so the burnt stone under them shows; and an
## entrance's loop is what its doorway shows and nothing of the stone (`entrance()`).
##
## The models' own numbers lie beside the pictures (`places.json`, `places_stone.json`), and the suite holds this table
## to them.

## The atlas page all of its pictures are on.
const ATLAS_GROUP := &"front_fire"

## How many pictures every loop has. The last goes on into the first.
const FRAMES := 8

const _FOLDER := "illustrated/front-fire/"

## How a window burns: with one of two tall flames, which rise over the window of the floor above, with a small one
## that stays inside its bay and a little to the east of it, or only in the room.
enum Flame { TALL, TALL_TOO, SMALL, INSIDE }

## How far over the wall's head the middle of a burning hole in the roof lies, in px, where nothing on the roof is
## in its way.
const HOLE_OVER_THE_HEAD := 48.0
# From where to where the middle of the hole lies east of a top window's bay for its tall flames to run into the
# fire on the roof, with some px to spare: they lean east, so it reaches into the next bay.
const _MEETS_FROM := 8.0
const _MEETS_TO := 96.0

## The windows that burn each in its own way: one of an upper floor, a tall one, and one of a ground floor behind its
## bars; and the first and the third again where stone is laid round them (`CityKit.surround()`) or an entrance belongs
## to them (`CityKit.Part.window_place()`), whatever that stone is.
enum Opening { PLAIN, TALL, BARRED, IN_STONE, BARRED_IN_STONE }

## A loop: the name its pictures share, and the point on each that is put in place.
class Loop extends RefCounted:
	var _name := ""
	var _point := Vector2.ZERO

	func _init(name: String, point: Vector2) -> void:
		_name = name
		_point = point

	## The region of picture number `frame`, counted round the loop.
	func picture(frame: int) -> StringName:
		return StringName("%s%s_%d" % [_FOLDER, _name, posmod(frame, FRAMES)])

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
const _WINDOW_IN_STONE_POINTS: Dictionary[Flame, Vector2] = {
	Flame.TALL: Vector2(-1.0, 149.0), Flame.TALL_TOO: Vector2(-1.0, 149.0), Flame.SMALL: Vector2(-1.0, 99.0),
	Flame.INSIDE: Vector2(-1.0, 70.0),
}

## A window of `CityKit.window()`.
static func window(which: Opening, flame: Flame) -> Loop:
	match which:
		Opening.TALL:
			return Loop.new("window_tall_" + _FLAMES[flame], _TALL_WINDOW_POINTS[flame])
		Opening.BARRED:
			return Loop.new("window_barred_" + _FLAMES[flame], _WINDOW_POINTS[flame])
		Opening.IN_STONE:
			return Loop.new("window_open_" + _FLAMES[flame], _WINDOW_IN_STONE_POINTS[flame])
		Opening.BARRED_IN_STONE:
			return Loop.new("window_open_barred_" + _FLAMES[flame], _WINDOW_IN_STONE_POINTS[flame])
	return Loop.new("window_" + _FLAMES[flame], _WINDOW_POINTS[flame])

## Whether a window that shows `look` is left out of a fire: its boards, or the cage round its cooling machine on a ground
## floor, stand out past the burnt frame, so a loop laid over them would show them unburnt at its edges.
static func leaves_out(look: CityKit.WindowLook, on_the_ground_floor: bool) -> bool:
	return look in [CityKit.WindowLook.BOARDED, CityKit.WindowLook.SEALED] \
			or on_the_ground_floor and CityKit.has_a_machine(look)

## The flame a window right under the roof has beside a burning hole there, `hole_from_the_bay` px east of the west end
## of the window's bay: `flame`, or the small one where a tall one would run over the fire in the hole and the two would
## read as one. It holds for the top floor of every house, whose head is as near to its windows on one floor as on three.
static func beside_the_hole(flame: Flame, hole_from_the_bay: float) -> Flame:
	if flame == Flame.INSIDE or hole_from_the_bay < _MEETS_FROM or hole_from_the_bay > _MEETS_TO:
		return flame
	return Flame.SMALL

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

const _ENTRANCES: Dictionary[CityKit.Entrance, String] = {
	CityKit.Entrance.WITH_A_VASE: "vase", CityKit.Entrance.FRAMING_THE_WINDOW: "framed",
	CityKit.Entrance.UNDER_A_FACE: "face",
}
const _ENTRANCE_POINTS: Dictionary[CityKit.Entrance, Vector2] = {
	CityKit.Entrance.WITH_A_VASE: Vector2(-48.0, 51.0), CityKit.Entrance.FRAMING_THE_WINDOW: Vector2(-47.0, 50.0),
	CityKit.Entrance.UNDER_A_FACE: Vector2(-47.0, 42.0),
}

## The hall burning behind the doors of `CityKit.entrance()`, one leaf gone and none of the boards yet that are nailed
## across the burnt one's doorway afterwards. The stone round the doorway is no part of the loop.
static func entrance(which: CityKit.Entrance) -> Loop:
	return Loop.new("entrance_" + _ENTRANCES[which], _ENTRANCE_POINTS[which])

## A burning hole in the roof, with its smoke. Its point is the middle of the hole.
static func roof() -> Loop:
	return Loop.new("roof", Vector2(33.0, 91.0))
