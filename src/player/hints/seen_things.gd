class_name SeenThings
extends RefCounted
## **What she can see ahead and what each thing is to her way**: looks every `LOOK_EVERY_SECONDS` at
## the day's events in her view (`EventManager.rows_in_sight()`), keeps the ones that have come into
## view ahead of her, sorts each into its case (`SeenCase`) against her way (`HerWay`) and the street
## across it (`FarSidewalk`), and answers the nearest thing ahead that a case names and no thought has
## spoken for yet. **The one place a thing's case is decided**; the watcher that names a thing
## (`SeenThingWatcher`) only asks it.
##
## **A thing is named only while she sees it** (inbox #2578; inbox #2045 in teal-gecko: the thought and the routing
## decision come "when seeing an obstacle", never at the amber caret): the whole of its drawn box in view
## (`EventManager.sees_plainly()`), never a part of it however long, ahead of her within `AHEAD_COSINE` of her facing,
## both true on the tick it is asked for (`nearest()`) and not only when it was last looked at.
## **Nothing is offered before her first step of the walk**, her own (she steers herself; a passer-by's push
## is no step), and a thing already in view then is offered at that step: until she has walked, the walking line is the one thing she needs to read.
##
## **Only a thing on her own side ahead, on the street she walks, is named at all** (inbox #2578: the thought comes
## when she can see the thing and it is in the direction she wants to take). Her way is her sidewalk straight on as
## she faces, as far as the tutorial route runs (`her_way()`). **A thing is on her side by what of it lies there and not by its
## middle alone** (`_is_on_her_side()`): it stands on her sidewalk, or its body reaches over it from the road (day 2's
## crash, across the whole street), or it stands on open ground right beside it (a musician on a square), where its noise is
## as loud on her sidewalk. A thing across the street, on a street she has not turned into or past where the route
## turns off asks nothing of her and brings no thought, on every day. **Nor does a thing she is already walking away from**
## (`is_left_behind()`): crossing the street at a slant she has it ahead of her still, and does what the thought would ask.
##
## **What reaches her way** (3.3): the rate of the thing's field at the top of its beat
## (`EventInstance.loudest_at()`), read at the middle of the lane of her sidewalk furthest from the thing,
## above the walking decay (`Tuning.EXCITEMENT_DECAY_WALKING`). Under the decay, walking past nets
## recovery, which is the catalogue's own reason a food cart is no wall, and such a thing is named by no case: no
## thought says that a thing is harmless (`SeenCase`).
##
## **A row says which cases may name it** (`EventInstance.thought()`, a `ThoughtSpec`): *keep away* is
## open to every row declared to avoid, *cross* only to a row that declares that answer, and a row that declares none is
## named by no case. A row that ends the day, chases her, drives, inspects her or is a boom declares none, since each has
## a warning or a thought of its own, and so does a harmless one; nothing here asks what it is.
##
## *Proposed, not asked for*, open to the player's overturn: every case and rule above are the planners'
## picks (the plan's section 12), and so is that a row declares its thought instead of a rule deriving it from solid
## bodies and figures (inbox #2066 in velvet-kestrel).

## How often it looks, in seconds.
const LOOK_EVERY_SECONDS := 0.1
## How closely her heading lies along the street line she last looked along, for that look to hold: the cosine of 60 degrees.
## A diagonal, 45 degrees off either line, is no turn yet, so what was found before it stays found until the next look is due.
const STILL_FACING_COSINE := 0.5
## How closely a thing lies along her facing to be ahead: the cosine of the angle between the two.
const AHEAD_COSINE := 0.3
## The least her heading leans off the street's line to lead her off to a side: the sine of about 9 degrees. Under it she walks
## straight on, with a finger that is not quite steady.
const A_LEAN := 0.15
## How far over the edge of her sidewalk a body in the road only touches it, in px, and does not reach over it.
const TOUCHING := 0.5
## Where a tile is in no junction box (`WorldMap.junction_box_at()`).
const NO_BOX := Vector2i(-1, -1)

