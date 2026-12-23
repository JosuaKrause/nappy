class_name TurnHereWatcher
extends HintWatcher
## **Turn here**: on day 1 she has walked straight on over the crossing street where the route turns, and on its far
## corner both sidewalks of her own street are blocked right ahead of her (inbox #2688 in azure-sparrow). The bubble
## shows the barrier on the sidewalk before her with the slim blue arrow down the street the route takes, so that the
## turn has a reason she can see (inbox #2662: "there is no reason I would turn in the first place").
##
## **Where it belongs is the route's one answer** (`TutorialRoute.bend()`), null on every other day. **It is true or it
## is not said**: a body that leaves her no room must stand on each of the two sidewalks, each at least half in the
## picture on the tick the thought goes up. Not while she already heads the way the route takes; once a walk. **It
## belongs to the way out alone**: once she has been past the turn or in the park (`TutorialRoute.Bend.is_past()`) it is
## not said again this walk, since on her way home the same corner is one she leaves the other way. Turned, the
## bubble is obsolete (`is_obsolete()`) and goes after its second; walked on toward the barrier or back over the
## crossing street, where the way on is no longer beside her, it loses its arrow (`is_over()`) and goes the same way.
##
## *Proposed, not asked for*, open to the player's overturn: the sentence, and the barrier rather than the park's tree
## as the picture, since the wrong way shows the tree and the two must stay two things.

## How much of her heading must lie along the way on for her to have turned: the cosine of the angle between them.
const ALONG_COSINE := 0.7

var _map: CityMap
var _events: EventManager
var _bend: TutorialRoute.Bend = null
var _armed := true
## Whether she has been past the turn on this walk, after which the thought is done with.
var _gone_past := false
var _subject := ThoughtPicture.new()

func _init(map: CityMap, events: EventManager) -> void:
	_map = map
	_events = events

## Overrides HintWatcher.kind.
func kind() -> HintKind.Kind:
	return HintKind.Kind.TURN_HERE

## Overrides HintWatcher.begin_walk.
func begin_walk(route: TutorialRoute) -> void:
	_bend = route.bend() if route != null else null
	_armed = true
	_gone_past = false
	_subject = ThoughtPicture.new()

## The barrier on the sidewalk ahead of her, as of the tick the thought applied.
##
## Overrides HintWatcher.subject.
func subject() -> ThoughtPicture:
	return _subject

## The way the route takes from the junction.
##
## Overrides HintWatcher.way.
func way() -> ThoughtWay:
	return ThoughtWay.walk(_bend.way_on()) if _bend != null else ThoughtWay.none()

## Overrides HintWatcher.asks.
func asks(frame: HintFrame) -> bool:
	if _bend != null and _bend.is_past(_map.world_to_tile(frame.position())):
		_gone_past = true
	return _armed and _applies(frame)

## Overrides HintWatcher.shown.
func shown() -> void:
	_armed = false

## Overrides HintWatcher.show_given_back.
func show_given_back() -> void:
	_armed = true

## Whether the way on is no longer one she can walk from where she stands.
##
## Overrides HintWatcher.is_over.
func is_over(frame: HintFrame) -> bool:
	return _bend == null or not _bend.has_the_way_on_from(_map.world_to_tile(frame.position()))

## Overrides HintWatcher.is_obsolete.
func is_obsolete(frame: HintFrame) -> bool:
	return _heads_the_way_on(frame)

## Overrides HintWatcher.comes_back.
func comes_back(frame: HintFrame) -> bool:
	return _applies(frame)

func _applies(frame: HintFrame) -> bool:
	if _bend == null or _gone_past or _heads_the_way_on(frame):
		return false
	var corner := _bend.corner_at(_map.world_to_tile(frame.position()))
	if corner < 0:
		return false
	var ahead: EventInstance = null
	var sidewalks := _bend.sidewalks_ahead()
	for index in sidewalks.size():
		var barrier := _barrier_on(sidewalks[index])
		if barrier == null:
			return false
		if index == corner:
			ahead = barrier
	_subject = EventPictures.overlaid(ahead.silhouette())
	return true

func _heads_the_way_on(frame: HintFrame) -> bool:
	return _bend != null and frame.heading().normalized().dot(Vector2(_bend.way_on())) >= ALONG_COSINE

## The body she sees on `sidewalk` that leaves her no room to pass, null for none.
func _barrier_on(sidewalk: Rect2i) -> EventInstance:
	var stretch := _map.tile_rect_to_world(sidewalk)
	var street := FarSidewalk.new(_map, stretch.get_center(), Vector2(_bend.came_by()))
	for body in _events.bodies_centred_on(stretch):
		if _events.sees_half_of(body) \
				and street.room_beside(body.body_position(), body.solid_reach()) < FarSidewalk.ROOM:
			return body
	return null
