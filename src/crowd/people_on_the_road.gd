class_name PeopleOnTheRoad
extends RefCounted
## **Who of the crowd is on a road, junction by junction, and what that asks of a car**: the other half of
## `GapInTheTraffic`. A walker comes in when he sets out from the curb and leaves when he is over (`WaitAtTheCurb`).
##
## A car that comes to a crosswalk with somebody on its way, or turns over one, waits before the junction, so before the
## paint; one that is in the junction already stands short of him. It waits for nobody who only stands at a curb: he looks
## at the car, so of the two only one ever waits for the other.

## How near the strip a car takes somebody stops who lets it by, in px: more than he walks between two asks, and less than the
## ground between the strips of two lanes, where he may stand.
const STOPS_SHORT := 9.0
## Every how many ticks a car is asked for (`Crowd`): it goes no further in as many than the room it keeps.
const ASKED_EVERY := 3

## What the car asked about last is told (`ask()`).
var _room := INF
var _waits := false

var _over := CarOverALine.new()
## Who is on which road of which junction (`_key()`).
var _on_it: Dictionary[Vector3i, Array] = {}

func sets_out(way: WalkOver) -> void:
	var key := _key(way.junction(), way.road_runs_up())
	if not _on_it.has(key):
		_on_it[key] = []
	_on_it[key].append(way)

## He is over the road, goes elsewhere or is gone: on every way out.
func leaves(way: WalkOver) -> void:
	var key := _key(way.junction(), way.road_runs_up())
	if _on_it.has(key):
		_on_it[key].erase(way)
		if _on_it[key].is_empty():
			_on_it.erase(key)

## The junctions with somebody on one of their roads: x and y, and z which of the two, 1 the one that runs up the screen.
func where_they_are() -> Array[Vector3i]:
	return _on_it.keys()

static func _key(junction: Vector2i, runs_up: bool) -> Vector3i:
	return Vector3i(junction.x, junction.y, int(runs_up))

func empty() -> void:
	_on_it.clear()

## Begins a tick.
func refresh() -> void:
	for junction in _on_it:
		for way: WalkOver in _on_it[junction]:
			way.a_tick_goes_by()

## Works out what they ask of `car` on this tick, for `room()` and `waits_before_the_junction()`, and tells whoever has a car
## standing on his line to stand before it.
func ask(car: CrowdAgent) -> void:
	_room = INF
	_waits = false
	if _on_it.is_empty():
		return
	var lane := car.lane()
	if not VehicleTouch.moves(car.speed()) and not VehicleTouch.moves(lane.leader_speed()) and car.distance_to_junction() >= 0.0 \
			and lane.gap_ahead() < car.distance_to_junction() + 2.0 * car.nose():
		# It stands behind another that stands before the junction, which is asked for it.
		return
	var turning := car.turning_in()
	var junction := turning if turning.x >= 0 else car.junction_ahead()
	_ask_at(car, junction)
	var behind := CarOverALine.left_behind(car)
	if behind.x >= 0 and behind != junction:
		_ask_at(car, behind)

## The px it may still drive, `INF` where nobody is on its way.
func room() -> float:
	return _room

## Whether it waits before the junction for somebody.
func waits_before_the_junction() -> bool:
	return _waits

func _ask_at(car: CrowdAgent, junction: Vector2i) -> void:
	var runs_up := car.travelling_vertically()
	var turn := car.lane().turn()
	_ask_on(car, junction, runs_up)
	if turn != null and turn.exits_vertically() != runs_up:
		_ask_on(car, junction, not runs_up)

func _ask_on(car: CrowdAgent, junction: Vector2i, runs_up: bool) -> void:
	var key := _key(junction, runs_up)
	if not _on_it.has(key):
		return
	var before := car.distance_to_junction()
	if car.junction_ahead() == junction and before > Tuning.CAR_JUNCTION_SIGHT:
		return
	# One that turns round in the street is let into no junction, so nothing holds it before one (`Crowd._give_way_at_junctions()`).
	var turn := car.lane().turn()
	var can_wait := not car.lane().is_in_the_arc() and before >= CarStrategy.braking_distance(car.speed()) and car.junction_ahead() == junction \
			and (turn == null or turn.junction_box().x >= 0)
	for way: WalkOver in _on_it[key]:
		if _over.look(car, way) and _is_in_the_way(car, way, way.goes()):
			_room = minf(_room, maxf(0.0, _over.room()))
			_waits = _waits or can_wait

## Whether the car has to wait for him: it would come to his line while he is on its strip. **A car that cannot stop short of
## his line any more drives on, and he stands beside its strip until it has**, so of the two exactly one waits.
func _is_in_the_way(car: CrowdAgent, way: WalkOver, goes: float) -> bool:
	var ahead := way.ahead_to(_over.across())
	if ahead + _over.half_body() < 0.0:
		return false
	var before_it := ahead - _over.half_body()
	var speed := car.speed()
	if (before_it > 0.0 or _over.swings_away() and ahead > 0.0) and (_over.is_on_it() or _over.room() + CarOverALine.ROOM < CarStrategy.braking_distance(speed)):
		if before_it < STOPS_SHORT:
			way.stand_before_a_car(ASKED_EVERY)
		return false
	if _over.is_on_it():
		return false
	if goes <= 0.0:
		# One who stands beside its strip is passed.
		return before_it <= 0.0
	if VehicleTouch.moves(speed) and _over.clears() / speed < (ahead - _over.half_strip()) / goes * GapInTheTraffic.PASSES_WITHIN:
		return false
	return maxf(0.0, _over.room()) / maxf(speed, car.lane().cruise_speed()) < (ahead + _over.half_strip()) / goes
