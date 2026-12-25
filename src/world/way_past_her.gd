class_name WayPastHer
extends RefCounted
## **What she means to a vehicle on the way it will drive from here** (`DrivenWay`), worked out once a tick and read by all
## that hold it: how fast it may go (`pace()`), whether it holds before the junction (`holds_before_the_junction()`), and
## how far it may go for somebody on the road in front of it (`room()`).
##
## **One question: could she touch it at a place of its way before it could stand?** It is asked of the ground she may go
## over (`HerCrossing`), never of a street, a light or a turn: a way over none of that ground is free, and over some of it
## counts whichever way the vehicle came. For each of her grounds, a place is reached no sooner than she can touch the
## vehicle there, no sooner than she can be on that ground, and no sooner than she has the right to it.
##
## **The pace alone keeps her from being struck by a vehicle that drives.** The hold is the courtesy: a wrong one costs
## time.
##
## **One that stands asks another question: does its way touch her where she is, or where she walks to next?** Then it
## does not set off (`may_set_off()`), and no right and no light is in that: a vehicle that stood for her on the paint
## must not start into her because her light has changed (inbox #2575 in frosty-elk). It asks where she is and goes, never
## where she could be, so somebody at the curb holds no green.

## How long a vehicle takes to notice that she has stepped off the curb, in seconds: the physics tick between her step and
## its brake, and one more that the ticks round the two ways up by.
const NOTICES_WITHIN := 2.0 / 30.0

## How a vehicle comes down from its speed.
class Brakes extends RefCounted:
	var _hard: float
	var _gently: float
	var _crawl: float

	## At `hard` px/s² at the most, `gently` as it means to, and from `crawl` px/s to a stand at once.
	func _init(hard: float, gently: float, crawl: float) -> void:
		_hard = hard
		_gently = gently
		_crawl = crawl

	## The fastest it stands from in `seconds`, noticing her included; nothing where there is no time for more.
	func stands_in(seconds: float) -> float:
		return _crawl + _hard * (seconds - NOTICES_WITHIN) if seconds > NOTICES_WITHIN else 0.0

	## The speed it stands from at once, the slowest it goes past her at.
	func slowest() -> float:
		return _crawl

	## In how many seconds it stands from `speed`, noticing her included.
	func stands_after(speed: float) -> float:
		return NOTICES_WITHIN + maxf(0.0, speed - _crawl) / _hard

	## The fastest it stands from within `road` px, noticing her included.
	func stands_within(road: float) -> float:
		if road <= 0.0:
			return 0.0
		var notices := _hard * NOTICES_WITHIN
		return sqrt(notices * notices + _crawl * _crawl + 2.0 * _hard * road) - notices

	## The speed it may have `road` px before it goes at `speed`, coming down gently.
	func comes_down_to(speed: float, road: float) -> float:
		return sqrt(speed * speed + 2.0 * _gently * road)

## A vehicle that stands from any speed on the tick it needs to: it needs `drives_on` px to notice her, and no more. Its pace
## is all or nothing, but for one that goes past somebody at the curb at a crawl, to which it comes down gently.
class StandsAtOnce extends Brakes:
	var _drives_on: float

	func _init(drives_on: float, gently := 0.0, crawl := 0.0) -> void:
		super(0.0, gently, crawl)
		_drives_on = drives_on

	## Overrides WayPastHer.Brakes.stands_in.
	func stands_in(seconds: float) -> float:
		return INF if seconds > NOTICES_WITHIN else 0.0

	## Overrides WayPastHer.Brakes.stands_after.
	func stands_after(_speed: float) -> float:
		return NOTICES_WITHIN

	## Overrides WayPastHer.Brakes.stands_within.
	func stands_within(road: float) -> float:
		return INF if road > _drives_on else 0.0

	## Overrides WayPastHer.Brakes.comes_down_to.
	func comes_down_to(speed: float, road: float) -> float:
		if _crawl > 0.0 and speed <= 0.0 and road > _drives_on:
			return super(_crawl, road - _drives_on)
		return maxf(speed, stands_within(road))

