class_name PanTimetable
extends RefCounted
## **When and where each car of a camera's way is put down, for the whole way, laid out before it begins** *(inbox #2819:
## "why do we need to guess for placement anyway? can't we precompute this?")*. The camera outruns the traffic, so the
## day's own cars leave its picture empty (day 1's opening shot); its way is known, and so are the lanes and how fast a
## car goes, so which car is in the picture when is arithmetic.
##
## **For every moment of the way it holds cars enough to choose from** (`PLANNED_AT_A_MOMENT`): each on a stretch of its
## lane that stands open today (`LanePlaces`), in the picture at that moment, and put down out of sight just before it
## drives in, or under the cut the way begins with. What cannot be known ahead (another car on the spot, a light that holds
## one up, a hold that takes one away) is asked once, when an entry's moment has come (`next()`): one that is not needed
## or has no room then is left out, and a later one stands for the same seconds. Nothing is looked for a second time.

## The seconds between two moments the way is laid out at.
const MOMENT := 0.2
## How many cars of the timetable are to be in the picture at every moment (`Crowd`).
const CARS_IN_VIEW := 2
## How many it plans for a moment, so that a car that is left out has another behind it.
const PLANNED_AT_A_MOMENT := 5
## How many cars it tries on each lane that crosses the picture before it takes the one that is in it longest.
const TRIED_ON_A_LANE := 3
## How far inside the picture's edge a car counts as in it, in px.
const VIEW_ROOM := 20.0
## How far outside the picture a car stands when it is put down, so that nothing of it shows, in px.
const UNSEEN_ROOM := 80.0
## The same as it is planned: further out, for the ticks the entries before it take.
const PLANNED_ROOM := 120.0

## One car of the timetable: a lane, a pace and where it is when.
class Entry extends RefCounted:
	var _lane: LaneRun
	var _across: float
	var _speed: float
	var _along: float
	var _since: float
	var _enters: float
	var _leaves: float

	## On `lane`, whose line is `across`, at `speed`: `along` it at the moment `since`, when it is put down, and in the
	## picture from `enters` to `leaves`.
	func _init(lane: LaneRun, across: float, speed: float, along: float, since: float, enters: float, leaves: float) -> void:
		_lane = lane
		_across = across
		_speed = speed
		_along = along
		_since = since
		_enters = enters
		_leaves = leaves

	func lane() -> LaneRun:
		return _lane

	func speed() -> float:
		return _speed

	func since() -> float:
		return _since

	func enters() -> float:
		return _enters

	func leaves() -> float:
		return _leaves

	## How far along its street it is at a moment, driving on as it does.
	func along_at(moment: float) -> float:
		return _along + _lane.direction() * _speed * (moment - _since)

	func point_at(moment: float) -> Vector2:
		return _lane.point(along_at(moment), _across)

	func velocity() -> Vector2:
		return _lane.heading() * _speed

var _lattice: StreetLattice
var _places: LanePlaces
var _way: CameraWay
var _rng: RandomNumberGenerator
## The room each car has in its lane, ahead and behind, in px.
var _room_in_a_lane: float
## The picture at each moment.
var _pictures: Array[Rect2] = []
## How many entries are in the picture at each moment.
var _planned := PackedInt32Array()
var _entries: Array[Entry] = []
var _asked := 0

func _init(lattice: StreetLattice, places: LanePlaces, way: CameraWay, room_in_a_lane: float,
		rng: RandomNumberGenerator) -> void:
	_lattice = lattice
	_places = places
	_way = way
	_room_in_a_lane = room_in_a_lane
	_rng = rng
	for moment in maxi(ceili(way.ends_at() / MOMENT), 0):
		_pictures.append(picture_at(float(moment) * MOMENT))
	_planned.resize(_pictures.size())
	for moment in _pictures.size():
		while _planned[moment] < PLANNED_AT_A_MOMENT:
			var entry := _longest_in_view_at(moment)
			if entry == null:
				break
			_entries.append(entry)
			for covered in range(_moment_of(entry.enters()), _moment_of(entry.leaves()) + 1):
				_planned[covered] += 1
	_entries.sort_custom(func(a: Entry, b: Entry) -> bool: return a.since() < b.since())

## The entry whose moment has come by `now` and that has not been asked for yet, null for none. **Each is handed out once**,
## and one whose time in the picture is over by then not at all.
func next(now: float) -> Entry:
	while _asked < _entries.size() and _entries[_asked].since() <= now:
		_asked += 1
		if _entries[_asked - 1].leaves() > now:
			return _entries[_asked - 1]
	return null

## What the way's camera shows at a moment.
func picture_at(moment: float) -> Rect2:
	return Rect2(_way.point_at(moment) - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)

## Whether nothing of a car standing at `at` shows at a moment.
func is_unseen(at: Vector2, moment: float) -> bool:
	return not picture_at(moment).grow(UNSEEN_ROOM).has_point(at)

func _moment_of(seconds: float) -> int:
	return roundi(seconds / MOMENT)

