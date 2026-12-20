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
## **Where a thing is sorted**: against where she stands. The route's line is her way. While she stands on a sidewalk tile
## of a street (a sidewalk tile a street runs along; a junction's box, its corner and the carriageway are not) and the line only changes side and
## goes on along her street, a thing on the street is sorted against her own sidewalk straight on (*cross* from its side,
## *fine, far* once she is across); in a junction box, on its corner and on the carriageway it is sorted against the
## line, where no sidewalk of hers runs straight on. Where the line turns off at a corner a thing straight on is
## *not that way*: it stands on the tiles of the street straight on, that street is open to her tile by tile up to it
## (`OpenStreet`) or the thing is itself what shuts it, the thing is quiet (no more than the walking decay) everywhere on the
## junction box where the line turns off, and it has been sorted for `NOT_THAT_WAY_AFTER_SECONDS`.
##
## **A *not that way* waits 1.2 s from the first look that sorts the thing**, in any case, no case included: a loud
## thing is often sorted *keep away*, *cross* or none before she has the street straight on in view, and a thought that
## stands under a second is replaced by the next one before she can read it. Every other case is offered at its first
## sort. The second counts from that look, not from the thing's first sight and not from the look it first is *not that
## way*, so a thing sorted another way for 1.2 s and then *not that way* is offered at once.
##
## **What reaches her way** (3.3): the rate of the thing's field at the top of its beat
## (`EventInstance.loudest_at()`), read at the middle of the lane of her sidewalk furthest from the thing,
## above the walking decay (`Tuning.EXCITEMENT_DECAY_WALKING`). Under the decay, walking past nets
## recovery, which is the catalogue's own reason a food cart is no wall.
##
## **A row says which cases may name it** (`EventInstance.thought()`, a `ThoughtSpec`): *keep away* and *not that
## way* are open to every row declared to avoid, *cross* and *fine, far* only to a row that declares that answer,
## *fine, with room* and *fine, quiet* only to a row declared harmless that way, and a row that declares none is named by no
## case. A row that ends the day, chases her, drives, inspects her or is a boom declares none, since each has a warning or
## a thought of its own, and nothing here asks what it is.
##
## *Proposed, not asked for*, open to the player's overturn: every case and rule above are the planners'
## picks (the plan's section 12), and so is that a row declares its thought instead of a rule deriving it from solid
## bodies and figures (inbox #2066 in velvet-kestrel).

## Where the thing a watcher asks about stands.
enum Where { ANYWHERE, HER_SIDEWALK, ELSEWHERE }

## How often it looks, in seconds.
const LOOK_EVERY_SECONDS := 0.1
## How closely a thing lies along her facing to be ahead: the cosine of the angle between the two.
const AHEAD_COSINE := 0.3
## How long a row partly in view and never wholly so counts as seen, in seconds.
const FALLBACK_SECONDS := 0.5
## Her own width: the room a sidewalk must leave beside a solid body.
const ROOM := FarSidewalk.ROOM
## How long after the first look that sorts a thing a *not that way* is offered, in seconds: the second a thought must
## stand to be read (`HintWatch.STAND_SECONDS`, which it mirrors so the sorter does not depend on the watch) and a margin
## of 0.2 s, since the thought that replaces a standing *not that way* at once (a thought that asks a move) can come
## 1.1 s after the thing is first sorted (the longest lead measured, on one seed). Measured on the probe's walks of both days, at
## the middle of her sidewalk, the wall and the curb, with both readers; not guaranteed: a longer lead than the length would be
## a flash.
const NOT_THAT_WAY_AFTER_SECONDS := 1.2
## Where a tile is in no junction box (`WorldMap.junction_box_at()`).
const NO_BOX := Vector2i(-1, -1)

## How many points a tile is read at along each side when a box's loudest is looked for: a quarter tile apart.
const BOX_SAMPLES_PER_TILE := 4

## What a look's clock may fall short of the wait by: the looks' tenths are summed in floats, and a sum a hair under the wait
## must not cost a whole further look.
const CLOCK_SLACK := 0.001

