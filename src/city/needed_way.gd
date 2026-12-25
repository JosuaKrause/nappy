class_name NeededWay
extends RefCounted
## **The streets she needs to get from one place of today's city to another**, as world rects: the shortest way along streets
## that can be walked from end to end today, with the day's own routes preferred where they are hardly longer, since the tint
## on their curbs is what she follows. The first and the last street only between the place and the junction the way goes
## through, every other one whole, so both its sidewalks. What the large garbage heaps keep off once a task sends her
## somewhere (`City.keep_the_way_wide()`).
##
## **It asks the lattice and not the tiles**: a search over some hundred junctions, which may run while she plays, where a
## flood of the city may not.

## How long a street the day's routes run on counts, beside any other.
const _ON_A_ROUTE := 0.9

const _NOWHERE := Vector2i(-1, -1)

## Whoever walks, as far as the city and what is shut today go.
var _anybody := Mover.of(Mover.GROUND | Mover.POSTS | Mover.CLOSED | Mover.SOFT_SEALS)
var _map: CityMap
var _routes: RouteSource

## The ways over `map`, whose day's routes are `routes`, or null.
func _init(map: CityMap, routes: RouteSource) -> void:
	_map = map
	_routes = routes

## The ground of the way from `from` to `to`, each street a rect; none where no way leads there.
func ground(from: Vector2, to: Vector2) -> Array[Rect2]:
	var found: Array[Rect2] = []
	var first := _nearest_street(from)
	var last := _nearest_street(to)
	if first == null or last == null:
		return found
	if first == last:
		found.append(_between(first, from, to))
		return found
	var far: Dictionary[Vector2i, float] = {}
	var came: Dictionary[Vector2i, StreetNetwork.Segment] = {}
	for end: Vector2i in [first.a, first.b]:
		far[end] = _walk(from, _middle_of(end))
	var done: Dictionary[Vector2i, bool] = {}
	var best := INF
	var goal := Vector2i.ZERO
	while true:
		var at := _nearest_open(far, done)
		if at == _NOWHERE or far[at] >= best:
			break
		done[at] = true
		if at == last.a or at == last.b:
			var whole := far[at] + _walk(to, _middle_of(at))
			if whole < best:
				best = whole
				goal = at
		for street in _map.street_network().at_junction(at):
			var next := street.other_end(at)
			if done.has(next) or not _can_be_walked(street):
				continue
			var through := far[at] + _length_of(street) * (_ON_A_ROUTE if _routes != null and _routes.walks_the_street(street) else 1.0)
			if through < float(far.get(next, INF)):
				far[next] = through
				came[next] = street
	if best == INF:
		return found
	found.append(_between(last, _middle_of(goal), to))
	while came.has(goal):
		found.append(_map.tile_rect_to_world(came[goal].tile_rect()))
		goal = came[goal].other_end(goal)
	found.append(_between(first, from, _middle_of(goal)))
	return found

static func _nearest_open(far: Dictionary[Vector2i, float], done: Dictionary[Vector2i, bool]) -> Vector2i:
	var found := _NOWHERE
	for junction in far:
		if not done.has(junction) and (found == _NOWHERE or far[junction] < far[found]):
			found = junction
	return found

## The street of this city nearest `at`: a mark lies in an alley, a swing in a park, her door in its notch.
func _nearest_street(at: Vector2) -> StreetNetwork.Segment:
	var found: StreetNetwork.Segment = null
	var least := INF
	for street in _map.street_segments():
		var tiles := _map.tile_rect_to_world(street.tile_rect())
		var apart := _walk(at, at.clamp(tiles.position, tiles.end))
		if apart < least:
			least = apart
			found = street
	return found

## The part of `street` between two places along it, from curb wall to curb wall, and a tile more at each end.
func _between(street: StreetNetwork.Segment, one: Vector2, other: Vector2) -> Rect2:
	var whole := _map.tile_rect_to_world(street.tile_rect())
	var along := Rect2(one, Vector2.ZERO).expand(other).grow(Tuning.TILE_SIZE)
	if street.horizontal:
		return whole.intersection(Rect2(along.position.x, whole.position.y, along.size.x, whole.size.y))
	return whole.intersection(Rect2(whole.position.x, along.position.y, whole.size.x, along.size.y))

func _middle_of(junction: Vector2i) -> Vector2:
	return _map.tile_rect_to_world(_map.lattice().box_rect(junction)).get_center()

func _length_of(street: StreetNetwork.Segment) -> float:
	return _walk(_middle_of(street.a), _middle_of(street.b))

func _walk(from: Vector2, to: Vector2) -> float:
	return _map.ground_rule().travel().length(to - from)

## Whether nothing that is shut today lies right across `street`, a body's narrowing it left out.
func _can_be_walked(street: StreetNetwork.Segment) -> bool:
	if not _map.has_street(street.key()):
		return false
	var tiles := street.tile_rect()
	for along in (tiles.size.x if street.horizontal else tiles.size.y):
		var open := false
		for across in (tiles.size.y if street.horizontal else tiles.size.x):
			var tile := tiles.position + (Vector2i(along, across) if street.horizontal else Vector2i(across, along))
			if _map.passable(tile, _anybody):
				open = true
				break
		if not open:
			return false
	return true
