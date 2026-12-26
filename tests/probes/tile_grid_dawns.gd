extends "res://tests/crowd_rig.gd"
## **Whether a change to how the map answers a tile moved anything**, run in each revision's checkout and
## compared line for line (the tile plan's steps, `docs/todo/` curly-marmot): the dawns of several cities
## body by body, and what the map and the crowd cost.
##
## - `DAWN`, one line for each city and each of days 2 to 14 in steps of two: what the dawn placed, what stood
##   before it, the masts, and `hash`, a hash of every placement's fingerprint (`PlacementProbeDay.fingerprint_of()`),
##   so two revisions whose hashes agree placed the same bodies in the same places. Its last column is the time.
## - `MADE`, the time to generate a city's map and to build its city, over the same cities.
## - `CROWD`, a digest of where every agent of the crowd stood on every frame of ten seconds on the main road, which
##   two revisions that moved the same crowd share, and the mean time of one `Crowd.step()`, in microseconds
##   (`FRAMES` lists the time of each step, to take the minimum of each frame over runs).
##
## Not a suite, it prints rather than asserts: `TILE_CITIES=6 tools/test.sh probes/tile_grid_dawns.gd`, with `TILE_DAWNS=0` for
## the times alone. The times are the machine's, read beside its load.

const DAYS := [2, 4, 6, 8, 10, 12, 14]
const CROWD_FRAMES := 600

func run(t: TestRunner) -> void:
	var cities := maxi(1, int(OS.get_environment("TILE_CITIES")))
	for i in (cities if OS.get_environment("TILE_DAWNS") != "0" else 0):
		for day: int in DAYS:
			var started := Time.get_ticks_msec()
			var the_day := PlacementProbeDay.prepared(day, i, "tile_grid", t)
			var prints: Array[String] = []
			var placed := 0
			for plan in the_day.placements():
				if plan.is_placed():
					placed += 1
					prints.append(the_day.fingerprint_of(plan))
			var standing := the_day.standing()
			for plan in standing:
				prints.append(the_day.fingerprint_of(plan))
			print("DAWN city %d day %d placed %d standing %d masts %d hash %d %d ms" % [i, day, placed, standing.size(),
					the_day._sites.size(), hash(str(prints)), Time.get_ticks_msec() - started])
			the_day.city.free()
	for i in cities:
		var started := Time.get_ticks_msec()
		var map := CityGenerator.generate(PlacementProbeDay.BASE + i * PlacementProbeDay.STEP, Lattices.game())
		var generated := Time.get_ticks_msec()
		var city := RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, RunCity.started_run(SEED), map)
		print("MADE city %d map %d ms city %d ms" % [i, generated - started, Time.get_ticks_msec() - generated])
		city.free()
	for i in mini(cities, 3):
		_stand_in_a_city(t, SEED + i)
		var crowd := RunCity.crowd(_city)
		crowd.use_focus(null)
		crowd.start_day(1, _rng(1), CrowdLanes.arterial_pavement(_city.map()))
		var chain := PackedByteArray()
		chain.resize(32)
		var spent := 0
		var each: Array[String] = []
		for frame in CROWD_FRAMES:
			var begun := Time.get_ticks_usec()
			crowd.step(STEP)
			spent += Time.get_ticks_usec() - begun
			each.append(str(Time.get_ticks_usec() - begun))
			var stands := PackedVector2Array()
			for agent in crowd.agents():
				stands.append(agent.position)
			var context := HashingContext.new()
			context.start(HashingContext.HASH_SHA256)
			context.update(chain)
			context.update(stands.to_byte_array())
			chain = context.finish()
		print("FRAMES city %d %s" % [SEED + i, ",".join(each)])
		print("CROWD city %d walked %s step %d us" % [SEED + i, chain.hex_encode().left(16), spent / CROWD_FRAMES])
		_city.free()