## Of the cars tried on each lane that crosses the picture at a moment, the one that is in the picture at the most moments
## still short of cars, each weighed by chance so that no two ways are alike. Null where no lane has room for one.
func _longest_in_view_at(moment: int) -> Entry:
	var shown := _pictures[moment].grow(-VIEW_ROOM)
	var best: Entry = null
	var most := 0.0
	for vertical: bool in [true, false]:
		var across := Vector2(shown.position.x, shown.end.x) if vertical else Vector2(shown.position.y, shown.end.y)
		var along := Vector2(shown.position.y, shown.end.y) if vertical else Vector2(shown.position.x, shown.end.x)
		for lane in LaneRun.of_the_cars(_lattice, vertical, across.x, across.y):
			for _try in TRIED_ON_A_LANE:
				var speed := _rng.randf_range(Tuning.CAR_SPEED.x, Tuning.CAR_SPEED.y)
				var place := _places.place_within(lane, along, _rng.randf())
				if is_nan(place):
					break
				var entry := _entry_through(lane, speed, place, moment)
				var worth := _worth_of(entry) * _rng.randf_range(0.5, 1.0) if entry != null else 0.0
				if worth > most:
					most = worth
					best = entry
	return best

## How many moments that are short of cars an entry is in the picture at.
func _worth_of(entry: Entry) -> float:
	var count := 0
	for covered in range(_moment_of(entry.enters()), _moment_of(entry.leaves()) + 1):
		count += int(_planned[covered] < PLANNED_AT_A_MOMENT)
	return float(count)

## The entry of a car on `lane` at `speed` that is `place` along it at a moment, in the picture then: put down as late as it
## still stands out of the picture and in no junction, or at the beginning. Null where its street does not stand open from there to the picture,
## where another entry has its place in the lane, or where the shot has no room for it.
func _entry_through(lane: LaneRun, speed: float, place: float, moment: int) -> Entry:
	var across := CrowdLanes.lane_centre(_lattice.streets(lane.is_vertical()), lane.corridor(), lane.offset())
	var step := lane.direction() * speed * MOMENT
	var since := moment
	while since > 0 and (_pictures[since].grow(PLANNED_ROOM).has_point(lane.point(place + step * float(since - moment), across))
			or not _stops_before_a_junction(lane, place + step * float(since - moment), speed)):
		since -= 1
	var enters := moment
	while enters > since and _shows(lane.point(place + step * float(enters - 1 - moment), across), enters - 1):
		enters -= 1
	var leaves := moment
	while leaves + 1 < _pictures.size() and _shows(lane.point(place + step * float(leaves + 1 - moment), across), leaves + 1):
		leaves += 1
	var from := place + step * float(since - moment)
	var open := _open_round(lane, place, from, place + step * float(leaves - moment))
	if from < open.x or from > open.y:
		return null
	# Where its street is shut further on it turns off before it leaves the picture.
	while leaves > moment and (place + step * float(leaves - moment) < open.x or place + step * float(leaves - moment) > open.y):
		leaves -= 1
	var entry := Entry.new(lane, across, speed, from, float(since) * MOMENT, float(enters) * MOMENT, float(leaves) * MOMENT)
	if not _has_its_place(entry) or not _way.lets_a_car_drive(entry.point_at(entry.since()), entry.velocity(),
			entry.since(), entry.enters()):
		return null
	return entry

## Whether a car put down there stands in no junction and can still stop before the next: one that cannot has the junction's
## box (`LaneMover.box_held()`), and whoever crosses there has it mostly, so it would be refused when its moment comes.
func _stops_before_a_junction(lane: LaneRun, along: float, speed: float) -> bool:
	var crossing := _lattice.cross_streets(lane.is_vertical())
	var nose := VehicleFootprint.of(VehicleFootprint.CROWD_CAR).half_length(lane.is_vertical())
	return crossing.street_at(crossing.coordinate_at(along - nose * lane.direction())) < 0 \
			and GiveWay.distance_to_box(crossing, along, lane.direction(), nose) >= CarStrategy.braking_distance(speed)

func _shows(at: Vector2, moment: int) -> bool:
	return _pictures[moment].grow(-VIEW_ROOM).has_point(at)

## The open stretch of `lane` that `place` is on, as far as two other px along it and one px over: a `Vector2` holds a
## place less exactly than it is worked out, so one at the very end of its own bounds would lie past them.
func _open_round(lane: LaneRun, place: float, one: float, other: float) -> Vector2:
	for stretch in _places.stretches_within(lane, Vector2(minf(minf(one, other), place) - 1.0, maxf(maxf(one, other), place) + 1.0)):
		if place >= stretch.x and place <= stretch.y:
			return stretch
	return Vector2(INF, -INF)

## Whether no other entry is within the room a car has in its lane when the later of the two is put down.
func _has_its_place(entry: Entry) -> bool:
	for other in _entries:
		if other.lane().key() != entry.lane().key():
			continue
		var both := maxf(other.since(), entry.since())
		if absf(other.along_at(both) - entry.along_at(both)) < _room_in_a_lane:
			return false
	return true
