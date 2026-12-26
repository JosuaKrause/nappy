class_name RoadShare
extends RefCounted
## **What the crowd's cars and an event's car that has the road to itself know of each other** (`WorldMap.road_share()`): the
## junction boxes the event's car takes, which the crowd's cars stay out of, and where the crowd's cars are, which it
## neither drives through nor turns into. The crowd yields and the event keeps its course (inbox #884 in plaid-raven), but a
## car that is before a long one on one lane can go nowhere, and one in the middle of a junction has to be let out of it.
## **So the crowd makes way as far as it can**: whoever is not before it in its lane waits for it, whoever is drives on first,
## and nobody comes into the road it is about to drive.
##
## **Two halves, told once a tick**: the event's car says which boxes it takes, which it comes to behind others and that it is asking
## (`takes()`, `clears()`, `asks()`), as it steps, before
## the crowd does; the crowd then keeps out of them and tells where its cars are and which boxes they hold (`Crowd`), only
## while somebody asks. So each reads the other as of the last step of it.
##
## **There may be several of the event's long cars at once** (day 13's three trucks), each under a number of its own
## (`joins()`). They stand behind each other as they do behind the crowd's, and the crowd makes way for each. **Two that meet at
## a junction go through it one after the other**: a box one of them takes is no other's until its tail is out of it, whoever
## comes to it first (`is_free_for()`), but for the one that drives into it behind the first, by the same street. **Two that
## come toward each other down one street, where she leaves no room for both, settle once which goes first**
## (`settles_who_goes_first()`), and both keep to it until they are past each other.

## What a car that holds a box holds it on: the street up the screen, the one across it, or both (their sum) in a turn.
const HELD_UP := 1
const HELD_ACROSS := 2
## For how many of the crowd's ticks one ask has it go on telling.
const _TELLS_FOR := 3

## One car of the crowd: where its middle is, the way it faces, and from its middle to its bumper and to its side, as seen.
class Car extends RefCounted:
	var _at: Vector2
	var _heading: Vector2
	var _half: Vector2

	func _init(at: Vector2, heading: Vector2, half: Vector2) -> void:
		_at = at
		_heading = heading
		_half = half

	func at() -> Vector2:
		return _at

	func heading() -> Vector2:
		return _heading

	## How far its ground reaches along `axis` to each side of its middle.
	func reach_along(axis: Vector2) -> float:
		return absf(_heading.dot(axis)) * _half.x + absf(_heading.orthogonal().dot(axis)) * _half.y

	## How deep the ground of another that faces `heading` with its middle at `there`, reaching `half`, lies in its own, in
	## px, by the axes of both; below nothing with room between them.
	func overlap(there: Vector2, heading: Vector2, half: Vector2) -> float:
		var other := Car.new(there, heading, half)
		var least := INF
		for axis: Vector2 in [_heading, _heading.orthogonal(), heading, heading.orthogonal()]:
			least = minf(least, reach_along(axis) + other.reach_along(axis) - absf((there - _at).dot(axis)))
		return least