var _events: EventManager
var _map: CityMap
var _crossings: NearestCrossing
var _open_street: OpenStreet
var _route: TutorialRoute = null
var _route_line: RouteLine = null
var _walked := false
var _last_frame: HintFrame = null
var _since_look := LOOK_EVERY_SECONDS
var _partly := {}
var _seen := {}
## The walk's clock, in seconds, and the time on it of the look that first sorted each thing (by id).
var _clock := 0.0
var _first_sorted := {}
var _spent := {}
var _found: Array[SeenThing] = []

func _init(events: EventManager, map: CityMap, crossings: NearestCrossing, open_street: OpenStreet) -> void:
	_events = events
	_map = map
	_crossings = crossings
	_open_street = open_street

## Starts a walk afresh with its tutorial route (null for none): nothing seen, nothing spent. The watchers
## each call it at a walk's start; a second call before any look changes nothing.
func begin_walk(route: TutorialRoute) -> void:
	if _last_frame == null and _route == route:
		return
	_route = route
	_route_line = RouteLine.new(route, _map.lattice()) if route != null else null
	_walked = false
	_last_frame = null
	_since_look = LOOK_EVERY_SECONDS
	_partly = {}
	_seen = {}
	_clock = 0.0
	_first_sorted = {}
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
	_clock += seconds
	_found.clear()
	if _walked:
		_look_at_what_is_in_view(frame, seconds)

## The nearest thing, by its distance from her when it was sorted, that is in one of `cases`, stands
## `where` and has not been spent; null for none.
func nearest(cases: Array[SeenCase.Kind], where := Where.ANYWHERE) -> SeenThing:
	var best: SeenThing = null
	for thing in _found:
		if _spent.has(thing.id()) or not cases.has(thing.case()):
			continue
		if where == Where.HER_SIDEWALK and not thing.is_on_her_sidewalk():
			continue
		if where == Where.ELSEWHERE and thing.is_on_her_sidewalk():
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
## the thing has not gone over to the far sidewalk, nor left her side of the street it stood on (a thing that never stood on
## it, a noise down a side street, has none to leave);
## its noise still reaches her sidewalk (`_case_of()`'s test, at the lane abreast of it); and crossing still answers
## (`_crossing_answers()`). Her own heading and facing are never asked, so an arrow does not leave as she begins to
## obey it. This re-asks the test of *cross* here and nowhere else, the one place a thing's case is decided.
func is_still_to_cross_for(thing: SeenThing) -> bool:
	if not thing.is_standing():
		return false
	var event := thing.event()
	var street := thing.place().street()
	var at := event.body_position()
	if street.stands_across(at) or (thing.stood_on_her_side() and not street.is_on_her_side(at)):
		return false
	if event.loudest_at(street.farthest_lane_abreast_of(at)) <= Tuning.EXCITEMENT_DECAY_WALKING:
		return false
	return _crossing_answers(event, street)

func _look_at_what_is_in_view(frame: HintFrame, seconds: float) -> void:
	var way := _her_way(frame)
	var straight := way
	var sorted_by := way
	if way.is_the_routes():
		straight = HerWay.straight_on(_map, frame.position(), frame.heading())
		# Where the route's line only changes side and goes on along her street, a thing is sorted where she stands:
		# against her own sidewalk straight on, not the line's other one, if she stands on a sidewalk of a street.
		if _stands_on_a_streets_sidewalk(frame) and not straight.is_turned_off_by(way, CrossStreetWatcher.ALONG_COSINE):
			sorted_by = straight
	var present := {}
	for event in _events.rows_in_sight():
		if not _is_a_thing(event):
			continue
		var id := event.get_instance_id()
		present[id] = true
		if not _is_ahead(event, frame, way):
			_partly.erase(id)
			continue
		if not _seen.has(id) and not _has_come_into_view(event, id, seconds):
			continue
		_seen[id] = true
		if not way.covers(event.body_position()):
			continue
		if not _first_sorted.has(id):
			_first_sorted[id] = _clock
		var thing := _sort(event, sorted_by, straight)
		if thing.case() == SeenCase.Kind.NOT_THAT_WAY \
				and _clock - float(_first_sorted[id]) < NOT_THAT_WAY_AFTER_SECONDS - CLOCK_SLACK:
			continue
		if thing.case() != SeenCase.Kind.NONE:
			_found.append(thing)
	for id: Variant in _partly.keys():
		if not present.has(id):
			_partly.erase(id)

