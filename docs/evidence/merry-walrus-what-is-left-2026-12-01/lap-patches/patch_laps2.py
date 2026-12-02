
import sys
from pathlib import Path
root = Path(sys.argv[1])
def sub(path, old, new, count=1):
    p = root / path
    s = p.read_text()
    assert s.count(old) == count, (path, old[:70], s.count(old))
    p.write_text(s.replace(old, new))
D = "src/events/simulation/event_director.gd"
sub(D, """	var waited := _send_what_waited(at, heading, view)
	if not waited.is_empty():
		return waited
""", """	var lap_w := SpikeLap.now()
	var waited := _send_what_waited(at, heading, view)
	SpikeLap.since("due.send_what_waited", lap_w, 1000)
	if not waited.is_empty():
		return waited
""")
sub(D, """	if from_the_bag and next.spawn_mode_on(_day) == EventDef.SpawnMode.MAP \\
			and not next.is_sent_ahead():
		_place_on_her_route(next)
		return []
	var sited := _sited(next, at, heading, view)
""", """	if from_the_bag and next.spawn_mode_on(_day) == EventDef.SpawnMode.MAP \\
			and not next.is_sent_ahead():
		var lap_r := SpikeLap.now()
		_place_on_her_route(next)
		SpikeLap.since("due.place_on_her_route", lap_r, 1000, next._id)
		return []
	var lap_s := SpikeLap.now()
	var sited := _sited(next, at, heading, view)
	SpikeLap.since("due.sited", lap_s, 1000, "%s from_bag=%s" % [next._id, from_the_bag])
""")
sub(D, """	var moved: Array[EventPlan] = []
	_forget_what_is_real()
""", """	var moved: Array[EventPlan] = []
	var lap_f := SpikeLap.now()
	_forget_what_is_real()
	SpikeLap.since("dir.forget_what_is_real", lap_f, 1000)
""")
sub(D, """	_siting.begin_look(at, heading)
	for plan in _on_her_way:
		if plan.is_placed() and not _is_no_longer_on_her_way(plan, at, heading, elapsed):
			continue
""", """	var lap_b := SpikeLap.now()
	_siting.begin_look(at, heading)
	SpikeLap.since("dir.begin_look", lap_b, 1000)
	for plan in _on_her_way:
		var lap_n := SpikeLap.now()
		var still := plan.is_placed() and not _is_no_longer_on_her_way(plan, at, heading, elapsed)
		SpikeLap.since("dir.is_no_longer_on_her_way", lap_n, 1000, plan.row_id())
		if still:
			continue
""")
sub(D, """	_siting.end_look()
	return moved""", """	var lap_e := SpikeLap.now()
	_siting.end_look()
	SpikeLap.since("dir.end_look", lap_e, 1000)
	return moved""")
A = "src/events/simulation/events_ahead.gd"
sub(A, """	var moved := _director.site_what_is_on_her_way(delta, body.global_position, body.velocity)
	for plan in moved:""", """	var lap_d := SpikeLap.now()
	var moved := _director.site_what_is_on_her_way(delta, body.global_position, body.velocity)
	SpikeLap.since("ahead.director_site", lap_d, 1000)
	for plan in moved:
		var lap_m := SpikeLap.now()""")
sub(A, """		_streaming.move_the_body(plan)
		# A mast's id""", """		_streaming.move_the_body(plan)
		SpikeLap.since("ahead.put_down_or_move_body", lap_m, 1000, plan.row_id())
		# A mast's id""")
sub(A, """	var due := _director.due(delta, body.global_position, body.velocity, world.visible_view())
	if due.is_empty():""", """	var lap_u := SpikeLap.now()
	var due := _director.due(delta, body.global_position, body.velocity, world.visible_view())
	SpikeLap.since("ahead.due", lap_u, 1000, "" if due.is_empty() else (due[0] as EventDef)._id)
	if due.is_empty():""")
print("patched2")
