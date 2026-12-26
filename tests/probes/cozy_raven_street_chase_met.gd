extends RefCounted
## Measurement probe for cozy-raven's street chase (the record's evidence folder,
## docs/evidence/cozy-raven-robber-chase-2026-12-02/): **on how many played days 3 the robber chased
## by a policeman is met, and how many walking seconds in**, and the four density measurements the
## balance skill asks of a row that enters a bag. Not a suite: it prints rather than asserting, so it
## lives under `tests/probes/`, where the runner never discovers it, and runs only by name:
##
##     tools/test.sh probes/cozy_raven_street_chase_met.gd
##
## Each day is planned as `olive_badger_route_mix.gd` plans it and walked as that probe walks it: a
## whole day of continuous walking down the arterial's sidewalk at `Tuning.WALK_SPEED`, bounced at
## the map's edges, the director asked every tick (`EventDirector.due()`). **Every chase it hands
## out is stood as a real instance** on the day's map along the path the director gave, as the game
## creates one sent down her line (its telegraph spent, at the age that has it reach her), told where
## she is and stepped with her until it is gone. Per seed of day 3, `CM seed handed-at met-at`: the
## walking seconds at which the chase was handed out and at which it was met (the robber within the
## row's outer radius of her, `EventDef.heard_within()`: what she feels), -1 for never. Per day,
## summed over the seeds, `CD day handed met live-max screen-max screen-seconds`: the chases handed
## out, the chases met, the most live inside `Tuning.EVENT_STREAM_RADIUS` of her at once, the most
## with anything they draw in her view at once (`drawn_rect_now()` against her view,
## `Tuning.VIEW_HALF_EXTENT` about her, the camera's look-ahead left out), and the mean seconds one
## chase is on screen. Days 2 and 4 are the days either side, which hand out none.

const SEEDS := 24
const DAYS: Array[int] = [2, 3, 4]
const BASE_SEED := 772041
const STEP := 1.0 / 30.0

func run(t: TestRunner) -> void:
	print("\n== cozy-raven street chase: %d seeds x days %s, a whole day of continuous walking =="
			% [SEEDS, DAYS])
	for day in DAYS:
		var handed := 0
		var met := 0
		var live_max := 0
		var screen_max := 0
		var screen_seconds := 0.0
		for i in SEEDS:
			var counts := _walk(CityGenerator.generate(BASE_SEED + i * 31, Lattices.game()), day)
			if day == 3:
				print("CM %d %.1f %.1f" % [BASE_SEED + i * 31, counts["handed_at"], counts["met_at"]])
			handed += int(counts["handed"])
			met += int(counts["met"])
			live_max = maxi(live_max, int(counts["live_max"]))
			screen_max = maxi(screen_max, int(counts["screen_max"]))
			screen_seconds += float(counts["screen_seconds"])
		print("CD %d %d %d %d %d %.2f" % [day, handed, met, live_max, screen_max,
				screen_seconds / maxf(float(handed), 1.0)])
	t.check(true, "zz_cozy_raven_street_chase_met probe ran")

## One day on `map`, walked: what the chases handed out did.
func _walk(map: CityMap, day: int) -> Dictionary:
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	map.repaint(state)
	var tree := RouteTree.for_day(map, day, null)
	var plan_rng := RandomNumberGenerator.new()
	plan_rng.seed = hash("olive-badger:plan:%d:%d" % [map.city_seed(), day])
	var planned: Array[EventPlan] = GameDawn.of(DaySpec.for_day(day), plan_rng, map) \
			.on(tree).plan().placements()
	var director := EventDirector.new(Shipped.rows(), map)
	var director_rng := RandomNumberGenerator.new()
	director_rng.seed = hash("olive-badger:ahead:%d:%d" % [map.city_seed(), day])
	director.start_day(day, FakeWalkEvents.new().set_plans(planned), director_rng, DaySpec.DirectorSends.THE_DAYS_ROWS)
	var y_max: float = map.world_size().y
	var pos := CrowdLanes.arterial_pavement(map)
	pos.y = y_max * 0.5
	var vel := Vector2(0.0, -Tuning.WALK_SPEED)
	var where := WhereSheIs.nowhere()
	var packs: Array[EventInstance] = []
	var felt := {}
	var counts := {"handed": 0, "met": 0, "live_max": 0, "screen_max": 0, "screen_seconds": 0.0,
			"handed_at": -1.0, "met_at": -1.0}
	var clock := 0.0
	var day_len := Tuning.day_length(day)
	while clock < day_len or not packs.is_empty():
		if clock < day_len:
			var due: Array = director.due(STEP, pos, vel)
			if not due.is_empty() and (due[0] as EventDef).id() == "street_chase":
				var def := due[0] as EventDef
				var instance := EventInstance.new()
				instance.setup(def, (due[1] as PackedVector2Array)[0], due[1] as PackedVector2Array,
						Vector2.UP, EventSurroundings.new().reading(Shipped.rows()).on(map).hearing(where))
				instance.arrive_from_its_warning()
				instance.restore(EventSave.new(EventSpawner.age_when_warned(def), 0.0))
				packs.append(instance)
				counts["handed"] = int(counts["handed"]) + 1
				if float(counts["handed_at"]) < 0.0:
					counts["handed_at"] = clock
		pos += vel * STEP
		if pos.y < 0.0 or pos.y > y_max:
			vel.y = -vel.y
			pos.y = clampf(pos.y, 0.0, y_max)
		where.tell(pos)
		var view := Rect2(pos - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
		var live := 0
		var on_screen := 0
		for instance: EventInstance in packs.duplicate():
			instance.step(STEP)
			if instance.is_gone():
				packs.erase(instance)
				instance.free()
				continue
			if instance.position.distance_to(pos) <= Tuning.EVENT_STREAM_RADIUS:
				live += 1
			if instance.position.distance_to(pos) <= instance.row().heard_within() \
					and not felt.has(instance.get_instance_id()):
				felt[instance.get_instance_id()] = true
				counts["met"] = int(counts["met"]) + 1
				if float(counts["met_at"]) < 0.0:
					counts["met_at"] = clock
			var fake := FakeEvent.answering_as(instance)
			var rect := fake.look_for(instance.row()).drawn_rect_now()
			fake.free()
			if view.intersects(Rect2(instance.position + rect.position, rect.size)):
				on_screen += 1
				counts["screen_seconds"] = float(counts["screen_seconds"]) + STEP
		counts["live_max"] = maxi(int(counts["live_max"]), live)
		counts["screen_max"] = maxi(int(counts["screen_max"]), on_screen)
		clock += STEP
		if clock > day_len + 60.0:
			break
	for instance in packs:
		instance.free()
	return counts
