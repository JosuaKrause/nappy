class_name SidewalkFilling
extends RefCounted
## **What fills a sidewalk from the houses to the curb, rendered from a model, one row a thing** (`of()`): how long it is
## along its street, and for each of the four sidewalks a street has (`Place`) the picture it is drawn from there, its long
## shadow and where the middle of its ground lies on both. The pictures are at 25 px to a metre, beside her
## (`art/illustrated/sidewalk-fillings/`; `docs/GRAPHICS.md`, "What fills a sidewalk").
##
## **As wide as its sidewalk, whatever that is** (`half_extents()`): nobody gets past one, so its body leaves no strip at
## either side (inbox #2736 in amber-marten), and its length alone is written here.
##
## **A thing need not have a picture for every place** (`stands_at()`): the seal that puts it down knows where it goes.
##
## Data, with no scene: the pictures are named and never loaded.

## The four sidewalks: above and below the road of a street running across the screen, left and right of one running up.
enum Place { UPPER, LOWER, LEFT, RIGHT }

## The atlas group that holds every picture here and its shadow.
const PAGE := &"sidewalk_fillings"
const _FOLDER := "illustrated/sidewalk-fillings/"


## Its picture on one sidewalk, with the point of each canvas that lies on the middle of its ground.
class Picture extends RefCounted:
	var _named: String
	var _middle: Vector2
	var _middle_of_the_shadow: Vector2

	func _init(named: String, on_the_picture: Vector2, on_the_shadow: Vector2) -> void:
		_named = _FOLDER + named
		_middle = on_the_picture
		_middle_of_the_shadow = on_the_shadow

	func picture() -> String:
		return _named

	func shadow() -> StringName:
		return StringName(_named + "_shadow")

	## The point of its canvas, from the top left, that lies on the middle of its ground.
	func middle() -> Vector2:
		return _middle

	## The same point of its shadow's canvas.
	func middle_of_the_shadow() -> Vector2:
		return _middle_of_the_shadow


var _look: EventDef.Look
## How long its ground is along a street running across and along one running up, in px as seen.
var _long_across: float
var _long_up: float
var _pictures: Dictionary[Place, Picture] = {}


func _init(look_of_it: EventDef.Look, long_across: float, long_up: float,
		pictures: Dictionary[Place, Picture]) -> void:
	_look = look_of_it
	_long_across = long_across
	_long_up = long_up
	_pictures = pictures


static var _every: Dictionary[StringName, SidewalkFilling] = _make_all()


static func _make_all() -> Dictionary[StringName, SidewalkFilling]:
	var dumpster_up := Picture.new("dumpster_up", Vector2(43.0, 82.0), Vector2(57.0, 55.0))
	var scaffolding_up := Picture.new("scaffolding_up", Vector2(44.0, 152.0), Vector2(103.0, 50.0))
	return {
		&"restaurant": SidewalkFilling.new(EventDef.Look.CAFE, 158.0, 88.7, {
			Place.UPPER: Picture.new("restaurant_upper", Vector2(85.0, 77.0), Vector2(133.0, 77.0)),
			Place.LOWER: Picture.new("restaurant_lower", Vector2(85.0, 77.0), Vector2(133.0, 77.0)),
			Place.LEFT: Picture.new("restaurant_left", Vector2(45.0, 82.0), Vector2(93.0, 82.0)),
			Place.RIGHT: Picture.new("restaurant_right", Vector2(45.0, 82.0), Vector2(93.0, 82.0)),
		}),
		&"dumpster": SidewalkFilling.new(EventDef.Look.SKIP, 154.4, 106.0, {
			Place.UPPER: Picture.new("dumpster_upper", Vector2(80.0, 53.0), Vector2(83.0, 36.0)),
			Place.LOWER: Picture.new("dumpster_lower", Vector2(79.0, 66.0), Vector2(83.0, 36.0)),
			Place.LEFT: dumpster_up,
			Place.RIGHT: dumpster_up,
		}),
		&"scaffolding": SidewalkFilling.new(EventDef.Look.SCAFFOLDING, 103.4, 96.0, {
			Place.UPPER: Picture.new("scaffolding_upper", Vector2(54.0, 185.0), Vector2(148.0, 39.0)),
			Place.LEFT: scaffolding_up,
			Place.RIGHT: scaffolding_up,
		}),
	}


## The row named `thing`.
static func of(thing: StringName) -> SidewalkFilling:
	return _every[thing]


## The row the game draws `look_of_it` from, or null for a look that is drawn another way.
static func drawn_as(look_of_it: EventDef.Look) -> SidewalkFilling:
	for thing in _every:
		if _every[thing]._look == look_of_it:
			return _every[thing]
	return null


## Half its ground as seen, along its street by across it, on a sidewalk `sidewalk_px` wide of a street running up the
## screen where `runs_up`.
func half_extents(runs_up: bool, sidewalk_px: float) -> Vector2:
	return Vector2(_long_up if runs_up else _long_across, sidewalk_px) * 0.5


## Whether it has a picture for `place`.
func stands_at(place: Place) -> bool:
	return _pictures.has(place)


## Its picture on `place`, and on a place it has none for the one of the upper sidewalk, which faces her.
func at(place: Place) -> Picture:
	return _pictures.get(place, _pictures[Place.UPPER])


## The picture that stands for it at any size, in a badge or a thought.
func icon() -> String:
	return _pictures[Place.UPPER].picture()


## Every picture it is drawn from, shadows apart.
func pictures() -> Array[String]:
	var found: Array[String] = []
	for place in _pictures:
		if _pictures[place].picture() not in found:
			found.append(_pictures[place].picture())
	return found
