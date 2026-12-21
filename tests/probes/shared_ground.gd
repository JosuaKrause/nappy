extends RefCounted
## Measurement probe for **ground two events share**: not a suite, so it runs only by name:
##
##     tools/test.sh probes/shared_ground.gd
##
## Plans `SEEDS` cities' days 1 to 14 as the game plans them (`PlacementProbeDay`, with the day's
## tutorial route), draws every unit, and asks of every two plans what they share, whoever placed
## them: the dawn and the units' draws (`drawn`), a seal (`seal`), the region wall (`wall`). A pair
## of two fixed parts is the planners' own and is not asked.
##
## - `SG bodies`: the two solid bodies overlap, piece by piece where they stand (`BodyStance`);
## - `SG near`: they stand closer than `EventScheduler.EVENT_SPACING_ANY` and their bodies do not
##   overlap;
## - `SG beat`: a row that walks sets out inside a body that stands, where the body would stop her
##   (`EventPlan.blocking_radius()` and `Tuning.PLAYER_BODY_RADIUS`).
##
## Each prints `SG <kind> <day> <who | who> <count>` summed over the seeds and, for the first
## `NAMED` of a pair, `SGAT` with the city, the day, the tiles and how deep the bodies overlap. `SGROW <day> <row> <count>` is
## how many of a row the days placed, `SGDAY <day> <seed> <count> <hash>` a day's count and the
## hash of its plan, `SGSEED` the same per row, so two readings compare day by day, and `SGTIME <day>
## <seed> <ms>` how long the day's dawn took to plan (`PlacementProbeDay.placements()`). `SG_SEEDS`
## and `SG_DAYS` (a list, `2,5`) in the environment read fewer, and `SG_PLANS` prints every plan.

const SEEDS := 18
const NAMED := 3

func run(t: TestRunner) -> void:
	var seeds := SEEDS
	if OS.get_environment("SG_SEEDS") != "":
		seeds = int(OS.get_environment("SG_SEEDS"))
	var named := {}
	var days := PackedStringArray()
	for day in range(1, 15):
		days.append(str(day))
	if OS.get_environment("SG_DAYS") != "":
		days = OS.get_environment("SG_DAYS").split(",")
	for day_named in days:
		var day := int(day_named)
		var shared := {}
		var rows := {}
		for i in seeds:
			var the_day := PlacementProbeDay.prepared(day, i, "shared_ground", t, true)
			var started := Time.get_ticks_usec()
			var drawn := the_day.placements()
			print("SGTIME %d %d %.1f" % [day, i, (Time.get_ticks_usec() - started) / 1000.0])
			var prints: Array[String] = []
			var of_seed := {}
			for plan in drawn:
				prints.append(the_day.fingerprint_of(plan))
				if plan.is_placed():
					rows[plan.row_id()] = int(rows.get(plan.row_id(), 0)) + 1
					of_seed[plan.row_id()] = int(of_seed.get(plan.row_id(), 0)) + 1
			print("SGDAY %d %d %d %d" % [day, i, drawn.size(), hash(prints)])
			print("SGSEED %d %d %s" % [day, i, JSON.stringify(of_seed)])
			if OS.get_environment("SG_PLANS") != "":
				for line in prints:
					print("SGPLAN %d %d %s" % [day, i, line])
			_count_the_pairs(the_day, day, i, drawn, shared, named)
			the_day.city.free()
		for key: String in shared:
			print("SG %s" % (key % [day, shared[key]]))
		for id: String in rows:
			print("SGROW %d %s %d" % [day, id, rows[id]])
	t.check(true, "shared ground probe ran")

func _count_the_pairs(the_day: PlacementProbeDay, day: int, i: int, drawn: Array[EventPlan],
		shared: Dictionary, named: Dictionary) -> void:
	var all: Array[EventPlan] = drawn.duplicate()
	all.append_array(the_day.standing())
	for a in drawn.size():
		if not all[a].is_placed() or all[a].is_ambient():
			continue
		for b in range(a + 1, all.size()):
			if not all[b].is_placed() or all[b].is_ambient():
				continue
			var kind := _what_they_share(the_day.map, all[a], all[b])
			if kind == "":
				continue
			var names := [_called(all[a]), _called(all[b])]
			names.sort()
			var key := "%s %%d %s | %s %%d" % [kind, names[0], names[1]]
			shared[key] = int(shared.get(key, 0)) + 1
			named[key] = int(named.get(key, 0)) + 1
			if int(named[key]) <= NAMED:
				print("SGAT %s day %d city %d: %s at %s, %s at %s, %.0f px, bodies %.0f px deep" % [kind, day,
						PlacementProbeDay.BASE + i * PlacementProbeDay.STEP, _called(all[a]),
						the_day.map.world_to_tile(all[a].placed_at()), _called(all[b]),
						the_day.map.world_to_tile(all[b].placed_at()), all[a].gap_to(all[b]),
						_depth(BodyStance.of_plan(the_day.map, all[a]).pieces(),
						BodyStance.of_plan(the_day.map, all[b]).pieces())])

static func _called(plan: EventPlan) -> String:
	var who := "drawn"
	if plan.is_in_the_wall():
		who = "wall"
	elif plan.is_a_fixed_part():
		who = "mast" if plan.mast_id() != "" else "seal"
	return "%s %s" % [who, plan.row_id()]

static func _what_they_share(map: CityMap, a: EventPlan, b: EventPlan) -> String:
	var gap := a.gap_to(b)
	if gap > 300.0:
		return ""
	if a.stands_still() and b.stands_still():
		if _depth(BodyStance.of_plan(map, a).pieces(), BodyStance.of_plan(map, b).pieces()) > 0.0:
			return "bodies"
		return "near" if gap < EventScheduler.EVENT_SPACING_ANY else ""
	var walker := b if a.stands_still() else a
	var body := a if walker == b else b
	var stops_her := body.blocking_radius() + Tuning.PLAYER_BODY_RADIUS
	return "beat" if body.blocking_radius() > 0.0 \
			and body.distance_from(walker.body_at()) < stops_her else ""

## How deep the two bodies stand in each other, in px: 0 or less where they do not touch.
static func _depth(of_a: Array[StandingPiece], of_b: Array[StandingPiece]) -> float:
	var deepest := -INF
	for a in of_a:
		for b in of_b:
			var along_a := a.axis() * a.ground_shape().spine_half_length()
			var along_b := b.axis() * b.ground_shape().spine_half_length()
			var nearest := Geometry2D.get_closest_points_between_segments(a.center() - along_a,
					a.center() + along_a, b.center() - along_b, b.center() + along_b)
			deepest = maxf(deepest, a.ground_shape().rounding_radius()
					+ b.ground_shape().rounding_radius() - nearest[0].distance_to(nearest[1]))
	return deepest
