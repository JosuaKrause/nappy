class_name StreetFilling
extends RefCounted
## **What lies or stands across a whole street, rendered from a model, one row a thing** (`of()`): the picture it is drawn from on
## a street running across the screen and on one running up, its long shadow, and where the middle of the street lies on both. The
## pictures are at 25 px to a metre and reach from house wall to house wall of the game's streets, 240 px on a street running across
## and 288 on one running up (`art/illustrated/street-fillings/`; `docs/GRAPHICS.md`, "What shuts a whole street").
##
## On a street running across, a thing goes on under the roof of the house below, which hides its last 16 px.
##
## Data, with no scene: the pictures are named and never loaded.

## The atlas group of the barriers of a closed street and its roadworks: the street's own kit, held for the whole run, since any
## day may close a street.
const _STREET_KIT := &"street_kit"
const _FOLDER := "illustrated/street-fillings/"


## Its picture on one kind of street, with the point of each canvas that lies on the middle of the street.
class Picture extends RefCounted:
	var _named: StringName
	var _page: StringName
	var _middle: Vector2
	var _middle_of_the_shadow: Vector2
	var _front: float
	var _ground: Rect2

	func _init(named: String, page_of_it: StringName, on_the_picture: Vector2, on_the_shadow: Vector2, front_of_it: float,
			ground_of_it := Rect2()) -> void:
		_named = StringName(_FOLDER + named)
		_page = page_of_it
		_middle = on_the_picture
		_middle_of_the_shadow = on_the_shadow
		_front = front_of_it
		_ground = ground_of_it

	func picture() -> StringName:
		return _named

	func shadow() -> StringName:
		return StringName(String(_named) + "_shadow")

	## The atlas group that holds both.
	func page() -> StringName:
		return _page

	## The point of its canvas, from the top left, that lies on the middle of the street.
	func middle() -> Vector2:
		return _middle

	## The same point of its shadow's canvas.
	func middle_of_the_shadow() -> Vector2:
		return _middle_of_the_shadow

	## How far below the middle of the street its nearest foot stands, in px: where it sorts among whoever walks. On a street
	## running across that is the wall of the house below, which it fills the street to.
	func front() -> float:
		return _front

	## The ground it covers, in px from the middle of the street; empty for the barriers, whose body is the closure's own.
	func ground() -> Rect2:
		return _ground


static var _every: Dictionary[StringName, Picture] = {
	&"barrier_up_near": Picture.new("barrier_up_near", _STREET_KIT, Vector2(145.0, 73.0), Vector2(160.0, 21.0), 8.0),
	&"barrier_up_far": Picture.new("barrier_up_far", _STREET_KIT, Vector2(145.0, 50.0), Vector2(160.0, 8.0), 8.0),
	&"barrier_across_near": Picture.new("barrier_across_near", _STREET_KIT, Vector2(37.0, 148.0), Vector2(75.0, 118.0), 118.0),
	&"barrier_across_far": Picture.new("barrier_across_far", _STREET_KIT, Vector2(11.0, 148.0), Vector2(34.0, 118.0), 118.0),
	&"roadworks_up": Picture.new("roadworks_up", _STREET_KIT, Vector2(145.0, 103.0), Vector2(145.0, 81.0), 24.0,
			Rect2(-142.0, -78.0, 284.0, 124.0)),
	&"roadworks_across": Picture.new("roadworks_across", _STREET_KIT, Vector2(59.0, 124.0), Vector2(64.0, 122.0), 118.0,
			Rect2(-56.0, -119.0, 182.0, 238.0)),
}


## The barriers of a closed street at one of its ends, with the sign behind them on the shut side: `at_a` the upper or left end.
static func barrier(runs_up: bool, at_a: bool) -> Picture:
	return _every[StringName("barrier_%s_%s" % ["up" if runs_up else "across", "far" if at_a else "near"])]


## The road dug up from wall to wall.
static func roadworks(runs_up: bool) -> Picture:
	return _every[&"roadworks_up" if runs_up else &"roadworks_across"]
