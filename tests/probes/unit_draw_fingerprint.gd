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
##
## **A second pass per day draws it in steps** (`PlacementProbeDay.placements_worked_ahead()`): every
## unit's draw worked out ahead one step a call in one order and then taken in another, and prints
## the same lines under `UW` (in the order the units were taken, so their index differs) and fails
## where the two passes differ as sets of lines, the index left out. The `UF` lines alone are what
## main's probe prints, so they compare with main's.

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
	print("UW_TOTAL %d placements, %d steps, %d draws worked out at their turn"
			% [_stepped_placements, _stepped_steps, _stepped_ready])
	t.check(printed > 0, "there were placements to print (%d)" % printed)

var _stepped_placements := 0
var _stepped_steps := 0
var _stepped_ready := 0

func _a_day(t: TestRunner, i: int, day: int) -> int:
	var the_day := PlacementProbeDay.prepared(day, i, "unit_draw_fingerprint", t)
	var plans := the_day.placements()
	var whole: Array[String] = []
	for index in plans.size():
		var line := the_day.fingerprint_of(plans[index])
		whole.append(line)
		print("UF city %d day %d | %d | %s" % [i, day, index, line])
	the_day.city.free()
	var again := PlacementProbeDay.prepared(day, i, "unit_draw_fingerprint", t)
	var stepped := again.placements_worked_ahead(hash("%d:%d" % [i, day]))
	var in_steps: Array[String] = []
	for index in stepped.size():
		var line := again.fingerprint_of(stepped[index])
		in_steps.append(line)
		print("UW city %d day %d | %d | %s" % [i, day, index, line])
	_stepped_placements += stepped.size()
	_stepped_steps += again.steps
	_stepped_ready += again.worked_ahead
	again.city.free()
	whole.sort()
	in_steps.sort()
	t.check(whole == in_steps, "city %d day %d: drawn in steps places what it places whole" % [i, day])
	return plans.size()