## Whether she stands on a sidewalk tile that a street runs along: not in a junction box, on its corner or on the
## carriageway, where no sidewalk of hers runs straight on.
func _stands_on_a_streets_sidewalk(frame: HintFrame) -> bool:
	var tile := _map.world_to_tile(frame.position())
	return _map.tile_at(tile) == GameEnums.TileType.SIDEWALK and _map.street_runs_along(tile) != Vector2i.ZERO

## Whether the whole of the event's drawn box is in view, or some of it has been for `FALLBACK_SECONDS`.
func _has_come_into_view(event: EventInstance, id: int, seconds: float) -> bool:
	if _events.sees_the_whole_of(event):
		return true
	_partly[id] = float(_partly.get(id, 0.0)) + seconds
	return float(_partly[id]) >= FALLBACK_SECONDS

## **The tutorial route's line from `at` on**, as her way along it: the one answer to where the route leads her, which the
## cross-the-street thought (`CrossStreetWatcher`) asks too, where the sidewalk straight on turns off it. Null on a walk
## with no route and where she is off the route's ground.
func route_way(at: Vector2) -> HerWay:
	if _route_line == null:
		return null
	var line := _route_line.from(at, HerWay.LOOK_PX)
	return HerWay.new(line, true) if line.size() >= 2 else null

func _her_way(frame: HintFrame) -> HerWay:
	var route := route_way(frame.position())
	if route != null:
		return route
	return HerWay.straight_on(_map, frame.position(), frame.heading())

func _is_a_thing(event: EventInstance) -> bool:
	return event.has_a_thought()

## **Whether `event` is ahead of her**: within `AHEAD_COSINE` of her facing, or, on a walk with a route line, on the
## sidewalk that line leads along (`_on_her_sidewalk_px()`) and more than a tile on along it. A thing round the
## corner the line turns at is ahead before she has turned to face it, so the thought about a thing coming down the
## sidewalk the line leads onto does not wait for her to turn the corner. Off the route, and on a day with no route, only her
## facing counts (merry-wombat #1841).
func _is_ahead(event: EventInstance, frame: HintFrame, way: HerWay) -> bool:
	var at := event.body_position()
	var to_it := at - frame.position()
	if to_it.length() < 1.0 or to_it.normalized().dot(frame.heading()) >= AHEAD_COSINE:
		return true
	return way.is_the_routes() and way.distance_to(at) <= _on_her_sidewalk_px(way.direction_at(at)) \
			and way.nearest_to(at).distance_to(frame.position()) > float(Tuning.TILE_SIZE)

## The street of her way where it runs in `direction`, whichever of the two kinds that is.
func _street_along(direction: Vector2) -> StreetSection:
	return _map.lattice().streets(absf(direction.y) > absf(direction.x))

## **How far a thing's centre stands from her line and still stands on her own sidewalk**, on a street running in
## `direction`, in px: her line is the sidewalk's middle, so its half and half a lane's slack.
func _on_her_sidewalk_px(direction: Vector2) -> float:
	var street := _street_along(direction)
	return (street.sidewalk_px() + street.far_lane_px()) * 0.5

## **How far from her line a thing on the street straight on still is that street's**, on one running in `direction`, in
## px: from the middle of her sidewalk to the street's far edge.
func _on_her_street_px(direction: Vector2) -> float:
	var street := _street_along(direction)
	return street.width_px() - street.sidewalk_px() * 0.5

## **The case of `event`** against `way`; `straight` is her own sidewalk straight on, which the
## route's line turns away from.
func _sort(event: EventInstance, way: HerWay, straight: HerWay) -> SeenThing:
	var at := event.body_position()
	var on := way.nearest_to(at)
	var direction := way.direction_at(at)
	var place := HerPlace.new(FarSidewalk.new(_map, on, direction), _map)
	var lateral := on.distance_to(at)
	var hers := lateral <= _on_her_sidewalk_px(direction) \
			and _map.tile_at(_map.world_to_tile(at)) == GameEnums.TileType.SIDEWALK
	var distance := event.global_position.distance_to(way.start())
	var kind := _case_of(event, way, straight, place.street(), hers)
	return SeenThing.new(event, kind, hers, distance, direction, place)

