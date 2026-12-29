"""counts.py CHECKOUT: what the interpreter does in the crowd's tick with the cars in, by NativeWayPastHer.counts() of the counting template."""
import sys,pathlib
src=pathlib.Path(sys.argv[1])/'src'
p=src/'crowd/crowd.gd'; t=p.read_text(); o='func _physics_process(delta: float) -> void:\n'; assert t.count(o)==1
i=t.index(o); j=t.index('\nfunc ',i+10) if '\nfunc ' in t[i+10:] else len(t)
t=t[:i]+'''func _physics_process(delta: float) -> void:
	var before := NativeWayPastHer.counts()
	_counted_process(delta)
	var after := NativeWayPastHer.counts()
	var which := 1 if _cars.size() >= 34 else 0
	PT.tick_counts[which] += 1
	var sums := PT.counted[which]
	if sums.is_empty():
		sums.resize(before.size())
	for i in before.size():
		sums[i] += after[i] - before[i]
	PT.counted[which] = sums

func _counted_process(delta: float) -> void:
'''+t[i+len(o):]
p.write_text(t)
p=src/'pt.gd'; t=p.read_text(); p.write_text(t.replace('static var variant := 0\n','static var variant := 0\nstatic var counted: Array[PackedInt64Array] = [PackedInt64Array(), PackedInt64Array()]\nstatic var tick_counts := PackedInt64Array([0, 0])\n',1))
p=pathlib.Path(sys.argv[1])/'pt/replay.gd'; t=p.read_text(); assert '"pair": pair,' in t; p.write_text(t.replace('"pair": pair,','"pair": pair, "counted": PT.counted, "tick_counts": PT.tick_counts,',1))
