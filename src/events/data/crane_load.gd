class_name CraneLoad
extends RefCounted
## **What hangs from the hook of the crane that shuts a street** (`StreetFilling.crane()`): the water tank with its ropes, and the
## shadow it draws over the street, each a loop of pictures of a model that swings (`art/illustrated/crane-load/`;
## `docs/GRAPHICS.md`, "The crane"). One loop is one swing, as long as a pendulum on a rope of that length takes, and goes over
## into itself.
##
## *(Inbox #2800 in brisk-alpaca: "Have the water tower swing a bit or something like that"; inbox #2824 in bouncy-bunny: "we
## could also make the movement even more subtle".)*
##
## The pictures hold numbers in place of colors (`AtlasLibrary.material_of()`). Data, with no scene: they are named and never loaded.

const _FOLDER := "illustrated/crane-load/"
const _PICTURES := 84


## The pictures of one loop and where the middle of the street lies on them.
class Loop extends RefCounted:
	var _named: String
	var _page: StringName
	var _middle: Vector2

	func _init(named: String, page_of_it: StringName, on_the_picture: Vector2) -> void:
		_named = _FOLDER + named
		_page = page_of_it
		_middle = on_the_picture

	## The number of its picture at `seconds` on the crane's clock, from 0.
	func number_at(seconds: float) -> int:
		return posmod(floori(seconds / StreetLoop.SECONDS_A_PICTURE), _PICTURES)

	func picture(number: int) -> StringName:
		return StringName("%s_%02d" % [_named, number])

	## The atlas group that holds them all.
	func page() -> StringName:
		return _page

	## The point of every canvas, from the top left, that lies on the middle of the street.
	func middle() -> Vector2:
		return _middle


static var _tank := Loop.new("load", &"crane_load", Vector2(79.0, 244.0))
static var _shade := Loop.new("shadow", &"crane_load_shadow", Vector2(144.0, 81.0))


## The tank, its slings, the hook and the ropes.
static func tank() -> Loop:
	return _tank


## What it shades of the street, but for what the crane's own shadow covers already.
static func shadow() -> Loop:
	return _shade


## One swing, in seconds.
static func lasts() -> float:
	return _PICTURES * StreetLoop.SECONDS_A_PICTURE
