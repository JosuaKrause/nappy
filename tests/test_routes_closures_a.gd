extends RefCounted
## Road closures over the first six maps of the sweep: the day-level invariant, counts, ground, determinism.
## One of the parts the suite is split into so none runs two minutes serial; the cases are in `tests/routes_closures_rig.gd`.

const Rig := preload("res://tests/routes_closures_rig.gd")

func run(t: TestRunner) -> void:
	var rig: Rig = Rig.new()
	rig.prepare(0, 6)
	rig.case_every_planned_day_keeps_the_invariant(t)
	rig.case_the_home_street_is_never_closed(t)
	rig.case_closure_counts_follow_the_act(t)
	rig.case_an_act_shuts_its_quota_in_every_city(t)
	rig.case_the_planner_closes_by_the_days_hand_of_kinds(t)
	rig.case_a_crane_stands_only_where_its_tower_fits(t)
	rig.case_a_crane_names_a_kind_without_reading_the_planners_stream(t)
	rig.case_most_of_a_closed_streets_ground_stays_closed(t)
	rig.case_calm_ground_is_still_walkable_to(t)
	rig.case_a_mid_segment_opening_stays_reachable_from_its_own_side(t)
	rig.case_closures_are_deterministic(t)
	rig.case_a_street_kept_open_is_closed_elsewhere(t)
	rig.case_a_closed_street_is_out_of_the_network(t)
	rig.case_a_spawn_beside_a_closure_lands_on_walkable_ground(t)
