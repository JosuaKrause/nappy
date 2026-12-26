class_name TakeSpec
extends RefCounted
## **How the man a van lets out takes a passer-by** instead of coming for her
## (`PursuitSpec.after_a_passer_by()`, `EventGrab`): how near a passer-by must be to where he gets out for the
## van to stop at all, how near him one must be as he gets out for him to choose it, look at it through his
## raised-hand second and then run at it, how fast he runs at it, how near he has to come to grab it and how long he tries.
##
## The van stops as the van that comes for her does and asks one thing more, that a passer-by is on the street
## by its man's door: the reach is wide enough that the taking van stops wherever the other kind would with
## people about, so the stop alone does not tell the two kinds apart and the walker beside the door is not
## marked as the one about to be taken (inbox #2016 in downy-owl: the two vans alike until the reveal).
##
## Every distance here is a relation `tests/test_take_spec.gd` holds and no number to assert: his reach is
## wide enough that the walker the van stopped for is in it as he gets out and still in it when his second
## ends and he runs; he runs faster than
## the crowd's walkers hurry out of his way and inside the band every pursuer on foot is held to; he tries long
## enough to cover his reach at that pace after a walker walking away or making way for him; and the contact
## clears the crowd's own clearance round an event figure (the man's body 9px, a walker's 7px, and 4px more).
##
## A value: built once by `a_passer_by()`, never changed, shared by a row and its copies.

## How near the place he gets out a passer-by must stand for the van to stop for him, in px
## (`EventInvestigation`: a van that takes a passer-by does not stop where nobody is in reach).
var _stops_within := 240.0
## How near him, as he gets out, a passer-by must stand for him to choose it, and how far from him the one he
## looks at or runs at may get before he lets them go, in px.
var _grabs_within := 320.0
## How fast he runs at a passer-by, in px/s: inside the band every pursuer on foot is held to
## (`Tuning.pursuit_speed_floor()` to `pursuit_speed_ceiling()`), so a man can be outrun, and no faster than the
## man who comes for her (`Tuning.PURSUER_SPEED`). What it is set against is the crowd's walkers, whose pace is
## not hers.
var _runs_at := 148.0
## How near him a passer-by is when he has it, in px.
var _contact := 22.0
## How long he runs at one before he gives it up and walks back with nobody, in seconds.
var _gives_up_after := 8.0

## The take the unmarked van's man makes.
static func a_passer_by() -> TakeSpec:
	return TakeSpec.new()

## How near the place he gets out a passer-by must stand, whole in her view, for the van to stop for him, in px.
func stops_within() -> float:
	return _stops_within

## How near him, as he gets out, a passer-by must stand for him to choose it, and how far from him the one he
## looks at or runs at may get before they are no longer his, in px.
func grabs_within() -> float:
	return _grabs_within

## How fast he runs at a passer-by, in px/s. The walk back with the one he holds is his own departure pace
## (`EventDef.departure_speed()`).
func runs_at() -> float:
	return _runs_at

## How near him a passer-by is when he has it, in px.
func contact() -> float:
	return _contact

## How long he runs at a passer-by before he walks back with nobody, in seconds.
func gives_up_after() -> float:
	return _gives_up_after