## One of the event's long cars, for as long as it asks.
class LongCar extends RefCounted:
	## The car itself, the way it drives from where it is.
	var _it: Car
	var _way: DrivenWay
	## Whether a red light holds it at the junction before it, or she does.
	var _is_held := false
	## The junctions it takes, each with the way it drives into it, and those it took on its last ask.
	var _boxes: Dictionary[Vector2i, Vector2] = {}
	var _had: Dictionary[Vector2i, Vector2] = {}
	## Whether it is to go over the middle of its street.
	var _goes_over := false
	## For how many of the crowd's ticks it is still told, and how many asks of the others' it has let pass.
	var _asked := _TELLS_FOR
	var _silent_for := 0

	func _init(it: Car, way: DrivenWay) -> void:
		_it = it
		_way = way

	## It is where `it` says now, with `way` before it, and takes its junctions anew.
	func asks_on(it: Car, way: DrivenWay) -> void:
		_it = it
		_way = way
		_had = _boxes
		_boxes = {}
		_asked = _TELLS_FOR
		_silent_for = 0

	func car() -> Car:
		return _it

	## It takes the junction `box`, driving into it along `heading`, or as it did when it first took it.
	func takes(box: Vector2i, heading: Vector2) -> void:
		_boxes[box] = _had.get(box, heading)

	## Whether it has the junction `box` and one that drives into it along `heading` does not come in behind it.
	func keeps_out_of(box: Vector2i, heading: Vector2) -> bool:
		return _boxes.has(box) and _boxes[box].dot(heading) < _THE_SAME_WAY

	## The car where it is, or at the end of the way before it where only there it drives against `heading`.
	func comes_to(heading: Vector2) -> Car:
		var pieces := _way.pieces()
		if pieces.is_empty() or _it.heading().dot(heading) < -_THE_SAME_WAY or pieces[-1].heading().dot(heading) >= -_THE_SAME_WAY:
			return _it
		var goes := pieces[-1].heading()
		return Car.new(pieces[-1].place(0.0), goes, _way.vehicle().half_extents(goes))

	func hold(held: bool) -> void:
		_is_held = held

	func is_held() -> bool:
		return _is_held

	func go_over(is_to: bool) -> void:
		_goes_over = is_to

	func goes_over() -> bool:
		return _goes_over

	## One of the crowd's ticks has gone by; whether it is still told after it.
	func is_told_on() -> bool:
		_asked -= 1
		return _asked > 0

	## Another of them has asked; whether this one still does, `among` so many.
	func is_still_there(among: int) -> bool:
		_silent_for += 1
		return _silent_for <= _TELLS_FOR * among

	## Whether the way before it leads over the ground of `there`.
	func drives_into(there: Car) -> bool:
		return _way.pieces().any(func(piece: DrivenWay.Piece) -> bool:
				return RoadShare._reaches(piece, _way.vehicle().half_extents(piece.heading()), there) <= piece.length())

## Two of them that come toward each other: the number of the one that goes first, and for how many asks of theirs neither has
## seen the other come.
class Meeting extends RefCounted:
	var _first: int
	var _unseen := 0

	func _init(first_is: int) -> void:
		_first = first_is

	func first() -> int:
		return _first

	func is_seen() -> void:
		_unseen = 0

	## One of the two has asked; whether they still come toward each other.
	func is_still_on() -> bool:
		_unseen += 1
		return _unseen <= 2 * _TELLS_FOR

var _joined := 0
var _long: Dictionary[int, LongCar] = {}
## Whose meeting is settled, by the numbers of the two, the smaller first.
var _meetings: Dictionary[Vector2i, Meeting] = {}
var _taken: Dictionary[Vector2i, bool] = {}
## The boxes it comes to behind others, each with the way those before it drive into it.
var _cleared: Dictionary[Vector2i, Vector2] = {}
var _cars: Array[Car] = []
## The boxes the crowd's cars hold, by what they hold them on (`HELD_UP`, `HELD_ACROSS`).
var _held: Dictionary = {}

# -------------------------------------------------------------------------- the event's car ---

## The number one of the event's long cars asks under from here on, higher than that of each before it.
func joins() -> int:
	_joined += 1
	return _joined

## It asks where the crowd's cars are, and is itself where `it` says, with `way` before it. `who` is its
## number, which one that is alone needs none of.
func asks(it: Car, way: DrivenWay, who: int = 0) -> void:
	for other: int in _long.keys():
		if other != who and not _long[other].is_still_there(_long.size()):
			_long.erase(other)
	for two: Vector2i in _meetings.keys():
		if (two.x == who or two.y == who) and not _meetings[two].is_still_on():
			_meetings.erase(two)
	if _long.has(who):
		_long[who].asks_on(it, way)
	else:
		_long[who] = LongCar.new(it, way)

## The event's long car `who` is gone from the road.
func leaves(who: int) -> void:
	_long.erase(who)

## A red light holds it at the junction before it, or she does, or nothing does any more.
func is_held(held: bool, who: int = 0) -> void:
	_long[who].hold(held)

## It takes the junction `box`, for this tick, which it drives into along `heading`, a unit along its street.
func takes(box: Vector2i, heading := Vector2.ZERO, who: int = 0) -> void:
	_taken[box] = true
	if _long.has(who):
		_long[who].takes(box, heading)

## The number of the nearest of the event's other long cars that comes the other way down the same street, within `within` px
## before `at`, seen by `who` that faces `heading`, or is beside it; 0 for none. One whose way turns into that street counts as
## there already (`seen_coming()`).
func comes_the_other_way(at: Vector2, heading: Vector2, within: float, who: int) -> int:
	var nearest := 0
	var nearest_off := INF
	for other: int in _long:
		if other == who:
			continue
		var car := _long[other].comes_to(heading)
		var off := car.at() - at
		if car.heading().dot(heading) < -_THE_SAME_WAY and off.dot(heading) < within \
				and off.dot(heading) > -2.0 * car.reach_along(heading) and absf(off.dot(heading.orthogonal())) < 2.0 * _OVER_A_ROAD \
				and off.dot(heading) < nearest_off:
			nearest = other
			nearest_off = off.dot(heading)
	if _meetings.has(_the_two(who, nearest)):
		_meetings[_the_two(who, nearest)].is_seen()
	return nearest

