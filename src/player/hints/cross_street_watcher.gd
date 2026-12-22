class_name CrossStreetWatcher
extends HintWatcher
## **Cross the street**: a solid body stands on her own sidewalk straight ahead, in view, within ten
## tiles, and leaves her no room to pass (the widest gap between it and an edge of the sidewalk is less
## than her own width), the far sidewalk is open and a zebra crossing lies within reach of her
## (`NearestCrossing`, the gate the zebra bubble has); the bubble shows the crosswalk (curly-moose #819,
## "a hint to cross the street"). **Not for a body beside her sidewalk**, in an alley or at the curb with
## room left (a body she can pass asks no move, and no thought says that a thing is harmless, `SeenCase`): her sidewalk is looked along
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
## **Not while she already crosses** (inbox #2042 and #2043 in dappled-hawk): between her own street's sidewalks (its
## stripes or road, whatever her heading), on the junction's corner square or a side street's stripes in her sidewalk's
## band only headed across, or stepping toward the carriageway the arrow's way, the bubble does not ask, and one that is
## up is obsolete (`is_obsolete()`): it goes after its second, the arrow staying while it is true. Walking straight on
## along her own street through the junction is not crossing, so the thought stands the whole way (the orchestrator's
## narrowing of striped-llama's pick, open to the player's overturn): her place is `HerPlace`'s, against her own street.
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

## How closely her heading runs along the street, or across it where it is the test of stepping toward the
## carriageway: the cosine of the angle between the two.
const ALONG_COSINE := 0.7

var _map: CityMap
var _events: EventManager
var _crossings: NearestCrossing
var _armed := true
## Whether this watcher's own cloud stands (`shown()`, `cloud_down()`): it is about the street it went up on, so no other
## street is read as hers while it does, whichever way she turns to obey it.
var _stands := false
var _direction := Vector2i.ZERO
var _shown_direction := Vector2i.ZERO
## Where she stands relative to her own street, the street last looked along; null before one was.
var _place: HerPlace = null
## What answers her way, null for her own sidewalk straight on.
var _things: SeenThings = null

## A watcher over `map`, handed the events, the nearest crosswalk and `things`, which answers her way
## (`SeenThings.her_way()`); null for her own sidewalk straight on.
func _init(map: CityMap, events: EventManager, crossings: NearestCrossing, things: SeenThings = null) -> void:
	_map = map
	_events = events
	_crossings = crossings
	_things = things

## Overrides HintWatcher.kind.
func kind() -> HintKind.Kind:
	return HintKind.Kind.CROSS_STREET

## Overrides HintWatcher.begin_walk.
func begin_walk(_route: TutorialRoute) -> void:
	_armed = true
	_stands = false
	_direction = Vector2i.ZERO
	_shown_direction = Vector2i.ZERO
	_place = null

## The way across the street as of the last tick this watcher was asked, one she walks on; none where no
## sidewalk has been read.
##
## Overrides HintWatcher.way.
func way() -> ThoughtWay:
	return ThoughtWay.walk(_direction)

## The way across the street, which lays the crosswalk's stripes the way its street runs.
##
## Overrides HintWatcher.across_the_street.
func across_the_street() -> Vector2i:
	return _direction

## Whether the way across is no longer the one the bubble went up with (`way()`, as it went up).
##
## Overrides HintWatcher.is_over.
func is_over(_frame: HintFrame) -> bool:
	return _direction != _shown_direction

## Whether she already crosses her own street (`_crosses()`): between its sidewalks, across it, headed across from the
## junction's tiles in her sidewalk's band, or stepping toward the carriageway the arrow's way.
##
## Overrides HintWatcher.is_obsolete.
func is_obsolete(frame: HintFrame) -> bool:
	return _crosses(frame)

## Whether her sidewalk is still shut ahead of her as she faces now, as it had to be for the thought to go up.
##
## Overrides HintWatcher.comes_back.
func comes_back(frame: HintFrame) -> bool:
	return not is_obsolete(frame) and _shut_ahead_and_open_across(frame)

## Overrides HintWatcher.asks.
func asks(frame: HintFrame) -> bool:
	var across := -_map.pavement_inward(_map.world_to_tile(frame.position()))
	if across != Vector2i.ZERO:
		_direction = across
	_look_along(frame)
	var applies := not _crosses(frame) and _shut_ahead_and_open_across(frame) \
			and _crossings.is_near(_map.world_to_tile(frame.position()))
	if not applies:
		_armed = true
	return applies and _armed

## Overrides HintWatcher.shown.
func shown() -> void:
	_armed = false
	_stands = true
	_shown_direction = _direction

