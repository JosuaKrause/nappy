extends RefCounted
## Measurement probe for the design brisk-marmot's "the tick" (its section 11.2): **the milliseconds of each turn of
## the director's clock that sites the unmarked van** (the van sent in her lane toward her), against the army convoy's
## on the same walks, which `tests/probes/tall_raven_convoy_siting.gd` brought down to a few milliseconds. Not a
## suite: it prints rather than asserting, so it lives under `tests/probes/` and runs only by name:
##
##     tools/test.sh probes/brisk_marmot_van_siting.gd      (prints BV lines)
##
## **What it measures.** The forced walk hands the director nothing but one row every `FORCED_INTERVAL` seconds on
## day 13 (a day the unmarked van hunts on) over `FORCED_CITIES` generated cities, `FORCED_SECONDS` each, once for the
## convoy and once for the van, walking the arterial's sidewalk and turning at the map's ends exactly as the convoy
## probe does. A turn that hands the row or refuses it (the row waits for room and is asked again) is timed, read off the
## director's own clock before the call. Printed: a `BVT` line per row and kind of turn with the count, the median, the
## 95th percentile and the worst, in milliseconds. The two rows are read on one machine in one run, so the comparison
## between them is the figure; the time of either is the machine's own.
##
## **What it does not measure**: `PassersBy.nearest()`'s own cost, which the van asks only while it is stopped
## for its men and the man asks once a tick of his run, and which the crowd answers by scanning the walkers in its
## rectangle (no per-van scan); and a van in her view in a walk with a real crowd. Uses only
## `EventDirector.start_day()`, `force()` and `due()`.

const BASE_SEED := 772041
const FORCED_CITIES := 6
const FORCED_SECONDS := 300.0
const FORCED_INTERVAL := 5.0
const FORCED_DAY := 13
const STEP := 0.2

func run(t: TestRunner) -> void:
	for row_id: String in ["military_convoy", "abduction"]:
		var result := _walk(row_id)
		_print_times(row_id, result)
		t.check(int(result["handed"]) > 0, "the probe sited %s to count (%d)" % [row_id, int(result["handed"])])

## One walk's results: the milliseconds of the handouts and of the refused turns, and their counts.
func _walk(row_id: String) -> Dictionary:
	var out := {"handed": 0, "refused": 0, "handed_ms": [], "refused_ms": [], "row": row_id}
	for i in FORCED_CITIES:
		var map := CityGenerator.generate(BASE_SEED + i * 31, Lattices.game())
		var sites := MastSites.compute(Shipped.rows(), map)
		# The way on is made once a walk, as the event manager hands it in, so a siting is not timed
		# over the through roads' being worked out.
		var way_on := WayOn.new(map, Navigator.new(map), ThroughRoads.over(map, Mover.vehicle()))
		for day: int in [FORCED_DAY]:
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
			director.force(row_id, FORCED_INTERVAL)
			var director_rng := RandomNumberGenerator.new()
			director_rng.seed = hash("tall-raven:ahead:%d:%d" % [map.city_seed(), day])
			director.start_day(day, FakeWalkEvents.new().set_plans(planned), director_rng, DaySpec.DirectorSends.THE_DAYS_ROWS)
			_walk_a_day(map, director, day, FORCED_SECONDS, out)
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
			var sent_row := not due.is_empty() and (due[0] as EventDef).id() == str(out["row"])
			if sent_row:
				var path := due[1] as PackedVector2Array
				out["handed"] = int(out["handed"]) + 1
				(out["handed_ms"] as Array).append(ms)
				print("BVF seed %d day %d t %.1f her (%.0f, %.0f) HANDED %d points (%.1f, %.1f) to (%.1f, %.1f)"
						% [map.city_seed(), day, t, pos.x, pos.y, path.size(), path[0].x, path[0].y,
						path[path.size() - 1].x, path[path.size() - 1].y])
			elif due.is_empty():
				out["refused"] = int(out["refused"]) + 1
				(out["refused_ms"] as Array).append(ms)
				print("BVF seed %d day %d t %.1f her (%.0f, %.0f) REFUSED" % [map.city_seed(), day, t, pos.x, pos.y])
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
			print("BVT %s %s: none" % [label, kind])
			continue
		var median: float = times[times.size() / 2]
		var p95: float = times[mini(times.size() - 1, int(float(times.size()) * 0.95))]
		print("BVT %s %s: n %d, median %.2f ms, p95 %.2f ms, worst %.2f ms"
				% [label, kind, times.size(), median, p95, times[times.size() - 1]])
