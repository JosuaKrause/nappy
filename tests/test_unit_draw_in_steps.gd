extends RefCounted
## **A day's units drawn in steps place what they place drawn whole**, on generated days: the guarantee
## that stepping returns to the caller between two questions and changes nothing, which no suite of
## one module can hold since it spans `UnitDraw`, `MarbleDraw` and its job, the judge
## (`RuledLocationGround`, its offer) and the day's rules (`StreetInvalidation`, its ask and the line
## rule's pieces) with the memos each keeps between asks, which no stand-in holds. The real cities
## are the point (a measurement needs a city the generator can make), so the suite builds them
## (`PlacementProbeDay`) and stands in for nothing.
##
## Two cities, days 1, 8 and 12, each day planned twice from one seed with its units undrawn
## (`GameDawn.undrawn()`): one drawn whole, unit after unit, the other with every unit's draw worked
## out ahead one step a call in an order of its own and then taken in a third
## (`PlacementProbeDay.placements_worked_ahead()`). Every placement's row, tile, point, facing, role
## and route is equal, as sets of lines, and the stepped pass took more steps than it drew units and
## used the kept draws, so it was not a whole draw in disguise.
##
## **The time of a step** is measured over every step of that pass: the distribution is printed, and
## where `CI` is set the 99th percentile is held under twice the budget a frame of work ahead has
## (`EventsAhead.WORK_AHEAD_BUDGET_USEC`), since a step the budget cannot stop in is a frame it
## cannot keep.

const CITIES: Array[int] = [0, 20]
const DAYS: Array[int] = [1, 8, 12]

func run(t: TestRunner) -> void:
	var durations: Array[int] = []
	for i in CITIES:
		for day in DAYS:
			_a_day(t, i, day, durations)
	_the_time_of_a_step(t, durations)

func _a_day(t: TestRunner, i: int, day: int, durations: Array[int]) -> void:
	var tag := "city %d day %d" % [i, day]
	var whole_day := PlacementProbeDay.prepared(day, i, "unit_draw_in_steps", t)
	var whole := _lines(whole_day, whole_day.placements())
	whole_day.city.free()
	var marks: Array[int] = [0]
	var timed := func(count: int) -> void:
		var now := Time.get_ticks_usec()
		if count > 1:
			durations.append(now - marks[0])
		marks[0] = now
	var stepped_day := PlacementProbeDay.prepared(day, i, "unit_draw_in_steps", t)
	var stepped := _lines(stepped_day, stepped_day.placements_worked_ahead(hash(tag), timed))
	var steps := stepped_day.steps
	var kept_used := stepped_day.worked_ahead
	stepped_day.city.free()
	t.check(not whole.is_empty(), "%s: there were placements to compare (%d)" % [tag, whole.size()])
	t.check(whole == stepped, "%s: drawn in steps it places what it places whole" % tag)
	t.check(kept_used > 0 and steps > kept_used,
			"%s: some draws took more than one step and kept draws were used (%d steps, %d kept)"
			% [tag, steps, kept_used])

## `plans` as sorted lines of what each is by.
func _lines(the_day: PlacementProbeDay, plans: Array[EventPlan]) -> Array[String]:
	var lines: Array[String] = []
	for plan in plans:
		lines.append(the_day.fingerprint_of(plan))
	lines.sort()
	return lines

func _the_time_of_a_step(t: TestRunner, durations: Array[int]) -> void:
	t.check(durations.size() > 100, "there were steps to time (%d)" % durations.size())
	durations.sort()
	var p50 := durations[durations.size() / 2]
	var p99 := durations[mini(durations.size() - 1, int(durations.size() * 0.99))]
	print("STEP_TIMES %d steps: p50 %d us, p99 %d us, p99.9 %d us, worst %d us" % [durations.size(),
			p50, p99, durations[mini(durations.size() - 1, int(durations.size() * 0.999))],
			durations.back()])
	if OS.get_environment("CI") != "":
		t.check(p99 < 2 * EventsAhead.WORK_AHEAD_BUDGET_USEC,
				"the 99th percentile of a step (%d us) is under twice the budget" % p99)
