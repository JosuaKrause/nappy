extends "res://tests/crowd_rig.gd"
## **How the traffic runs, and when she could cross it**, with nobody in its way: what a change of the cars' size is
## measured by, run in each revision's checkout and compared line for line. In `CITIES` cities, on a day of each of the
## first three acts, the crowd stands round the middle of a block of a street running up the screen, of one running
## across, and of the main road, half a minute settled and then two minutes watched, in `DRAWS` draws of the day's crowd.
##
## - `speed`, the mean of the cars' speeds as seen, and `stands`, the share of the cars' ticks they stood in.
## - `gaps`, how many gaps a minute the road has that are long enough to walk over it in with her stroller, and `share`,
##   the share of the time at which she could set out and be over before a car comes by, both the mean of the middles of
##   the blocks of that road the crowd's field holds; `waits`, the mean seconds from any moment until she could, at most
##   `LONGEST_WAIT`; `passed`, how many cars a minute go by there, `on_it`, how many
##   there are on that road, `turning`, how many of all are in a turn, and `blocked`, the share of the time one stands there.
## - `nearest`, the least px of road between the back of a car and the nose of the one behind it, in one lane of the
##   crowd's field, both straight in it, and `inside`, on how many ticks a pair overlapped.
##
## The cars' length on the ground is handed in, so that it runs on a tree from before: `CAR_ACROSS` and `CAR_UP`, px as seen
## heading across and up the screen. Not a suite: `tools/test.sh probes/golden_pelican_traffic_figures.gd`; `CITY_FROM` and
## `CITY_TO` for a part of the cities, `ON_DAYS` (`2,5`) and `ON_ROADS` (`main,up`) for some of the days and the roads.

const CITIES := 8
const DAYS: Array[int] = [2, 5, 9]
const DRAWS := 1
const SETTLES := 30.0
const WATCHED := 120.0
const LONGEST_WAIT := 60.0
## How far from the crowd's middle a place is watched, in px: inside its field by a car and more.
const WATCHED_WITHIN := 650.0
## Half of what she and her stroller are wide, a car passes her line by.
const HER_HALF := 14.0

class Place extends RefCounted:
	var name: String
	var up: bool
	var index: int
	var at: Vector2

## A line over the road she could walk, and what was seen on it.
class Line extends RefCounted:
	var along: float
	## By tick, 1 while a car is on her line, 2 while one stands on it.
	var taken := PackedByteArray()
	var stood := 0
	var passed := 0
	var gaps := 0
	var open := 0
	var waits := 0.0

	func count(needed: int) -> void:
		var free_for := 0
		var until := LONGEST_WAIT
		for tick in range(taken.size() - 1, -1, -1):
			stood += 1 if taken[tick] == 2 else 0
			free_for = 0 if taken[tick] > 0 else free_for + 1
			if free_for >= needed:
				gaps += 1 if until != 0.0 else 0
				until = 0.0
				open += 1
			else:
				until = minf(LONGEST_WAIT, until + STEP)
			waits += until

func run(t: TestRunner) -> void:
	var from := int(OS.get_environment("CITY_FROM")) if OS.has_environment("CITY_FROM") else 0
	var to := int(OS.get_environment("CITY_TO")) if OS.has_environment("CITY_TO") else CITIES
	var on_days := OS.get_environment("ON_DAYS").split(",", false)
	var on_roads := OS.get_environment("ON_ROADS").split(",", false)
	for which in range(from, to):
		_stand_in_a_city(t, SEED + which)
		for day in DAYS:
			if not on_days.is_empty() and not on_days.has(str(day)):
				continue
			for place in _places():
				if on_roads.is_empty() or on_roads.has(place.name):
					for draw in DRAWS:
						_watch(which, day, place, draw)
		_city.free()
	t.check(true, "ran")

func _places() -> Array[Place]:
	var found: Array[Place] = []
	for up: bool in [true, false]:
		for main: bool in [false, true]:
			var nearest := INF
			var best: Place = null
			for index in range(2, 9):
				for block in range(3, 8):
					var at := _middle_of(up, index, block)
					if _city.map().is_main_road(up, index) != main or not _is_road(up, index, at):
						continue
					var off := at.distance_to(Vector2(_city.map().lattice().map_tiles()) * Tuning.TILE_SIZE * 0.5)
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

