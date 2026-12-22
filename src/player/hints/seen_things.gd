class_name SeenThings
extends RefCounted
## **What she can see ahead and what each thing is to her way**: looks every `LOOK_EVERY_SECONDS` at
## the day's events in her view (`EventManager.rows_in_sight()`), keeps the ones that have come into
## view ahead of her, sorts each into its case (`SeenCase`) against her way (`HerWay`) and the street
## across it (`FarSidewalk`), and answers the nearest thing ahead in some cases that no thought has
## spoken for yet. **The one place a thing's case is decided**; the three watchers that name a thing
## (`SeenThingWatcher`) only ask it.
##
## **First sight** (the plan's section 3.1, inbox #2045 in teal-gecko: the thought and the routing
## decision come "when seeing an obstacle", never at the amber caret): the whole of a thing's drawn box
## in view (`EventManager.sees_the_whole_of()`, the test a warning is already held to), or any of it for
## `FALLBACK_SECONDS` where it is never wholly in view, ahead of her within `AHEAD_COSINE` of her facing.
## **Nothing is offered before her first step of the walk**, her own (she steers herself; a passer-by's push
## is no step), and a thing already in view then is first seen at that step: until she has walked, the walking line is the one thing she needs to read.
##
## **Only a thing on her own sidewalk ahead, on the street she walks, is named at all** (inbox #2578: the thought comes
## when she can see the thing and it is in the direction she wants to take). Her way is her sidewalk straight on as
## she faces, as far as the tutorial route runs (`her_way()`); a thing across the street, on a street she has not turned
## into or past where the route turns off asks nothing of her and brings no thought, on every day.
##
## **What reaches her way** (3.3): the rate of the thing's field at the top of its beat
## (`EventInstance.loudest_at()`), read at the middle of the lane of her sidewalk furthest from the thing,
## above the walking decay (`Tuning.EXCITEMENT_DECAY_WALKING`). Under the decay, walking past nets
## recovery, which is the catalogue's own reason a food cart is no wall.
##
## **A row says which cases may name it** (`EventInstance.thought()`, a `ThoughtSpec`): *keep away* is
## open to every row declared to avoid, *cross* only to a row that declares that answer,
## *fine, with room* and *fine, quiet* only to a row declared harmless that way, and a row that declares none is named by no
## case. A row that ends the day, chases her, drives, inspects her or is a boom declares none, since each has a warning or
## a thought of its own, and nothing here asks what it is.
##
## *Proposed, not asked for*, open to the player's overturn: every case and rule above are the planners'
## picks (the plan's section 12), and so is that a row declares its thought instead of a rule deriving it from solid
## bodies and figures (inbox #2066 in velvet-kestrel).

## How often it looks, in seconds.
const LOOK_EVERY_SECONDS := 0.1
## How closely a thing lies along her facing to be ahead: the cosine of the angle between the two.
const AHEAD_COSINE := 0.3
## How long a row partly in view and never wholly so counts as seen, in seconds.
const FALLBACK_SECONDS := 0.5
## Her own width: the room a sidewalk must leave beside a solid body.
const ROOM := FarSidewalk.ROOM
## Where a tile is in no junction box (`WorldMap.junction_box_at()`).
const NO_BOX := Vector2i(-1, -1)

var _events: EventManager
var _map: CityMap
var _crossings: NearestCrossing
var _route: TutorialRoute = null
var _walked := false
var _last_frame: HintFrame = null
var _since_look := LOOK_EVERY_SECONDS
var _partly := {}
var _seen := {}
var _spent := {}
var _found: Array[SeenThing] = []

func _init(events: EventManager, map: CityMap, crossings: NearestCrossing) -> void:
	_events = events
	_map = map
	_crossings = crossings

## Starts a walk afresh with its tutorial route (null for none): nothing seen, nothing spent. The watchers
## each call it at a walk's start; a second call before any look changes nothing.
func begin_walk(route: TutorialRoute) -> void:
	if _last_frame == null and _route == route:
		return
	_route = route
	_walked = false
	_last_frame = null
	_since_look = LOOK_EVERY_SECONDS
	_partly = {}
	_seen = {}
	_spent = {}
	_found.clear()

