class_name EventBehaviours
extends RefCounted
## **Which behaviours a catalogue row's event is composed of, read off the row's data**, and the
## order they tick in. One place, so a row's behaviour is its data and no event type has a class.
## `compose()` makes the value; the event that asked for it is handed it whole and asks it for
## the behaviour it answers for, so nothing writes a field of the event.

## Every behaviour of the event, in the order it ticks.
var _ticking: Array[EventBehaviour] = []
var _barrier_post: EventBarrierPost = null
var _bump: EventBump = null
var _car: EventCarDriving = null
var _departure: EventDeparture = null
var _flock: EventFlock = null
var _grab: EventGrab = null
var _hold: EventHold = null
var _investigation: EventInvestigation = null
var _notice_run: EventNoticeRun = null
var _on_foot: EventOfficer = null
var _pursuit: EventPursuit = null
var _route: EventRouteWalk = null
var _seen_warning: EventSeenWarning = null
var _trail: EventTrail = null

## A barrier its guards stand at and walk out of, null for a row with no post.
func barrier_post() -> EventBarrierPost:
	return _barrier_post

## Its being walked into, null for a row she does not bump into.
func bump() -> EventBump:
	return _bump

## A car's driving, null for anything that does not drive.
func car() -> EventCarDriving:
	return _car

## Going away once it is over; every event has one.
func departure() -> EventDeparture:
	return _departure

## A flock's birds, null for a row that is not a flock.
func flock() -> EventFlock:
	return _flock

## The man who takes a passer-by, null for a row that takes nobody.
func grab() -> EventGrab:
	return _grab

## A conversation or a door's hold, null for a row that detains no one.
func hold() -> EventHold:
	return _hold

## A vehicle that stops for her and lets men out, null for a row that does not.
func investigation() -> EventInvestigation:
	return _investigation

## The man on foot a pursuer sends, null for a row that does not pursue.
func on_foot() -> EventOfficer:
	return _on_foot

## Coming after her, null for a row that does not pursue.
func pursuit() -> EventPursuit:
	return _pursuit

## Following its route or pacing its beat, null for a row that does not move.
func route() -> EventRouteWalk:
	return _route

## A warning that begins when she sees it, null for a row whose warning runs from the moment it exists.
func seen_warning() -> EventSeenWarning:
	return _seen_warning

## The ground it covered, which what it trails stands along, null for a row whose look trails
## nothing along its heading.
func trail() -> EventTrail:
	return _trail

## The behaviours in the order `step()` runs them each tick.
func in_tick_order() -> Array[EventBehaviour]:
	return _ticking

