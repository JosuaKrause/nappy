class_name PeopleOnTheRoad
extends RefCounted
## **Who of the crowd is on a road, junction by junction, and what that asks of a car**: the other half of
## `GapInTheTraffic`. A walker comes in when he sets out from the curb and leaves when he is over (`WaitAtTheCurb`).
##
## A car that comes to a crosswalk with somebody on its way, or turns over one, waits before the junction, so before the
## paint; one that is in the junction already stands short of him. It waits for nobody who only stands at a curb: he looks
## at the car, so of the two only one ever waits for the other.

## How near the strip a car takes somebody stops who lets it by, in px: a step.
const STOPS_SHORT := 4.0

## What the car asked about last is told (`ask()`).
var _room := INF
var _waits := false

var _over := CarOverALine.new()
var _on_it: Dictionary[Vector2i, Array] = {}

func sets_out(way: WalkOver) -> void:
	if not _on_it.has(way.junction()):
		_on_it[way.junction()] = []
	_on_it[way.junction()].append(way)

## He is over the road, goes elsewhere or is gone: on every way out.
func leaves(way: WalkOver) -> void:
	if _on_it.has(way.junction()):
		_on_it[way.junction()].erase(way)
		if _on_it[way.junction()].is_empty():
			_on_it.erase(way.junction())

## The junctions with somebody on one of their roads.
func where_they_are() -> Array[Vector2i]:
	return _on_it.keys()

func empty() -> void:
	_on_it.clear()

## Begins a tick: nobody stands before a car until one is found on his line.
func refresh() -> void:
	for junction in _on_it:
		for way: WalkOver in _on_it[junction]:
			way.stand_before_a_car(false)

## Works out what they ask of `car` on this tick, for `room()` and `waits_before_the_junction()`, and tells whoever has a car
## standing on his line to stand before it.
func ask(car: CrowdAgent) -> void:
	_room = INF
	_waits = false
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
	if not _on_it.has(junction):
		return
	var before := car.distance_to_junction()
	if car.junction_ahead() == junction and before > Tuning.CAR_JUNCTION_SIGHT:
		return
	var can_wait := not car.lane().is_in_the_arc() and before >= CarStrategy.braking_distance(car.speed()) and car.junction_ahead() == junction
	for way: WalkOver in _on_it[junction]:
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
	if before_it > 0.0 and (_over.is_on_it() or _over.room() + CarOverALine.ROOM < CarStrategy.braking_distance(speed)):
		if before_it < STOPS_SHORT:
			way.stand_before_a_car(true)
		return false
	if _over.is_on_it():
		return false
	if goes <= 0.0:
		# One who stands beside its strip is passed.
		return before_it <= 0.0
	if VehicleTouch.moves(speed) and _over.clears() / speed < (ahead - _over.half_strip()) / goes * GapInTheTraffic.PASSES_WITHIN:
		return false
	return maxf(0.0, _over.room()) / maxf(speed, car.lane().cruise_speed()) < (ahead + _over.half_strip()) / goes