var _events: EventManager
var _map: CityMap
var _crossings: NearestCrossing
var _route: TutorialRoute = null
var _walked := false
var _last_frame: HintFrame = null
var _since_look := LOOK_EVERY_SECONDS
## The street line she faced along as she last looked (`HerWay.axis_of()`).
var _looked_along := Vector2.ZERO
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
	_spent = {}
	_found.clear()

## Looks at what is in her view, if `LOOK_EVERY_SECONDS` have passed or she has turned to another street line since: what the last
## look found was sorted against the way she faced then. The watchers each hand it the same
## frame in a tick, and the look is made once.
func look(frame: HintFrame) -> void:
	if frame == _last_frame:
		return
	_last_frame = frame
	if frame.is_walking():
		_walked = true
	_since_look += frame.delta()
	if _since_look < LOOK_EVERY_SECONDS and frame.heading().dot(_looked_along) >= STILL_FACING_COSINE:
		return
	_since_look = 0.0
	_looked_along = HerWay.axis_of(frame.heading())
	_found.clear()
	if _walked:
		_look_at_what_is_in_view(frame)

## The nearest thing a case names, by its distance from her when it was sorted, that has not been spent and that she still
## sees ahead of her on this tick; null for none.
func nearest() -> SeenThing:
	var best: SeenThing = null
	for thing in _found:
		if _spent.has(thing.id()) or not _is_seen_ahead(thing):
			continue
		if best == null or thing.distance() < best.distance():
			best = thing
	return best

## Whether `thing` could still go up as it stands, from under the exclamation mark (`HintWatcher.comes_back()`): she sees it ahead,
## and the last look still named it by the same case, so not once she has crossed to the other side.
func is_still_named(thing: SeenThing) -> bool:
	for found in _found:
		if found.id() == thing.id():
			return found.case() == thing.case() and _is_seen_ahead(found)
	return false

## **Whether a district door she may walk through (`EventInstance.inspects_her()`) is one she is walking to**: she sees the
## whole of it, ahead of her, and it stands on her way through: a hut on her own sidewalk of the street she walks, a guard at an
## alley's mouth where she is in the alley's line and faces along it. What the thought about it is held to
## (`WalkThroughHutWatcher`).
func is_a_door_on_her_way(door: EventInstance, frame: HintFrame) -> bool:
	var at := door.body_position()
	if not _events.sees_plainly(door) or not is_ahead(at, frame):
		return false
	var alley := _map.alley_at(_map.world_to_tile(at))
	if not alley.has_area():
		var way := her_way(frame)
		return _is_on_her_sidewalk(at, way) and not is_left_behind(door, way.direction_at(at), frame)
	var ground := _map.tile_rect_to_world(alley)
	var here := frame.position()
	var heading := frame.heading()
	if ground.size.y > ground.size.x:
		return absf(heading.y) > absf(heading.x) and here.x >= ground.position.x and here.x <= ground.end.x
	return absf(heading.x) > absf(heading.y) and here.y >= ground.position.y and here.y <= ground.end.y

## Whether she sees `thing` whole and ahead of her on this tick and is not walking away from it, what a thought about it has to be
## to go up.
func _is_seen_ahead(thing: SeenThing) -> bool:
	return thing.is_standing() and _events.sees_plainly(thing.event()) and is_ahead(thing.event().body_position(), _last_frame) \
			and not is_left_behind(thing.event(), thing.way(), _last_frame)

## **Whether her heading leads her away from `event`**, a thing ahead on the street she goes down in the direction `along`: followed as
## far as abreast of it, her heading takes her off her sidewalk over the curb or onto open ground, or, where she is off it already,
## to the side of the line down the street that the thing is not on. Walls hold her on her sidewalk, so slanting into the houses leads nowhere; nor does
## it lead away from a body that lies where she would come to (day 2's crash, from one frontage to the other).
func is_left_behind(event: EventInstance, along: Vector2, frame: HintFrame) -> bool:
	var here := frame.position()
	var forward := frame.heading().dot(along)
	var ahead := (event.body_position() - here).dot(along)
	if forward <= 0.0 or ahead <= 0.0:
		return false
	var aside := frame.heading() - along * forward
	if aside.length() < A_LEAN:
		return false
	var carried := ahead * aside.length() / forward
	aside = aside.normalized()
	var is_off := not _is_a_sidewalk_down(here, along)
	if is_off and (_nearest_of_the_body(event, here + along * ahead) - here).dot(aside) > TOUCHING:
		return false
	var walked := 0.0
	while walked < carried:
		var next := minf(walked + HerWay.STEP_PX, carried)
		if not _map.is_walkable(_map.world_to_tile(here + aside * next)):
			break
		walked = next
		is_off = is_off or not _is_a_sidewalk_down(here + aside * walked, along)
	var abreast := here + aside * walked + along * ahead
	return is_off and _nearest_of_the_body(event, abreast).distance_to(abreast) >= Tuning.PLAYER_BODY_RADIUS

