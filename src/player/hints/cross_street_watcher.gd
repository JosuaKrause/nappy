class_name CrossStreetWatcher
extends HintWatcher
## **Cross the street**: a solid body stands on her own sidewalk straight ahead, in view, within ten
## tiles, and leaves her no room to pass (the widest gap between it and an edge of the sidewalk is less
## than her own width), the far sidewalk is open and a zebra crossing lies within reach of her
## (`NearestCrossing`, the gate the zebra bubble has); the bubble shows the crosswalk (curly-moose #819,
## "a hint to cross the street"). **Not for a body beside her sidewalk**, in an alley or at the curb with
## room left (inbox #2045 in teal-gecko: the thoughts about a thing in sight say which are to avoid and
## which are harmless, and a body she can pass is neither this thought's): her sidewalk is looked along
## straight on through a junction box (`HerWay.straight_on()`), and a body counts where its centre stands
## on it.
##
## **It carries a slim blue arrow drawn on the crosswalk, from her sidewalk to the far one** (inbox #1830
## in jolly-llama: "an arrow on top of the street spelling out the move exactly", the player's first
## option; the other is a symbol for switching sides). The direction is read from the world: the
## step from her sidewalk toward the carriageway (opposite `CityMap.pavement_inward()`), one of the
## four screen directions on each of the four sidewalks a street can give her, never her heading.
## It is read every tick on a sidewalk, and the arrow comes off (`is_over()`) when it is no longer
## the one it went up with: on the far sidewalk it points back, and on another street's sidewalk it
## points another way. **An arrow she is following is true**: a junction's corner square (where every
## crosswalk begins, a tile of both corridors, which has no one way off the carriageway), the stripes
## and the road read no direction, and the last one read is kept.
##
## **Not while she already crosses** (inbox #2042 and #2043 in dappled-hawk): on the corner square,
## the stripes or the road, or stepping toward the carriageway the arrow's way, the bubble does not ask,
## and one that is up is obsolete (`is_obsolete()`): it goes after its second, the arrow staying while it
## is true.
##
## *Proposed, not asked for*, open to the player's overturn: **the crossing gate**, which shows the
## crosswalk only where one is near enough to be the answer. Its cost: a sidewalk closed with no
## crossing within ten tiles shows no hint at all, though crossing the street is still the lesson
## there.
##
## **A body that is a checkpoint's hut or post she may walk through (`EventInstance.inspects_her()`) or its
## boom (`EventInstance.is_a_boom()`), closes her own sidewalk for nothing**: the hut has a bubble of its
## own. A roadblock closes it, and with the far sidewalk open crossing is the true move. The far sidewalk
## is open only with no body centred on its stretch that leaves her no room, a hut, post or boom always
## included; whether the far stretch can be walked is the map's (`FarSidewalk.is_a_way_across()`). Armed again once the moment is over.
##
## **It settles before it speaks** (inbox #2040 in dappled-hawk: keep the words beside the bubbles, do not flood):
## it asks only once its moment has held `settle_seconds` (the longest a thing takes to be sighted,
## `SeenThings.FALLBACK_SECONDS`, as the game builds it), so a thing that comes into her view in that time speaks
## first, with a thought of its own above this one that may ask the same move, and this one is not put up for a
## moment and replaced by it. A moment that ends before it has settled asks nothing and starts again.

## How closely her heading runs along the street, or across it where it is the test of stepping toward the
## carriageway: the cosine of the angle between the two.
const ALONG_COSINE := 0.7

var _map: CityMap
var _events: EventManager
var _crossings: NearestCrossing
var _settle_seconds := 0.0
var _held_for := 0.0
var _armed := true
var _direction := Vector2i.ZERO
var _shown_direction := Vector2i.ZERO

## A watcher that asks once its moment has held `settle_seconds` (none by default).
func _init(map: CityMap, events: EventManager, crossings: NearestCrossing, settle_seconds := 0.0) -> void:
	_map = map
	_events = events
	_crossings = crossings
	_settle_seconds = settle_seconds

## Overrides HintWatcher.kind.
func kind() -> HintKind.Kind:
	return HintKind.Kind.CROSS_STREET

## Overrides HintWatcher.begin_walk.
func begin_walk(_route: TutorialRoute) -> void:
	_armed = true
	_held_for = 0.0
	_direction = Vector2i.ZERO
	_shown_direction = Vector2i.ZERO

## The way across the street as of the last tick this watcher was asked; zero for none.
##
## Overrides HintWatcher.direction.
func direction() -> Vector2i:
	return _direction

## Whether the way across is no longer the one the bubble went up with.
##
## Overrides HintWatcher.is_over.
func is_over(_frame: HintFrame) -> bool:
	return _direction != _shown_direction

## Whether she is off her sidewalk's own ground (the corner square, the stripes, the road) or steps
## toward the carriageway the arrow's way: she already crosses.
##
## Overrides HintWatcher.is_obsolete.
func is_obsolete(frame: HintFrame) -> bool:
	return _crosses(frame)

## Overrides HintWatcher.asks.
func asks(frame: HintFrame) -> bool:
	var across := -_map.pavement_inward(_map.world_to_tile(frame.position()))
	if across != Vector2i.ZERO:
		_direction = across
	var applies := not _crosses(frame) and _shut_ahead_and_open_across(frame) \
			and _crossings.is_near(_map.world_to_tile(frame.position()))
	if not applies:
		_armed = true
		_held_for = 0.0
		return false
	_held_for += frame.delta()
	return _armed and _held_for >= _settle_seconds

## Overrides HintWatcher.shown.
func shown() -> void:
	_armed = false
	_shown_direction = _direction

func _crosses(frame: HintFrame) -> bool:
	var inward := _map.pavement_inward(_map.world_to_tile(frame.position()))
	if inward == Vector2i.ZERO:
		return true
	return frame.heading().normalized().dot(Vector2(-inward)) >= ALONG_COSINE

func _shut_ahead_and_open_across(frame: HintFrame) -> bool:
	var inward := _map.pavement_inward(_map.world_to_tile(frame.position()))
	if inward == Vector2i.ZERO:
		return false
	var along := Vector2(absi(inward.y), absi(inward.x))
	if absf(frame.heading().dot(along)) < ALONG_COSINE:
		return false
	var way := HerWay.straight_on(_map, frame.position(), frame.heading())
	var street := FarSidewalk.new(_map, way.start(), way.direction_at(way.start()))
	return street.is_on_a_sidewalk() and _is_shut_by_a_body(street, way.length()) \
			and street.is_a_way_across(_events, _crossings, 0.0, way.length())

## Whether a solid body in view stands on her sidewalk's stretch and leaves her no room: not a checkpoint's
## hut, post or boom, which are answered at the door and not by crossing.
func _is_shut_by_a_body(street: FarSidewalk, length: float) -> bool:
	for body in _events.bodies_centred_on(street.her_stretch(length)):
		if body.inspects_her() or body.is_a_boom() or not _events.sees(body.global_position):
			continue
		if street.room_beside(body.body_position(), body.solid_reach()) < SeenThings.ROOM:
			return true
	return false