## Looks at what is in her view, if `LOOK_EVERY_SECONDS` have passed. The watchers each hand it the same
## frame in a tick, and the look is made once.
func look(frame: HintFrame) -> void:
	if frame == _last_frame:
		return
	_last_frame = frame
	if frame.is_walking():
		_walked = true
	_since_look += frame.delta()
	if _since_look < LOOK_EVERY_SECONDS:
		return
	var seconds := _since_look
	_since_look = 0.0
	_found.clear()
	if _walked:
		_look_at_what_is_in_view(frame, seconds)

## The nearest thing, by its distance from her when it was sorted, that is in one of `cases` and has not
## been spent; null for none.
func nearest(cases: Array[SeenCase.Kind]) -> SeenThing:
	var best: SeenThing = null
	for thing in _found:
		if _spent.has(thing.id()) or not cases.has(thing.case()):
			continue
		if best == null or thing.distance() < best.distance():
			best = thing
	return best

## Marks `thing` as spoken for: it is offered no more this walk.
func spend(thing: SeenThing) -> void:
	_spent[thing.id()] = true

## Gives `thing` back, as its thought was taken down before she could see it.
func give_back(thing: SeenThing) -> void:
	_spent.erase(thing.id())

## **Whether crossing is still the answer to `thing`, a thing sorted *cross***, as the arrow of its thought needs to know
## whether it is still true: the three facts that made it *cross*, asked again of the street it was sorted on, abreast of
## where the thing stands now (a dog walker walks, and the street's `FarSidewalk` is anchored where he was sorted):
## the thing has not gone over to the far sidewalk, nor left her side of the street it stood on;
## its noise still reaches her sidewalk (`_case_of()`'s test, at the lane abreast of it); and crossing still answers
## (`_crossing_answers()`). Her own heading and facing are never asked, so an arrow does not leave as she begins to
## obey it. This re-asks the test of *cross* here and nowhere else, the one place a thing's case is decided.
func is_still_to_cross_for(thing: SeenThing) -> bool:
	if not thing.is_standing():
		return false
	var event := thing.event()
	var street := thing.place().street()
	var at := event.body_position()
	if street.stands_across(at) or not street.is_on_her_side(at):
		return false
	if event.loudest_at(street.farthest_lane_abreast_of(at)) <= Tuning.EXCITEMENT_DECAY_WALKING:
		return false
	return _crossing_answers(event, street)

func _look_at_what_is_in_view(frame: HintFrame, seconds: float) -> void:
	var way := her_way(frame)
	var present := {}
	for event in _events.rows_in_sight():
		if not event.has_a_thought():
			continue
		var id := event.get_instance_id()
		present[id] = true
		if not _is_ahead(event, frame):
			_partly.erase(id)
			continue
		if not _seen.has(id) and not _has_come_into_view(event, id, seconds):
			continue
		_seen[id] = true
		if not way.covers(event.body_position()):
			continue
		var thing := _sort(event, way)
		if thing.case() != SeenCase.Kind.NONE:
			_found.append(thing)
	for id: Variant in _partly.keys():
		if not present.has(id):
			_partly.erase(id)

## Whether the whole of the event's drawn box is in view, or some of it has been for `FALLBACK_SECONDS`.
func _has_come_into_view(event: EventInstance, id: int, seconds: float) -> bool:
	if _events.sees_the_whole_of(event):
		return true
	_partly[id] = float(_partly.get(id, 0.0)) + seconds
	return float(_partly[id]) >= FALLBACK_SECONDS

## **Her way**: her own sidewalk straight on as she faces, as far as the tutorial route runs on a walk that has one
## (`HerWay.as_far_as_on()`). The one answer to it, which the cross-the-street thought (`CrossStreetWatcher`) asks too.
func her_way(frame: HintFrame) -> HerWay:
	var straight := HerWay.straight_on(_map, frame.position(), frame.heading())
	return straight if _route == null else straight.as_far_as_on(_route, _map)

## Whether `event` is ahead of her: within `AHEAD_COSINE` of her facing. What is round a corner she has not turned
## is not.
func _is_ahead(event: EventInstance, frame: HintFrame) -> bool:
	var to_it := event.body_position() - frame.position()
	return to_it.length() < 1.0 or to_it.normalized().dot(frame.heading()) >= AHEAD_COSINE

## The street of her way where it runs in `direction`, whichever of the two kinds that is.
func _street_along(direction: Vector2) -> StreetSection:
	return _map.lattice().streets(absf(direction.y) > absf(direction.x))

