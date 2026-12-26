extends RefCounted
## Road closures over the first six maps of the sweep: where a wall lands, access streets, the corridor.
## One of the parts the suite is split into so none runs two minutes serial; the cases are in `tests/routes_closures_rig.gd`.

const Rig := preload("res://tests/routes_closures_rig.gd")

## How many cities laid by two archways the court case plans every day of.
const COURT_CITIES := 6

func run(t: TestRunner) -> void:
	var rig: Rig = Rig.new()
	rig.prepare(0, 6)
	rig.case_closures_land_where_a_wall_belongs(t)
	rig.case_a_closure_never_lands_on_a_calm_areas_own_access(t)
	rig.case_a_wall_off_the_corridor_never_fails_the_invariant(t)
	rig.case_day_twos_walk_is_never_closed(t)
	# The cities of this one case are laid by two archways to a court, which a day's closures keep both
	# the streets of.
	var courts: Rig = Rig.new()
	courts.prepare(0, COURT_CITIES, 2)
	courts.case_a_closure_never_lands_on_either_street_of_a_court_with_two_archways(t)