## How much sooner she could touch a vehicle a px further round its arc, at the most, turned about into px along it for a
## second: its middle goes on a px, its nose swings with it, and she runs.
const NEARS_HER_AT := Tuning.RUN_SPEED / 2.0
## How often the place of a straight piece that holds its pace down most is looked for by halves: to less than 2 px of a
## crosswalk's depth.
const HALVINGS := 6
## How far short of the ground she walks over it stands, in px.
const STANDS_SHORT := 6.0

## The speed past which nothing here holds a vehicle: the fastest car's.
const FASTEST := Tuning.CAR_SPEED.y

var _pace := INF
var _holds := false
## Whether she could touch it at a place of its way before it could stand from any speed there.
var _has_no_pace := false
var _room := INF
var _may_set_off := true
var _is_worked_out := false
## What `_touched_at()` worked out, by place.
var _touched: Dictionary[DrivenWay.Piece, float] = {}

## Whether a way was asked for it (`of()`), as against an answer that needed none.
func is_worked_out() -> bool:
	return _is_worked_out

## The fastest it may go now, in px/s, `INF` for as fast as it likes.
func pace() -> float:
	return _pace

## Whether it does not drive into the junction before it: she wants to cross ground it goes over, or stands so that it has
## no pace past her at all.
func holds_before_the_junction() -> bool:
	return _holds

## How far it may go for somebody on the road in front of it or walking to it, in px, `INF` for nobody.
func room() -> float:
	return _room

## Whether it may begin to move, or to go faster where it goes slowly: not while its way touches her, for as long as she is
## there (`ask_to_set_off()`).
func may_set_off() -> bool:
	return _may_set_off

## The answer for a vehicle behind another that stands, short of anywhere she could be: it stays out of the junction, and
## nothing of her holds it yet.
static func behind_one_that_stands() -> WayPastHer:
	var answer := WayPastHer.new()
	answer._holds = true
	return answer

## Asks for a vehicle that stands, or has only begun to move, at the beginning of `way`: whether within its first `road` px
## it touches `her` where she is, or where she is within `VehicleTouch.SEES_HER_COME`, `going` as she does.
func ask_to_set_off(way: DrivenWay, touch: VehicleTouch, her: HerGround, going: Vector2, road: float) -> void:
	_may_set_off = not _meets_her(way, touch, her, going, road)

## Whether a vehicle at the beginning of `way` touches `her` within its first `road` px, where she is or where she walks to
## within `VehicleTouch.SEES_HER_COME`, `going` as she does.
static func _meets_her(way: DrivenWay, touch: VehicleTouch, her: HerGround, going: Vector2, road: float) -> bool:
	if way.touches(touch, her, road):
		return true
	var here := way.pieces()[0]
	var walked := touch.where_she_walks(here.place(0.0), here.heading(), her, going)
	var comes_to_it := not touch.is_out_of_reach(here.place(0.0), her, going.length() * VehicleTouch.SEES_HER_COME, VehicleTouch.TOUCHES_WITHIN)
	for i in walked.size():
		# She walks into it where it stands within any of the steps; its way is wider than several of them.
		if comes_to_it and touch.side_touched(here.place(0.0), here.heading(), walked[i]) == VehicleTouch.Touched.FRONT_OR_SIDE \
				or (i % WALKS_PAST_ITS_WAY == WALKS_PAST_ITS_WAY - 1 or i == walked.size() - 1) and way.touches(touch, walked[i], road):
			return true
	return false

## How many of the steps she walks (`VehicleTouch.where_she_walks()`) its way is asked about once: at a run she covers less
## in them than a vehicle and she are wide.
const WALKS_PAST_ITS_WAY := 3

