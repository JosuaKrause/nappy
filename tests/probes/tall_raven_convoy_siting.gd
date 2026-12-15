extends RefCounted
## Measurement probe for tall-raven, the convoy's siting costs several frames each time the
## director sites it. Not a suite: it prints rather than asserting, so it lives under
## `tests/probes/`, where the runner never discovers it, and runs only by name:
##
##     tools/test.sh probes/tall_raven_convoy_siting.gd      (prints TR lines)
##
## **What it measures** is the milliseconds of each turn of the director's clock that sites a
## convoy (the army truck sent in the lane beside her): a handout, or a refused turn (the row waits
## for room and is asked again a second later), in two walks. The forced walk hands the director
## nothing but the convoy every `FORCED_INTERVAL` seconds on day 13 over `FORCED_CITIES` generated
## cities, `FORCED_SECONDS` each; the natural walk is the whole of days 13 and 14 over
## `NATURAL_CITIES` cities, the director handed each day's whole plan, the day's own convoys among
## its rows. Each walks the arterial's sidewalk and turns round at the map's ends, as
## `tests/probes/gray_bunny_cyclists_sent.gd` does.
##
## **What it prints to compare two revisions**: one `TRF` line for every siting turn that sent a
## convoy or refused one (its time on the walk, her place and the route's size and ends), which two
## revisions' runs must give identically (`grep '^TRF'` of each, diffed), and `TRT` lines
## with the times, which are the revision's own. A siting turn is read off the director's own
## clock before the call (`_next_in`, read as a probe may), so the classification does not depend
## on how long a call took. Uses only `EventDirector.start_day()`, `force()` and `due()`, so it
## measures the code before and after a change alike.

const BASE_SEED := 772041
const FORCED_CITIES := 6
const FORCED_SECONDS := 300.0
const FORCED_INTERVAL := 5.0
const FORCED_DAY := 13
const NATURAL_CITIES := 12
const NATURAL_DAYS: Array[int] = [13, 14]
const STEP := 0.2

func run(t: TestRunner) -> void:
	var forced := _walk(true)
	var natural := _walk(false)
	_print_times("forced", forced)
	_print_times("natural", natural)
	t.check(int(forced["handed"]) > 0, "zz_tall_raven probe sited convoys to count (%d)" % int(forced["handed"]))

## One walk's results: the milliseconds of the handouts and of the refused turns, and their counts.
func _walk(forced: bool) -> Dictionary:
	var out := {"handed": 0, "refused": 0, "handed_ms": [], "refused_ms": []}
	var cities := FORCED_CITIES if forced else NATURAL_CITIES
	for i in cities:
		var map := CityGenerator.generate(BASE_SEED + i * 31, Lattices.game())
		var sites := MastSites.compute(Shipped.rows(), map)
		# The way on is made once a walk, as the event manager hands it in, so a siting is not timed
		# over the through roads' being worked out.
		var way_on := WayOn.new(map, Navigator.new(map), ThroughRoads.over(map, Mover.vehicle()))
		var days: Array[int] = NATURAL_DAYS.duplicate()
		if forced:
			days = [FORCED_DAY]
		for day in days:
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.repaint(state)
			var tree := RouteTree.for_day(map, day, null)
			var plan_rng := RandomNumberGenerator.new()
			plan_rng.seed = hash("tall-raven:plan:%d:%d" % [map.city_seed(), day])
			var consumed: Array[String] = []
			var planned: Array[EventPlan] = GameDawn.of(DaySpec.for_day(day), plan_rng, map) \
					.masts(sites).spent(consumed).on(tree).plan().placements()
			var director := EventDirector.new(Shipped.rows(), map)
			director.use_way_on(way_on)
			if forced:
				director.force("military_convoy", FORCED_INTERVAL)
			var director_rng := RandomNumberGenerator.new()
			director_rng.seed = hash("tall-raven:ahead:%d:%d" % [map.city_seed(), day])
			director.start_day(day, FakeWalkEvents.new().set_plans(planned), director_rng, DaySpec.DirectorSends.THE_DAYS_ROWS)
			_walk_a_day(map, director, day, FORCED_SECONDS if forced else Tuning.day_length(day), out)
	return out

func _walk_a_day(map: CityMap, director: EventDirector, day: int, seconds: float,
		out: Dictionary) -> void:
	var y_max: float = map.world_size().y
	var pos := CrowdLanes.arterial_pavement(map)
	pos.y = y_max * 0.5
	var vel := Vector2(0.0, -Tuning.WALK_SPEED)
	var t := 0.0
	while t < seconds:
		var step := minf(STEP, seconds - t)
		var sites_now: bool = float(director.get("_next_in")) - step <= 0.0
		var began := Time.get_ticks_usec()
		var due: Array = director.due(step, pos, vel)
		var ms := float(Time.get_ticks_usec() - began) / 1000.0
		if sites_now:
			var sent_convoy := not due.is_empty() and (due[0] as EventDef).id() == "military_convoy"
			if sent_convoy:
				var path := due[1] as PackedVector2Array
				out["handed"] = int(out["handed"]) + 1
				(out["handed_ms"] as Array).append(ms)
				print("TRF seed %d day %d t %.1f her (%.0f, %.0f) HANDED %d points (%.1f, %.1f) to (%.1f, %.1f)"
						% [map.city_seed(), day, t, pos.x, pos.y, path.size(), path[0].x, path[0].y,
						path[path.size() - 1].x, path[path.size() - 1].y])
			elif due.is_empty():
				out["refused"] = int(out["refused"]) + 1
				(out["refused_ms"] as Array).append(ms)
				print("TRF seed %d day %d t %.1f her (%.0f, %.0f) REFUSED" % [map.city_seed(), day, t, pos.x, pos.y])
		pos += vel * step
		if pos.y < 0.0 or pos.y > y_max:
			vel.y = -vel.y
			pos.y = clampf(pos.y, 0.0, y_max)
		t += step

func _print_times(label: String, result: Dictionary) -> void:
	for kind: String in ["handed", "refused"]:
		var times: Array = result[kind + "_ms"]
		times.sort()
		if times.is_empty():
			print("TRT %s %s: none" % [label, kind])
			continue
		var median: float = times[times.size() / 2]
		var p95: float = times[mini(times.size() - 1, int(float(times.size()) * 0.95))]
		print("TRT %s %s: n %d, median %.2f ms, p95 %.2f ms, worst %.2f ms"
				% [label, kind, times.size(), median, p95, times[times.size() - 1]])