func _middle_of(up: bool, index: int, block: int) -> Vector2:
	var other := _city.map().lattice().cross_streets(up)
	var along := (other.end_px(block) + other.start_px(block + 1)) * 0.5
	var middle := _city.map().lattice().streets(up).middle_px(index)
	return Vector2(middle, along) if up else Vector2(along, middle)

func _is_road(up: bool, index: int, at: Vector2) -> bool:
	var map := _city.map()
	var along := map.lattice().cross_streets(up).coordinate_at(at.y if up else at.x)
	return map.is_carriageway(map.world_to_tile(at)) and map.street_kind(up, index, along) != GameEnums.StreetKind.PEDESTRIAN

## The middles of the blocks of that road the crowd's field holds.
func _lines(place: Place) -> Array[Line]:
	var lines: Array[Line] = []
	for block in 10:
		var at := _middle_of(place.up, place.index, block)
		if at.distance_to(place.at) <= WATCHED_WITHIN and _is_road(place.up, place.index, at):
			var line := Line.new()
			line.along = at.y if place.up else at.x
			lines.append(line)
	return lines

func _watch(which: int, day: int, place: Place, draw: int) -> void:
	var crowd := RunCity.crowd(_city)
	crowd.use_focus(null)
	crowd.start_day(day, _rng(day + 100 * draw), place.at)
	_advance(SETTLES)
	var street := _city.map().lattice().streets(place.up)
	var half := float(OS.get_environment("CAR_UP" if place.up else "CAR_ACROSS")) * 0.5
	var road := street.road_px()
	var over := Vector2(road, 0.0) if place.up else Vector2(0.0, road)
	var needs := _city.map().ground_rule().travel().length(over) / Tuning.WALK_SPEED
	var ticks := roundi(WATCHED / STEP)
	var lines := _lines(place)
	var speeds := 0.0
	var cars := 0
	var stands := 0
	var nearest := INF
	var inside := 0
	var on_it := 0
	var turning := 0
	var was_at: Dictionary[CrowdAgent, float] = {}
	for _tick in ticks:
		crowd.step(STEP)
		for line in lines:
			line.taken.append(0)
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
			if up == place.up and absf(across - street.middle_px(place.index)) < road * 0.5:
				for line in lines:
					var was: float = was_at.get(agent, along)
					line.passed += 1 if absf(along - was) < 20.0 and signf(along - line.along) != signf(was - line.along) else 0
					if absf(along - line.along) < half + HER_HALF:
						line.taken[-1] = 2 if agent.speed() < Tuning.CAR_STOPPED_SPEED else maxi(1, line.taken[-1])
				was_at[agent] = along
				on_it += 1
			else:
				was_at.erase(agent)
			turning += 1 if agent.is_turning() else 0
			if agent.is_turning() or absf(agent.heading().x * agent.heading().y) > 0.0001:
				continue
			var key := Vector3i(int(up), agent.lane().street().index_at_px(across), signi(roundi(agent.heading().y if up else agent.heading().x)))
			var lane: PackedFloat32Array = lanes.get(key, PackedFloat32Array())
			lane.append(along)
			lanes[key] = lane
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
	var passed := 0
	var stood := 0
	for line in lines:
		line.count(roundi(needs / STEP))
		gaps += line.gaps
		open += line.open
		waits += line.waits
		passed += line.passed
		stood += line.stood
	var minutes := lines.size() * WATCHED / 60.0
	print("TRAFFIC city %d day %d %s draw %d: speed %.1f stands %.4f cars %.1f gaps %.2f share %.4f waits %.2f passed %.1f on_it %.2f turning %.3f blocked %.3f lines %d nearest %.1f inside %d" % [
			which, day, place.name, draw, speeds / maxi(1, cars), float(stands) / maxi(1, cars), float(cars) / ticks,
			gaps / minutes, float(open) / (ticks * lines.size()), waits / (ticks * lines.size()), passed / minutes,
			float(on_it) / ticks, float(turning) / ticks, float(stood) / (ticks * lines.size()), lines.size(), nearest, inside])
