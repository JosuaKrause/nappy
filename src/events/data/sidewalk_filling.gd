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
## **One with a front has two for each** (`turns()`): the market stall's seller looks along the sidewalk, one way or the
## other. One that leans on a house, or hangs from its window, says so (`Picture.leans_on_a_front()`,
## `Picture.hangs_from_a_window()`), and is put down only where there is one: the dumpster on the upper sidewalk has its
## chute where it is turned to the house, up the screen, and stands there without one where it is turned any other way.
##
## **Who is there moves** (`Picture.people()`): the restaurant's guests and waiter, the stall's seller and the dug-up
## sidewalk's workers are pictures of their own laid on the picture of the place without them. The restaurant and the stall
## stand for themselves elsewhere by a picture with everybody in it (`icon()`).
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
	var _leans := false
	var _hangs := false
	var _people: Array[PlacePerson] = []
	var _is_left_alone_at_times := false

	func _init(named: String, on_the_picture: Vector2, on_the_shadow: Vector2) -> void:
		_named = _FOLDER + named
		_middle = on_the_picture
		_middle_of_the_shadow = on_the_shadow

	## The same picture of a thing that stands against a house.
	func against_a_house() -> Picture:
		_leans = true
		return self

	## The same picture of a thing that hangs from a window over its middle.
	func below_a_window() -> Picture:
		_hangs = true
		return against_a_house()

	## The same picture with those people on it, in the order they are drawn.
	func with(people: Array[PlacePerson]) -> Picture:
		_people = people
		return self

	## The same with nobody there at half of the places it stands at.
	func with_at_times(people: Array[PlacePerson]) -> Picture:
		_is_left_alone_at_times = true
		return with(people)

	## Who is there, in the order they are drawn: nobody for most things.
	func people() -> Array[PlacePerson]:
		return _people

	## Whether they are there at half of the places alone.
	func is_left_alone_at_times() -> bool:
		return _is_left_alone_at_times

	## Whether it makes sense only with a house at its back, all along it.
	func leans_on_a_front() -> bool:
		return _leans

	## Whether its middle has to be a window's.
	func hangs_from_a_window() -> bool:
		return _hangs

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
## Its pictures turned to the right or down the screen, on the places where that shows another one than `_pictures` has for
## the left and up: all of them for a thing with a front, the upper sidewalk's for the dumpster; empty for every other.
var _pictures_turned: Dictionary[Place, Picture] = {}
## The picture that stands for it where nobody could move, or empty for the one of the upper sidewalk.
var _whole := ""
## How far what is drawn of it stands from the middle of its ground, in px: to either side on a street running across,
## and toward the top and the bottom of the screen on one running up.
var _drawn_across := 0.0
var _drawn_up := Vector2.ZERO
## Whether nothing of it ever passes its house's corner (`keeping_to_its_house()`).
var _keeps_to_its_house := false


func _init(look_of_it: EventDef.Look, long_across: float, long_up: float, pictures: Dictionary[Place, Picture],
		turned: Dictionary[Place, Picture] = {}, whole := "") -> void:
	_look = look_of_it
	_long_across = long_across
	_long_up = long_up
	_pictures = pictures
	_pictures_turned = turned
	_whole = _FOLDER + whole if whole != "" else ""


static var _every: Dictionary[StringName, SidewalkFilling] = _make_all()


