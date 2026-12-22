extends RefCounted
## WIP probe: her real body down from the doorway with a stick held at each angle, with the masked man after her. Prints SWEEP lines.
const InteriorRig := preload("res://tests/interior_rig.gd")
const Meeting := preload("res://tests/masked_man_meeting.gd")
func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	var m := Meeting.new(InteriorRig.new())
	for row: int in [7, 8, 9]:
		for deg: int in range(0, 91, 5):
			var line := Meeting.held_at(float(deg), row)
			var out := ""
			for how: Array in [[0.0, INF], [0.55, 0.0], [0.0, 1.5]]:
				var r := await m.meet(t, line.after(how[0], how[1]))
				out += " | %s %.2fs near %.0f stuck %.2f" % [r["outcome"], r["at"], r["closest"], r["stuck"]]
			print("SWEEP row %d deg %d%s" % [row, deg, out])
