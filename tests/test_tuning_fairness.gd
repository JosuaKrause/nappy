extends RefCounted
## **The fairness contracts that are about shared numbers rather than about an event**, stated over
## `Tuning` and failing the suite, and so CI, when a number is unfair. A row of the catalogue validates
## itself when it is first asked for (`EventDef.validate()`, which also holds a pursuer to
## `Tuning.validate_pursuit()`); traffic, the signals, the return patrols and the calm areas have no row to hang that on,
## so the contracts live here.
##
## Each check states the contract in the terms it is felt in, with the numbers in the message, so a
## failure says which number to move and by how much.

func run(t: TestRunner) -> void:
	_test_the_horn_is_long_enough_to_cross_the_carriageway(t)
	_test_the_crowd_watches_far_enough_to_sound_the_horn(t)
	_test_a_door_holds_some_walkers(t)
	_test_a_walker_can_get_round_a_body(t)
	_test_the_side_streets_green_clears_the_carriageway(t)
	_test_the_return_patrols_keep_their_shape(t)
	_test_the_city_has_a_calm_area_for_every_day_of_an_act(t)

# --------------------------------------------------------------------- traffic ---

## A car is not an event, so `Tuning.validate_event()` never sees it: it has no telegraph, it is not in
## the catalogue, and it is lethal. What stands in for the telegraph is the road itself — the carriageway
## is painted, permanent and learnable, and stepping off the kerb is a choice the player makes. On top of
## that, a car that is actually going to hit somebody sounds its horn `CAR_HORN_TIME` out, and that
## warning must be long enough to walk the whole width of the carriageway with the doubled margin a hard
## fail is owed. The dark junction of the last night's blackout is held to this check too: the spine's
## traffic does not give way at its zebras lit or dark, so what is left between her and a hard fail
## is the painted carriageway and the horn, stated in seconds of the car's own travel.
func _test_the_horn_is_long_enough_to_cross_the_carriageway(t: TestRunner) -> void:
	var required := Tuning.required_horn_time(Lattices.widest_road_px())
	t.check(Tuning.CAR_HORN_TIME >= required,
			"Unfair traffic: CAR_HORN_TIME %.2fs < required %.2fs (carriageway %.0fpx)"
			% [Tuning.CAR_HORN_TIME, required, Lattices.widest_road_px()])

## The duration above is only true if the crowd watches far enough to let a car sound it — see
## `CAR_HORN_SIGHT`. Checked against the fastest car, since a slower one needs less reach.
func _test_the_crowd_watches_far_enough_to_sound_the_horn(t: TestRunner) -> void:
	var required := Tuning.required_horn_sight()
	t.check(Crowd.CAR_HORN_SIGHT >= required,
			("Unfair traffic: CAR_HORN_SIGHT %.0fpx < %.0fpx the fastest car needs "
			+ "(%.0fpx/s x %.2fs CAR_HORN_TIME)")
			% [Crowd.CAR_HORN_SIGHT, required, Tuning.CAR_SPEED.y, Tuning.CAR_HORN_TIME])

## The three answers a walker may be given at a door are one draw of one number, so the two fractions have
## to leave something over — held is the remainder, and a remainder of nothing is a door nobody is ever
## held at with no error anywhere to say so.
func _test_a_door_holds_some_walkers(t: TestRunner) -> void:
	t.check(WalkerStrategy.WALKER_DOOR_PASS_FRACTION + WalkerStrategy.WALKER_DOOR_TURN_BACK_FRACTION < 1.0,
			"No walker is ever held at a door: pass %.3f + turn back %.3f leaves nothing"
			% [WalkerStrategy.WALKER_DOOR_PASS_FRACTION, WalkerStrategy.WALKER_DOOR_TURN_BACK_FRACTION])

