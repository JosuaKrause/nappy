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
## (`joins()`). They stand behind each other as they do behind the crowd's (`_is_before()`), and the crowd makes way for each.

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
	## The car itself, the way it drives from where it is, and its ground.
	var _it: Car
	var _way: DrivenWay
	var _ground: VehicleFootprint
	## Whether a red light holds it at the junction before it, or she does.
	var _is_held := false
	## For how many of the crowd's ticks it is still told, and how many asks of the others' it has let pass.
	var _asked := _TELLS_FOR
	var _silent_for := 0

	func _init(it: Car, way: DrivenWay, ground: VehicleFootprint) -> void:
		_it = it
		_way = way
		_ground = ground

	func car() -> Car:
		return _it

	func hold(held: bool) -> void:
		_is_held = held

	func is_held() -> bool:
		return _is_held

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
				return RoadShare._reaches(piece, _ground.half_extents(piece.heading()), there) <= piece.length())

var _joined := 0
var _long: Dictionary[int, LongCar] = {}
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

## It asks where the crowd's cars are, and is itself where `it` says, with `way` before it and `ground` under it. `who` is its
## number, which one that is alone needs none of.
func asks(it: Car, way: DrivenWay, ground: VehicleFootprint, who: int = 0) -> void:
	for other: int in _long.keys():
		if other != who and not _long[other].is_still_there(_long.size()):
			_long.erase(other)
	var held := _long.has(who) and _long[who].is_held()
	_long[who] = LongCar.new(it, way, ground)
	_long[who].hold(held)

## A red light holds it at the junction before it, or she does, or nothing does any more.
func is_held(held: bool, who: int = 0) -> void:
	_long[who].hold(held)

## It takes the junction `box`, for this tick.
func takes(box: Vector2i) -> void:
	_taken[box] = true

## It comes to the junction `box` behind others, or will once they are through: for this tick only a car that drives into it along
## `heading`, as it will itself, has the right to.
func clears(box: Vector2i, heading: Vector2) -> void:
	_cleared[box] = heading

## Whether a car of the crowd is in the way in `box` of one that drives through it straight on, up the screen where
## `vertical`; of one that `turns` there any car in it is.
func is_in_the_way_in(box: Vector2i, vertical: bool, turns: bool) -> bool:
	var axes := int(_held.get(box, 0))
	return axes != 0 if turns else axes & (HELD_ACROSS if vertical else HELD_UP) != 0

## **How far along `way` a vehicle of `ground` gets before it is in one of the crowd's cars**, in px, looking `sees` px down
## it, as those cars stand now; `INF` where it is in none. One that is behind its middle where it stands is no matter: that
## one waits for it. `who` asks, and the event's other long cars that are before it (`_is_before()`) count as the crowd's do.
func room_along(way: DrivenWay, ground: VehicleFootprint, sees: float, who: int = 0) -> float:
	var pieces := way.pieces()
	if pieces.is_empty():
		return INF
	var from := pieces[0].place(0.0)
	var faces := pieces[0].heading()
	var cars := _cars.duplicate()
	for other: int in _long:
		if other != who and _is_before(other, who, faces):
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

## Whether the event's long car `other` has the road before `who`, who faces `faces`: whichever is in front of two that drive
## the same way, and the one that was there first of two that meet, so that never both wait.
func _is_before(other: int, who: int, faces: Vector2) -> bool:
	return other < who or _long[other].car().heading().dot(faces) > _THE_SAME_WAY

const _THE_SAME_WAY := 0.9

## How deep two cars may lie in each other's ground and count as past each other: a car's picture is no box at its corners.
const _GRAZES := 1.0
## How near one behind it counts as touching it.
const _BESIDE := 12.0

## How far along `piece` one of `half` is before it is in `car`: 0 where it is from the start, `INF` where it never is.
static func _reaches(piece: DrivenWay.Piece, half: Vector2, car: Car) -> float:
	var forward := piece.heading()
	if piece.length() == 0.0:
		return 0.0 if car.overlap(piece.place(0.0), forward, half) > _GRAZES else INF
	var off := car.at() - piece.place(0.0)
	if absf(off.dot(forward.orthogonal())) >= half.y + car.reach_along(forward.orthogonal()) - _GRAZES:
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
