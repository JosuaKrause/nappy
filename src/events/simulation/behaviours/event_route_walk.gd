class_name EventRouteWalk
extends EventBehaviour
## **Following a route, or pacing a beat**: a row that moves walks its `path` at its route's speed,
## every step through the navigator, and leaves from the end of a journey; a row with a pacing route
## folds its walk back and forth over the route for ever. The route and how far along it the event
## is are the event's own, asked of the figure it moves (`EventInstance.Figure.walks()`,
## `travelled()`), and streaming carries them; this is how it moves along it. A pursuer, an
## investigating vehicle and a row that waits walk their routes through this too.
##
## **A row whose route is worked out as it goes** (`go_on_by()`: a row the director sent ahead of
## her) is given a further leg at the end of its route while she could be watching it, and goes on,
## still the event it was; out of her sight, or with no way on, it ends its route as any row does.

## Its row: asked only for a further leg when the walk runs out of route (`WayOn.next_leg()`).
var _row: EventDef
## The ground of its vehicle, which its way is laid for (`its_way()`); null for a row that is none.
var _vehicle: VehicleFootprint
## How it travels (`RouteSpec`): how fast it walks and whether it paces a beat.
var _course: RouteSpec
## How it moves along its route: every step through the navigator, as what it walks as.
var _navigator: Navigator
var _mover: Mover
## What moves it aside of its route while she is in its way (`EventBump`), null for a row she does not
## bump into.
var _bump: EventBump = null
## How it goes past her at the curb (`EventCarBerth`), null for what keeps to its route's line at its own speed.
var _berth: EventCarBerth = null
## Which way it faces, for a long vehicle whose back follows its middle (`TrailingBack`), null for what faces its way.
var _back: TrailingBack = null
## What gives it a further leg at the end of its route (`WayOn`), or null for a row whose route ends
## where it ends.
var _way_on: WayOn = null
## **Where it goes in** (`go_in_at()`): what says whether a place is its door and gives it a way from
## where it stands, null for a row that goes in nowhere; the hut queue it keeps as a walker does; and
## the point in the doorway it is stepping to once it has come to the door, `INF` before.
var _way_in: WayIn = null
var _queue: EventDoorQueue = null
var _into_the_doorway := Vector2.INF
## How many times it has been given a way again.
var _reroutes := 0
## How many times a figure going to a door is given a way again, at most: a way is only asked
## again where ground shut on the one it had, so a figure stopped over and over where the search
## finds ground open is not asked for ever.
const REROUTES := 8

## Handed, as its event is set up, the figure it moves, where she is, its row, how it travels, and
## how it moves over the ground.
func _init(figure: EventInstance.Figure, where: WhereSheIs, row: EventDef, course: RouteSpec,
		navigator: Navigator, mover: Mover) -> void:
	_figure = figure
	_where = where
	_row = row
	_vehicle = row.vehicle_ground()
	_course = course
	_navigator = navigator
	_mover = mover

## One tick of a plain mobile row that walks its route: not while it holds still through its
## telegraph, nor once it has parked.
##
## Overrides EventBehaviour.step.
func step(delta: float) -> void:
	if _figure.walks().size() > 1 and not _figure.is_telegraphing_still() \
			and not _figure.has_parked():
		advance(delta)

## Walks `delta` seconds of its route at its route's speed.
func advance(delta: float) -> void:
	if _steps_into_the_doorway(delta):
		return
	if _bump != null and _bump.steps_back(delta):
		return
	if _queue != null and _queue.holds_still(delta):
		return
	var path := _figure.walks()
	# Movement starts when the telegraph does, so an approaching siren is audible and
	# visible while it is still far away — which is what makes the warning usable.
	var walked := _course.speed() * delta if _berth == null else _berth.pace(_course.speed(), delta) * delta
	_figure.walk_on(walked)
	if _berth != null:
		_berth.drives(walked)
	var remaining := _figure.travelled()
	# **A beat rather than a journey.** The distance covered is folded back and forth over
	# the route, so the same walk up and down happens for ever and the end of the path is never
	# reached — which is what stops a fixture that moves from departing like something that was
	# passing through. Folded rather than reset, so streaming it out and back in resumes it mid-beat
	# exactly as `restore()` promises.
	var back := false
	if _course.paces_a_beat():
		var beat := length()
		if beat <= 0.0:
			return
		var cycle := fmod(_figure.travelled(), beat * 2.0)
		back = cycle > beat
		remaining = beat * 2.0 - cycle if back else cycle
	for i in range(1, path.size()):
		var segment := path[i] - path[i - 1]
		var segment_length := segment.length()
		if remaining <= segment_length:
			var heading := segment.normalized() if _back == null else _back.facing(path, i, remaining)
			# Facing the way it is actually walking. Without this a man pacing a pavement moons
			# along it backwards for half of every beat, which is worse than not moving at all.
			if back:
				heading = -heading
			_figure.turn_to(heading)
			_keep_to(path[i - 1] + segment.normalized() * remaining, delta)
			return
		remaining -= segment_length
	# Its end, a door or the start of a further leg, is come to on its route and not beside it.
	if _bump != null and not _course.paces_a_beat() and _bump.goes_back_to(path[path.size() - 1]):
		return
	if not _keep_to(path[path.size() - 1], delta):
		return
	if _course.paces_a_beat():
		return
	if _has_come_to_the_door():
		return
	if _goes_on():
		return
	# A mobile event that has driven off the end of its route is done, whatever its
	# nominal duration says — and it keeps going until it is out of sight, rather than stopping
	# dead on the pavement she is walking down. See `EventInstance._end_its_route()`.
	_figure.end_its_route()