## A walker going round a solid body has to have finished crossing to the other lane of its own footway by
## the time it gets there. Stated over the distance rather than the time, because what it is really about
## is where the walker is when it reaches the body.
func _test_a_walker_can_get_round_a_body(t: TestRunner) -> void:
	var lane_gap := float(Tuning.TILE_SIZE) + 2.0 * CrowdLanes.SIDEWALK_LANE_SPREAD
	var crossing_run := lane_gap / CrowdAgent.STEER_SPEED * Tuning.PEDESTRIAN_SPEED.y
	var start := float(WalkerStrategy.WALKER_BODY_SIDESTEP_TILES * Tuning.TILE_SIZE)
	t.check(start >= crossing_run,
			"A walker cannot get round a body: it starts %.0fpx out and needs %.0fpx to cross the %.0fpx "
			% [start, crossing_run, lane_gap] + "to the other lane of its footway")

# --------------------------------------------------------------------- signals ---

## A zebra on an ordinary street is kept by the drivers: traffic gives way to somebody standing at the
## kerb, and `CAR_ZEBRA_SIGHT` is what makes that visible before she steps off. On a main road nobody
## gives way, and the only thing standing between her and a hard fail is the length of the light — so
## the side street's green has to be long enough to cross the carriageway with the same doubled margin
## every other lethal thing in the game owes. Stated over the crossing she is making rather than over
## the light she is watching: it is the side street that is green while the main road is stopped.
func _test_the_side_streets_green_clears_the_carriageway(t: TestRunner) -> void:
	var required := Tuning.required_horn_time(Lattices.widest_road_px())
	t.check(Tuning.SIGNAL_SIDE_GREEN_SECONDS > required,
			"Unfair signal: side green %.2fs < %.2fs needed to cross %.0fpx of carriageway"
			% [Tuning.SIGNAL_SIDE_GREEN_SECONDS, required, Lattices.widest_road_px()])

# -------------------------------------------------------------- return patrols ---

## The return leg's own pacing is fair by construction as long as its shape holds: an interval that
## is ordered and strictly shorter than `AHEAD_INTERVAL`'s on both ends — the rows this owes have to
## be able to land inside the return leg they were sized against, not merely inside "the day" the
## ordinary pacing still covers.
func _test_the_return_patrols_keep_their_shape(t: TestRunner) -> void:
	t.check(EventDirector.RETURN_PATROL_INTERVAL.x <= EventDirector.RETURN_PATROL_INTERVAL.y,
			"RETURN_PATROL_INTERVAL is not ordered: %s" % EventDirector.RETURN_PATROL_INTERVAL)
	t.check(EventDirector.RETURN_PATROL_INTERVAL.x < EventDirector.AHEAD_INTERVAL.x
			and EventDirector.RETURN_PATROL_INTERVAL.y < EventDirector.AHEAD_INTERVAL.y,
			("RETURN_PATROL_INTERVAL %s is not shorter than AHEAD_INTERVAL %s: the return "
			% [EventDirector.RETURN_PATROL_INTERVAL, EventDirector.AHEAD_INTERVAL])
			+ "would owe patrols no faster than an ordinary walk already gets")

# ------------------------------------------------------------------ calm areas ---

## A day spoils every calm area she has used so far this act, so an act of N days burns N of them
## and the last day of an act is winnable only with one more in reserve. `CityGenerator`'s floor
## on calm areas is authored apart from the act lengths, so the two are held together here:
## moving an act boundary, or lengthening the run, fails this rather than leaving the last day of
## an act short of places to recover.
func _test_the_city_has_a_calm_area_for_every_day_of_an_act(t: TestRunner) -> void:
	var needed := Tuning.calm_areas_needed()
	t.check(CityGenerator.MIN_CALM_BLOCKS >= needed,
			"Unfair city: MIN_CALM_BLOCKS %d < %d calm areas the longest act (%d days) needs"
			% [CityGenerator.MIN_CALM_BLOCKS, needed, Tuning.longest_act_days()])
