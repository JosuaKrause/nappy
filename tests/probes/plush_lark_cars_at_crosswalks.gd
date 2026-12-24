extends RefCounted
## **How long the crowd's cars stand, and what each says it stands for**, with her standing at her door, standing at the
## curb of a crosswalk, walking round her block, walking back and forth over a crosswalk, and in the middle of a block
## far from home: whole days with their events, three minutes each on real physics ticks (the queue entry plush-lark:
## cars stand at a crosswalk without end). It reads the car's own holds, so what it prints is what the car brakes for.
##
## A `CARS` line a day and place: for every reason, the car-seconds stood for it and the longest single stand, a stand
## being a car that keeps within `MOVED` px of where it stopped. `head` is
## the same car-seconds by what is at the root: a car in a queue, or before a junction another car stands in, counts for
## what that car stands for (`_root_of()`). `at paint` are the stands with a crosswalk within `AT_PAINT` px ahead and no
## red light. A `STAND` line for each stand of `LONG` seconds or more that a red light does not explain.
##
## Run it with `tools/test.sh probes/plush_lark_cars_at_crosswalks.gd`; `CARS_ONLY=<place>` runs one place,
## `CARS_SECONDS=<n>` another length, `CARS_DAYS=<n>` the first so many of the days and `CARS_DAY=<n>` the one at that
## place in the list, from 0.

const WARMUP := 15.0
const WINDOW := 180.0
const LONG := 12.0
const MOVED := 12.0
const AT_PAINT := 110.0
const STEP := 1.0 / 30.0
## A run's seed and the day.
const DAYS: Array[Vector2i] = [Vector2i(4242, 1), Vector2i(90210, 5), Vector2i(31337, 1), Vector2i(1701, 9),
		Vector2i(777, 3), Vector2i(5150, 7)]
## Where she is. `curb` is on the sidewalk tile at the end of a crosswalk and `back` the tile behind it; `s1` to `s5` that
## many tiles from the crosswalk along the same sidewalk, toward the middle of the block; `away` walks from the curb to
## five tiles off, again and again.
const PLACES: Array[String] = ["door", "curb", "back", "s1", "s2", "s3", "s5", "away", "round", "over", "far"]

class Stand extends RefCounted:
	var from: Vector2
	var seconds := 0.0
	var why := {}
	var paint := false

var _city: City
var _crowd: Crowd
var _map: CityMap
var _signals: TrafficSignals
var _her: Stroller
var _path: PackedVector2Array
var _next := 0
var _wait := 0.0
var _starts_again := false

func run(t: TestRunner) -> void:
	var only := OS.get_environment("CARS_ONLY")
	var window := float(OS.get_environment("CARS_SECONDS")) if OS.has_environment("CARS_SECONDS") else WINDOW
	await PhysicsTicks.settle(t)
	var days := int(OS.get_environment("CARS_DAYS")) if OS.has_environment("CARS_DAYS") else DAYS.size()
	var all := DAYS.slice(0, days)
	if OS.has_environment("CARS_DAY"):
		all = [DAYS[int(OS.get_environment("CARS_DAY"))]]
	for which: Vector2i in all:
		for place in PLACES:
			if only == "" or place in only.split(","):
				await _watch(t, which, place, window)
	t.check(true, "ran")

