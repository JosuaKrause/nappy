
import sys
from pathlib import Path
root = Path(sys.argv[1])
def sub(path, old, new, count=1):
    p = root / path
    s = p.read_text()
    assert s.count(old) == count, (path, old[:70], s.count(old))
    p.write_text(s.replace(old, new))
D = "src/events/simulation/event_director.gd"
sub(D, """	var next := _owed[0] as EventDef
	var from_the_bag := next == null
	if from_the_bag:
		next = _next_on_the_route()
""", """	var next := _owed[0] as EventDef
	var from_the_bag := next == null
	if from_the_bag:
		var lap_x := SpikeLap.now()
		next = _next_on_the_route()
		SpikeLap.since("due.next_on_the_route", lap_x, 1000)
""")
sub(D, """	var handed := _hand_out(next, from_the_bag)
	# Refilled""", """	var lap_o := SpikeLap.now()
	var handed := _hand_out(next, from_the_bag)
	SpikeLap.since("due.hand_out", lap_o, 1000, next._id)
	# Refilled""")
sub(D, """	_next_in -= delta
	if _next_in > 0.0:
		return []
	var lap_w""", """	_next_in -= delta
	if _next_in > 0.0:
		return []
	SpikeLap.since("due.reached_the_clock_turn", SpikeLap.now(), -1, "")
	var lap_w""")
print("patched3")