## **Moves this figure to `on_the_route`, the point its route has reached, through the navigator**:
## the whole way where nothing solid stands between (`Navigator.move_to()`), which is every frame of
## a route checked before it was accepted. Where a solid put down since stands in the way, a figure
## that paces a beat holds where it is until the beat brings the point back to its side, and any
## other has come to the end of its route there (`EventInstance._end_its_route()`), leaving from it the way every route
## that runs out leaves. Answers whether it reached the point.
##
## One she has bumped into goes as far beside its route as it has stepped (`EventBump.beside()`), and nowhere on
## a tick it has to walk back to it. A car goes as far beside it as it keeps over for her (`EventCarBerth`).
func _keep_to(on_the_route: Vector2, delta: float) -> bool:
	if _berth != null:
		_berth.faces(_figure.heading())
		on_the_route += _berth.beside()
	if _bump != null:
		var beside := _bump.beside(on_the_route, delta)
		if beside == Vector2.INF:
			return false
		if beside != on_the_route:
			_figure.arrive_at(beside)
			return true
	var reached: Vector2 = _navigator.move_to(_figure.place(), on_the_route, _mover)
	_figure.arrive_at(reached)
	if reached == on_the_route:
		return true
	if not _course.paces_a_beat() and not _is_given_a_way_again():
		_figure.end_its_route()
	return false

## **Makes this figure one that goes in at a door** (`EventInstance.go_in_at()`): `way_in` says
## which ground is the door and gives it a way again where ground shuts on the one it walks, and it
## queues at `holds`' huts as a walker does.
func go_in_at(way_in: WayIn, holds: DoorHolds) -> void:
	_way_in = way_in
	_queue = EventDoorQueue.new(_figure, holds)

## Has it walk as far beside its route as `bump` says, told as its event is composed.
func step_aside_by(bump: EventBump) -> void:
	_bump = bump

## Has it go past her at the curb as `berth` says, told as its car is made.
func keep_over_by(berth: EventCarBerth) -> void:
	_berth = berth

## Has its back follow its middle as `back` says, told as its car is made.
func pull_its_back_by(back: TrailingBack) -> void:
	_back = back

## Where its route is beside it: where it is, for all but a car that keeps over.
func _on_its_route() -> Vector2:
	return _figure.place() if _berth == null else _figure.place() - _berth.beside()

## Gives back the hut it stands in the line of, if any: a way out of the world is one too.
func let_go_of_the_hut() -> void:
	if _queue != null:
		_queue.let_go()

## **Whether the figure has come to its door**: its route has ended on the door's ground, and it
## starts to step into the doorway (or is gone at once, for a door with no step).
func _has_come_to_the_door() -> bool:
	if _way_in == null or not _way_in.is_at_the_door(_figure.place()):
		return false
	_into_the_doorway = _way_in.into_the_door(_figure.place())
	if _into_the_doorway == Vector2.INF:
		_figure.goes_in()
	return true

## **One tick of the step into the doorway**, by hand since the door's own tile is not ground it
## walks on: toward the point in it at its walking pace, and gone on arriving there. Answers whether
## it is stepping.
func _steps_into_the_doorway(delta: float) -> bool:
	if _into_the_doorway == Vector2.INF:
		return false
	var step := _course.speed() * delta
	var here := _figure.place()
	_figure.turn_to((_into_the_doorway - here).normalized())
	_figure.walk_on(step)
	var next := here.move_toward(_into_the_doorway, step)
	_figure.arrive_at(next)
	if next == _into_the_doorway:
		_figure.goes_in()
	return true