func _watch(t: TestRunner, which: Vector2i, place: String, window: float) -> void:
	var starts := DayStarts.of_the_run(t, which.x)
	starts.run().header().set_day(which.y)
	starts.start(which.y)
	_city = starts.city()
	_crowd = RunCity.crowd(_city)
	_map = _city.map()
	_signals = _city.traffic_signals()
	_her = starts.player()
	RunCity.simulation(_city).meet_her(_her)
	_crowd.let_cars_in()
	_path = _path_for(place)
	_her.global_position = _path[0]
	_starts_again = place == "away"
	_next = 1 if _starts_again else 0
	_wait = 0.0
	var stands := {}
	var ended: Array[Stand] = []
	var sums := {}
	var car_seconds := [0.0]
	var heads := {}
	await PhysicsTicks.pass_ticks_faster(t, ceili((WARMUP + window) / STEP), 8, func(ran: int) -> bool:
		_walk_her()
		if ran * STEP < WARMUP:
			return false
		var cars: Array[CrowdAgent] = []
		for agent in _crowd.agents():
			if agent.lane().kind() == CrowdAgent.Kind.CAR:
				cars.append(agent)
		var lanes := {}
		for car in cars:
			var queue: Array = lanes.get_or_add(car.lane_key(), [])
			queue.append(car)
		for car in cars:
			car_seconds[0] += STEP
			var stand: Stand = stands.get(car)
			if stand != null and car.position.distance_to(stand.from) > MOVED:
				ended.append(stand)
				stands.erase(car)
				stand = null
			if car.speed() >= Tuning.CAR_STOPPED_SPEED:
				continue
			if stand == null:
				stand = Stand.new()
				stand.from = car.position
				stands[car] = stand
			var why := _why(car)
			var head := _root_of(car, cars, lanes)
			heads[head] = heads.get(head, 0.0) + STEP
			sums[why] = sums.get(why, 0.0) + STEP
			var key := why if why == head else why + " < " + head
			stand.why[key] = stand.why.get(key, 0.0) + STEP
			stand.seconds += STEP
			stand.paint = stand.paint or _paint_ahead(car)
		return false)
	for left: Stand in stands.values():
		ended.append(left)
	var longest := {}
	var paint := 0.0
	var stands_at_paint := 0
	var long := 0
	for stand in ended:
		var main := _most(stand.why)
		longest[main] = snappedf(maxf(longest.get(main, 0.0), stand.seconds), 0.1)
		if stand.paint and not main.ends_with("red"):
			stands_at_paint += 1
			paint += stand.seconds
		if stand.seconds >= LONG and not main.ends_with("red"):
			long += 1
			print("STAND %d day %d %s %.1f s at %s %s her %s %s" % [which.x, which.y, place, stand.seconds,
					stand.from.round(), "main" if _on_main(stand.from) else "side",
					(_her.global_position - stand.from).round(), JSON.stringify(_rounded(stand.why))])
	print("CARS %d day %d %s: car-seconds %.0f, at paint %.0f in %d stands, long %d, why %s, head %s, longest %s" % [which.x, which.y,
			place, car_seconds[0], paint, stands_at_paint, long, JSON.stringify(_rounded(sums)), JSON.stringify(_rounded(heads)),
			JSON.stringify(longest)])
	starts.stand_down()

func _rounded(of: Dictionary) -> Dictionary:
	var out := {}
	for key: String in of:
		out[key] = snappedf(of[key], 0.1)
	return out

func _most(of: Dictionary) -> String:
	var best := ""
	for key: String in of:
		if best == "" or of[key] > of[best]:
			best = key
	return best

func _on_main(at: Vector2) -> bool:
	return _map.street_kind_at(true, _map.world_to_tile(at)) == GameEnums.StreetKind.MAIN

## What `car` stands for in the end, followed from car to car: the car ahead in a queue or past a box it cannot clear,
## and the car in the box it waits before.
func _root_of(car: CrowdAgent, cars: Array[CrowdAgent], lanes: Dictionary) -> String:
	var seen := {}
	var at := car
	var why := _why(at)
	while why in ["queue", "cannot clear the box", "crossing traffic"]:
		seen[at] = true
		var next := _in_its_box(at, cars) if why == "crossing traffic" else _ahead_of(at, lanes)
		if next == null:
			return why
		if seen.has(next):
			return "a ring of cars"
		at = next
		if at.speed() >= Tuning.CAR_STOPPED_SPEED:
			return "a car that drives"
		why = _why(at)
		if why == "her at the crosswalk" and at.junction_occupied().x >= 0:
			why = "her at the crosswalk, from inside the junction"
	return why

## The car that holds the junction `car` waits before, on the other street.
func _in_its_box(car: CrowdAgent, cars: Array[CrowdAgent]) -> CrowdAgent:
	var junction := car.junction_ahead()
	for other in cars:
		var held := other.box_held()
		if other != car and held.z != 0 and Vector2i(held.x, held.y) == junction \
				and (other.travelling_vertically() != car.travelling_vertically() or other.is_turning()):
			return other
	return null

## The car next ahead in `car`'s lane.
func _ahead_of(car: CrowdAgent, lanes: Dictionary) -> CrowdAgent:
	var best: CrowdAgent = null
	var queue: Array = lanes[car.lane_key()]
	for other: CrowdAgent in queue:
		if other != car and other.queue_position() > car.queue_position() \
				and (best == null or other.queue_position() < best.queue_position()):
			best = other
	return best

## What holds `car`: the nearest of the lines it brakes for, as it reads them itself.
func _why(car: CrowdAgent) -> String:
	var lane := car.lane()
	var rules := lane.strategy() as CarStrategy
	if rules.is_in_a_pocket():
		return "sealed in"
	var past_her := rules._past_her
	var to_her := 0.0 if past_her.pace() <= 0.0 else past_her.room()
	var to_figure := rules._distance_to_a_figure()
	var room := rules._room_to_stop_in()
	var queue := lane.gap_ahead() - TheCar.least_gap(Vector2.DOWN)
	var least := minf(minf(minf(to_her, to_figure), minf(room, queue)), minf(lane.junction_hold(), lane.gate_hold()))
	if least > 12.0:
		return "stands for her on the road" if not past_her.may_set_off() else "pulling off"
	if to_her == least:
		return "her at the crosswalk"
	if to_figure == least:
		return "figure"
	if lane.gate_hold() == least:
		return "gate"
	if queue == least:
		return "queue"
	if room == least:
		return "blocked street"
	var junction := car.junction_ahead()
	var vertical := car.travelling_vertically()
	if GiveWay.is_red(_signals, junction, vertical):
		return "red"
	if not _crowd._can_clear_the_box(car, car.distance_to_junction()):
		return "cannot clear the box"
	return "crossing traffic"

