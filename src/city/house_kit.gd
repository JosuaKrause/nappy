class_name HouseKit
extends RefCounted
## **The modelled parts a house is put together from**: the name each has in the `buildings` atlas group and
## where in its picture its ground point lies, the west end of its bay on the line of its floor. A bay and a
## floor are 64 px (`FrontGrid`). Numbers and names only; `Building` decides which part goes where and
## `FrontDrawer.part()` draws it. The numbers are those of `parts.json` and `front.json` beside the renders
## (docs/evidence/azure-lynx-all-the-fronts-2026-12-19, quiet-gecko-roofs-and-water-tower-2026-12-19 and
## sandy-penguin-the-ground-2026-12-19).

const FRONT := "illustrated/house-fronts/"
const ROOF := "illustrated/house-roofs/"

## The ground point of a front's part, by the beginning of its name: the first that fits is taken.
const _FEET: Dictionary[String, Vector2] = {
	"cornice": Vector2(0, 12), "plinth": Vector2(0, 12), "course": Vector2(0, 68),
	"door_burnt": Vector2(0, 90), "door_": Vector2(0, 84), "her_door": Vector2(0, 84),
	"her_garden_east": Vector2(0, 116), "her_garden_west": Vector2(4, 116), "her_steps": Vector2(0, 64),
	"window_burnt": Vector2(0, 90), "window_tall_burnt": Vector2(0, 90), "window_": Vector2(0, 66),
	"escape_landing": Vector2(0, 68), "escape_roof": Vector2(-40, 96), "escape_": Vector2(-8, 44),
	"pipe": Vector2(0, 64), "portico": Vector2(-8, 92), "shop_burnt": Vector2(8, 96), "shop_": Vector2(8, 80),
}
## What the shops sell, by the number a shop rolls.
const SHOPS: Array[String] = ["grocer", "cafe", "pharmacy", "signs", "bread"]
const DOORS: Array[String] = ["green", "black", "blue"]
const DARK_ROOMS: Array[String] = ["plant", "drawn", "cat", "flowers", "drawn", "cooler", "plant"]
const LIT_ROOMS: Array[String] = ["lamp", "kitchen", "books", "blind", "flowers"]
## The rooms of a window a fire escape's landing hangs under: nothing stands out of those.
const FLAT_DARK_ROOMS: Array[String] = ["plant", "drawn", "cat"]
const FLAT_LIT_ROOMS: Array[String] = ["lamp", "kitchen", "books", "blind"]

## Where a rain pipe's picture begins, from the west and from the east end of the house.
const PIPE_WEST := -4.0
const PIPE_EAST := -12.0

## A thing that stands on a roof: where its foot's middle is in its picture, and the ground its foot covers
## round that point.
class RoofThing extends RefCounted:
	var _foot: Vector2
	var _covers: Rect2

	func _init(foot_at: Vector2, west: float, north: float, east: float, south: float) -> void:
		_foot = foot_at
		_covers = Rect2(west, north, east - west, south - north)

	func foot() -> Vector2:
		return _foot

	func covers() -> Rect2:
		return _covers

## The things of a roof, by the name of their picture.
static var _roof_things: Dictionary[StringName, RoofThing] = {
	&"water_tower": RoofThing.new(Vector2(30, 99), -26, -17, 26, 17),
	&"chimney": RoofThing.new(Vector2(22, 39), -19, -5, 19, 7),
	&"chimney_small": RoofThing.new(Vector2(16, 35), -13, -5, 13, 7),
	&"skylight_long": RoofThing.new(Vector2(29, 21), -27, -12, 27, 13),
	&"skylight_small": RoofThing.new(Vector2(19, 19), -17, -10, 17, 11),
	&"stair_house": RoofThing.new(Vector2(34, 61), -30, -16, 30, 21),
	&"air_handler": RoofThing.new(Vector2(28, 39), -25, -10, 43, 10),
	&"condenser": RoofThing.new(Vector2(19, 30), -17, -7, 14, 7),
	&"blower_a": RoofThing.new(Vector2(18, 34), -16, -7, 16, 7),
	&"mushroom": RoofThing.new(Vector2(17, 25), -13, -7, 13, 9),
	&"flues": RoofThing.new(Vector2(17, 36), -15, -5, 15, 5),
	&"pipe_run": RoofThing.new(Vector2(25, 28), -23, -5, 23, 5),
}

static func front(part: String) -> StringName:
	return StringName(FRONT + part)

static func roof(part: String) -> StringName:
	return StringName(ROOF + part)

static func roof_thing(thing: StringName) -> RoofThing:
	return _roof_things[thing]

## Every picture that stands on a roof and casts its outline.
static func roof_pictures() -> Array[StringName]:
	var all: Array[StringName] = []
	for thing in _roof_things:
		all.append(roof(thing))
	return all

## The ground point of the front's part `part` in its picture.
static func foot_of(part: String) -> Vector2:
	for start in _FEET:
		if part.begins_with(start):
			return _FEET[start]
	push_error("HouseKit: no ground point for '%s'" % part)
	return Vector2.ZERO
