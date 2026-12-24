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
## Every how many px of an arc the car is looked at.
const EVERY := 6.0
const NO_JUNCTION := Vector2i(-1, -1)

var _car := VehicleFootprint.of(VehicleFootprint.CROWD_CAR)

## How far its middle has to go still (less than nothing once past), and where across the road that is, with half the width of
## the strip it takes, as of the last `look()`.
var _distance := INF
var _across := 0.0
var _half_strip := 0.0
var _half_long := 0.0
## How much further its middle goes than to his line before it leaves that again, in px: on a half turn.
var _until_past := 0.0
var _swings_away := false

## Works out whether, where and when `car` drives over the line of `way`; false where it never does, or is past.
func look(car: CrowdAgent, way: WalkOver) -> bool:
	var lane := car.lane()
	var turn := lane.turn()
	var up := way.road_runs_up()
	if turn == null and (lane.is_vertical() != up or lane.corridor_index() != way.road()):
		return false
	_swings_away = false
	_half_long = _car.half_length(up)
	_half_strip = _car.half_width(up) + BESIDE
	if turn != null and turn.is_about_face() and turn.exit_corridor_index() == way.road() and turn.exits_vertically() == up \
			and _turns_round_over_it(car, way, turn):
		return true
	_until_past = 0.0
	# On the road it is on, straight up to its turn: one that turns round comes over the line there first, and again after it.
	if lane.is_vertical() == up and lane.corridor_index() == way.road():
		_distance = (way.line() - lane.position_along()) * lane.direction()
		_across = car.position.x if up else car.position.y
		if _distance > -_half_long - ROOM:
			if not lane.is_in_the_arc():
				if turn == null:
					return true
				if _distance <= lane.turn_run_up() + _half_long:
					_half_strip += SWINGS_OUT
					return true
			elif _distance <= _half_long:
				# It swings away from that road, and its tail is over his line still.
				_half_strip = _reach_across(car, up)
				_swings_away = true
				return true
	if turn == null or turn.exits_vertically() != up or turn.exit_corridor_index() != way.road():
		return false
	var lands := turn.lands_at()
	var exit := turn.exit_heading()
	var from := lands.y if up else lands.x
	if turn.junction_box().x >= 0:
		if turn.junction_box() != way.junction():
			return false
		from = lane.map().lattice().cross_streets(up).middle_px(way.junction().y if up else way.junction().x)
	if (way.line() - from) * exit <= 0.0:
		return false
	var on := 0.0 if lane.is_in_the_arc() else lane.turn_run_up()
	_distance = on + _until_it_touches(turn, way.line(), up, exit) + _half_long
	_across = lands.x if up else lands.y
	_half_strip += SWINGS_OUT
	if lane.is_in_the_arc():
		# On its arc it takes the ground it swings over too.
		var stands := car.position.x if up else car.position.y
		var reach := _reach_across(car, up)
		var low := minf(_across - _half_strip, stands - reach)
		var high := maxf(_across + _half_strip, stands + reach)
		_across = (low + high) * 0.5
		_half_strip = (high - low) * 0.5
	return true

## How far to a side its body reaches across that road as it is turned now, in px, with what is kept free beside it.
func _reach_across(car: CrowdAgent, up: bool) -> float:
	var heading := car.heading()
	var seen := _car.half_extents(heading)
	return seen.x * absf(heading.x if up else heading.y) + seen.y * absf(heading.y if up else heading.x) + BESIDE

## How far on its way round the car is when its body first comes to the line, turned as it is then, in px.
func _until_it_touches(turn: CarTurn, line: float, up: bool, exit: float) -> float:
	var on := turn.distance_travelled()
	while on < turn.length():
		if _reaches(turn.point_at(on), turn.heading_at(on), line, up, exit):
			return on - turn.distance_travelled() if on > turn.distance_travelled() else -HAIR
		on += EVERY
	var lands := turn.lands_at()
	return turn.length() - turn.distance_travelled() + (line - (lands.y if up else lands.x)) * exit - _half_long

func _reaches(at: Vector2, heading: Vector2, line: float, up: bool, exit: float) -> bool:
	var seen := _car.half_extents(heading)
	var ahead := seen.x * absf(heading.y if up else heading.x) + seen.y * absf(heading.x if up else heading.y)
	return (line - (at.y if up else at.x)) * exit < ahead

## The junction whose crosswalk its tail may stand on still though its middle is out of it, (-1, -1) for none.
static func left_behind(car: CrowdAgent) -> Vector2i:
	var before := car.distance_to_junction()
	if before >= 0.0 and before <= Tuning.CAR_JUNCTION_SIGHT:
		return NO_JUNCTION
	var held := car.junction_occupied()
	var lane := car.lane()
	if held.x >= 0 or lane.is_in_the_arc():
		return held
	var crossing := lane.crossing_street()
	var along := lane.position_along()
	var last := GiveWay.box_index(crossing, along, -lane.direction())
	if (along - GiveWay.box_near_edge(crossing, last, -lane.direction())) * lane.direction() > car.nose() + ROOM:
		return NO_JUNCTION
	return GiveWay.junction_at(last, lane.corridor_index(), lane.is_vertical())

## A half turn swings the car over his line where that is no further off than the arc comes: from the first lane to the other one,
## and back over it at the end.
func _turns_round_over_it(car: CrowdAgent, way: WalkOver, turn: CarTurn) -> bool:
	var up := way.road_runs_up()
	var lane := car.lane()
	var goes := lane.direction()
	var furthest := turn.point_at(turn.length() * 0.5)
	var lands := turn.lands_at()
	if (way.line() - turn.entry_point_along()) * goes < 0.0 \
			or (way.line() - (furthest.y if up else furthest.x)) * goes > _half_long:
		return false
	_distance = (way.line() - (car.position.y if up else car.position.x)) * goes
	if lane.is_in_the_arc():
		_distance = maxf(0.0, _distance)
	_until_past = turn.length() - turn.distance_travelled() + (0.0 if lane.is_in_the_arc() else lane.turn_run_up()) - _distance
	var begins := turn.point_at(0.0)
	_across = (begins.x + lands.x if up else begins.y + lands.y) * 0.5
	_half_strip += absf(begins.x - lands.x if up else begins.y - lands.y) * 0.5
	return true

## How far its nose has still to go before it is as near his line as it may come.
func room() -> float:
	return _distance - _half_long - ROOM

## How far its middle has to go until its tail is past his line.
func clears() -> float:
	return _distance + _until_past + _half_long + ROOM

## Whether it is on its arc away from that road with its tail over his line still: the tail comes round toward whoever stands
## beside it.
func swings_away() -> bool:
	return _swings_away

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
