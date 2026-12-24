class_name GapInTheTraffic
extends RefCounted
## **Whether the cars leave somebody of the crowd the time to walk over a road**, which is when he sets out (`WaitAtTheCurb`;
## the player: "as long as they time their crossing to not get hit", inbox #2693 in azure-sparrow). The one answer for every
## crossing: the main road's and a side street's, with a light and without.
##
## **Where no light gives the cars the right, whoever is on foot goes first**: a car that comes and can still stop calmly before
## the junction is no hindrance, moving or standing, since it stops for whoever is on the road (`PeopleOnTheRoad`). So the ones
## at the curb go over together. **Only a car that has its turn is let go** (`LaneStrategy.has_its_turn()`), and not by
## somebody who has waited longer than it has.
##
## Any other car is reckoned with: where it is, the way it will drive (`CarOverALine`), how fast it is and will be again
## (`LaneMover.Lane.cruise_speed()`). It is taken to come at its own speed at once, so a gap is never longer than it looks,
## and one that stands at a red light to start the moment it turns green.

## Within how much of the time he takes to come to its lane a car has to be past, to be counted as past.
const PASSES_WITHIN := 0.8
## How long somebody stands at the main road's curb in the blackout before the cars let him over, in seconds: with no light
## the main road's cars have the right (`TrafficSignals`), and nobody stands for good.
const A_WALKER_WAITS := 5.0

var _car := VehicleFootprint.of(VehicleFootprint.CROWD_CAR)
var _over := CarOverALine.new()

## The crowd's cars, which the crowd sorts anew every tick into the same list.
var _cars: Array[CrowdAgent]
var _signals: TrafficSignals
## The cars at each junction, gathered when somebody first asks in a tick (`refresh()`).
var _at: Dictionary[Vector2i, Array] = {}
var _is_gathered := false

func _init(cars: Array[CrowdAgent], signals: TrafficSignals) -> void:
	_cars = cars
	_signals = signals

## Forgets the last tick's cars.
func refresh() -> void:
	_is_gathered = false

## Whether somebody who walks `way` from where he is, at his own pace, meets no car.
func is_there(way: WalkOver) -> bool:
	if way.pace() <= 0.0:
		return false
	if not _is_gathered:
		_gather()
	var is_theirs := _is_the_cars_right(way)
	for car: CrowdAgent in _at.get(way.junction(), []):
		if _over.look(car, way) and not _leaves_the_way(car, way, is_theirs) or _turns_round_on_it(car, way):
			return false
	return true

## Whether the cars on the road he walks over go before him: by their light, or by the main road's when it is dark.
func _is_the_cars_right(way: WalkOver) -> bool:
	if _signals == null:
		return false
	if not way.road_runs_up():
		return _signals.is_signalled(way.junction()) and _signals.green_for(way.junction(), false)
	if _signals.is_signalled(way.junction()):
		return not _signals.walk_is_open(way.junction())
	return _signals.has_lights(way.junction()) and way.has_waited() <= A_WALKER_WAITS

func _gather() -> void:
	_is_gathered = true
	_at.clear()
	for car in _cars:
		_put(car, car.turning_in() if car.turning_in().x >= 0 else car.junction_ahead())
		# One that has just left a junction has its tail over the crosswalk still.
		var held := car.junction_occupied()
		if held.x >= 0 and held != car.junction_ahead():
			_put(car, held)

func _put(car: CrowdAgent, junction: Vector2i) -> void:
	if not _at.has(junction):
		_at[junction] = []
	_at[junction].append(car)

func _leaves_the_way(car: CrowdAgent, way: WalkOver, is_theirs: bool) -> bool:
	var ahead := way.ahead_to(_over.across())
	if ahead + _over.half_strip() < 0.0:
		return true
	var speed := car.speed()
	var moves := VehicleTouch.moves(speed)
	var before := car.distance_to_junction()
	var calm := speed * speed / (2.0 * CarStrategy.CAR_ZEBRA_APPROACH_BRAKE)
	var lane := car.lane()
	var comes_after := maxf(0.0, _over.room()) / maxf(speed, lane.cruise_speed())
	if car.junction_ahead() == way.junction() and not lane.is_in_the_arc() \
			and before >= calm:
		if is_theirs:
			if _signals.is_signalled(way.junction()):
				comes_after += _signals.seconds_until_green(way.junction(), lane.is_vertical())
		elif not lane.strategy().has_its_turn() or lane.strategy().has_stood_before_the_junction() <= way.has_waited():
			return true
	# One that creeps short of his line behind another that has left it no room beyond cannot come, and can stand.
	if _over.room() >= calm and lane.turn() == null and lane.leader_speed() < CarStrategy.CRAWLS_AT \
			and lane.gap_ahead() - _car.least_gap(lane.is_vertical()) < _over.clears():
		return true
	if comes_after > (ahead + _over.half_strip()) / way.pace():
		return true
	# It is over the crosswalk before he comes to its lane: at the speed it has, with nothing on the way it would brake for,
	# and its leader no nearer than it keeps to one that stops now (`CarStrategy`'s headway and its gap at a stand).
	var clears := _over.clears()
	var rolls := lane.leader_speed()
	rolls = minf(rolls * Tuning.CAR_HEADWAY_TIME, rolls * rolls / (2.0 * CarStrategy.CAR_ZEBRA_APPROACH_BRAKE))
	return moves and lane.junction_hold() == INF and lane.gate_hold() == INF and lane.turn() == null \
			and lane.gap_ahead() + rolls - clears - _car.least_gap(lane.is_vertical()) >= speed * Tuning.CAR_HEADWAY_TIME \
			and clears / speed < (ahead - _over.half_strip()) / way.pace() * PASSES_WITHIN

## Whether a car turning round, or on its arc, has its body near his line, wherever its arc leads.
func _turns_round_on_it(car: CrowdAgent, way: WalkOver) -> bool:
	if not car.lane().is_in_the_arc():
		return false
	var at := Vector2(car.position.y, car.position.x) if way.road_runs_up() else car.position
	return absf(at.x - way.line()) < _car.reach() and way.ahead_to(at.y) > -_car.reach()
