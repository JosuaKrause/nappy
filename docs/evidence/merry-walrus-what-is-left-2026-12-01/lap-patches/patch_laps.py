
import sys
from pathlib import Path
root = Path(sys.argv[1])
def sub(path, old, new, count=1):
    p = root / path
    s = p.read_text()
    assert s.count(old) == count, (path, old[:60], s.count(old))
    p.write_text(s.replace(old, new))

(root / "src/spike_lap.gd").write_text('''class_name SpikeLap
extends RefCounted
static func now() -> int:
	return Time.get_ticks_usec()
static func since(label: String, from: int, floor_usec: int, detail: String = "") -> void:
	var spent := Time.get_ticks_usec() - from
	if spent >= floor_usec:
		print("[SPIKE] %s %.1fms tick=%d %s" % [label, spent / 1000.0, Engine.get_physics_frames(), detail])
''')

sub("src/events/simulation/event_manager.gd", """	_streaming.advance_the_broadcast(delta)
	step_the_repeats(delta)
	var she_is_here := world.has_player()
	if she_is_here:
		step_what_is_ahead(delta)
		_spawner.summon_what_has_been_sighted(_walk_events.plans_that_call_in())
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
	step_the_repeats(delta)
	SpikeLap.since("ev.broadcast_and_repeats", lap, 2000)
	var she_is_here := world.has_player()
	if she_is_here:
		lap = SpikeLap.now()
		step_what_is_ahead(delta)
		SpikeLap.since("ev.step_what_is_ahead", lap, 2000)
		lap = SpikeLap.now()
		_spawner.summon_what_has_been_sighted(_walk_events.plans_that_call_in())
		_spawner.report_the_pelicans_in_view()
		SpikeLap.since("ev.summon_and_pelicans", lap, 2000)
		lap = SpikeLap.now()
		_watch_the_encounters(delta)
		SpikeLap.since("ev.watch_the_encounters", lap, 2000)
		lap = SpikeLap.now()
		_set_off.watch(world.player().global_position)
		SpikeLap.since("ev.set_off_watch", lap, 2000)
		lap = SpikeLap.now()
		_warnings.run(delta, world.player().global_position)
		SpikeLap.since("ev.warnings_run", lap, 2000)
	lap = SpikeLap.now()
	step_the_encounters(delta)
	SpikeLap.since("ev.step_the_encounters", lap, 2000)
	lap = SpikeLap.now()
	if she_is_here:
		_warnings.warn_about_the_ground_she_is_on()
	step_the_doors(delta)
	SpikeLap.since("ev.ground_and_doors", lap, 2000)
	SpikeLap.since("ev.whole_tick_before_hard_fails", lap_all, 4000)
""")

sub("src/events/simulation/event_manager.gd", """	_look_through_the_camera()
	var timing := world.surroundings().timing()
	if timing.is_on():
		var outer := timing.enter(FrameTiming.UNIT_DRAW)
		_ahead.draw_what_comes_near(world.player().global_position, _streaming.stream_radius())
		timing.leave(outer)
	else:
		_ahead.draw_what_comes_near(world.player().global_position, _streaming.stream_radius())
	if not _recipe_plan and _ahead.has_director():
		_ahead.site_what_is_on_her_way(delta)
	_streaming.stream_around(world.player().global_position)
	if not _recipe_plan and _ahead.has_director():
		_ahead.place_what_is_owed_ahead(delta)
""", """	var lap := SpikeLap.now()
	_look_through_the_camera()
	SpikeLap.since("ahead.look_through_the_camera", lap, 2000)
	var timing := world.surroundings().timing()
	lap = SpikeLap.now()
	if timing.is_on():
		var outer := timing.enter(FrameTiming.UNIT_DRAW)
		_ahead.draw_what_comes_near(world.player().global_position, _streaming.stream_radius())
		timing.leave(outer)
	else:
		_ahead.draw_what_comes_near(world.player().global_position, _streaming.stream_radius())
	SpikeLap.since("ahead.draw_what_comes_near", lap, 2000)
	lap = SpikeLap.now()
	if not _recipe_plan and _ahead.has_director():
		_ahead.site_what_is_on_her_way(delta)
	SpikeLap.since("ahead.site_what_is_on_her_way", lap, 2000)
	lap = SpikeLap.now()
	_streaming.stream_around(world.player().global_position)
	SpikeLap.since("ahead.stream_around", lap, 2000)
	lap = SpikeLap.now()
	if not _recipe_plan and _ahead.has_director():
		_ahead.place_what_is_owed_ahead(delta)
	SpikeLap.since("ahead.place_what_is_owed_ahead", lap, 2000)
""")

sub("src/events/simulation/event_manager.gd", """	for instance: EventInstance in world.instances().duplicate():
		if is_instance_valid(instance) and not instance.is_held_by_hand():
			instance.step(delta)
""", """	for instance: EventInstance in world.instances().duplicate():
		if is_instance_valid(instance) and not instance.is_held_by_hand():
			var lap_i := SpikeLap.now()
			instance.step(delta)
			SpikeLap.since("ev.instance_step", lap_i, 1500, instance.row_id())
""")

sub("src/events/simulation/event_director.gd", """		var laid := _siting.lay_just_ahead(plan) if _just_ahead.has(plan) \\
				else _siting.lay_ahead(plan)
""", """		var lap_l := SpikeLap.now()
		var laid := _siting.lay_just_ahead(plan) if _just_ahead.has(plan) \\
				else _siting.lay_ahead(plan)
		SpikeLap.since("dir.lay_ahead", lap_l, 1000, "%s laid=%s just=%s" % [plan.row_id(), laid, _just_ahead.has(plan)])
""")

sub("src/resistance/resistance_director.gd", """func _complete_the_contact(step_index: int) -> void:
	_trace.note(""", """func _complete_the_contact(step_index: int) -> void:
	var lap_c := SpikeLap.now()
	_complete_the_contact_inner(step_index)
	SpikeLap.since("res.complete_the_contact", lap_c, 1000, "step %d" % step_index)

func _complete_the_contact_inner(step_index: int) -> void:
	_trace.note(""")
sub("src/resistance/resistance_director.gd", """		_begin_step(task, false)
		_rig_her_route_for(task)
		return
""", """		var lap_b := SpikeLap.now()
		_begin_step(task, false)
		SpikeLap.since("res.begin_step_of_task", lap_b, 1000, "step %d" % step_index)
		lap_b = SpikeLap.now()
		_rig_her_route_for(task)
		SpikeLap.since("res.rig_her_route_for", lap_b, 1000, "step %d" % step_index)
		return
""")
sub("src/resistance/resistance_director.gd", """	_happenings.tick(delta, _player_position(), _player_velocity())
	if _taken_neighbor:""", """	var lap_h := SpikeLap.now()
	_happenings.tick(delta, _player_position(), _player_velocity())
	SpikeLap.since("res.happenings_tick", lap_h, 1500)
	if _taken_neighbor:""")
sub("src/resistance/resistance_director.gd", """	if step and step.target_kind == ResistanceSteps.TargetKind.PARK_SWING:
		_happenings.take_the_park(_reach_obstruction())""", """	if step and step.target_kind == ResistanceSteps.TargetKind.PARK_SWING:
		var lap_p := SpikeLap.now()
		_happenings.take_the_park(_reach_obstruction())
		SpikeLap.since("res.take_the_park", lap_p, 1000)""")
print("patched")
