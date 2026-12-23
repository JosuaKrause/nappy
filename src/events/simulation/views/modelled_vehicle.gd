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
## **Its pictures and their numbers are a row of `VehicleKit`**, the one table of the modelled vehicles, and how large it
## is taken to be is `VehicleFootprint`'s.
##
## **Its wheels have spokes and roll as the crowd's cars' do** (`RollingWheels`): which picture of a
## wheel shows is that class's to say, by the road covered.
##
## A value: it holds names and numbers, and nothing writes it after it is made.

## The way a badge, a thought and the box of `EventFootprints.box_of()` show it: from the side,
## heading east.
const _ICON_SECTOR := 0

var _kit: VehicleKit

## The vehicle of `kit`, a row that drives.
func _init(kit: VehicleKit) -> void:
	_kit = kit

## The body heading along `sector` (`EightDirection`), wheels and all shadow left out.
func body(sector: int) -> String:
	return _kit.body(GroundShadow.WAYS[sector])

## The wheels under `body()`, on the same canvas, once the vehicle has covered `travelled` px of road
## (`RollingWheels.picture()`): drawn over it, and left on the ground while the body rides its bob.
func wheels(sector: int, travelled: float) -> String:
	return _kit.wheels(GroundShadow.WAYS[sector], travelled)

## The long shadow it casts heading along `sector`, a picture of the shadow page.
func shadow(sector: int) -> StringName:
	return _kit.shadow(GroundShadow.WAYS[sector])

## The point of `shadow()`'s canvas that lies on the middle of the vehicle's ground line.
func ground_point_on_the_shadow() -> Vector2:
	return _kit.ground_point_on_the_shadow()

## The empty rows below what each view draws, by view.
func canvas_margins() -> Dictionary:
	return _kit.canvas_margins()

## The body its badge shows, and the wheels that go over it, which stand there as they start.
func icon() -> String:
	return body(_ICON_SECTOR)

func icon_wheels() -> String:
	return wheels(_ICON_SECTOR, 0.0)

## **How big the game takes it to be**, seen from the side: the box it is in her view by, and so when
## its badge goes off and when an investigating car has enough of itself in view to stop. It is
## not read off the picture, so a picture drawn with more of its roof moves nothing
## (`EventFootprints.box_of()`).
func standing_size() -> Vector2:
	return VehicleFootprint.seen_from_the_side(StringName(_kit.name()))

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
