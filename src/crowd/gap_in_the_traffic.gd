class_name GapInTheTraffic
extends RefCounted
## **Whether the main road's cars leave somebody of the crowd the time to walk over it**, which is when one who does not
## wait for the light sets out (`WaitAtTheCurb`; the player: they may, "as long as they time their crossing to not get hit",
## inbox #2693 in azure-sparrow).
##
## Read off what each car already says of itself: where it is, how fast it is and will be again (`LaneMover.Lane.cruise_speed()`),
## and whether it turns. A car that comes is taken to come at its own speed at once, and one that stands at the light to
## start the moment it turns green, so a gap is never longer than it looks. It is asked once, before the first step onto
## the road: a car placed or turned into the way later is not foreseen, and no car looks at a walker.

## Half the width of the strip a car takes of the road, and what is kept free before its nose and behind its tail, in px.
const HALF_STRIP := 24.0
const ROOM := 14.0
## Within how much of the time he takes to come to its lane a car has to be past, to be counted as past.
const PASSES_WITHIN := 0.8

## The crowd's cars, which the crowd sorts anew every tick into the same list.
var _cars: Array[CrowdAgent]
var _signals: TrafficSignals
## The cars that drive on the main road or turn, gathered when somebody first asks in a tick (`refresh()`).
var _near_it: Array[CrowdAgent] = []
var _is_gathered := false

func _init(cars: Array[CrowdAgent], signals: TrafficSignals) -> void:
	_cars = cars
	_signals = signals

## Forgets the last tick's cars.
func refresh() -> void:
	_is_gathered = false

## Whether somebody at `from` who walks across the main road at `junction`, `direction` along x at `pace` px/s, meets no car.
func is_there(from: Vector2, direction: float, pace: float, junction: Vector2i) -> bool:
	if pace <= 0.0:
		return false
	if not _is_gathered:
		_is_gathered = true
		_near_it.assign(_cars.filter(func(car: CrowdAgent) -> bool:
			return car.is_turning() or car.lane().is_vertical() and car.lane().corridor_index() == junction.x))
	var starts_in := _signals.seconds_until_green(junction, true)
	for car in _near_it:
		if not _leaves_the_way(car, from, direction, pace, junction, starts_in):
			return false
	return true

func _leaves_the_way(car: CrowdAgent, from: Vector2, direction: float, pace: float, junction: Vector2i,
		starts_in: float) -> bool:
	var lane := car.lane()
	if not lane.is_vertical() or lane.is_in_the_arc():
		# One of the crossing street's: it comes over the crosswalk only by a turn.
		return not car.is_turning() or car.junction_ahead() != junction and car.turning_in() != junction \
				or not VehicleTouch.moves(car.speed()) and not lane.is_in_the_arc()
	if lane.corridor_index() != junction.x:
		return true
	var across := (car.position.x - from.x) * direction
	if across + HALF_STRIP < 0.0:
		return true
	var ahead := (from.y - car.position.y) * lane.direction()
	var room := lane.shape().reach() + ROOM
	if ahead < -room:
		return true
	var speed := car.speed()
	var comes_after := maxf(0.0, ahead - room) / maxf(speed, lane.cruise_speed())
	if not VehicleTouch.moves(speed) and car.junction_ahead() == junction and car.distance_to_junction() >= 0.0:
		comes_after += starts_in
	if comes_after > (across + HALF_STRIP) / pace:
		return true
	# It is over the crosswalk before he comes to its lane: at the speed it has, with nothing on the way it would brake for,
	# and its leader no nearer than it keeps to one that stops now (`CarStrategy`'s headway and its gap at a stand).
	var clears := ahead + room
	var rolls := lane.leader_speed()
	rolls = minf(rolls * Tuning.CAR_HEADWAY_TIME, rolls * rolls / (2.0 * CarStrategy.CAR_ZEBRA_APPROACH_BRAKE))
	return VehicleTouch.moves(speed) and lane.junction_hold() == INF and lane.gate_hold() == INF \
			and lane.gap_ahead() + rolls - clears - Tuning.CAR_GAP_MIN >= speed * Tuning.CAR_HEADWAY_TIME \
			and clears / speed < (across - HALF_STRIP) / pace * PASSES_WITHIN