func _case_of(event: EventInstance, way: HerWay, straight: HerWay, street: FarSidewalk, hers: bool) -> SeenCase.Kind:
	var at := event.body_position()
	var thought := event.thought()
	var loud := event.peak() > 0.0
	if loud and event.loudest_at(street.farthest_lane_from(at)) > Tuning.EXCITEMENT_DECAY_WALKING:
		# A thing whose noise reaches her way is a thing to avoid, or it is named by no case.
		if not thought.is_to_avoid():
			return SeenCase.Kind.NONE
		return _answer_to_noise_that_reaches_her(event, thought, street)
	if hers and event.is_solid() and street.room_beside(at, event.solid_reach()) < ROOM:
		return SeenCase.Kind.NONE
	if hers:
		if loud:
			return SeenCase.Kind.FINE_ROOM if thought.is_harmless_with_room() else SeenCase.Kind.NONE
		return SeenCase.Kind.FINE_QUIET if thought.is_harmless_quiet() else SeenCase.Kind.NONE
	if not loud or not thought.is_to_avoid():
		return SeenCase.Kind.NONE
	if way.is_the_routes() and straight.covers(at) and straight.distance_to(at) <= _on_her_street_px(straight.direction_at(at)) \
			and event.loudest_at(FarSidewalk.new(_map, straight.nearest_to(at),
			straight.direction_at(at)).farthest_lane_from(at)) > Tuning.EXCITEMENT_DECAY_WALKING:
		# Said only of a thing on the street straight on (a side street's noise is not that street's), and only where that
		# way is open to her: beyond a seal the barrier is why she cannot go, not the noise.
		if not _is_on_the_street_of(at, straight):
			return SeenCase.Kind.NONE
		if _open_street.is_open_through(straight, at, event.drawn_rect()) \
				and _is_quiet_where_her_route_turns(event, way, straight):
			return SeenCase.Kind.NOT_THAT_WAY
		return SeenCase.Kind.NONE
	if thought.may_be_called_fine_across() and street.stands_across(at):
		return SeenCase.Kind.FINE_FAR
	return SeenCase.Kind.NONE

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

## **Whether `event`'s noise, at the top of its beat, is no more than the walking decay everywhere on the junction box where her
## route's line turns off the street straight on** (`Tuning.EXCITEMENT_DECAY_WALKING`). "I'm not going that way." is
## true only then: where the thing's noise lands on the box she rounds her corner in, keeping to the route is the very way
## into it, and the thought would be undone by the rim lighting on her. The corner is the route line's
## (`HerWay.corner_off_by()`), its box the junction box holding that tile (`StreetLattice.box_rect()`); where the line
## has no corner within the way, her own tile's box; a tile in no box is read as that one tile.
func _is_quiet_where_her_route_turns(event: EventInstance, way: HerWay, straight: HerWay) -> bool:
	var corner := straight.corner_off_by(way, CrossStreetWatcher.ALONG_COSINE)
	var tile := _map.world_to_tile(straight.start() if corner == Vector2.INF else corner)
	var junction := _map.junction_box_at(tile)
	var box := Rect2i(tile, Vector2i.ONE) if junction == NO_BOX else _map.lattice().box_rect(junction)
	var ground := _map.tile_rect_to_world(box)
	var step := ground.size / Vector2(box.size * BOX_SAMPLES_PER_TILE)
	for x in range(0, box.size.x * BOX_SAMPLES_PER_TILE + 1):
		for y in range(0, box.size.y * BOX_SAMPLES_PER_TILE + 1):
			var point := ground.position + Vector2(float(x), float(y)) * step
			if event.loudest_at(point) > Tuning.EXCITEMENT_DECAY_WALKING:
				return false
	return true

## Whether `at` stands on a tile of the street `straight` runs along.
func _is_on_the_street_of(at: Vector2, straight: HerWay) -> bool:
	return _map.street_runs_along(_map.world_to_tile(at)) == straight.street_runs()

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
