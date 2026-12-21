class_name ModelledVehicle
extends RefCounted
## **The pictures of one event vehicle rendered from a model**, and the few numbers that stand them
## on the street: a body and its wheels for each of the eight ways it can head, and the long shadow
## of its own shape for each. What `EventPictures.modelled_vehicle()` answers for a look that has
## one, so every vehicle drawn from a model is drawn by the same code (`EventVehicleLook`), its
## badge, its measurements and its bob included: the next one hands over its pictures here and adds
## no branch anywhere.
##
## **None of them is mirrored.** A vehicle is not the same on both sides (the police car's light bar
## is blue on its right and red on its left), so the west has pictures of its own, named by the way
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

## The vehicle whose pictures are named `name`. `canvas_margins` is how many empty rows each view
## (`EventPictures.EIGHT_VIEW_BY_SECTOR`) leaves below what is drawn; `ground_point_on_the_shadow`
## is the point of the shadow's canvas that lies on the middle of the vehicle's ground line, as the
## render writes it (`art/illustrated/long-shadows/shadows.json`); `stands_as` is
## `standing_size()`.
func _init(name: String, canvas_margins: Dictionary, ground_point_on_the_shadow: Vector2,
		stands_as: Vector2) -> void:
	_name = name
	_canvas_margins = canvas_margins
	_ground_point_on_the_shadow = ground_point_on_the_shadow
	_stands_as = stands_as

## The body heading along `sector` (`EightDirection`), wheels and all shadow left out.
func body(sector: int) -> String:
	return _FOLDER + _name + "_" + GroundShadow.WAYS[sector]

## The wheels under `body()`, on the same canvas, once the vehicle has covered `travelled` px of road
## (`RollingWheels.picture()`): drawn over it, and left on the ground while the body rides its bob.
func wheels(sector: int, travelled: float) -> String:
	return RollingWheels.picture(body(sector) + "_wheels", sector, travelled)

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

## Every picture of it the street shows, shadows aside: the body and each picture its wheels roll
## through, eight ways.
func pictures() -> Array[String]:
	var all: Array[String] = []
	for sector in GroundShadow.WAYS.size():
		all.append(body(sector))
		for step in RollingWheels.PICTURES:
			var rolled := wheels(sector, step * RollingWheels.STEP)
			if rolled not in all:
				all.append(rolled)
	return all
