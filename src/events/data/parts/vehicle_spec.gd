class_name VehicleSpec
extends RefCounted
## **A car: solid at its own `shape` in every state, and touching its front or its side while it moves ends the
## day** *(inbox #2583 in plush-magpie: "new car rule should apply generally")*: the one rule of every vehicle
## (`VehicleTouch`), the traffic's cars included. At its back, and while it stands, it stops her as a wall does.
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
## **It warns anybody standing in its way**, wherever it is created: a horn (`Tuning.car_horn_time()` of the road
## she stands on, in seconds of its travel) before it would touch her (`EventCarDriving.closes_on()`), which
## `tests/test_tuning_fairness.gd`'s traffic check holds against the time it takes to walk off the carriageway. Its row
## does not end the day (`EventDef.ends_the_day()`): every rule that drives — a route wall, a field kept clear, the
## doubled telegraph margin — is about a place that ends the day, and this is a car on a road.
##
## **It holds no setting of its own**: its presence on a row is the car that drives. Whether its field is
## priced from its centre rather than from its body is the field's (`FieldSpec.from_its_centre()`,
## the fire truck and the army truck).

## A car that drives.
static func driving() -> VehicleSpec:
	return VehicleSpec.new()
