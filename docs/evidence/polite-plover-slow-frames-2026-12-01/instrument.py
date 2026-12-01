"""Throwaway timing laps for a disposable checkout: names the call inside a slow span.

This is NOT a change to the game. It is applied (never committed) to a detached checkout made for the
purpose, to answer one question about the frame records of this folder: which call is inside the
crowd, events, unit_draw and resistance spans that recur at the same tick in two repeats. Each lap
prints one `[SPIKE] <name> <ms> tick=<physics frame> <detail>` line when the call took at least its
floor, to the run's stdout; nothing else in the game changes.

  python3 instrument.py CHECKOUT
"""

import sys
from pathlib import Path

LAP = '''class_name SpikeLap
extends RefCounted
## Throwaway: prints a line when the call since `from` took at least `floor_usec`.

static func now() -> int:
	return Time.get_ticks_usec()

static var sums: Dictionary = {}

static func acc(label: String, spent: int) -> void:
	var entry: Array = sums.get(label, [0, 0, 0])
	entry[0] += 1
	entry[1] += spent
	entry[2] = maxi(entry[2], spent)
	sums[label] = entry

## Prints every accumulated label: how often it ran, its mean and its largest, in microseconds.
static func report() -> void:
	for label: String in sums:
		var entry: Array = sums[label]
		print("[MEAN] %s n=%d mean_us=%.1f max_us=%d" % [label, entry[0], float(entry[1]) / entry[0], entry[2]])

static func sampled() -> bool:
	return Engine.get_physics_frames() % 4 == 0

static func since(label: String, from: int, floor_usec: int, detail: String = "") -> void:
	var spent := Time.get_ticks_usec() - from
	acc(label, spent)
	if spent >= floor_usec:
		print("[SPIKE] %s %.1fms tick=%d %s" % [label, spent / 1000.0, Engine.get_physics_frames(), detail])
'''

