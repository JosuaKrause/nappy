extends RefCounted
## Road closures over cities laid by two archways to a court: a court with two archways onto two streets
## keeps one of them open on every day. One more part of the road closures' suite, split off since it
## lays cities of its own; the case is in `tests/routes_closures_rig.gd`.

const Rig := preload("res://tests/routes_closures_rig.gd")

## How many cities the case plans every day of: enough that some day shuts one of a court's two streets.
const CITIES := 6

func run(t: TestRunner) -> void:
	var rig: Rig = Rig.new()
	rig.prepare(0, CITIES, 2)
	rig.case_a_court_with_two_archways_never_loses_both_streets(t)
