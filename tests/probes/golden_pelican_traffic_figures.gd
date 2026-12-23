extends "res://tests/crowd_rig.gd"
## **How the traffic runs, and when she could cross it**, with nobody in its way: what a change of the cars' size is
## measured by, run in each revision's checkout and compared line for line. In `CITIES` cities, on the first and a late
## day, the crowd stands round the middle of a block of a street running up the screen, of one running across, and of the
## main road, half a minute settled and then a minute watched.
##
## - `speed`, the mean of the cars' speeds as seen, and `stands`, the share of the cars' ticks they stood in.
## - `gaps`, how many gaps a minute the road in that place has that are long enough to walk over it in with her stroller,
##   and `share`, the share of the minute at which she could set out and be over before a car comes by; `waits`, the
##   mean seconds from any moment until she could, a minute with none left out and counted in `none`.
## - `nearest`, the least px of road between the back of a car and the nose of the one behind it, in one lane of the
##   crowd's field, both straight in it, and `inside`, on how many ticks a pair overlapped.
##
## The cars' length on the ground is handed in, so that it runs on a tree from before: `CAR_ACROSS` and `CAR_UP`, px as seen
## heading across and up the screen. Not a suite: `tools/test.sh probes/golden_pelican_traffic_figures.gd`; `CITY_FROM` and
## `CITY_TO` for a part of the cities.

const CITIES := 6
const DAYS: Array[int] = [2, 9]
const SETTLES := 30.0
const WATCHED := 60.0
## Half of what she and her stroller are wide, a car passes her line by.
const HER_HALF := 14.0

class Place extends RefCounted:
	var name: String
	var up: bool
	var index: int
	var at: Vector2

func run(t: TestRunner) -> void:
	var from := int(OS.get_environment("CITY_FROM")) if OS.has_environment("CITY_FROM") else 0
	var to := int(OS.get_environment("CITY_TO")) if OS.has_environment("CITY_TO") else CITIES
	for which in range(from, to):
		_stand_in_a_city(t, SEED + which)
		for day in DAYS:
			for place in _places():
				_watch(which, day, place)
		_city.free()
	t.check(true, "ran")

func _places() -> Array[Place]:
	var map := _city.map()
	var lattice := map.lattice()
	var found: Array[Place] = []
	for up: bool in [true, false]:
		for main: bool in [false, true]:
			var street := lattice.streets(up)
			var other := lattice.cross_streets(up)
			var nearest := INF
			var best: Place = null
			for index in range(2, 9):
				for block in range(3, 8):
					var along := (other.end_px(block) + other.start_px(block + 1)) * 0.5
					var middle := street.middle_px(index)
					var at := Vector2(middle, along) if up else Vector2(along, middle)
					if map.is_main_road(up, index) != main or not map.is_carriageway(map.world_to_tile(at)) \
							or map.street_kind(up, index, other.coordinate_at(along)) == GameEnums.StreetKind.PEDESTRIAN:
						continue
					var off := at.distance_to(Vector2(lattice.map_tiles()) * Tuning.TILE_SIZE * 0.5)
					if off < nearest:
						nearest = off
						best = Place.new()
						best.name = "main" if main else "up" if up else "across"
						best.up = up
						best.index = index
						best.at = at
			if best != null:
				found.append(best)
	return found

func _watch(which: int, day: int, place: Place) -> void:
	var crowd := RunCity.crowd(_city)
	crowd.use_focus(null)
	crowd.start_day(day, _rng(day), place.at)
	_advance(SETTLES)
	var street := _city.map().lattice().streets(place.up)
	var half := float(OS.get_environment("CAR_UP" if place.up else "CAR_ACROSS")) * 0.5
	var road := street.road_px()
	var over := Vector2(road, 0.0) if place.up else Vector2(0.0, road)
	var needs := _city.map().ground_rule().travel().length(over) / Tuning.WALK_SPEED
	var ticks := roundi(WATCHED / STEP)
	var taken := PackedByteArray()
	var speeds := 0.0
	var cars := 0
	var stands := 0
	var nearest := INF
	var inside := 0
	for _tick in ticks:
		crowd.step(STEP)
		var is_taken := 0
		var lanes: Dictionary[Vector3i, PackedFloat32Array] = {}
		for agent in crowd.agents():
			if agent.lane().kind() != CrowdAgent.Kind.CAR:
				continue
			cars += 1
			speeds += agent.speed()
			stands += 1 if agent.speed() < Tuning.CAR_STOPPED_SPEED else 0
			var up := absf(agent.heading().y) > absf(agent.heading().x)
			var along := agent.position.y if up else agent.position.x
			var across := agent.position.x if up else agent.position.y
			if up == place.up and absf(across - street.middle_px(place.index)) < road * 0.5 \
					and absf(along - (place.at.y if up else place.at.x)) < half + HER_HALF:
				is_taken = 1
			if agent.is_turning() or absf(agent.heading().x * agent.heading().y) > 0.0001:
				continue
			var key := Vector3i(int(up), agent.lane().street().index_at_px(across), signi(roundi(agent.heading().y if up else agent.heading().x)))
			var lane: PackedFloat32Array = lanes.get(key, PackedFloat32Array())
			lane.append(along)
			lanes[key] = lane
		taken.append(is_taken)
		for key in lanes:
			var lane := lanes[key]
			lane.sort()
			var long := float(OS.get_environment("CAR_UP" if key.x == 1 else "CAR_ACROSS"))
			for i in lane.size() - 1:
				var gap := lane[i + 1] - lane[i] - long
				nearest = minf(nearest, gap)
				inside += 1 if gap < 0.0 else 0
	var gaps := 0
	var open := 0
	var waits := 0.0
	var waited := 0
	var free_for := 0
	var until := INF
	var needed := roundi(needs / STEP)
	for tick in range(ticks - 1, -1, -1):
		free_for = 0 if taken[tick] == 1 else free_for + 1
		if free_for >= needed:
			gaps += 1 if until != 0.0 else 0
			until = 0.0
			open += 1
		else:
			until += STEP
		if until < INF:
			waits += until
			waited += 1
	print("TRAFFIC city %d day %d %s: speed %.1f stands %.4f cars %d gaps %d share %.4f waits %.2f none %d needs %.2f nearest %.1f inside %d" % [which, day,
			place.name, speeds / maxi(1, cars), float(stands) / maxi(1, cars), cars / ticks, gaps, float(open) / ticks,
			waits / maxi(1, waited), int(waited == 0), needs, nearest, inside])
