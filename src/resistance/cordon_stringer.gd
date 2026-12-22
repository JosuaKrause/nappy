class_name CordonStringer
extends RefCounted
## What is seen of one of the two officers putting up day 12's barrier (`ParkCordon`): when a pole leaves his
## hand so that it stands as he comes by, and the loose tape he pulls along behind him.
##
## **Pictures only.** The cordon says where he is on his round and closes the stretches; nothing it decides asks
## anything here. So whether he has let a pole go, or whether somebody walks through the tape to his hand, changes
## no moment of the close.

## How far before a pole's place he lets it go, in px of his walk, and the longest and the shortest it falls.
const _LETS_GO_BEFORE := 14.0
const _FALLS_AT_MOST := 0.3
## How long a pole falls that he could not let go on the way, since somebody stood in the way of its stretch.
const _FALLS_LATE := 0.15
## How far from the barrier's line he may be to have a pole for it or its tape in his hand: his walk beside it,
## and round the outside of a corner.
const _BESIDE := ParkCordon.OFFICER_OUTSIDE * 1.5

## The cordon's poles by where they stand, the one list both officers and the cordon share.
class Poles extends RefCounted:
	var _world: WorldContext
	var _atlas: AtlasLibrary
	var _standing: Array[CordonPole] = []

	func _init(world: WorldContext, atlas: AtlasLibrary) -> void:
		_world = world
		_atlas = atlas

	## The pole at `place`, standing or on its way there, or null.
	func at(place: Vector2) -> CordonPole:
		for pole in _standing:
			if pole.position.distance_to(place) < 1.0:
				return pole
		return null

	## Puts one at `place`.
	func put(place: Vector2) -> CordonPole:
		var pole := CordonPole.new()
		pole.use_atlas(_atlas)
		pole.position = place
		_standing.append(pole)
		_world.add_entity(pole)
		return pole

	func clear() -> void:
		for pole in _standing:
			if is_instance_valid(pole):
				pole.queue_free()
		_standing.clear()

## One stretch as he goes along it: from which place to which, and whether tape goes up on it and somebody is in
## the way of that now.
class Reach extends RefCounted:
	var _from: Vector2
	var _to: Vector2
	var _is_taped: bool
	var _is_crossed: bool

	func _init(from: Vector2, to: Vector2, gets_tape: bool, somebody_is_in_the_way: bool) -> void:
		_from = from
		_to = to
		_is_taped = gets_tape
		_is_crossed = somebody_is_in_the_way

	func from() -> Vector2:
		return _from

	func to() -> Vector2:
		return _to

	func gets_tape() -> bool:
		return _is_taped

	## Whether it goes across the screen rather than up it.
	func goes_across() -> bool:
		return absf(_to.x - _from.x) >= absf(_to.y - _from.y)

	func is_crossed() -> bool:
		return _is_crossed

	## How far `point` is from it.
	func away(point: Vector2) -> float:
		return Geometry2D.get_closest_point_to_segment(point, _from, _to).distance_to(point)

var _officer: CordonOfficer
var _poles: Poles
## The tape to his hand, and the tape between the last two poles until its stretch is closed.
var _loose: CordonRibbon
var _pulled: CordonRibbon

## One for `officer`, whose figure is in `world`, among the cordon's `poles`.
func _init(officer: CordonOfficer, poles: Poles, world: WorldContext, atlas: AtlasLibrary) -> void:
	_officer = officer
	_poles = poles
	_loose = CordonRibbon.new()
	_pulled = CordonRibbon.new()
	for ribbon: CordonRibbon in [_loose, _pulled]:
		ribbon.use_atlas(atlas)
		world.add_entity(ribbon)

## He comes toward `place`, `left` px of his walk away at `pace`: lets its pole go in time for it to stand when he
## is there. `another` says whether there is one more after it.
func come_toward(place: Vector2, left: float, pace: float, another: bool) -> void:
	if left > _LETS_GO_BEFORE or pace <= 0.0 or left / pace > _FALLS_AT_MOST:
		return
	if _poles.at(place) == null and _officer.has_a_pole_ready():
		_let_go(place, left / pace, another)

## The pole at `place` stands from now: the one he let go on the way, one that falls from his hand where he is
## beside it with one, and otherwise simply there.
func plant(place: Vector2, another: bool) -> void:
	if _poles.at(place) != null:
		return
	if _officer.has_a_pole_ready() and _officer.position.distance_to(place) <= _BESIDE:
		_let_go(place, _FALLS_LATE, another)
	else:
		_poles.put(place)

func _let_go(place: Vector2, seconds: float, another: bool) -> void:
	_poles.put(place).fall_from(_officer.hand(), seconds)
	_officer.let_go(another)

## The tape he pulls along `now`, the stretch he is on, and `next`, the one after it or null. Both null where he
## has none in hand.
func pull(now: Reach, next: Reach) -> void:
	var start := _poles.at(now.from()) if now else null
	var end := _poles.at(now.to()) if now else null
	if end and now.gets_tape() and start:
		_pulled.run_to_pole(start, end, now.is_crossed())
	else:
		_pulled.take_in()
	var on := next if end else now
	var pole := end if end else start
	if on and pole and on.gets_tape() and on.away(_officer.position) <= _BESIDE:
		if end and _loose.runs_from(start):
			_pulled.be_like(_loose)
		_loose.run_to_hand(pole, _officer, on.goes_across(), on.is_crossed())
	else:
		_loose.take_in()

## The tape lies on the ground from the pole at `from` across to the one at `to`, handed over, until it is pulled taut.
func lay_across(from: Vector2, to: Vector2) -> void:
	_loose.take_in()
	_pulled.lie_across(_poles.at(from), _poles.at(to))

## Takes what is loose out of the world.
func clear() -> void:
	for ribbon: CordonRibbon in [_loose, _pulled]:
		if is_instance_valid(ribbon):
			ribbon.queue_free()