## **Whether a figure stopped on its way is given another from where it stands**: only one that
## goes in at a door, whose way is asked again of the ground as it is now, a bounded number of
## times (`REROUTES`). Where no way is found it ends its route, as every route cut short does.
func _is_given_a_way_again() -> bool:
	if _way_in == null or _reroutes >= REROUTES:
		return false
	_reroutes += 1
	var way := _way_in.way_from(_figure.place())
	if way.size() < 2:
		return false
	_figure.walk_anew(way)
	return true

## **Makes its route one worked out as it goes** (`WayOn`), told by whoever sends its row ahead of her
## (`EventInstance.go_on_by()`).
func go_on_by(way_on: WayOn) -> void:
	_way_on = way_on

## **Whether it was given a further leg at the end of its route**: only where its route is worked out
## as it goes, and only while she could be watching it, within `Tuning.OUT_OF_SIGHT`, so a row she
## has left behind ends its route out of her sight and goes.
func _goes_on() -> bool:
	if _way_on == null:
		return false
	var her: Vector2 = _where.at()
	if her == Vector2.INF or _figure.place().distance_to(her) > Tuning.OUT_OF_SIGHT:
		return false
	var leg := _way_on.next_leg(_row, _on_its_route(), _figure.heading(), her)
	if leg.size() < 2:
		return false
	_figure.walk_further(leg)
	return true

## **The way it will drive from `at`, where it is**, for whoever asks what is on it (`DrivenWay`): what is left of its route,
## its corners with it, up to `sees` px in all, and straight on past the end of a route it does not stop at. A beat turns
## round at its end and goes back over it.
##
## It turns onto a street where the route comes along one that crosses the last it went along, from there on until it has
## gone `leaves_after` px down it: so long it is still coming out of the junction it turned in.
func its_way(at: Vector2, sees: float, leaves_after: float) -> DrivenWay:
	var way := DrivenWay.new(_vehicle)
	var points := _figure.walks().duplicate()
	var left := _figure.travelled()
	if _course.paces_a_beat():
		left = fmod(left, maxf(1.0, length() * 2.0))
		for i in range(points.size() - 2, -1, -1):
			points.append(points[i])
	var was := Vector2.ZERO
	var heading := _figure.heading()
	var from := at if _berth == null else at - _berth.beside()
	var swings_on := 0.0
	for i in range(1, points.size()):
		var leg := points[i - 1].distance_to(points[i])
		if leg <= 0.0:
			continue
		var along := points[i - 1].direction_to(points[i])
		if maxf(absf(along.x), absf(along.y)) > 0.99:
			if was != Vector2.ZERO and absf(along.dot(was)) < 0.5 and left <= leaves_after:
				way.turns_onto(absf(along.y) > absf(along.x))
			was = along
		if left < leg:
			heading = along
			if _back == null or _back.is_straight(points, i, maxf(left, 0.0)):
				_lay(way, from, heading, leg - maxf(left, 0.0))
			else:
				swings_on = _lay_a_swing(way, points, i, maxf(left, 0.0), swings_on)
			from = points[i]
			if way.length() >= sees:
				return way
		left -= leg
	_lay(way, from, heading, 0.0 if _course.parks_where_it_arrives() else sees - way.length())
	return way

## Lays what is left of the piece of its route that ends at `points[piece]`, `on` px along it, as places it goes through
## (`DrivenWay.passes()`), facing off its way at each. The first is `first` px further on, and the answer is how far into the
## next piece the next one is.
func _lay_a_swing(way: DrivenWay, points: PackedVector2Array, piece: int, on: float, first: float) -> float:
	var leg := points[piece - 1].distance_to(points[piece])
	var along := points[piece - 1].direction_to(points[piece])
	var here := on + first
	while here < leg:
		way.passes(points[piece - 1] + along * here, _back.facing(points, piece, here))
		here += DrivenWay.PLACES_EVERY
	return here - leg

func _lay(way: DrivenWay, from: Vector2, heading: Vector2, length: float) -> void:
	if _berth == null:
		way.goes_straight(from, heading, length)
	else:
		_berth.lay(way, from, heading, length)

## The length of the whole route, in px.
func length() -> float:
	var path := _figure.walks()
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i].distance_to(path[i - 1])
	return total