## The numbers of the others that drive along `heading` down the same street as `who` at `at`, within `within` px of it: those
## `before` it, or those behind it.
func those_going_its_way(at: Vector2, heading: Vector2, within: float, before: bool, who: int) -> Array[int]:
	var found: Array[int] = []
	for other: int in _long:
		var off := _long[other].car().at() - at
		var ahead := off.dot(heading) * (1.0 if before else -1.0)
		if other != who and _long[other].car().heading().dot(heading) > _THE_SAME_WAY and ahead > 0.0 and ahead < within \
				and absf(off.dot(heading.orthogonal())) < _OVER_A_ROAD:
			found.append(other)
	return found

## The long car `other` as one that faces `heading` sees it come: where it is, or where its way turns into that one's street.
func seen_coming(other: int, heading: Vector2) -> Car:
	return _long[other].comes_to(heading)

## **Of `who` and `other`, that come toward each other, `first` goes first**, whatever either does from here on, until neither
## sees the other come any more. Settled once: a second word on it changes nothing.
func settles_who_goes_first(who: int, other: int, first: int) -> void:
	if not _meetings.has(_the_two(who, other)):
		_meetings[_the_two(who, other)] = Meeting.new(first)

## The number of the one of `who` and `other` that goes first, 0 while that is not settled.
func goes_first(who: int, other: int) -> int:
	return _meetings[_the_two(who, other)].first() if _meetings.has(_the_two(who, other)) else 0

static func _the_two(who: int, other: int) -> Vector2i:
	return Vector2i(mini(who, other), maxi(who, other))

## The long car `who` is to go over the middle of its street from here on, or is not.
func is_to_go_over(goes_over: bool, who: int) -> void:
	if _long.has(who):
		_long[who].go_over(goes_over)

## Whether the long car `who` is to go over the middle of its street.
func goes_over(who: int) -> bool:
	return _long.has(who) and _long[who].goes_over()

## How much room, in px before and behind it, one of them is made with to the others.
const KEEPS_FROM_ANOTHER := 200.0

## Whether one of the event's long cars stands where another facing `heading` and reaching `half` is to be made at `at`, or within
## `KEEPS_FROM_ANOTHER` before or behind it.
func has_one_near(at: Vector2, heading: Vector2, half: Vector2) -> bool:
	return deep_in_another(at, heading, half + Vector2(KEEPS_FROM_ANOTHER, 0.0), 0) > 0.0

## Whether no other of the event's long cars has taken the junction `box`, but one that drove into it along `heading` as `who`
## would, which it comes in behind.
func is_free_for(box: Vector2i, heading: Vector2, who: int) -> bool:
	for other: int in _long:
		if other != who and _long[other].keeps_out_of(box, heading):
			return false
	return true

## How deep a long car `who` lies in another one, with its middle at `at`, facing `heading` and reaching `half`, in px; below
## nothing with room between them.
func deep_in_another(at: Vector2, heading: Vector2, half: Vector2, who: int) -> float:
	var deepest := -INF
	for other: int in _long:
		if other != who:
			deepest = maxf(deepest, _long[other].car().overlap(at, heading, half))
	return deepest

## It comes to the junction `box` behind others, or will once they are through: for this tick only a car that drives into it along
## `heading`, as it will itself, has the right to.
func clears(box: Vector2i, heading: Vector2) -> void:
	_cleared[box] = heading

## Whether a car of the crowd is in the way in `box` of one that drives through it straight on, up the screen where
## `vertical`; of one that `turns` there any car in it is.
func is_in_the_way_in(box: Vector2i, vertical: bool, turns: bool) -> bool:
	var axes := int(_held.get(box, 0))
	return axes != 0 if turns else axes & (HELD_ACROSS if vertical else HELD_UP) != 0