## **How far a thing's centre stands from her line and still stands on her own sidewalk**, on a street running in
## `direction`, in px: her line is the sidewalk's middle, so its half and half a lane's slack.
func _on_her_sidewalk_px(direction: Vector2) -> float:
	var street := _street_along(direction)
	return (street.sidewalk_px() + street.far_lane_px()) * 0.5

## The case of `event` against `way`.
func _sort(event: EventInstance, way: HerWay) -> SeenThing:
	var at := event.body_position()
	var on := way.nearest_to(at)
	var direction := way.direction_at(at)
	var place := HerPlace.new(FarSidewalk.new(_map, on, direction), _map)
	var distance := event.global_position.distance_to(way.start())
	var kind := _case_of(event, place.street()) if _is_on_her_sidewalk(at, way) else SeenCase.Kind.NONE
	return SeenThing.new(event, kind, distance, direction, place)

## Whether `at` stands on her own sidewalk of the street `way` runs along: on a sidewalk tile no further across than her
## sidewalk is, and not on one of a street that runs the other way.
func _is_on_her_sidewalk(at: Vector2, way: HerWay) -> bool:
	var tile := _map.world_to_tile(at)
	if _map.tile_at(tile) != GameEnums.TileType.SIDEWALK \
			or way.distance_to(at) > _on_her_sidewalk_px(way.direction_at(at)):
		return false
	var runs := _map.street_runs_along(tile)
	return runs == Vector2i.ZERO or runs == way.street_runs()

## The case of `event`, a thing on her own sidewalk of `street`.
func _case_of(event: EventInstance, street: FarSidewalk) -> SeenCase.Kind:
	var at := event.body_position()
	var thought := event.thought()
	var loud := event.peak() > 0.0
	if loud and event.loudest_at(street.farthest_lane_from(at)) > Tuning.EXCITEMENT_DECAY_WALKING:
		# A thing whose noise reaches her way is a thing to avoid, or it is named by no case.
		if not thought.is_to_avoid():
			return SeenCase.Kind.NONE
		return _answer_to_noise_that_reaches_her(event, thought, street)
	if event.is_solid() and street.room_beside(at, event.solid_reach()) < ROOM:
		return SeenCase.Kind.NONE
	if loud:
		return SeenCase.Kind.FINE_ROOM if thought.is_harmless_with_room() else SeenCase.Kind.NONE
	return SeenCase.Kind.FINE_QUIET if thought.is_harmless_quiet() else SeenCase.Kind.NONE

## **What a thing to avoid whose noise reaches her way is to her**: *cross* where its row says crossing the street is an
## answer to it and the crossing answers (`_crossing_answers()`: a walk past it on the far sidewalk leaves her meter no higher than it
## began, and that sidewalk is open), *keep away* otherwise. A row that does not declare an
## answer is never told by it: a thing that comes at her faster than she walks is never *cross*. How the noise beats is no
## part of the answer: bursts do not matter to the player's thought (inbox #2080 in dappled-otter).
func _answer_to_noise_that_reaches_her(event: EventInstance, thought: ThoughtSpec,
		street: FarSidewalk) -> SeenCase.Kind:
	if thought.may_be_crossed_for() and _crossing_answers(event, street):
		return SeenCase.Kind.CROSS
	return SeenCase.Kind.KEEP_AWAY

## Whether crossing the street is the answer to `event`: a walk past it on the far sidewalk raises her meter no higher than it
## began (`FarSidewalk.pass_net_beside()` zero or less: its field averaged over a whole beat against the walking decay,
## the line the far-sidewalk check `FarSidewalk.is_a_way_across()` draws per thing), so that she still calms there, and the
## far sidewalk is open abreast of the noise (the stretch of the thing's own street, across from it, that she would walk
## beside it: where it is heard, its position plus or minus `heard_within()`), with a crosswalk within ten tiles.
func _crossing_answers(event: EventInstance, street: FarSidewalk) -> bool:
	if not street.has_a_far_side():
		return false
	var along := street.along_of(event.body_position())
	var lane := street.farthest_far_lane_from(event.body_position())
	if street.pass_net_beside(event, lane, maxf(along - event.heard_within(), 0.0),
			maxf(along + event.heard_within(), Tuning.TILE_SIZE)) > 0.0:
		return false
	return street.is_a_way_across(_events, _crossings, maxf(along - event.heard_within(), 0.0),
			maxf(along + event.heard_within(), Tuning.TILE_SIZE))