EDITS = {
    "src/crowd/crowd.gd": [
        # the crowd's tick in its four halves
        ("""	_advance_the_world(delta)
	_follow_the_focus()
	_meet_the_player()
	_step_the_agents(delta)
""", """	var lap_all := SpikeLap.now()
	var lap := SpikeLap.now()
	_advance_the_world(delta)
	SpikeLap.since("crowd.advance_the_world", lap, 3000)
	lap = SpikeLap.now()
	_follow_the_focus()
	SpikeLap.since("crowd.follow_the_focus", lap, 3000)
	lap = SpikeLap.now()
	_meet_the_player()
	SpikeLap.since("crowd.meet_the_player", lap, 3000)
	lap = SpikeLap.now()
	_step_the_agents(delta)
	SpikeLap.since("crowd.step_the_agents", lap, 3000)
	SpikeLap.since("crowd.tick", lap_all, 8000)
	if Engine.get_physics_frames() % 300 == 0:
		SpikeLap.report()
"""),
        # every agent's step, the worst named
        ("""func _step_the_agents(delta: float) -> void:
	for agent in _agents:
		agent.step(delta)
""", """func _step_the_agents(delta: float) -> void:
	var worst := 0
	var worst_text := ""
	for agent in _agents:
		var lap_agent := SpikeLap.now()
		agent.step(delta)
		var spent := SpikeLap.now() - lap_agent
		SpikeLap.acc("crowd.agent_step." + str(agent.lane().kind()), spent)
		if spent > worst:
			worst = spent
			worst_text = "%s lane=%s at %s" % [agent.name, str(agent.lane().kind()), str(agent.global_position.round())]
	if worst >= 2000:
		print("[SPIKE] crowd.worst_agent %.1fms tick=%d %s" % [worst / 1000.0, Engine.get_physics_frames(), worst_text])
"""),
        # the world half's calls
        ("""	if _map:
		_map.course_keepers().gather()
	if _signals:
		_signals.advance(delta)
""", """	var lap_w := SpikeLap.now()
	if _map:
		_map.course_keepers().gather()
	SpikeLap.since("crowd.course_keepers_gather", lap_w, 2000)
	lap_w = SpikeLap.now()
	if _signals:
		_signals.advance(delta)
	SpikeLap.since("crowd.signals_advance", lap_w, 2000)
	lap_w = SpikeLap.now()
"""),
        ("""	_pockets.refresh(_map)
	_tick_the_car_free_start(delta)
""", """	_pockets.refresh(_map)
	SpikeLap.since("crowd.pockets_refresh", lap_w, 2000)
	lap_w = SpikeLap.now()
	_tick_the_car_free_start(delta)
	SpikeLap.since("crowd.car_free_start", lap_w, 2000)
	lap_w = SpikeLap.now()
"""),
        ("""	space_out_the_traffic(delta)
	# And so does a queue at a checkpoint""", """	space_out_the_traffic(delta)
	SpikeLap.since("crowd.space_out_the_traffic", lap_w, 2000)
	lap_w = SpikeLap.now()
	# And so does a queue at a checkpoint"""),
        ("""	_hold_walkers_at_doors(delta)

## Tells every car how much clear road""", """	_hold_walkers_at_doors(delta)
	SpikeLap.since("crowd.hold_walkers_at_doors", lap_w, 2000)

## Tells every car how much clear road"""),
        ("""	var lanes := _resolve_the_queues()
	_keep_room_for_the_turning(lanes)
	_index_the_queues(lanes)
	_book_the_turns()
	_give_way_at_junctions()
	_stop_for_gates(delta)
""", """	var lap_s := SpikeLap.now()
	var lanes := _resolve_the_queues()
	SpikeLap.since("crowd.resolve_the_queues", lap_s, 2000)
	lap_s = SpikeLap.now()
	_keep_room_for_the_turning(lanes)
	SpikeLap.since("crowd.keep_room_for_the_turning", lap_s, 2000)
	lap_s = SpikeLap.now()
	_index_the_queues(lanes)
	SpikeLap.since("crowd.index_the_queues", lap_s, 2000)
	lap_s = SpikeLap.now()
	_book_the_turns()
	SpikeLap.since("crowd.book_the_turns", lap_s, 2000)
	lap_s = SpikeLap.now()
	_give_way_at_junctions()
	SpikeLap.since("crowd.give_way_at_junctions", lap_s, 2000)
	lap_s = SpikeLap.now()
	_stop_for_gates(delta)
	SpikeLap.since("crowd.stop_for_gates", lap_s, 2000)
"""),
    ],
    "src/events/simulation/event_manager.gd": [
        ("""	_streaming.advance_the_broadcast(delta)
	step_the_repeats(delta)
	var she_is_here := world.has_player()
	if she_is_here:
		step_what_is_ahead(delta)
		_spawner.summon_what_has_been_sighted(_walk_events.plans())
		_spawner.report_the_pelicans_in_view()
		_watch_the_encounters(delta)
		# A place she has reached sets its row off before the warnings run, so a row set off at once
		# comes on this tick.
		_set_off.watch(world.player().global_position)
		_warnings.run(delta, world.player().global_position)
	step_the_encounters(delta)
	if she_is_here:
		_warnings.warn_about_the_ground_she_is_on()
	step_the_doors(delta)
""", """	var lap_all := SpikeLap.now()
	var lap := SpikeLap.now()
	_streaming.advance_the_broadcast(delta)
	SpikeLap.since("events.advance_the_broadcast", lap, 3000)
	lap = SpikeLap.now()
	step_the_repeats(delta)
	SpikeLap.since("events.step_the_repeats", lap, 3000)
	var she_is_here := world.has_player()
	if she_is_here:
		lap = SpikeLap.now()
		step_what_is_ahead(delta)
		SpikeLap.since("events.step_what_is_ahead", lap, 3000)
		lap = SpikeLap.now()
		_spawner.summon_what_has_been_sighted(_walk_events.plans())
		SpikeLap.since("events.summon_what_has_been_sighted", lap, 3000)
		lap = SpikeLap.now()
		_spawner.report_the_pelicans_in_view()
		_watch_the_encounters(delta)
		SpikeLap.since("events.watch_the_encounters", lap, 3000)
		lap = SpikeLap.now()
		# A place she has reached sets its row off before the warnings run, so a row set off at once
		# comes on this tick.
		_set_off.watch(world.player().global_position)
		SpikeLap.since("events.set_off_watch", lap, 3000)
		lap = SpikeLap.now()
		_warnings.run(delta, world.player().global_position)
		SpikeLap.since("events.warnings_run", lap, 3000)
	lap = SpikeLap.now()
	step_the_encounters(delta)
	SpikeLap.since("events.step_the_encounters", lap, 3000)
	lap = SpikeLap.now()
	if she_is_here:
		_warnings.warn_about_the_ground_she_is_on()
	step_the_doors(delta)
	SpikeLap.since("events.warn_ground_and_doors", lap, 3000)
	SpikeLap.since("events.tick", lap_all, 8000)
"""),
        ("""	for instance: EventInstance in world.instances().duplicate():
		if is_instance_valid(instance) and not instance.is_held_by_hand():
			instance.step(delta)
""", """	for instance: EventInstance in world.instances().duplicate():
		if is_instance_valid(instance) and not instance.is_held_by_hand():
			var lap_i := SpikeLap.now()
			instance.step(delta)
			SpikeLap.since("events.instance_step", lap_i, 2000, "%s at %s" % [instance.row_id(), str(instance.global_position.round())])
"""),
        ("""	_look_through_the_camera()
	var timing := world.surroundings().timing()
	if timing.is_on():
		var outer := timing.enter(FrameTiming.UNIT_DRAW)""", """	var lap_a := SpikeLap.now()
	_look_through_the_camera()
	SpikeLap.since("events.look_through_the_camera", lap_a, 2000)
	var timing := world.surroundings().timing()
	if timing.is_on():
		var outer := timing.enter(FrameTiming.UNIT_DRAW)"""),
        ("""	if not _recipe_plan and _ahead.has_director():
		_ahead.site_what_is_on_her_way(delta)
	_streaming.stream_around(world.player().global_position)
	if not _recipe_plan and _ahead.has_director():
		_ahead.place_what_is_owed_ahead(delta)
""", """	lap_a = SpikeLap.now()
	if not _recipe_plan and _ahead.has_director():
		_ahead.site_what_is_on_her_way(delta)
	SpikeLap.since("events.site_what_is_on_her_way", lap_a, 2000)
	lap_a = SpikeLap.now()
	_streaming.stream_around(world.player().global_position)
	SpikeLap.since("events.stream_around", lap_a, 2000)
	lap_a = SpikeLap.now()
	if not _recipe_plan and _ahead.has_director():
		_ahead.place_what_is_owed_ahead(delta)
	SpikeLap.since("events.place_what_is_owed_ahead", lap_a, 2000)
"""),
    ],
    "src/crowd/lane_mover.gd": [
        ("""	_turn_back_hold = maxf(0.0, _turn_back_hold - delta)
	# The kind's own start of the frame: a walker's sidestep and yield clocks; a car's bob, its
	# give-way, and the arc it may be following, which is the whole of its frame while it is on one.
	# It also ends the frame for a body held where it stands — a walker inside a checkpoint hut, a
	# car a pocket has caught — recycled, if it has to be, by the kind's own rule.
	if _strategy.begin_frame(delta):
		end_the_frame(delta)
		return
""", """	_turn_back_hold = maxf(0.0, _turn_back_hold - delta)
	var sampled := SpikeLap.sampled() and (get_instance_id() % 4) == 0
	var kind_name := ""
	if sampled:
		var strategy_script: GDScript = _strategy.get_script()
		kind_name = strategy_script.get_global_name()
	var lap_m := SpikeLap.now()
	if _strategy.begin_frame(delta):
		if sampled:
			SpikeLap.since("step." + kind_name + ".begin_frame_held", lap_m, 1000000000)
		end_the_frame(delta)
		return
	if sampled:
		SpikeLap.since("step." + kind_name + ".begin_frame", lap_m, 1000000000)
		lap_m = SpikeLap.now()
"""),
        ("""	_propose_the_step(delta)
	if _map.course_keepers().has_any():
		_strategy.give_way_on_the_step(delta)
	_keep_out_of_a_body(stood_on)
	position = _move.commit()
	_strategy.after_the_step(delta)
	_look_ahead()
	if _field.has_stretch() and _walks_off_the_stretch() and _out_of_view():
		_recycle()
		end_the_frame(delta)
		return
""", """	_propose_the_step(delta)
	if sampled:
		SpikeLap.since("step." + kind_name + ".propose", lap_m, 1000000000)
		lap_m = SpikeLap.now()
	if _map.course_keepers().has_any():
		_strategy.give_way_on_the_step(delta)
	if sampled:
		SpikeLap.since("step." + kind_name + ".give_way_on_the_step", lap_m, 1000000000)
		lap_m = SpikeLap.now()
	_keep_out_of_a_body(stood_on)
	if sampled:
		SpikeLap.since("step." + kind_name + ".keep_out_of_a_body", lap_m, 1000000000)
		lap_m = SpikeLap.now()
	position = _move.commit()
	_strategy.after_the_step(delta)
	if sampled:
		SpikeLap.since("step." + kind_name + ".commit_and_after_the_step", lap_m, 1000000000)
		lap_m = SpikeLap.now()
	_look_ahead()
	if sampled:
		SpikeLap.since("step." + kind_name + ".look_ahead", lap_m, 1000000000)
		lap_m = SpikeLap.now()
	if _field.has_stretch() and _walks_off_the_stretch() and _out_of_view():
		_recycle()
		end_the_frame(delta)
		return
	if sampled:
		SpikeLap.since("step." + kind_name + ".stretch_check", lap_m, 1000000000)
		lap_m = SpikeLap.now()
"""),
        ("""	if _has_left_the_field() or (_strategy.has_nowhere_to_turn() and _out_of_view()):
		_recycle()
	end_the_frame(delta)
""", """	if sampled:
		SpikeLap.since("step." + kind_name + ".divert", lap_m, 1000000000)
		lap_m = SpikeLap.now()
	if _has_left_the_field() or (_strategy.has_nowhere_to_turn() and _out_of_view()):
		_recycle()
	if sampled:
		SpikeLap.since("step." + kind_name + ".left_the_field_and_recycle", lap_m, 1000000000)
		lap_m = SpikeLap.now()
	end_the_frame(delta)
	if sampled:
		SpikeLap.since("step." + kind_name + ".end_the_frame", lap_m, 1000000000)
"""),
    ],
    "src/events/simulation/event_director.gd": [
        ("""		var laid := _siting.lay_just_ahead(plan) if _just_ahead.has(plan) \\
				else _siting.lay_ahead(plan)
""", """		var lap_l := SpikeLap.now()
		var laid := _siting.lay_just_ahead(plan) if _just_ahead.has(plan) \\
				else _siting.lay_ahead(plan)
		SpikeLap.since("siting.lay_ahead", lap_l, 1000, "%s just_ahead=%s laid=%s" % [plan.row_id(), str(_just_ahead.has(plan)), str(laid)])
"""),
    ],
    "src/events/model/unit_draw.gd": [
        ("""func _draw_alone(unit: PlacementUnit) -> Array[EventPlan]:
	var among: Array[EventPlan] = _dawn.duplicate()""", """func _draw_alone(unit: PlacementUnit) -> Array[EventPlan]:
	var lap_u := SpikeLap.now()
	var drawn_plans := _draw_alone_timed(unit)
	SpikeLap.since("unit_draw.draw_alone", lap_u, 2000, "unit %s kind %s bounds %s placed %d" % [unit.name(), str(unit.kind()), str(unit.bounds().size), drawn_plans.size()])
	return drawn_plans

func _draw_alone_timed(unit: PlacementUnit) -> Array[EventPlan]:
	var among: Array[EventPlan] = _dawn.duplicate()"""),
    ],
    "src/events/simulation/events_ahead.gd": [
        ("""	var moved := _director.site_what_is_on_her_way(delta, body.global_position, body.velocity)
	for plan in moved:""", """	var lap_s := SpikeLap.now()
	var moved := _director.site_what_is_on_her_way(delta, body.global_position, body.velocity)
	SpikeLap.since("siting.director_site", lap_s, 1000, "moved %d" % moved.size())
	for plan in moved:
		var lap_t := SpikeLap.now()"""),
        ("""			_put_down_on_her_route(plan, body)
			continue
		_streaming.move_the_body(plan)""", """			_put_down_on_her_route(plan, body)
			SpikeLap.since("siting.put_down_on_her_route", lap_t, 1000, plan.row_id())
			continue
		_streaming.move_the_body(plan)
		SpikeLap.since("siting.move_the_body", lap_t, 1000, plan.row_id())"""),
    ],
    "src/resistance/resistance_director.gd": [
        ("""		var task := ResistanceSteps.by_index(step_index + 1, _steps)
		_begin_step(task, false)
		_rig_her_route_for(task)
		return""", """		var task := ResistanceSteps.by_index(step_index + 1, _steps)
		var lap_r := SpikeLap.now()
		_begin_step(task, false)
		SpikeLap.since("resistance.begin_step_after_mark", lap_r, 2000)
		lap_r = SpikeLap.now()
		_rig_her_route_for(task)
		SpikeLap.since("resistance.rig_her_route_for", lap_r, 2000)
		return"""),
        ("""	else:
		at = _place_contact(_step, _rng, mark)
""", """	else:
		var lap_p := SpikeLap.now()
		at = _place_contact(_step, _rng, mark)
		SpikeLap.since("resistance.place_contact", lap_p, 2000)
"""),
        ("""	if at != Vector2.INF and not _she_can_be_sent_to(_ground, her, _nothing_stands_on):""",
         """	var lap_q := SpikeLap.now()
	var sendable := at == Vector2.INF or _she_can_be_sent_to(_ground, her, _nothing_stands_on)
	SpikeLap.since("resistance.she_can_be_sent_to", lap_q, 2000)
	if at != Vector2.INF and not sendable:"""),
        ("""func _start_the_day(day: int, rng: RandomNumberGenerator, day_length: float) -> void:
	_clear()""", """func _start_the_day(day: int, rng: RandomNumberGenerator, day_length: float) -> void:
	var lap_d := SpikeLap.now()
	_start_the_day_timed(day, rng, day_length)
	SpikeLap.since("resistance.start_the_day", lap_d, 2000)

func _start_the_day_timed(day: int, rng: RandomNumberGenerator, day_length: float) -> void:
	_clear()"""),
    ],
}


def main():
    if len(sys.argv) != 2 or sys.argv[1] in ("-h", "--help"):
        print(__doc__)
        sys.exit(0 if len(sys.argv) == 2 else 2)
    root = Path(sys.argv[1])
    (root / "src" / "spike_lap.gd").write_text(LAP)
    for name, edits in EDITS.items():
        path = root / name
        text = path.read_text()
        for old, new in edits:
            if text.count(old) != 1:
                sys.exit(f"{name}: {text.count(old)} matches for: {old[:60]!r}")
            text = text.replace(old, new)
        path.write_text(text)
    print("instrumented", ", ".join(EDITS))


if __name__ == "__main__":
    main()