## Whether `at` is on a sidewalk she can follow in the direction `along`: a street's that runs that way, or a junction's corner square.
func _is_a_sidewalk_down(at: Vector2, along: Vector2) -> bool:
	var tile := _map.world_to_tile(at)
	var runs := _map.street_runs_along(tile)
	return _map.tile_at(tile) == GameEnums.TileType.SIDEWALK and (runs == Vector2i.ZERO or absf(along.dot(runs)) > 0.5)

## The point of `event`'s solid body nearest `point`, on the ground it keeps her off for a parked vehicle; its middle for a
## thing with none, or that moves.
func _nearest_of_the_body(event: EventInstance, point: Vector2) -> Vector2:
	var at := event.body_position()
	var shape := event.ground_shape()
	if not event.is_solid() or shape == null:
		return at
	if shape.is_rect():
		var ground := event.solid_box()
		return point.clamp(ground.position, ground.end)
	return shape.nearest_to(point, at, event.solid_axis())

## Marks `thing` as spoken for: it is offered no more this walk.
func spend(thing: SeenThing) -> void:
	_spent[thing.id()] = true

## Gives `thing` back, as its thought was taken down before she could see it.
func give_back(thing: SeenThing) -> void:
	_spent.erase(thing.id())

## Whether a crosswalk looked for from `from` would be looked for as far as `at` (`NearestCrossing.reaches()`).
func is_within_a_crosswalks_reach(from: Vector2, at: Vector2) -> bool:
	return NearestCrossing.reaches(_map.world_to_tile(from), _map.world_to_tile(at))

## Whether any of `thing` is still in her view: what a thought about it that stands is held to.
func is_in_sight(thing: SeenThing) -> bool:
	return thing.is_standing() and thing.event().visible and _events.rows_in_sight().has(thing.event())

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
	if street.stands_across(at) or not (street.is_on_her_side(at)
			or _is_in_the_open_beside(at, street.farthest_lane_abreast_of(at))):
		return false
	if event.loudest_at(street.farthest_lane_abreast_of(at)) <= Tuning.EXCITEMENT_DECAY_WALKING:
		return false
	return _crossing_answers(event, street)

func _look_at_what_is_in_view(frame: HintFrame) -> void:
	var way := her_way(frame)
	for event in _events.rows_in_sight():
		if not event.has_a_thought() or not _events.sees_plainly(event) or not is_ahead(event.body_position(), frame):
			continue
		var thing := _sort(event, way)
		if thing.case() != SeenCase.Kind.NONE:
			_found.append(thing)

## **Her way**: her own sidewalk straight on as she faces, as far as the tutorial route runs on a walk that has one
## (`HerWay.as_far_as_on()`). The one answer to it, which the cross-the-street thought (`CrossStreetWatcher`) asks too.
func her_way(frame: HintFrame) -> HerWay:
	var straight := HerWay.straight_on(_map, frame.position(), frame.heading())
	return straight if _route == null else straight.as_far_as_on(_route, _map)

## Whether a thing at `at` is ahead of her: within `AHEAD_COSINE` of her facing. What is round a corner she has not turned
## is not.
static func is_ahead(at: Vector2, frame: HintFrame) -> bool:
	var to_it := at - frame.position()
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
	var direction := way.direction_at(at)
	var place := HerPlace.new(FarSidewalk.new(_map, _on_a_sidewalk_by(at, way), direction), _map)
	var distance := event.global_position.distance_to(way.start())
	var kind := _case_of(event, place.street()) if _is_on_her_side(event, way) else SeenCase.Kind.NONE
	return SeenThing.new(event, kind, distance, direction, place)