## Overrides HintWatcher.cloud_down.
func cloud_down() -> void:
	_stands = false

## Whether she already crosses her own street, read from her own street's `HerPlace` and nothing else: between its two
## sidewalks (its carriageway or its stripes, whatever her heading: she gets there only by leaving her sidewalk toward
## the far one), on its far sidewalk where the junction's corner square lies, or on a tile of her own sidewalk's band
## that has no one way off the carriageway (the corner square, a side street's stripes laid across the band) only headed
## across; walking straight on over those she is still on her sidewalk. On a sidewalk tile with one way off the
## carriageway she crosses stepping toward it. Walking on along the far sidewalk is not crossing: the arrow pointing back
## ends the bubble there (`is_over()`).
func _crosses(frame: HintFrame) -> bool:
	var inward := _map.pavement_inward(_map.world_to_tile(frame.position()))
	if inward != Vector2i.ZERO:
		return frame.heading().normalized().dot(Vector2(-inward)) >= ALONG_COSINE
	if _place == null:
		return false
	var street := _place.street()
	if street.is_between_the_sidewalks(frame.position()) or _place.at(frame) != HerPlace.Kind.ON_HER_SIDE:
		return true
	return street.is_headed_across(frame.heading())

## Whether her sidewalk is shut ahead and the far one open: asked along her way (`SeenThings.her_way()`) from where its
## sidewalk begins. **On a junction's corner square that is the sidewalk past the box she faces**, so a body that shuts it is
## spoken of while the crosswalk is still beside her and not once she is past it (inbox #2578), and the street
## ahead is then the one she stands beside (`_place`).
func _shut_ahead_and_open_across(frame: HintFrame) -> bool:
	var tile := _map.world_to_tile(frame.position())
	if _map.tile_at(tile) != GameEnums.TileType.SIDEWALK:
		return false
	var way := _her_way(frame)
	var from := way.first_sidewalk(_map)
	if from == Vector2.INF or absf(frame.heading().dot(way.direction_at(from))) < ALONG_COSINE \
			or _map.street_runs_along(_map.world_to_tile(from)) != way.street_runs():
		return false
	var street := FarSidewalk.new(_map, from, way.direction_at(from))
	if not street.is_on_a_sidewalk():
		return false
	var length := way.length() - from.distance_to(way.start())
	if not _is_shut_by_a_body(street, length, frame) or not street.is_a_way_across(_events, _crossings, 0.0, length):
		return false
	if not _stands and _map.pavement_inward(tile) == Vector2i.ZERO:
		_direction = street.way_across()
	return true

func _her_way(frame: HintFrame) -> HerWay:
	return _things.her_way(frame) if _things != null \
			else HerWay.straight_on(_map, frame.position(), frame.heading())

## **Reads the street she walks, or on a junction's corner square the one she faces, as hers** (`_place`), while no thought
## of this kind stands: one that stands is about the street it went up on.
func _look_along(frame: HintFrame) -> void:
	var tile := _map.world_to_tile(frame.position())
	if _stands or _map.tile_at(tile) != GameEnums.TileType.SIDEWALK:
		return
	var way := HerWay.straight_on(_map, frame.position(), frame.heading())
	var from := way.first_sidewalk(_map)
	if from == Vector2.INF or absf(frame.heading().dot(way.direction_at(from))) < ALONG_COSINE \
			or _map.street_runs_along(_map.world_to_tile(from)) != way.street_runs():
		return
	var street := FarSidewalk.new(_map, from, way.direction_at(from))
	if street.is_on_a_sidewalk():
		_place = HerPlace.new(street, _map)

## Whether a solid body she sees (`EventManager.sees_half_of()`) stands on her sidewalk's stretch ahead of her
## (`SeenThings.is_ahead()`: one she stands alongside shuts nothing she faces; `SeenThings.is_left_behind()`: nor does one she
## is walking away from) and leaves her no room: not a checkpoint's
## hut, post or boom, which are answered at the door and not by crossing.
func _is_shut_by_a_body(street: FarSidewalk, length: float, frame: HintFrame) -> bool:
	var along := HerWay.axis_of(frame.heading())
	for body in _events.bodies_centred_on(street.her_stretch(length)):
		if body.inspects_her() or body.is_a_boom() or not _events.sees_half_of(body) \
				or not SeenThings.is_ahead(body.body_position(), frame) \
				or (_things != null and _things.is_left_behind(body, along, frame)):
			continue
		if street.room_beside(body.body_position(), body.solid_reach()) < FarSidewalk.ROOM:
			return true
	return false