## The answer for a vehicle that drives `way`, whose ground is `touch`'s and which comes down by `brakes`, with `her` on the
## ground she is on, `going` as she does, and the `crossings` near her.
static func of(way: DrivenWay, touch: VehicleTouch, brakes: Brakes, her: HerGround, going: Vector2,
		crossings: Array[HerCrossing]) -> WayPastHer:
	var answer := WayPastHer.new()
	answer._is_worked_out = true
	var steps_out := false
	for crossing in crossings:
		answer._ask(way, touch, brakes, her, going, crossing)
		steps_out = steps_out or crossing.steps_out()
	# **It goes past somebody at the curb whom its way leaves clear, as slowly as it goes at all**: she could touch it there
	# by stepping out, and does not. Held by what she could do, it would stand for as long as she does.
	if not steps_out and brakes.slowest() > 0.0 and (answer._has_no_pace or answer._pace < brakes.slowest()) \
			and not _meets_her(way, touch, her, going, way.length()):
		answer._pace = maxf(answer._pace, brakes.slowest())
		answer._has_no_pace = false
	answer._holds = answer._holds or answer._has_no_pace
	return answer

func _ask(way: DrivenWay, touch: VehicleTouch, brakes: Brakes, her: HerGround, going: Vector2,
		crossing: HerCrossing) -> void:
	var ground := crossing.ground_with(her)
	var comes_over_it := INF
	# She may lean over the edge of it, so a vehicle still coming to it counts from as far off as her ground reaches.
	var leans_over := crossing.ground().grow(her.reach() + STANDS_SHORT)
	var pieces := way.pieces_near(leans_over, touch.reach())
	for piece in pieces:
		var over := piece.over(ground, touch.half_extents(piece.heading()))
		if over.x <= over.y:
			comes_over_it = piece.begins_after() + over.x
			break
	if comes_over_it == INF:
		return
	var hers_in := crossing.seconds_until_hers(way.is_turning_onto(crossing.runs_up()))
	if hers_in == INF:
		return
	# Hers so late that the fastest car stands in time: nothing of it holds anybody yet.
	if hers_in > 0.0 and brakes.stands_in(hers_in) >= FASTEST:
		return
	var to_it := crossing.nearest_to(her.middle()) - her.middle()
	var sooner_no := maxf(hers_in, 0.0 if to_it == Vector2.ZERO \
			else her.seconds_to_reach(maxf(0.0, to_it.length() - her.reach()), to_it.normalized(), going))
	var is_past_her := true
	var has_no_pace := false
	# How far along its way the places of an arc begin that can hold it down more than those before did.
	var goes_on_at := 0.0
	for piece in pieces:
		var is_a_place := piece.length() == 0.0
		if is_a_place and piece.begins_after() < goes_on_at:
			continue
		var half := touch.half_extents(piece.heading())
		var over := piece.over(leans_over, half)
		if over.x > over.y:
			continue
		# It goes past her nearest as its nose comes level with her, and no nearer after that.
		var level := clampf((her.middle() - piece.place(0.0)).dot(piece.heading()) - half.x + half.y, over.x, over.y)
		if touch.is_past(piece.place(over.x), piece.heading(), her):
			_pace = minf(_pace, _before_she_is_in_front(piece, over, touch, brakes, her, going, sooner_no))
			continue
		is_past_her = false
		if _is_too_far_off(piece, over.x, level, touch, brakes, her):
			continue
		var soonest := maxf(sooner_no, _touched_at(piece, touch, her, going)) if is_a_place \
				else _seconds_at(piece, level, touch, her, going, sooner_no)
		has_no_pace = has_no_pace or soonest <= NOTICES_WITHIN
		_pace = minf(_pace, brakes.comes_down_to(brakes.stands_in(soonest), piece.begins_after() + level))
		if is_a_place:
			var needs := brakes.stands_after(minf(_pace, FASTEST))
			goes_on_at = piece.begins_after() + (soonest - needs) * NEARS_HER_AT if soonest < INF else 0.0
		elif maxf(brakes.stands_in(soonest), brakes.stands_within(piece.begins_after() + over.x)) < minf(_pace, FASTEST):
			_pace = minf(_pace, _tightest(piece, over.x, level, soonest, touch, brakes, her, going, sooner_no))
	if is_past_her or hers_in > 0.0:
		return
	_holds = _holds or crossing.wants_to_cross()
	_has_no_pace = _has_no_pace or has_no_pace
	if crossing.steps_out() and not _walks_off(way, touch, her, going):
		_room = minf(_room, maxf(0.0, comes_over_it - STANDS_SHORT))