func _paint_ahead(car: CrowdAgent) -> bool:
	for px in range(0, int(AT_PAINT), 16):
		if _map.is_crossing(_map.world_to_tile(car.position + car.heading() * px)):
			return true
	return false

func _walk_her() -> void:
	if _wait > 0.0:
		_wait -= STEP
		_her.velocity = Vector2.ZERO
		return
	if _path.size() < 2:
		_her.global_position = _path[0]
		_her.velocity = Vector2.ZERO
		return
	var left := _path[_next] - _her.global_position
	var stride := Tuning.WALK_SPEED * STEP
	if left.length() <= stride:
		_her.global_position = _path[_next]
		if _starts_again:
			_her.global_position = _path[0]
			return
		_next = (_next + 1) % _path.size()
		_wait = 1.0 if _path.size() == 2 else 0.0
		return
	_her.velocity = left.normalized() * Tuning.WALK_SPEED
	_her.global_position += left.normalized() * stride

func _path_for(place: String) -> PackedVector2Array:
	var lattice := _map.lattice()
	var home := _map.home_block_coordinate()
	match place:
		"door":
			return PackedVector2Array([_map.doorstep_world_position()])
		"curb":
			return PackedVector2Array([_over_a_crosswalk()[0]])
		"over":
			return _over_a_crosswalk()
		"back", "s1", "s2", "s3", "s5", "away":
			var curb := _map.world_to_tile(_over_a_crosswalk()[0])
			var over := _map.world_to_tile(_over_a_crosswalk()[1])
			var across := (over - curb).sign()
			if place == "back":
				return PackedVector2Array([_map.tile_to_world(curb - across)])
			var last := _the_last_beside_the_paint(curb, across)
			var off := last[1] * (5 if place == "away" else int(place.substr(1)))
			if place == "away":
				return PackedVector2Array([_map.tile_to_world(last[0]), _map.tile_to_world(last[0] + off)])
			return PackedVector2Array([_map.tile_to_world(last[0] + off)])
		"far":
			var there := home + Vector2i(3 if home.x < Tuning.CITY_BLOCKS.x / 2 else -3, 0)
			var its := _map.grid().rect_of(lattice.block_rect(there))
			return PackedVector2Array([Vector2(its.get_center().x, its.end.y + lattice.across().sidewalk_px() * 0.5)])
	var loop := _map.grid().rect_of(lattice.block_rect(home)).grow_individual(lattice.up().sidewalk_px() * 0.5,
			lattice.across().sidewalk_px() * 0.5, lattice.up().sidewalk_px() * 0.5, lattice.across().sidewalk_px() * 0.5)
	return PackedVector2Array([loop.position, Vector2(loop.end.x, loop.position.y), loop.end,
			Vector2(loop.position.x, loop.end.y)])

## From one curb to the other over the crosswalk nearest her door on a street that gives way, half a tile from the paint
## each side.
func _over_a_crosswalk() -> PackedVector2Array:
	var home := _map.doorstep_world_position()
	var best := PackedVector2Array()
	var size := _map.size_in_tiles()
	for y in size.y:
		for x in size.x:
			var tile := Vector2i(x, y)
			if not _map.is_crossing(tile):
				continue
			for vertical: bool in [true, false]:
				if _map.street_kind_at(vertical, tile) != GameEnums.StreetKind.ORDINARY \
						or not _map.is_driveable_at(vertical, tile):
					continue
				var across := Vector2i.RIGHT if vertical else Vector2i.DOWN
				if _map.is_crossing(tile - across) or not _map.is_walkable(tile - across):
					continue
				var end := tile
				while _map.is_crossing(end):
					end += across
				var from := _map.tile_to_world(tile - across)
				if end - tile == across * _map.lattice().streets(vertical).road() \
						and (best.is_empty() or from.distance_to(home) < best[0].distance_to(home)):
					best = PackedVector2Array([from, _map.tile_to_world(end)])
	return best

## The sidewalk tile beside the crosswalk's last tile toward the middle of the block, and the step that way.
func _the_last_beside_the_paint(curb: Vector2i, across: Vector2i) -> Array[Vector2i]:
	for along: Vector2i in [Vector2i(across.y, across.x), -Vector2i(across.y, across.x)]:
		var at := curb
		while _map.is_crossing(at + across):
			at += along
		if _map.street_runs_along(at + across) != Vector2i.ZERO:
			return [at - along, along]
	return [curb, Vector2i(across.y, across.x)]
