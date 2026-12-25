class_name VehicleSpec
extends RefCounted
## **A car: solid at its own `shape` in every state, and lethal only in front of it while it
## drives.** *(azure-koala, inbox #601: "police cars don't have a hitbox"; leafy-puffin, inbox
## #648, offered "solid in every state, lethal only in front while driving": "yes to the police car
## hitbox".)* `police_patrol` and every copy of it carry one, and so does `fire_truck`
## *(calm-kestrel, inbox #558: "Lethal driving, solid parked")*.
##
## **These are the only bodies that move, and the spec answers the reason a moving thing is
## otherwise exempt from being solid** — a moving wall pins her. `EventInstance` never moves the
## body into her: a step or a turn that would bring it into contact with her or her pram is refused
## and the car stands where it is until she moves, a car stopping for her rather than a wall
## shoving her. She is stopped by it the way she is stopped by anything solid, and nothing follows
## her into a wall.
##
## **`obstructs_within()` stays zero, because it closes no ground**: it drives down a carriageway she
## walks round it on. So the planners' disc, the crowd's per-tile record and the director's refusal
## of a director-sited body know nothing about it, and the body is `shape` itself, laid along the
## car's heading (`EventInstance.solid_axis()`).
##
## **What kills is not the body**: a strike area ahead of the nose, only while it drives its route,
## and only with her on the carriageway (`EventInstance.is_lethal_at()`) — a crowd car's own
## contract, the painted carriageway she chooses to step onto and the warning of a horn
## (`Tuning.car_horn_time()` of the road she stands on, in seconds of its travel) ahead of the strike
## (`EventCarDriving.closes_on()`), which `tests/test_tuning_fairness.gd`'s traffic check holds against the time it takes to walk off the carriageway. It never ends the day: every rule
## it drives — a route wall, a field kept clear, the doubled telegraph margin — is about a place
## that ends the day, and this is a car on a road.

## **Its one setting is what calls it out** (`answers_a_call()`), which is when the lamps on its roof
## flash (`VehicleLamps`); its presence on a row is the car that drives. Whether its field is
## priced from its centre rather than from its body is the field's (`FieldSpec.from_its_centre()`,
## `fire_truck` alone).

## What calls a car out: nothing, her as it stops for her, or a scene it was sent to from the start.
enum Call { NOTHING, HER, A_SCENE }

var _call := Call.NOTHING
## The vehicle it is, by its name in `VehicleFootprint`; empty for one still drawn at the size its row declares.
var _named := &""

## A car that drives.
static func driving() -> VehicleSpec:
	return VehicleSpec.new()

## The same car as the vehicle `vehicle` of `VehicleFootprint`'s table, at its real size.
func on_the_ground_of(vehicle: StringName) -> VehicleSpec:
	_named = vehicle
	return self

## The ground it drives on: its vehicle's, or the `shape` its row declares for one drawn at a size of its own.
func ground(shape: GroundShape) -> VehicleFootprint:
	return VehicleFootprint.of(_named) if has_its_real_size() else VehicleFootprint.drawn_at(shape)

## Whether it stands on the ground of its model (`on_the_ground_of()`).
func has_its_real_size() -> bool:
	return not _named.is_empty()

## It is on a call while it stands for her and its men are out, and drives by on none otherwise: the
## patrol car.
func called_by_her() -> VehicleSpec:
	_call = Call.HER
	return self

## It is on a call from the moment it is in the world: the fire engine, and the patrol car of the raid
## at her door.
func called_to_a_scene() -> VehicleSpec:
	_call = Call.A_SCENE
	return self

## Whether it is on a call now, given whether it `stands_for_her` with its men out or on their way.
func answers_a_call(stands_for_her: bool) -> bool:
	return _call == Call.A_SCENE or (_call == Call.HER and stands_for_her)
