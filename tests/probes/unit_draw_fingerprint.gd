extends RefCounted
## **Every placement a day holds once every unit has drawn, printed one line each**, so a change to
## the cost of a unit's draw (the ground it asks, the rules it judges with) can be shown to place
## exactly what it placed before. Not a suite: it prints rather than asserts, so it lives here
## under `tests/probes/`, where the runner never discovers it, and runs only by name, on main and
## on the change, comparing the two:
##
##     tools/test.sh probes/unit_draw_fingerprint.gd > before.txt
##     grep '^UF ' before.txt > before.uf     (and the same for after; `diff` the two)
##
## Per set of cities and day 1 to 14, each city planned as the placement probes plan it
## (`PlacementProbeDay`: the day's closures, holds, region wall and seals, then the dawn, with every
## unit drawn by `GameDawn.draw_every_unit()`, nearest the city's corner first), the row, tile, point,
## facing, role and route of every placement, the units' own among them. **Two sets of cities**
## (`SETS`, the city index each starts at) so a seed that suits the change by luck is not the
## only one read; the draw is the same whatever order the units are asked in (`UnitDraw`), so one
## order is asked. Nothing here reads a clock: the lines are equal run to run and machine to machine.

const CITIES := 3
## The index of the first city of each set of cities (`PlacementProbeDay.prepared()`'s `i`).
const SETS: Array[int] = [0, 20]

func run(t: TestRunner) -> void:
	var printed := 0
	for first in SETS:
		for i in range(first, first + CITIES):
			for day in range(1, 15):
				printed += _a_day(t, i, day)
	print("UF_TOTAL %d placements" % printed)
	t.check(printed > 0, "there were placements to print (%d)" % printed)

func _a_day(t: TestRunner, i: int, day: int) -> int:
	var the_day := PlacementProbeDay.prepared(day, i, "unit_draw_fingerprint", t)
	var map := the_day.map
	var plans := the_day.placements()
	for index in plans.size():
		var plan := plans[index]
		var tile := map.world_to_tile(plan.placed_at()) if plan.is_placed() else Vector2i(-1, -1)
		print("UF city %d day %d | %d | %s | tile %s | at %s | facing %s | role %d | path %s"
				% [i, day, index, plan.row_id(), tile, plan.placed_at(), plan.faces(), plan.role(),
				plan.walks()])
	the_day.city.free()
	return plans.size()