## The point of `way` whose street a thing at `at` is judged against: the nearest one, or, for a thing in a junction's
## box, where no sidewalk runs, the first on a sidewalk: the one she walks, or past the box she stands in.
func _on_a_sidewalk_by(at: Vector2, way: HerWay) -> Vector2:
	var first := way.first_sidewalk(_map)
	if first == Vector2.INF or _map.junction_box_at(_map.world_to_tile(at)) == NO_BOX:
		return way.nearest_to(at)
	return first

## **Whether `event` stands on her side of the street `way` runs along**, as far as the way goes: its middle on her own
## sidewalk (`_is_on_her_sidewalk()`), its solid body reaching over that sidewalk wherever its middle is, or its middle on open
## ground right beside it (`_is_in_the_open_beside()`). A thing that moves has no body here, and is where its middle is.
func _is_on_her_side(event: EventInstance, way: HerWay) -> bool:
	var at := event.body_position()
	if _is_on_her_sidewalk(at, way):
		return true
	var nearest := _nearest_of_the_body(event, way.nearest_to(at))
	var half := _street_along(way.direction_at(nearest)).sidewalk_px() * 0.5
	if way.distance_to(nearest) < half - TOUCHING and _is_on_her_sidewalk(nearest, way):
		return true
	return way.covers(at) and _is_in_the_open_beside(at, way.nearest_to(at))

## Whether `at` stands on ground that is no street's (a square, a park, a yard) with nothing but such ground, or the sidewalk,
## between it and `on_her_sidewalk`, the point of her sidewalk abreast of it: no carriageway to cross and no wall.
func _is_in_the_open_beside(at: Vector2, on_her_sidewalk: Vector2) -> bool:
	if _map.is_street(_map.world_to_tile(at)):
		return false
	var steps := ceili(at.distance_to(on_her_sidewalk) / HerWay.STEP_PX)
	for i in range(0, steps + 1):
		var tile := _map.world_to_tile(at.lerp(on_her_sidewalk, float(i) / float(maxi(steps, 1))))
		if not _map.is_walkable(tile) or _map.is_carriageway(tile):
			return false
	return true

## Whether `at` stands on her own sidewalk of the street `way` runs along, as far as the way goes: no further across than her sidewalk is, on a
## sidewalk tile of a street that does not run the other way, or on any tile of a junction's box, whose stripes she walks
## to go on (a man pacing across a junction toward her is on her way). **Her line has to run on down that street** as far as abreast
## of it: from a corner facing a wall beside a street's mouth, what stands in the street is beside the wall and not ahead of her.
func _is_on_her_sidewalk(at: Vector2, way: HerWay) -> bool:
	var tile := _map.world_to_tile(at)
	if not way.covers(at) or (_map.tile_at(tile) != GameEnums.TileType.SIDEWALK and _map.junction_box_at(tile) == NO_BOX) \
			or way.distance_to(at) > _on_her_sidewalk_px(way.direction_at(at)):
		return false
	var along := way.direction_at(at)
	if not _map.is_street(_map.world_to_tile(way.start() + along * (at - way.start()).dot(along))):
		return false
	var runs := _map.street_runs_along(tile)
	return runs == Vector2i.ZERO or runs == way.street_runs()

## The case of `event`, a thing on her own side of `street` whose row raises a thought: none where its noise does not
## reach her way, *cross* where its row says crossing the street is an answer to it and the crossing answers
## (`_crossing_answers()`: a walk past it on the far sidewalk leaves her meter no higher than it began, and that
## sidewalk is open), *keep away* otherwise. A row that does not declare the answer is never told by it: a thing that comes at her faster than she walks is never *cross*. How the noise beats is no
## part of the answer: bursts do not matter to the player's thought (inbox #2080 in dappled-otter).
func _case_of(event: EventInstance, street: FarSidewalk) -> SeenCase.Kind:
	if event.loudest_at(street.farthest_lane_abreast_of(event.body_position())) <= Tuning.EXCITEMENT_DECAY_WALKING:
		return SeenCase.Kind.NONE
	if event.thought().may_be_crossed_for() and _crossing_answers(event, street):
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