## Whether she is so far from every place between `first` and `last` px along `piece` that the fastest car stands before she
## could be there at a run.
static func _is_too_far_off(piece: DrivenWay.Piece, first: float, last: float, touch: VehicleTouch, brakes: Brakes,
		her: HerGround) -> bool:
	var level := clampf((her.middle() - piece.place(0.0)).dot(piece.heading()), first, last)
	var gap := piece.place(level).distance_to(her.middle()) - touch.reach() - her.reach()
	return gap > 0.0 and brakes.stands_in(gap / Tuning.RUN_SPEED) >= FASTEST

## The least seconds before she could touch it at one place of an arc, with nothing said of her right: worked out once for
## all her crosswalks.
func _touched_at(place: DrivenWay.Piece, touch: VehicleTouch, her: HerGround, going: Vector2) -> float:
	if not _touched.has(place):
		_touched[place] = _seconds_at(place, 0.0, touch, her, going, 0.0)
	return _touched[place]

## The least seconds before she could touch it `on` px along `piece`, and no sooner than `sooner_no`.
static func _seconds_at(piece: DrivenWay.Piece, on: float, touch: VehicleTouch, her: HerGround, going: Vector2,
		sooner_no: float) -> float:
	var at := piece.place(on)
	if touch.side_touched(at, piece.heading(), her) == VehicleTouch.Touched.BACK:
		return INF
	return maxf(sooner_no, touch.seconds_until_touched(at, piece.heading(), her, going))

## The speed it may have for every place between `first` and `last` px along `piece`: at each it stands before she could
## touch it there, or has not come so far. She is there sooner the further on it is, and it stands sooner the nearer, so
## the place that holds it down most is where the two meet. `at_last` are the seconds at `last`.
static func _tightest(piece: DrivenWay.Piece, first: float, last: float, at_last: float, touch: VehicleTouch, brakes: Brakes, her: HerGround,
		going: Vector2, sooner_no: float) -> float:
	var near := first
	var far := last
	var before := piece.begins_after()
	if brakes.stands_in(at_last) >= brakes.stands_within(before + far):
		return brakes.stands_in(at_last)
	for _halving in HALVINGS if far > near else 0:
		var between := (near + far) * 0.5
		if brakes.stands_in(_seconds_at(piece, between, touch, her, going, sooner_no)) >= brakes.stands_within(before + between):
			near = between
		else:
			far = between
	return brakes.stands_within(before + near)

## The speed it may have with her behind it from the first of the places `over` along `piece` on: she runs faster than any
## car drives, so it stands before she could be in front of its middle, or it is off that ground by then.
static func _before_she_is_in_front(piece: DrivenWay.Piece, over: Vector2, touch: VehicleTouch, brakes: Brakes, her: HerGround,
		going: Vector2, sooner_no: float) -> float:
	var near := over.x
	var far := over.y
	if _stands_before_her(piece, far, touch, brakes, her, going, sooner_no):
		return INF
	for _halving in HALVINGS if far > near else 0:
		var between := (near + far) * 0.5
		if _stands_before_her(piece, between, touch, brakes, her, going, sooner_no):
			near = between
		else:
			far = between
	return brakes.stands_within(piece.begins_after() + near)

## Whether, coming to a stand `on` px along `piece`, it stands before she could be in front of its middle there.
static func _stands_before_her(piece: DrivenWay.Piece, on: float, touch: VehicleTouch, brakes: Brakes, her: HerGround,
		going: Vector2, sooner_no: float) -> bool:
	var there := maxf(sooner_no, touch.seconds_until_in_front(piece.place(on), piece.heading(), her, going))
	return brakes.stands_in(there) >= brakes.stands_within(piece.begins_after() + on)

## Whether she goes away from its line where it is, clear of its side already.
static func _walks_off(way: DrivenWay, touch: VehicleTouch, her: HerGround, going: Vector2) -> bool:
	var here := way.pieces()[0]
	var side := here.heading().orthogonal()
	return touch.clear_beside(here.place(0.0), here.heading(), her) > 0.0 \
			and (her.middle() - here.place(0.0)).dot(side) * going.dot(side) > 0.0
