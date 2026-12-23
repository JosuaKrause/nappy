class_name ModelledVehicle
extends RefCounted
## **The pictures of one event vehicle rendered from a model**, and the few numbers that stand them
## on the street: a body and its wheels for each of the eight ways it can head, and the long shadow
## of its own shape for each. What `EventPictures.modelled_vehicle()` answers for a look that has
## one, so every vehicle drawn from a model is drawn by the same code (`EventVehicleLook`), its
## badge, its measurements and its bob included: the next one hands over its pictures here and adds
## no branch anywhere.
##
## **None of them is mirrored.** The light falls on it from one side, so the west has pictures of its own, named by the way
## the vehicle heads (`GroundShadow.WAYS`, in the order of `EightDirection`'s sectors).
##
## **Its wheels have spokes and roll as the crowd's cars' do** (`RollingWheels`): the pictures a wheel
## goes through are named here, and which of them shows is that class's to say, by the road covered.
##
## A value: it holds names and numbers, and nothing writes it after it is made.

## Where the bodies and the wheels are, and the shadows, as their regions are named in the baked
## pages.
const _FOLDER := "illustrated/event-vehicles/"
const _SHADOWS := "illustrated/long-shadows/"

## The way a badge, a thought and the box of `EventFootprints.box_of()` show it: from the side,
## heading east.
const _ICON_SECTOR := 0

var _name: String
var _canvas_margins: Dictionary
var _ground_point_on_the_shadow: Vector2
var _stands_as: Vector2
var _lamps: Dictionary[StringName, Array]

## The vehicle whose pictures are named `name`. `canvas_margins` is how many empty rows each view
## (`EventPictures.EIGHT_VIEW_BY_SECTOR`) leaves below what is drawn; `ground_point_on_the_shadow`
## is the point of the shadow's canvas that lies on the middle of the vehicle's ground line, as the
## render writes it (`art/illustrated/long-shadows/shadows.json`); `stands_as` is
## `standing_size()`; `lamps` is every lamp of `VehicleLamps` it has a picture of, with the sectors
## (`EightDirection`) that show it, an empty list for one seen from everywhere.
func _init(name: String, canvas_margins: Dictionary, ground_point_on_the_shadow: Vector2,
		stands_as: Vector2, lamps: Dictionary[StringName, Array] = {}) -> void:
	_name = name
	_canvas_margins = canvas_margins
	_ground_point_on_the_shadow = ground_point_on_the_shadow
	_stands_as = stands_as
	_lamps = lamps

## The body heading along `sector` (`EightDirection`), wheels and all shadow left out.
func body(sector: int) -> String:
	return _FOLDER + _name + "_" + GroundShadow.WAYS[sector]

## The wheels under `body()`, on the same canvas, once the vehicle has covered `travelled` px of road
## (`RollingWheels.picture()`): drawn over it, and left on the ground while the body rides its bob.
func wheels(sector: int, travelled: float) -> String:
	return RollingWheels.picture(body(sector) + "_wheels", sector, travelled)

## Whether the lamp `named` is seen on it heading along `sector`.
func shows_lamp(sector: int, named: StringName) -> bool:
	return _lamps.has(named) and (_lamps[named].is_empty() or sector in _lamps[named])

## The lamp `named` while it shines, with the light round it, to be laid over `body()` on the same foot:
## its canvas is higher and wider than the body's, by the same on both sides.
func lamp(sector: int, named: StringName) -> String:
	return body(sector) + "_" + named

## The long shadow it casts heading along `sector`, a picture of the shadow page.
func shadow(sector: int) -> StringName:
	return StringName(_SHADOWS + _name + "_" + GroundShadow.WAYS[sector])

## The point of `shadow()`'s canvas that lies on the middle of the vehicle's ground line.
func ground_point_on_the_shadow() -> Vector2:
	return _ground_point_on_the_shadow

## The empty rows below what each view draws, by view.
func canvas_margins() -> Dictionary:
	return _canvas_margins

## The body its badge shows, and the wheels that go over it, which stand there as they start.
func icon() -> String:
	return body(_ICON_SECTOR)

func icon_wheels() -> String:
	return wheels(_ICON_SECTOR, 0.0)

## **How big the game takes it to be**, seen from the side: the box it is in her view by, and so when
## its badge goes off and when an investigating car has enough of itself in view to stop. Stated
## here and not read off the picture, so a picture drawn with more of its roof moves nothing
## (`EventFootprints.box_of()`).
func standing_size() -> Vector2:
	return _stands_as

## Every picture of it the street shows, shadows aside: the body, each picture its wheels roll
## through and each lamp that is seen, eight ways.
func pictures() -> Array[String]:
	var all: Array[String] = []
	for sector in GroundShadow.WAYS.size():
		all.append(body(sector))
		for step in RollingWheels.PICTURES:
			var rolled := wheels(sector, step * RollingWheels.STEP)
			if rolled not in all:
				all.append(rolled)
		for named in _lamps:
			if shows_lamp(sector, named):
				all.append(lamp(sector, named))
	return all
