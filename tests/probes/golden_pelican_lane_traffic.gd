extends "res://tests/crowd_rig.gd"
## **What the traffic is, on the streets as they are and on streets whose two directions differ in width**: what
## golden-pelican's lanes and turns are measured by, run in each revision's checkout and compared line for line.
##
## - `CITY`, one line for each of round-plover's twenty cities, its first morning on the main road for a minute:
##   `inside`, how many pairs of cars from crossing arms stood inside one junction box and inside each other, summed
##   over the frames (the count *Cars do not enter a junction they cannot leave* bounds); `stopped`, the share of the
##   cars' frames they stood still in; `turns`, how many turns were begun; `bodies`, how many pairs of cars in one
##   junction box had their 52 by 28 bodies, turned to where each is seen pointing, overlap on a frame, and `of them
##   turning`, how many of those pairs had a car in its arc (`inside` counts a pair from two crossing arms that
##   point along an axis each, and so counts no car in a turn); and `walked`, a digest of where every agent stood on
##   every frame. Two revisions whose digests agree moved the same crowd.
## - `SHUT`, the same counts on the ninth day of the first `SHUT_CITIES` of them, with the day's streets closed and its
##   region walls standing, where a car comes to far more turns: the first day shuts almost nothing.
## - `FLOOR`, the noise of the main road and of the quietest street and the worst crossing of the main road, as
##   *A busy street never lets the meter fall* measures them.
## - `LAID`, the same counts as `CITY` on a whole lattice laid with one main road and no precinct, the game's and one of
##   streets seven tiles wide up the screen and six across it.
##
## Not a suite, it prints rather than asserts: `tools/test.sh probes/golden_pelican_lane_traffic.gd`.

const CITIES := 20
const FRAMES := 3600
const SHUT_CITIES := 6

func run(t: TestRunner) -> void:
	var all := {"inside": 0, "bodies": 0, "turning_bodies": 0, "stopped": 0, "cars": 0, "turns": 0}
	for which in CITIES:
		_stand_in_a_city(t, SEED + which)
		if which == 0:
			print("FLOOR main %.3f quiet %.3f crossing %.2f" % [_floor_on(CrowdLanes.arterial_pavement(_city.map())),
					_floor_on(_quietest_pavement()), _crossing_the_main_road_costs()])
		print("CITY %d %s" % [SEED + which, _a_minute(RunCity.crowd(_city), _city.map(), all)])
		_city.free()
	_say("CITIES", all)
	all = {"inside": 0, "bodies": 0, "turning_bodies": 0, "stopped": 0, "cars": 0, "turns": 0}
	for which in SHUT_CITIES:
		_stand_in_a_city(t, SEED + which)
		var state := CityState.new()
		state.begin_day(_city.map().plans_by_block(), 9)
		var closures := RandomNumberGenerator.new()
		closures.seed = hash("lane-traffic:%d" % which)
		_city.start_day(state, 9, closures)
		print("SHUT %d %s" % [SEED + which, _a_minute(RunCity.crowd(_city), _city.map(), all, 9)])
		_city.free()
	_say("SHUT", all)
	_laid(t, all)
	t.check(true, "ran")

func _say(what: String, all: Dictionary) -> void:
	print("%s in all: inside %d, bodies %d of them turning %d, stopped %.4f of %d car frames, %d turns" % [what,
			all["inside"], all["bodies"], all["turning_bodies"], float(all["stopped"]) / all["cars"], all["cars"],
			all["turns"]])

func _laid(t: TestRunner, all: Dictionary) -> void:
	for lattice: StreetLattice in [Lattices.game(), Lattices.seven_up_six_across(8, 2)]:
		var map := StreetMap.full(StreetMap.MAIN_ROAD, [], lattice)
		var crowd := _rig.a_crowd(t, map)
		print("LAID %d up, %d across: %s" % [lattice.up().width(), lattice.across().width(), _a_minute(crowd, map, all)])
		_rig.free_crowd(crowd)

