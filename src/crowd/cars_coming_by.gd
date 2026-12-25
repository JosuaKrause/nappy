class_name CarsComingBy
extends RefCounted
## **Where a car is put down so that it comes to one crosswalk as she does**: in the lane that comes down the crosswalk's own street
## toward it, out of her sight. Day 1's first cars are brought to the tutorial's second crossing so (`Crowd.wait_with_a_car_at()`):
## a car that re-enters at the edge of the crowd's box takes any street, and one that takes this one is 5 s and more
## away, so she would be over the crosswalk before any car came.
##
## It answers places alone: what stands in the lane, and who is put down, is the crowd's. Handed the lattice and the
## places a car may be put down on (`LanePlaces`), so a test needs no crowd.

## The room between a place and the next one tried, in px.
const STEP := 16.0
## The room between a car on its way there and the next one, in px: one and a half seconds of a car's travel, so that one is before the crosswalk whenever she comes to it.
const APART := 200.0

var _lattice: StreetLattice
var _places: LanePlaces
var _lane: LaneRun = null
var _across := 0.0
## Where the crosswalk lies along the lane, counted the way it is driven.
var _crosswalk: float
var _nose: float

## For the crosswalk over `street` at `junction`, one of the street's two ends.
func _init(lattice: StreetLattice, street: StreetNetwork.Segment, junction: Vector2i, places: LanePlaces) -> void:
	_lattice = lattice
	_places = places
	var is_vertical := not street.horizontal
	var ground := lattice.grid().rect_of(street.tile_rect())
	var toward := Vector2(junction - street.other_end(junction))
	var sides := Vector2(ground.position.x, ground.end.x) if is_vertical else Vector2(ground.position.y, ground.end.y)
	for lane in LaneRun.of_the_cars(lattice, is_vertical, sides.x, sides.y):
		if lane.heading().dot(toward) > 0.0:
			_lane = lane
	if _lane == null:
		return
	_across = CrowdLanes.lane_centre(lattice.streets(is_vertical), _lane.corridor(), _lane.offset())
	_crosswalk = maxf(ground.position.dot(_lane.heading()), ground.end.dot(_lane.heading()))
	_nose = VehicleFootprint.of(VehicleFootprint.CROWD_CAR).half_length(is_vertical)

## The lane they come down, null on a street with none.
func lane() -> LaneRun:
	return _lane

## How far before the crosswalk `at`, a place in the lane, is, in px, below 0 past it.
func before_the_crosswalk(at: Vector2) -> float:
	return _crosswalk - at.dot(_lane.heading())

## Where the next car is put down, `Vector2.INF` where there is no place for one: the place nearest the crosswalk that is
## `APART` behind the last car on its way there (`last`, how far before the crosswalk that is, 0 or less for none), further than `sight` from
## `seen_from` and no further than `reach` from it along the street. Everything from there to the crosswalk is open, and
## it is outside every junction and far enough before the next that a car can stop there.
func next_place(last: float, seen_from: Vector2, sight: float, reach: float) -> Vector2:
	var here := seen_from.dot(_lane.heading())
	var beside := absf(_across - (seen_from.x if _lane.is_vertical() else seen_from.y))
	var along := _crosswalk - (last + APART if last > 0.0 else _nose)
	if beside < sight:
		along = minf(along, here - sqrt(sight * sight - beside * beside) - 1.0)
	while along >= here - reach and _is_open_from(along):
		if _stops_before_a_junction(along):
			return _lane.point(along * _lane.direction(), _across)
		along -= STEP
	return Vector2.INF

## Whether the lane is open without a break from `along` to the crosswalk.
func _is_open_from(along: float) -> bool:
	var one := along * _lane.direction()
	var other := (_crosswalk - _nose) * _lane.direction()
	# Asked a px wider than it needs: a `Vector2` holds its px rounded.
	for stretch in _places.stretches_within(_lane, Vector2(minf(one, other) - 1.0, maxf(one, other) + 1.0)):
		if minf(one, other) >= stretch.x and maxf(one, other) <= stretch.y:
			return true
	return false

func _stops_before_a_junction(along: float) -> bool:
	var crossing := _lattice.cross_streets(_lane.is_vertical())
	var at := along * _lane.direction()
	return crossing.street_at(crossing.coordinate_at(at - _nose * _lane.direction())) < 0 \
			and GiveWay.distance_to_box(crossing, at, _lane.direction(), _nose) \
			>= CarStrategy.braking_distance(Tuning.CAR_SPEED.x)