static func _make_all() -> Dictionary[StringName, SidewalkFilling]:
	var dumpster_across := Picture.new("dumpster_across", Vector2(80.0, 53.0), Vector2(83.0, 36.0))
	var dumpster_up := Picture.new("dumpster_up", Vector2(43.0, 82.0), Vector2(57.0, 55.0))
	var scaffolding_up := Picture.new("scaffolding_up", Vector2(44.0, 152.0), Vector2(103.0, 50.0)).against_a_house()
	var dug_up_across := Picture.new("dug_up_across", Vector2(71.0, 63.0), Vector2(83.0, 38.0)).with_at_times(SiteCrew.at(false))
	var dug_up_up := Picture.new("dug_up_up", Vector2(44.0, 79.0), Vector2(55.0, 54.0)).with_at_times(SiteCrew.at(true))
	var stall_west := Picture.new("stall_west", Vector2(59.0, 83.0), Vector2(107.0, 83.0))\
			.with(SidewalkPeople.behind_the_stall(&"west"))
	var stall_east := Picture.new("stall_east", Vector2(59.0, 83.0), Vector2(107.0, 83.0))\
			.with(SidewalkPeople.behind_the_stall(&"east"))
	var stall_north := Picture.new("stall_north", Vector2(45.0, 69.0), Vector2(93.0, 69.0))\
			.with(SidewalkPeople.behind_the_stall(&"north"))
	var stall_south := Picture.new("stall_south", Vector2(45.0, 69.0), Vector2(93.0, 69.0))\
			.with(SidewalkPeople.behind_the_stall(&"south"))
	return {
		&"restaurant": SidewalkFilling.new(EventDef.Look.CAFE, 158.0, 88.7, {
			Place.UPPER: Picture.new("restaurant_upper", Vector2(85.0, 77.0), Vector2(133.0, 77.0))\
					.with(SidewalkPeople.at_the_tables_across()),
			Place.LOWER: Picture.new("restaurant_lower", Vector2(85.0, 77.0), Vector2(133.0, 77.0))\
					.with(SidewalkPeople.at_the_tables_across()),
			Place.LEFT: Picture.new("restaurant_left", Vector2(45.0, 82.0), Vector2(93.0, 82.0))\
					.with(SidewalkPeople.at_the_tables_on_the_left()),
			Place.RIGHT: Picture.new("restaurant_right", Vector2(45.0, 82.0), Vector2(93.0, 82.0))\
					.with(SidewalkPeople.at_the_tables_on_the_right()),
		}, {}, "restaurant_whole").drawn_to(80.0, 65.0, 44.0).keeping_to_its_house(),
		&"dumpster": SidewalkFilling.new(EventDef.Look.SKIP, 154.4, 106.0, {
			Place.UPPER: Picture.new("dumpster_below_a_window", Vector2(80.0, 138.0), Vector2(83.0, 36.0)).below_a_window(),
			Place.LOWER: dumpster_across,
			Place.LEFT: dumpster_up,
			Place.RIGHT: dumpster_up,
		}, {
			Place.UPPER: dumpster_across,
		}).drawn_to(78.0, 80.0, 53.0).keeping_to_its_house(),
		&"scaffolding": SidewalkFilling.new(EventDef.Look.SCAFFOLDING, 103.4, 96.0, {
			Place.UPPER: Picture.new("scaffolding_upper", Vector2(54.0, 185.0), Vector2(148.0, 39.0)).against_a_house(),
			Place.LEFT: scaffolding_up,
			Place.RIGHT: scaffolding_up,
		}).drawn_to(52.0, 150.0, 48.0).keeping_to_its_house(),
		&"dug_up_sidewalk": SidewalkFilling.new(EventDef.Look.ROADWORKS, 137.2, 104.6, {
			Place.UPPER: dug_up_across, Place.LOWER: dug_up_across, Place.LEFT: dug_up_up, Place.RIGHT: dug_up_up,
		}).drawn_to(69.0, 77.0, 52.0).keeping_to_its_house(),
		&"market_stall": SidewalkFilling.new(EventDef.Look.STALL, 106.0, 34.1, {
			Place.UPPER: stall_west, Place.LOWER: stall_west, Place.LEFT: stall_north, Place.RIGHT: stall_north,
		}, {
			Place.UPPER: stall_east, Place.LOWER: stall_east, Place.LEFT: stall_south, Place.RIGHT: stall_south,
		}, "stall_whole").drawn_to(55.0, 62.0, 17.0),
	}


## The same, its pictures standing `across` px to either side of the middle of its ground on a street running across, and
## `up` px toward the top of the screen and `down` px toward the bottom on one running up: the solid pixels of the widest
## and the tallest picture it has, rounded to the px (the soft edge of a picture, half opaque or less, is not counted).
func drawn_to(across: float, up: float, down: float) -> SidewalkFilling:
	_drawn_across = across
	_drawn_up = Vector2(up, down)
	return self


## The same, of a thing nothing of which passes its house's corner into the crossing street (`keeps_to_its_house()`).
func keeping_to_its_house() -> SidewalkFilling:
	_keeps_to_its_house = true
	return self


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


## Whether a place where it would pass its house's corner is refused it: every one but the market stall, which only
## keeps off the corner itself.
func keeps_to_its_house() -> bool:
	return _keeps_to_its_house


## **How far from the middle of its ground it reaches toward each end of its street**, on its ground or in what is drawn of
## it, whichever is further, in px: `x` toward the low end (the left on a street running across, the top of the screen on
## one running up), `y` toward the high end. On a street running up what stands high is drawn up the screen past its own
## ground, so it reaches further toward that end than toward the other.
func reach_along_its_street(runs_up: bool) -> Vector2:
	var half := (_long_up if runs_up else _long_across) * 0.5
	var drawn := _drawn_up if runs_up else Vector2(_drawn_across, _drawn_across)
	return Vector2(maxf(half, drawn.x), maxf(half, drawn.y))


## Whether it has a picture for `place`.
func stands_at(place: Place) -> bool:
	return _pictures.has(place)


## Its picture on `place`, turned `toward`, and on a place it has none for the one of the upper sidewalk, which faces her.
func at(place: Place, toward := Vector2.LEFT) -> Picture:
	if toward.x + toward.y > 0.0 and _pictures_turned.has(place):
		return _pictures_turned[place]
	return _pictures.get(place, _pictures[Place.UPPER])


## Whether it has a front, which looks along its street one way or the other.
func turns() -> bool:
	return _pictures_turned.size() == _pictures.size()


## The picture that stands for it at any size, in a badge or a thought.
func icon() -> String:
	return _whole if _whole != "" else _pictures[Place.UPPER].picture()


## Everybody who is there on any of its places.
func people() -> Array[PlacePerson]:
	var found: Array[PlacePerson] = []
	for pictures: Dictionary[Place, Picture] in [_pictures, _pictures_turned]:
		for place in pictures:
			for one in pictures[place].people():
				if one not in found:
					found.append(one)
	return found


## Every picture it is drawn from and the one that stands for it, shadows and people apart.
func pictures() -> Array[String]:
	var found: Array[String] = [icon()]
	for pictures: Dictionary[Place, Picture] in [_pictures, _pictures_turned]:
		for place in pictures:
			if pictures[place].picture() not in found:
				found.append(pictures[place].picture())
	return found