## A minute of `map`'s morning of `day` with the crowd round the main road, added to `all` and said in one line.
func _a_minute(crowd: Crowd, map: CityMap, all: Dictionary, day := 1) -> String:
	crowd.use_focus(null)
	crowd.start_day(day, _rng(day), CrowdLanes.arterial_pavement(map))
	var counts := {"inside": 0, "bodies": 0, "turning_bodies": 0, "stopped": 0, "cars": 0, "turns": 0}
	var turning := {}
	var chain := PackedByteArray()
	chain.resize(32)
	for frame in FRAMES:
		crowd.step(STEP)
		var stands := PackedVector2Array()
		for agent in crowd.agents():
			stands.append(agent.position)
			if agent.lane().kind() != CrowdAgent.Kind.CAR:
				continue
			counts["cars"] += 1
			counts["stopped"] += 1 if agent.speed() < Tuning.CAR_STOPPED_SPEED else 0
			counts["turns"] += 1 if agent.is_turning() and not turning.get(agent, false) else 0
			turning[agent] = agent.is_turning()
		counts["inside"] += _pairs_inside_each_other(crowd)
		var bodies := _bodies_overlapping(crowd)
		counts["bodies"] += bodies.x
		counts["turning_bodies"] += bodies.y
		var context := HashingContext.new()
		context.start(HashingContext.HASH_SHA256)
		context.update(chain)
		context.update(stands.to_byte_array())
		chain = context.finish()
	for key: String in all:
		all[key] += counts[key]
	return "inside %d bodies %d of them turning %d stopped %.4f turns %d walked %s" % [counts["inside"],
			counts["bodies"], counts["turning_bodies"], float(counts["stopped"]) / maxi(1, counts["cars"]), counts["turns"], chain.hex_encode().left(16)]

## `_crossing_pairs_inside_each_other()`, of any crowd.
func _pairs_inside_each_other(crowd: Crowd) -> int:
	var boxes: Dictionary[Vector2i, Array] = {}
	for agent in crowd.agents():
		if agent.lane().kind() == CrowdAgent.Kind.CAR and agent.junction_occupied().x >= 0:
			var occupants: Array = boxes.get_or_add(agent.junction_occupied(), [])
			occupants.append(agent)
	var pairs := 0
	for here: Array in boxes.values():
		for a in here.size():
			for b in range(a + 1, here.size()):
				if (here[a] as CrowdAgent).heading().dot((here[b] as CrowdAgent).heading()) == 0.0 \
						and (here[a] as CrowdAgent).position.distance_to((here[b] as CrowdAgent).position) \
						<= TheCar.half_length(Vector2.DOWN) + TheCar.half_width(Vector2.DOWN):
					pairs += 1
	return pairs

## How many pairs of cars in one junction box have their bodies overlap now, and of them how many have a car in its
## arc: x and y. A body is the strike box's 52 by 28 px turned to the car's heading.
func _bodies_overlapping(crowd: Crowd) -> Vector2i:
	var boxes: Dictionary[Vector2i, Array] = {}
	for agent in crowd.agents():
		if agent.lane().kind() == CrowdAgent.Kind.CAR and agent.junction_occupied().x >= 0:
			var occupants: Array = boxes.get_or_add(agent.junction_occupied(), [])
			occupants.append(agent)
	var found := Vector2i.ZERO
	for here: Array in boxes.values():
		for a in here.size():
			for b in range(a + 1, here.size()):
				var one: CrowdAgent = here[a]
				var other: CrowdAgent = here[b]
				if _bodies_cross(one, other):
					found.x += 1
					found.y += 1 if one.is_turning() or other.is_turning() else 0
	return found

## Whether the bodies of two cars overlap, by the separating axis of two rectangles.
func _bodies_cross(one: CrowdAgent, other: CrowdAgent) -> bool:
	var half := Vector2(TheCar.half_length(Vector2.DOWN), TheCar.half_width(Vector2.DOWN))
	var between := other.position - one.position
	for body: CrowdAgent in [one, other]:
		var along := body.heading()
		for axis: Vector2 in [along, Vector2(-along.y, along.x)]:
			var reach := 0.0
			for car: CrowdAgent in [one, other]:
				var forward := car.heading()
				reach += absf(axis.dot(forward)) * half.x + absf(axis.dot(Vector2(-forward.y, forward.x))) * half.y
			if absf(axis.dot(between)) > reach:
				return false
	return true