## **How far along `way` its vehicle gets before it is in one of the crowd's cars**, in px, looking `sees` px down
## it, as those cars stand now; `INF` where it is in none. One that is behind its middle where it stands is no matter: that
## one waits for it. `who` asks, and the event's other long cars count as the crowd's do;
## `but_those_that_come` for how far it gets before one of these that comes down the street its way ends in against it.
func room_along(way: DrivenWay, sees: float, who: int = 0, but_those_that_come := false) -> float:
	var ground := way.vehicle()
	var pieces := way.pieces()
	if pieces.is_empty():
		return INF
	var from := pieces[0].place(0.0)
	var faces := pieces[0].heading()
	var cars := _cars.duplicate() if not but_those_that_come else ([] as Array[Car])
	for other: int in _long:
		if other != who and (not but_those_that_come or _long[other].car().heading().dot(pieces[-1].heading()) < -_THE_SAME_WAY):
			cars.append(_long[other].car())
	var near := cars.filter(func(car: Car) -> bool:
			var off := car.at() - from
			return off.length() < sees + 2.0 * ground.half_length(false) and not (off.dot(faces) <= 0.0
					and car.overlap(from, faces, ground.half_extents(faces)) > -_BESIDE))
	if near.is_empty():
		return INF
	for piece in pieces:
		if piece.begins_after() > sees:
			break
		var half := ground.half_extents(piece.heading())
		var first := INF
		for car: Car in near:
			var on := _reaches(piece, half, car)
			first = minf(first, on)
		if first <= piece.length():
			return piece.begins_after() + first
	return INF

## From what share of one way another is the same one: two that drive down one street.
const _THE_SAME_WAY := 0.9

## How deep two cars may lie in each other's ground and count as past each other: a car's picture is no box at its corners.
const GRAZES := 1.0
## How near one behind it counts as touching it.
const _BESIDE := 12.0

## How far along `piece` one of `half` is before it is in `car`: 0 where it is from the start, `INF` where it never is.
static func _reaches(piece: DrivenWay.Piece, half: Vector2, car: Car) -> float:
	var forward := piece.heading()
	if piece.length() == 0.0:
		return 0.0 if car.overlap(piece.place(0.0), forward, half) > GRAZES else INF
	var off := car.at() - piece.place(0.0)
	if absf(off.dot(forward.orthogonal())) >= half.y + car.reach_along(forward.orthogonal()) - GRAZES:
		return INF
	var along := off.dot(forward)
	return INF if along <= 0.0 else maxf(0.0, along - half.x - car.reach_along(forward))

# ------------------------------------------------------------------------------- the crowd ---

## Whether an event's car asks where its cars are.
func is_asked() -> bool:
	return not _long.is_empty()

## Whether a car of the crowd set down at `at`, or coming out of a turn there, facing `heading` and reaching `half`, would
## be `gap` px clear of the event's car in its lane, and out of the road it is about to drive: the lanes' own index knows only
## the crowd's.
func is_clear_of_it(at: Vector2, heading: Vector2, half: Vector2, gap: float) -> bool:
	return not _long.values().any(func(it: LongCar) -> bool:
			return it.car().overlap(at, heading, half + Vector2(gap, 0.0)) > 0.0 or it.drives_into(Car.new(at, heading, half)))

## Its cars are at `cars` and hold the boxes `held`.
func tell(cars: Array[Car], held: Dictionary) -> void:
	for who: int in _long.keys():
		if not _long[who].is_told_on():
			_long.erase(who)
	_cars = cars if is_asked() else ([] as Array[Car])
	_held = held.duplicate() if is_asked() else {}

## Whether the event's car is about to drive over the ground somebody walks who sets out from `from` along `heading`, as far as
## a road is wide. One that a red light holds, or she, comes over nobody's.
func comes_over(from: Vector2, heading: Vector2) -> bool:
	return _long.values().any(func(it: LongCar) -> bool:
			return not it.is_held() and it.drives_into(
					Car.new(from + heading * _OVER_A_ROAD, heading, Vector2(_OVER_A_ROAD, _AS_WIDE_AS_HE_IS))))

## Half of the widest road there is, and half of somebody on foot, in px.
const _OVER_A_ROAD := 64.0
const _AS_WIDE_AS_HE_IS := 8.0

## The boxes an event's car takes, which are the crowd's again unless it takes them once more before the next ask.
func boxes_taken() -> Array[Vector2i]:
	var boxes: Array[Vector2i] = _taken.keys()
	_taken.clear()
	return boxes

## The boxes it comes to behind others, each with the one way a car may drive into it, on the same terms.
func boxes_cleared() -> Dictionary[Vector2i, Vector2]:
	var boxes := _cleared.duplicate()
	_cleared.clear()
	return boxes
