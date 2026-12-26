extends "res://tests/probes/golden_pelican_lane_traffic.gd"
## **Where a precinct lies across the main road, and what the cars do there.** A precinct is paved for people only, so
## one laid over a main road junction ends the main road for cars at that junction.
##
## - `CITY`, one line for each of `SEEDS_ASKED` cities from seed 4242: the main road's corridor, the precinct spans, and
##   whether the inland span and the southern shore's span lie across the main road.
## - `END`, one line for each junction named in `LOOK_AT` (`seed:corridor_x:corridor_y`, comma separated), or for every
##   junction the `CITY` lines found when `LOOK_AT` is unset: a minute times `MINUTES` of the first day's traffic with
##   the crowd round that junction. `overlap` is the pair-frames of two cars' 52 by 28 bodies overlapping anywhere,
##   `near` of them within `NEAR` px of the junction, `pile` the most cars whose middles stood within `PILE` px of one
##   another on a frame, and `stopped` the share of car frames stood still.
##
## `LOOK_SEEDS` (default 120) is how many cities are generated, `MINUTES` (default 1) how long each junction is watched.
## Not a suite, it prints rather than asserts: `tools/test.sh probes/leafy_osprey_precinct_across.gd`.

const FIRST := 4242
const NEAR := 400.0
const PILE := 8.0

## Overrides golden_pelican_lane_traffic.run.
func run(t: TestRunner) -> void:
	var asked := OS.get_environment("LOOK_SEEDS").to_int() if OS.has_environment("LOOK_SEEDS") else 120
	var minutes := maxi(1, OS.get_environment("MINUTES").to_int())
	var looks: Array[Vector3i] = []
	for one in OS.get_environment("LOOK_AT").split(",", false):
		var parts := one.split(":")
		looks.append(Vector3i(parts[0].to_int(), parts[1].to_int(), parts[2].to_int()))
	if looks.is_empty():
		var inland := 0
		var shore := 0
		for i in asked:
			var map := CityGenerator.generate(FIRST + i, Lattices.game())
			var spine := map.main_road_corridor()
			var across: Array[String] = []
			for span in map.precinct_stretches():
				if span.x == 0 and span.z < spine and spine <= span.w:
					var name := "shore" if span.y == Tuning.CITY_BLOCKS.y else "inland"
					inland += 1 if name == "inland" else 0
					shore += 1 if name == "shore" else 0
					across.append(name)
					looks.append(Vector3i(FIRST + i, spine, span.y))
			print("CITY %d main %d precincts %s across %s" % [FIRST + i, spine, map.precinct_stretches(), across])
		print("ACROSS in %d cities: inland %d, shore %d" % [asked, inland, shore])
	for look in looks:
		_watch(t, look, minutes)
	t.check(true, "ran")

func _watch(t: TestRunner, look: Vector3i, minutes: int) -> void:
	_stand_in_a_city(t, look.x)
	var map := _city.map()
	var crowd := RunCity.crowd(_city)
	var junction := map.tile_rect_to_world(map.lattice().box_rect(Vector2i(look.y, look.z))).get_center()
	crowd.use_focus(null)
	crowd.start_day(1, _rng(1), junction)
	var counts := {"overlap": 0, "near": 0, "pile": 1, "stopped": 0, "cars": 0}
	for frame in FRAMES * minutes:
		crowd.step(STEP)
		var cars: Array[CrowdAgent] = []
		for agent in crowd.agents():
			if agent.lane().kind() == CrowdAgent.Kind.CAR:
				cars.append(agent)
				counts["stopped"] += 1 if agent.speed() < Tuning.CAR_STOPPED_SPEED else 0
		counts["cars"] += cars.size()
		for a in cars.size():
			var together := 1
			for b in cars.size():
				if a != b and cars[a].position.distance_to(cars[b].position) <= PILE:
					together += 1
				if b > a and cars[a].position.distance_squared_to(cars[b].position) <= 3600.0 \
						and _bodies_cross(cars[a], cars[b]):
					counts["overlap"] += 1
					counts["near"] += 1 if cars[a].position.distance_to(junction) <= NEAR else 0
			counts["pile"] = maxi(counts["pile"], together)
	print("END %d junction (%d,%d) precincts %s: overlap %d near %d pile %d stopped %.4f" % [look.x, look.y, look.z,
			map.precinct_stretches(), counts["overlap"], counts["near"], counts["pile"],
			float(counts["stopped"]) / maxi(1, counts["cars"])])
	_city.free()
