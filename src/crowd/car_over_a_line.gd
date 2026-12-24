class_name CarOverALine
extends RefCounted
## **Where a car of the crowd drives over the line somebody walks over a road on** (`WalkOver`): how far its middle has still
## to go before it is on that line, by the way it will drive, and in which place across the road. The one reckoning of the
## walker who looks for a gap (`GapInTheTraffic`) and of the car that lets him over (`PeopleOnTheRoad`).

## What is kept free on either side of a car, and before its nose and behind its tail, in px; and how much more to a side a
## car swings out that comes round a corner.
const BESIDE := 10.0
const ROOM := 14.0
const SWINGS_OUT := 6.0
const HAIR := 2.0

static var _car := VehicleFootprint.of(VehicleFootprint.CROWD_CAR)

## How far its middle has to go still (less than nothing once past), and where across the road that is, with half the width of
## the strip it takes, as of the last `look()`.
var _distance := INF
var _across := 0.0
var _half_strip := 0.0
var _half_long := 0.0

## Works out whether, where and when `car` drives over the line of `way`; false where it never does, or is past.
func look(car: CrowdAgent, way: WalkOver) -> bool:
	var lane := car.lane()
	var turn := lane.turn()
	if turn != null and turn.junction_box().x < 0:
		return false
	var up := way.road_runs_up()
	_half_long = _car.half_length(up)
	_half_strip = _car.half_width(up) + BESIDE
	if turn != null and turn.exits_vertically() == up and turn.exit_corridor_index() == way.road():
		var lands := turn.lands_at()
		var exit := turn.exit_heading()
		var middle := lane.map().lattice().cross_streets(up).middle_px(way.junction().y if up else way.junction().x)
		if (way.line() - middle) * exit > 0.0 and turn.junction_box() == way.junction():
			var on := 0.0 if lane.is_in_the_arc() else lane.turn_run_up()
			_distance = on + turn.length() - turn.distance_travelled() + (way.line() - (lands.y if up else lands.x)) * exit
			if lane.is_in_the_arc():
				# On its arc it is no further off than it stands from the line, turned as it is.
				_distance = minf(_distance, (way.line() - (car.position.y if up else car.position.x)) * exit)
			_across = lands.x if up else lands.y
			_half_strip += SWINGS_OUT
			return true
	if lane.is_vertical() != up or lane.corridor_index() != way.road():
		return false
	_distance = (way.line() - lane.position_along()) * lane.direction()
	if turn != null and _distance > (0.0 if lane.is_in_the_arc() else lane.turn_run_up()) + _half_long:
		return false
	_across = car.position.x if up else car.position.y
	return _distance > -_half_long - ROOM

## How far its nose has still to go before it is as near his line as it may come.
func room() -> float:
	return _distance - _half_long - ROOM

## How far its middle has to go until its tail is past his line.
func clears() -> float:
	return _distance + _half_long + ROOM

## Whether its nose is over his line already.
func is_on_it() -> bool:
	return _distance < _half_long

## Where across the road it goes over his line, and half the width of the strip it takes there.
func across() -> float:
	return _across

func half_strip() -> float:
	return _half_strip

## Half the width of the strip its body itself goes over there, with a hair to spare: who stands outside it is passed, between
## the two lanes too, where the strips of `half_strip()` would leave nobody a place.
func half_body() -> float:
	return _half_strip - BESIDE + HAIR