## The behaviours an event of `row` is made of, in the order `step()` runs them each tick. Each is
## handed what never changes under it as it is made: the figure it moves (`figure`, the event's
## `EventInstance.Figure`), its settings (the row, or its part's settings class), where she is as
## the event hears it (`where`), the map, the navigator, what the event walks as (`mover`), where the
## event writes its account for the run log (`trace`), the lights a car of it stops at (`lights`,
## null where there are none), the event's move (`move`, which a car's
## driving checks) and the behaviours beside it it works with, where it needs them. The value it
## returns holds those behaviours, each answered by its own method (null for one the row is not
## composed of), and the whole list in tick order.
##
## **The order is load-bearing**: a flock's birds move before its flush can put them up, a
## pursuer's chase runs before its man's stop is looked for, a row a place set off runs its line,
## and a row that runs nothing else walks its route. The trail of a row that trails along its
## heading ticks last, so it keeps the place each tick ends at, whatever moved it. A vehicle that
## investigates is never also a pursuer (`EventDef.validate()`). **A man who takes a passer-by ticks his
## grab just after his pursuit and before his walk back** (pursuit, grab, officer): the pursuit stands
## him through his notice and leaves him alone once it is over, and the grab runs him then.
static func compose(row: EventDef, where: WhereSheIs, figure: EventInstance.Figure,
		map: WorldMap, navigator: Navigator, mover: Mover, trace: RunTrace, lights: TrafficSignals,
		move: MoveProposal, passers_by: PassersBy = null, reports: EventReports = null) -> EventBehaviours:
	var made := EventBehaviours.new()
	# The siblings another behaviour is handed are made first; each ticks in its own place below.
	var on_foot: EventOfficer = null
	if row.pursues():
		on_foot = EventOfficer.new(figure, where, row, row.pursuit(), navigator, mover)
	var grab: EventGrab = null
	if row.is_after_a_passer_by():
		grab = EventGrab.new(figure, where, row, map, navigator, mover,
				passers_by if passers_by != null else PassersBy.new(), trace,
				reports if reports != null else EventReports.new())
		made._grab = grab
	var barrier_post: EventBarrierPost = null
	if row.leaves_its_body():
		barrier_post = EventBarrierPost.new(figure, where, row, row.look(), map, navigator, mover)
	var route: EventRouteWalk = null
	if row.moves():
		route = EventRouteWalk.new(figure, where, row, row.route(), navigator, mover)
		made._route = route
	var investigation: EventInvestigation = null
	if row.investigates():
		investigation = EventInvestigation.new(figure, where, row, row.route(), map, route)
	var car: EventCarDriving = null
	if row.drives():
		car = EventCarDriving.new(figure, where, row, row.route(), map, route, investigation,
				move, lights)
	# The investigation stands its car for her once its men are back: made after it, since the car
	# is handed the investigation, the car is handed to it once it is made.
	if investigation != null and car != null:
		investigation.take_its_car(car)
	var out: Array[EventBehaviour] = []
	if row.warning().begins_when_she_sees_it():
		made._seen_warning = EventSeenWarning.new(figure, where, row.warning(),
				map.ground_rule() if map != null else GroundRule.shipped())
		out.append(made._seen_warning)
	made._departure = EventDeparture.new(figure, where, row, row.route(), map, navigator, mover,
			barrier_post, on_foot)
	out.append(made._departure)
	# The man on foot walks back, and the barrier post's guard walks off, by the departure that is
	# handed them: made after them, it is handed to them once it is made.
	if on_foot != null:
		on_foot.take_its_departure(made._departure)
	if barrier_post != null:
		barrier_post.take_its_departure(made._departure)
	if car != null:
		made._car = car
		out.append(car)
	if row.is_a_flock():
		made._flock = EventFlock.new(figure, row.flock(), row.field())
		out.append(made._flock)
	if investigation != null:
		made._investigation = investigation
		out.append(investigation)
	if row.pursues():
		made._pursuit = EventPursuit.new(figure, where, row, row.pursuit(), navigator, mover, route,
				on_foot, barrier_post, grab)
		out.append(made._pursuit)
		if grab != null:
			out.append(grab)
		made._on_foot = on_foot
		out.append(on_foot)
	if barrier_post != null:
		made._barrier_post = barrier_post
		out.append(barrier_post)
	if row.waits_for_her() and not row.pursues() and not row.investigates():
		made._notice_run = EventNoticeRun.new(
				figure, where, row.route(), row.flock(), row.notice(), route)
		out.append(made._notice_run)
	# A row a place set off that runs a line (the masked man) runs it from its first tick; one that
	# stands where it went off (the escape city's explosion) only happens there.
	if row.is_set_off_by_a_place() and row.moves():
		out.append(EventSetOffRun.new(figure, route))
	elif row.moves() and not row.investigates() and not row.pursues() and not row.waits_for_her():
		out.append(route)
	if row.detains_her():
		made._hold = EventHold.new(figure, row.hold())
		out.append(made._hold)
	if row.comes_down_her_line() and not row.telegraphs_its_coming():
		out.append(EventUnreachable.new(figure, where, row.out_of_sight_beyond()))
	if row.look().trails_behind() > 0.0 \
			and EventPictures.trails_along_its_heading(row.look().picture()):
		made._trail = EventTrail.new(figure, row.look().trails_behind())
	if row.is_bumped_into():
		made._bump = EventBump.new(figure, navigator, mover, map, route != null and not row.pursues(),
				FigureLook.followers(row.look().picture(), row.look().trails_behind()), made._trail)
		out.append(made._bump)
		if route != null:
			route.step_aside_by(made._bump)
	if made._trail != null:
		out.append(made._trail)
	made._ticking = out
	return made
