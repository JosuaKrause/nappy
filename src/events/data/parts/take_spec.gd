class_name TakeSpec
extends RefCounted
## **How the man a van lets out takes a passer-by** instead of coming for her
## (`PursuitSpec.after_a_passer_by()`, `EventGrab`): how near a passer-by must be to where he gets out for the
## van to stop at all, how near him one must be for him to run at it when his raised-hand second ends, how
## near he has to come to grab it and how long he tries.
##
## Every distance here is a relation `tests/test_take_spec.gd` holds and no number to assert: he tries
## long enough to cover his reach at his own speed after a walker walking away, and the contact clears
## the crowd's own clearance round an event figure (the man's body 9px, a walker's 7px, and 4px more).
##
## A value: built once by `a_passer_by()`, never changed, shared by a row and its copies.

## How near the place he gets out a passer-by must stand for the van to stop for him, in px
## (`EventInvestigation`: a van that takes a passer-by does not stop where nobody is in reach).
var _stops_within := 80.0
## How near him, when his second ends, a passer-by must stand for him to run at it, in px.
var _grabs_within := 160.0
## How near him a passer-by is when he has it, in px.
var _contact := 22.0
## How long he runs at one before he gives it up and walks back with nobody, in seconds.
var _gives_up_after := 4.0

## The take the unmarked van's man makes.
static func a_passer_by() -> TakeSpec:
	return TakeSpec.new()

## How near the place he gets out a passer-by must stand, whole in her view, for the van to stop for him, in px.
func stops_within() -> float:
	return _stops_within

## How near him, when his raised-hand second ends, a passer-by must stand for him to run at it, in px.
func grabs_within() -> float:
	return _grabs_within

## How near him a passer-by is when he has it, in px.
func contact() -> float:
	return _contact

## How long he runs at a passer-by before he walks back with nobody, in seconds.
func gives_up_after() -> float:
	return _gives_up_after
