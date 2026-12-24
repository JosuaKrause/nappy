class_name StreetLoop
extends RefCounted
## **What shuts a street from house to house and never stands still, rendered from a model as a loop of pictures**, one
## row a thing (`of()`): how long its ground is along its street, and for each of the four streets it may stand on, one
## running across the screen or up it, with a road or without one, its pictures, its long shadow and where the middle of its
## ground lies on both. The pictures are at 25 px to a metre, beside her (`art/illustrated/burst-water-main/`;
## `docs/GRAPHICS.md`, "The burst water main").
##
## **Its place is the middle of the ground it shuts**, which is not the middle of what one sees: the water runs off to one
## side of the break. So its body is a rectangle round its own middle, as wide as its street (`half_extents()`).
##
## Its pictures hold numbers in place of colors (`AtlasLibrary.material_of()`), as 96 pictures of a whole street would
## otherwise take 23 megabytes.
##
## Data, with no scene: the pictures are named and never loaded.

## How long one picture stands: 20 a second, the pace of everything that moves by itself in a model's pictures.
const SECONDS_A_PICTURE := 0.05
const _FOLDER := "illustrated/burst-water-main/"


## Its pictures on one kind of street.
class Loop extends RefCounted:
	var _named: String
	var _middle: Vector2
	var _stands_below: float
	var _pictures: Array[String] = []

	func _init(named: String, on_the_picture: Vector2, stands_below: float, pictures: int) -> void:
		_named = _FOLDER + named
		_middle = on_the_picture
		_stands_below = stands_below
		for n in pictures:
			_pictures.append("%s_%02d" % [_named, n])

	## The number of the picture at `seconds` on its own clock, from 0.
	func number_at(seconds: float) -> int:
		return posmod(floori(seconds / SECONDS_A_PICTURE), _pictures.size())

	func picture(number: int) -> String:
		return _pictures[number]

	func pictures() -> Array[String]:
		return _pictures

	## One round of it, in seconds.
	func lasts() -> float:
		return _pictures.size() * SECONDS_A_PICTURE

	## The one shadow of the whole loop.
	func shadow() -> StringName:
		return StringName(_named + "_shadow")

	## The point of every canvas here, the shadow's too, from the top left, that lies on the middle of its ground.
	func middle() -> Vector2:
		return _middle

	## How far below the middle of its ground it is sorted against her and everything else that stands on the street.
	func stands_below() -> float:
		return _stands_below


var _look: EventDef.Look
## How long its ground is along a street running across and along one running up, in px as seen.
var _long_across: float
var _long_up: float
## Its loops by the street: across, up, across with no road, up with no road.
var _loops: Array[Loop] = []


func _init(look_of_it: EventDef.Look, long_across: float, long_up: float, loops: Array[Loop]) -> void:
	_look = look_of_it
	_long_across = long_across
	_long_up = long_up
	_loops = loops


static var _every: Dictionary[StringName, StreetLoop] = _make_all()


## The ground of the burst water main is the torn road and the water one cannot see through: from 59 px left of the break
## to 95 right of it across the screen, and from 86 above it to 46 below up the screen.
static func _make_all() -> Dictionary[StringName, StreetLoop]:
	return {
		&"burst_water_main": StreetLoop.new(EventDef.Look.BURST_MAIN, 154.0, 132.0, [
			Loop.new("across", Vector2(248.0, 162.0), 118.0, 24),
			Loop.new("up", Vector2(168.0, 148.0), 44.0, 24),
			Loop.new("paved_across", Vector2(248.0, 162.0), 118.0, 24),
			Loop.new("paved_up", Vector2(168.0, 114.0), 44.0, 24),
		]),
	}


## The row named `thing`.
static func of(thing: StringName) -> StreetLoop:
	return _every[thing]


## The row the game draws `look_of_it` from, or null for a look that is drawn another way.
static func drawn_as(look_of_it: EventDef.Look) -> StreetLoop:
	for thing in _every:
		if _every[thing]._look == look_of_it:
			return _every[thing]
	return null


## Half its ground as seen, along its street by across it, on a street `street_px` wide from house to house that runs up
## the screen where `runs_up`.
func half_extents(runs_up: bool, street_px: float) -> Vector2:
	return Vector2(_long_up if runs_up else _long_across, street_px) * 0.5


## Its pictures on a street running up the screen where `runs_up`, one with no road where `is_paved`.
func on_a_street(runs_up: bool, is_paved: bool) -> Loop:
	return _loops[(1 if runs_up else 0) + (2 if is_paved else 0)]


## The picture that stands for it. It is one of the pages by number, so nothing draws it in a badge or a thought: its row
## has neither.
func icon() -> String:
	return _loops[0].picture(0)


## Every picture it is drawn from, shadows apart.
func pictures() -> Array[String]:
	var found: Array[String] = []
	for loop in _loops:
		found.append_array(loop.pictures())
	return found
