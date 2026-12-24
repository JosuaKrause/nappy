class_name PeopleOnTheRoad
extends RefCounted
## **Who of the crowd is on a road, junction by junction, and what that asks of a car**: the other half of
## `GapInTheTraffic`. A walker comes in when he sets out from the curb and leaves when he is over (`WaitAtTheCurb`).
##
## A car that comes to a crosswalk with somebody on its way, or turns over one, waits before the junction, so before the
## paint; one that is in the junction already stands short of him. **Nobody stands for good**: a car that has stood
## `A_CAR_WAITS` seconds for people is let go by the ones at the curb, and a walker who has stood `A_WALKER_WAITS` is let over
## by the cars that can still stop. Where both have waited, the one who has waited longer goes, so there is always one.

## How long a car stands for people, and a walker for cars, before the other side lets it go, in seconds.
const A_CAR_WAITS := 4.0
const A_WALKER_WAITS := 5.0
## How near a car that stands on his line somebody stops, in px from the strip it takes.
const STOPS_SHORT := 8.0

## What the car asked about last is told (`ask()`).
var _room := INF
var _waits := false

var _over := CarOverALine.new()
var _on_it: Dictionary[Vector2i, Array] = {}
var _at_the_curb: Dictionary[Vector2i, Array] = {}

func sets_out(way: WalkOver) -> void:
	_add(_on_it, way)

func waits(way: WalkOver) -> void:
	_add(_at_the_curb, way)

## He is over the road, goes elsewhere or is gone: on every way out.
func leaves(way: WalkOver) -> void:
	for whom: Dictionary[Vector2i, Array] in [_on_it, _at_the_curb]:
		if whom.has(way.junction()):
			whom[way.junction()].erase(way)
			if whom[way.junction()].is_empty():
				whom.erase(way.junction())

func empty() -> void:
	_on_it.clear()
	_at_the_curb.clear()

## Begins a tick: nobody stands before a car until one is found on his line.
func refresh() -> void:
	for junction in _on_it:
		for way: WalkOver in _on_it[junction]:
			way.stand_before_a_car(false)

func _add(to: Dictionary[Vector2i, Array], way: WalkOver) -> void:
	if not to.has(way.junction()):
		to[way.junction()] = []
	to[way.junction()].append(way)

## Works out what they ask of `car` on this tick, for `room()` and `waits_before_the_junction()`, and tells whoever has a car
## standing on his line to stand before it.
func ask(car: CrowdAgent) -> void:
	_room = INF
	_waits = false
	var turning := car.turning_in()
	var junction := turning if turning.x >= 0 else car.junction_ahead()
	_ask_at(car, junction)
	var behind := car.junction_occupied()
	if behind.x >= 0 and behind != junction:
		_ask_at(car, behind)

## The px it may still drive, `INF` where nobody is on its way.
func room() -> float:
	return _room

## Whether it waits before the junction for somebody.
func waits_before_the_junction() -> bool:
	return _waits

func _ask_at(car: CrowdAgent, junction: Vector2i) -> void:
	if not _on_it.has(junction) and not _at_the_curb.has(junction):
		return
	var before := car.distance_to_junction()
	if before > Tuning.CAR_JUNCTION_SIGHT:
		return
	var can_wait := not car.lane().is_in_the_arc() and before >= CarStrategy.braking_distance(car.speed()) and car.junction_ahead() == junction
	for way: WalkOver in _on_it.get(junction, []):
		if _over.look(car, way) and _is_in_the_way(car, way, way.goes()):
			_room = minf(_room, maxf(0.0, _over.room()))
			_waits = _waits or can_wait
	if not can_wait or _waits:
		return
	var waited := car.lane().strategy().has_waited_for_people()
	for way: WalkOver in _at_the_curb.get(junction, []):
		if way.has_waited() > maxf(A_WALKER_WAITS, waited) and _over.look(car, way):
			_waits = true
			return

## Whether the car would come to his line while he is on its strip.
func _is_in_the_way(car: CrowdAgent, way: WalkOver, goes: float) -> bool:
	var ahead := way.ahead_to(_over.across())
	if ahead + _over.half_strip() < 0.0:
		return false
	if _over.is_on_it():
		# Its nose is past his line: it drives on, and he stands beside it till it has.
		way.stand_before_a_car(ahead > 0.0 and ahead - _over.half_strip() < STOPS_SHORT)
		return false
	if goes <= 0.0:
		return ahead - _over.half_strip() < STOPS_SHORT or not way.stands_before_a_car()
	var speed := car.speed()
	if VehicleTouch.moves(speed) and _over.clears() / speed < (ahead - _over.half_strip()) / goes * GapInTheTraffic.PASSES_WITHIN:
		return false
	return maxf(0.0, _over.room()) / maxf(speed, car.lane().cruise_speed()) < (ahead + _over.half_strip()) / goes
