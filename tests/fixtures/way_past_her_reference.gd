class_name WayPastHerReference
extends RefCounted
## **What she means to a vehicle on its way, with every number worked out where it is asked for**: the meaning of `WayPastHer`
## and of the sums it reaches (`HerGround`, `VehicleThere`, `DrivenWay`), written apart from them, which
## `tests/test_way_past_her_unchanged.gd` holds them to, to the bit. They work each number out once and keep it; here nothing
## is kept but what `_touched` is, so there is no value that could be a stale one or another place's.
##
## **A change of the rule is made here too**, or the suite fails: that is its price, since the question has no way of being
## asked without what it keeps. Order of the sums and all, since the last bit of a float is compared.
##
## What stays outside is handed in or read as it is: the vehicle's ground (`VehicleFootprint`), its brakes
## (`WayPastHer.Brakes`), her crosswalks (`HerCrossing`) and the settings.
##
## `met()` says which turnings an answer took, so that the suite can say how many of its cases take each.

## The ground she stands on.
class Her extends RefCounted:
	var _ground: HerGround
	var _at: Vector2
	var _pram_at: Vector2
	var _pram_radius: float

	func _init(at: Vector2, pram_at: Vector2, pram_radius: float) -> void:
		_ground = HerGround.new(at, pram_at, pram_radius)
		_at = at
		_pram_at = pram_at
		_pram_radius = pram_radius

	## The same ground for who is asked as in the game.
	func ground() -> HerGround:
		return _ground

	func circles() -> Array[Vector3]:
		var found: Array[Vector3] = [Vector3(_at.x, _at.y, Tuning.PLAYER_BODY_RADIUS)]
		if _pram_at != Vector2.INF:
			found.append(Vector3(_pram_at.x, _pram_at.y, _pram_radius))
		return found

	func middle() -> Vector2:
		return _at

	func reach() -> float:
		if _pram_at == Vector2.INF:
			return Tuning.PLAYER_BODY_RADIUS
		return maxf(Tuning.PLAYER_BODY_RADIUS, _at.distance_to(_pram_at) + _pram_radius)

	func moved_to(at: Vector2) -> Her:
		return Her.new(at, _pram_at + (at - _at) if _pram_at != Vector2.INF else Vector2.INF, _pram_radius)

	func seconds_to_reach(way: float, toward: Vector2, going: Vector2) -> float:
		var faces := toward if _pram_at == Vector2.INF else _at.direction_to(_pram_at)
		var turned := absf(faces.angle_to(toward))
		var pace := clampf(going.dot(toward), 0.0, Tuning.RUN_SPEED)
		var quickness := Tuning.quickness(going, toward)
		if _reaches_in(0.0, turned, pace, quickness) >= way:
			return 0.0
		# What she covers only grows, and turning adds no more than the rest of her reach: between when she would be there facing
		# that way already and when her ground is there as she faces now.
		var soonest := _seconds_to_cover(way - reach(), pace, quickness)
		var latest := _seconds_to_cover(way - _reaches_in(0.0, turned, pace, quickness), pace, quickness)
		for _halving in HerGround.HALVINGS:
			var middle_of_it := (soonest + latest) * 0.5
			if _reaches_in(middle_of_it, turned, pace, quickness) >= way:
				latest = middle_of_it
			else:
				soonest = middle_of_it
		return soonest

	func _seconds_to_cover(way: float, pace: float, quickness: float) -> float:
		if way <= 0.0:
			return 0.0
		var speeding := (Tuning.RUN_SPEED - pace) / quickness
		var covered := (pace + Tuning.RUN_SPEED) * 0.5 * speeding
		if way >= covered:
			return speeding + (way - covered) / Tuning.RUN_SPEED
		return (sqrt(pace * pace + 2.0 * quickness * way) - pace) / quickness

	func _reaches_in(seconds: float, turned: float, pace: float, quickness: float) -> float:
		var speeding := minf(seconds, (Tuning.RUN_SPEED - pace) / quickness)
		var covered := pace * speeding + quickness * speeding * speeding * 0.5 + Tuning.RUN_SPEED * (seconds - speeding)
		if _pram_at == Vector2.INF:
			return covered + Tuning.PLAYER_BODY_RADIUS
		var left := maxf(0.0, turned - HerGround.TURNS_AT * seconds)
		return covered + maxf(Tuning.PLAYER_BODY_RADIUS, _at.distance_to(_pram_at) * cos(left) + _pram_radius)

## The vehicle, asked with its place and heading each time.
class Touch extends RefCounted:
	var _footprint: VehicleFootprint
	var _rounding: float

	func _init(footprint: VehicleFootprint) -> void:
		_footprint = footprint
		_rounding = footprint.rounding()

	func side_touched(at: Vector2, heading: Vector2, her: Her) -> VehicleTouch.Touched:
		var found := VehicleTouch.Touched.NONE
		var core := _footprint.core_extents(heading)
		for circle in her.circles():
			var local := _seen_from(at, heading, circle)
			if _gap_to(local, circle.z, core) > VehicleTouch.TOUCHES_WITHIN:
				continue
			if not _is_behind(local, core):
				return VehicleTouch.Touched.FRONT_OR_SIDE
			found = VehicleTouch.Touched.BACK
		return found

	func where_she_walks(at: Vector2, heading: Vector2, her: Her, going: Vector2) -> Array[Her]:
		var walked: Array[Her] = []
		if not VehicleTouch.moves(going.length()):
			return walked
		var last := her
		var comes_to_it := not is_out_of_reach(at, her, going.length() * VehicleTouch.SEES_HER_COME, 0.0)
		for _step in VehicleTouch.WALKS_IN_STEPS:
			last = last.moved_to(last.middle() + going * (VehicleTouch.SEES_HER_COME / VehicleTouch.WALKS_IN_STEPS))
			if comes_to_it:
				last = _pushed_off(at, heading, last)
			walked.append(last)
		return walked

	func _pushed_off(at: Vector2, heading: Vector2, her: Her) -> Her:
		var off := her
		var core := _footprint.core_extents(heading)
		for i in her.circles().size():
			var circle := off.circles()[i]
			var local := _seen_from(at, heading, circle)
			var into := _gap_to(local, circle.z, core)
			if into < 0.0:
				var out := _straight_out(local, core)
				off = off.moved_to(off.middle() - out.rotated(heading.angle()) * into)
		return off

	func straight_on_until(at: Vector2, heading: Vector2, her: Her) -> float:
		var least := INF
		var core := _footprint.core_extents(heading)
		for circle in her.circles():
			var local := _seen_from(at, heading, circle)
			var reach := _rounding + circle.z + VehicleTouch.TOUCHES_WITHIN
			var beside := maxf(0.0, absf(local.y) - core.y)
			if beside > reach or _is_behind(local, core):
				continue
			# Its ground sweeps a band as wide as itself, with the round of its nose's corners in front.
			var round_of_it := sqrt(reach * reach - beside * beside)
			if local.x < -core.x - round_of_it:
				continue
			least = minf(least, maxf(0.0, local.x - core.x - round_of_it))
		return least

	func is_past(at: Vector2, heading: Vector2, her: Her) -> bool:
		var core := _footprint.core_extents(heading)
		for circle in her.circles():
			if not _is_behind(_seen_from(at, heading, circle), core):
				return false
		return true

	func seconds_until_touched(at: Vector2, heading: Vector2, her: Her, going: Vector2) -> float:
		var core := _footprint.core_extents(heading)
		return _seconds_until_against(-core, core, at, heading, her, going)

	func seconds_until_in_front(at: Vector2, heading: Vector2, her: Her, going: Vector2) -> float:
		var core := _footprint.core_extents(heading)
		return _seconds_until_against(Vector2(0.0, -core.y), core, at, heading, her, going)

	func _seconds_until_against(low: Vector2, high: Vector2, at: Vector2, heading: Vector2, her: Her, going: Vector2) -> float:
		var local := (her.middle() - at).rotated(-heading.angle())
		var nearest := at + local.clamp(low, high).rotated(heading.angle()) - her.middle()
		return her.seconds_to_reach(nearest.length() - _rounding - VehicleTouch.TOUCHES_WITHIN, nearest.normalized(), going)

	func clear_beside(at: Vector2, heading: Vector2, her: Her) -> float:
		var across := absf((her.middle() - at).dot(heading.orthogonal()))
		return maxf(0.0, across - _footprint.half_extents(heading).y - her.reach() - VehicleTouch.TOUCHES_WITHIN)

	func is_out_of_reach(at: Vector2, her: Her, way: float, within: float) -> bool:
		for circle in her.circles():
			if at.distance_to(Vector2(circle.x, circle.y)) <= way + _footprint.reach() + circle.z + within:
				return false
		return true

	func half_extents(heading: Vector2) -> Vector2:
		return _footprint.half_extents(heading)

	func reach() -> float:
		return _footprint.reach()

	func _seen_from(at: Vector2, heading: Vector2, circle: Vector3) -> Vector2:
		return (Vector2(circle.x, circle.y) - at).rotated(-heading.angle())

	func _gap_to(local: Vector2, radius: float, core: Vector2) -> float:
		var beyond := local.abs() - core
		var outside := beyond.max(Vector2.ZERO).length()
		return (outside if outside > 0.0 else minf(0.0, maxf(beyond.x, beyond.y))) - _rounding - radius

	static func _straight_out(local: Vector2, core: Vector2) -> Vector2:
		var away := local - local.clamp(-core, core)
		if away != Vector2.ZERO:
			return away.normalized()
		var left := core - local.abs()
		return Vector2(0.0, 1.0 if local.y >= 0.0 else -1.0) if left.y <= left.x else Vector2(1.0 if local.x >= 0.0 else -1.0, 0.0)

	func _is_behind(local: Vector2, core: Vector2) -> bool:
		return local.x < -core.x - _rounding

## The way, laid as `DrivenWay` is.
class Piece extends RefCounted:
	const NOWHERE := Vector2(0.0, -1.0)

	var _from: Vector2
	var _heading: Vector2
	var _length: float
	var _begins: float

	func _init(from: Vector2, heading: Vector2, length: float, begins: float) -> void:
		_from = from
		_heading = heading
		_length = length
		_begins = begins

	## How far along the whole way it begins, in px.
	func begins_after() -> float:
		return _begins

	func length() -> float:
		return _length

	func heading() -> Vector2:
		return _heading

	## Where the vehicle's middle is `on` px along this piece.
	func place(on: float) -> Vector2:
		return _from + _heading * on

	## Between which two places of this piece the vehicle's ground, `half` long and wide from its middle, is over `ground`,
	## in px along it; the second is below the first where it never is.
	func over(ground: Rect2, half: Vector2) -> Vector2:
		var along := _heading.abs()
		var reaches := Vector2(along.x * half.x + along.y * half.y, along.y * half.x + along.x * half.y)
		if _length == 0.0:
			return Vector2.ZERO if Rect2(ground.position - reaches, ground.size + reaches * 2.0).has_point(_from) else NOWHERE
		var enters := 0.0
		var leaves := _length
		for axis: int in 2:
			var low := ground.position[axis] - reaches[axis]
			var high := ground.end[axis] + reaches[axis]
			var step := _heading[axis]
			if absf(step) < 0.001:
				if _from[axis] <= low or _from[axis] >= high:
					return NOWHERE
				continue
			var one := (low - _from[axis]) / step
			var other := (high - _from[axis]) / step
			enters = maxf(enters, minf(one, other))
			leaves = minf(leaves, maxf(one, other))
		return Vector2(enters, leaves)

class Way extends RefCounted:
	var _pieces: Array[Piece] = []
	var _length := 0.0
	var _arcs := Rect2()
	var _turns_onto_up := false
	var _turns_onto_across := false

	func goes_straight(from: Vector2, heading: Vector2, length: float) -> void:
		_pieces.append(Piece.new(from, heading, length, _length))
		_length += length

	func passes(at: Vector2, heading: Vector2) -> void:
		_arcs = _arcs.expand(at) if _arcs.position != Vector2.ZERO else Rect2(at, Vector2.ZERO)
		_pieces.append(Piece.new(at, heading, 0.0, _length))
		_length += DrivenWay.PLACES_EVERY

	func turns_onto(runs_up: bool) -> void:
		_turns_onto_up = _turns_onto_up or runs_up
		_turns_onto_across = _turns_onto_across or not runs_up

	func is_turning_onto(runs_up: bool) -> bool:
		return _turns_onto_up if runs_up else _turns_onto_across

	func touches(touch: Touch, her: Her, road: float) -> bool:
		for piece in _pieces:
			var left := minf(piece.length(), road - piece.begins_after())
			if left < 0.0:
				return false
			if touch.straight_on_until(piece.place(0.0), piece.heading(), her) <= left:
				return true
		return false

	func pieces_near(ground: Rect2, half: float) -> Array[Piece]:
		if _arcs.position == Vector2.ZERO or _arcs.grow(half).intersects(ground):
			return _pieces
		return _pieces.filter(func(piece: Piece) -> bool: return piece.length() > 0.0)

	func length() -> float:
		return _length

	func pieces() -> Array[Piece]:
		return _pieces

var _pace := INF
var _holds := false
var _has_no_pace := false
var _room := INF
var _may_set_off := true
var _touched: Dictionary[Piece, float] = {}
var _met: Dictionary[StringName, bool] = {}

## Whether it came to `turning`: `behind` (she is behind it on a stretch), `tightest` (its pace is that of the place where the
## two meet), `no pace` (it has none at some place, whatever it is let go past at) or `passed over` (a place of an arc is not
## looked at for the one before it).
func met(turning: StringName) -> bool:
	return _met.has(turning)

func pace() -> float:
	return _pace

func holds_before_the_junction() -> bool:
	return _holds

func room() -> float:
	return _room

func may_set_off() -> bool:
	return _may_set_off

func ask_to_set_off(way: Way, touch: Touch, her: Her, going: Vector2, road: float) -> void:
	_may_set_off = not _meets_her(way, touch, her, going, road)

static func _meets_her(way: Way, touch: Touch, her: Her, going: Vector2, road: float) -> bool:
	if way.touches(touch, her, road):
		return true
	var here := way.pieces()[0]
	var walked := touch.where_she_walks(here.place(0.0), here.heading(), her, going)
	var comes_to_it := not touch.is_out_of_reach(here.place(0.0), her, going.length() * VehicleTouch.SEES_HER_COME, VehicleTouch.TOUCHES_WITHIN)
	for i in walked.size():
		# She walks into it where it stands within any of the steps; its way is wider than several of them.
		if comes_to_it and touch.side_touched(here.place(0.0), here.heading(), walked[i]) == VehicleTouch.Touched.FRONT_OR_SIDE \
				or (i % WayPastHer.WALKS_PAST_ITS_WAY == WayPastHer.WALKS_PAST_ITS_WAY - 1 or i == walked.size() - 1) and way.touches(touch, walked[i], road):
			return true
	return false

static func of(way: Way, touch: Touch, brakes: WayPastHer.Brakes, her: Her, going: Vector2,
		crossings: Array[HerCrossing]) -> WayPastHerReference:
	var answer := WayPastHerReference.new()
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

func _ask(way: Way, touch: Touch, brakes: WayPastHer.Brakes, her: Her, going: Vector2,
		crossing: HerCrossing) -> void:
	var ground := crossing.ground_with(her.ground())
	var comes_over_it := INF
	# She may lean over the edge of it, so a vehicle still coming to it counts from as far off as her ground reaches.
	var leans_over := crossing.ground().grow(her.reach() + WayPastHer.STANDS_SHORT)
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
	if hers_in > 0.0 and brakes.stands_in(hers_in) >= WayPastHer.FASTEST:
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
			_met[&"passed over"] = true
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
		has_no_pace = has_no_pace or soonest <= WayPastHer.NOTICES_WITHIN
		_pace = minf(_pace, brakes.comes_down_to(brakes.stands_in(soonest), piece.begins_after() + level))
		if is_a_place:
			var needs := brakes.stands_after(minf(_pace, WayPastHer.FASTEST))
			goes_on_at = piece.begins_after() + (soonest - needs) * WayPastHer.NEARS_HER_AT if soonest < INF else 0.0
		elif maxf(brakes.stands_in(soonest), brakes.stands_within(piece.begins_after() + over.x)) < minf(_pace, WayPastHer.FASTEST):
			_pace = minf(_pace, _tightest(piece, over.x, level, soonest, touch, brakes, her, going, sooner_no))
	if is_past_her or hers_in > 0.0:
		return
	_holds = _holds or crossing.wants_to_cross()
	_has_no_pace = _has_no_pace or has_no_pace
	if has_no_pace:
		_met[&"no pace"] = true
	if crossing.steps_out() and not _walks_off(way, touch, her, going):
		_room = minf(_room, maxf(0.0, comes_over_it - WayPastHer.STANDS_SHORT))

static func _is_too_far_off(piece: Piece, first: float, last: float, touch: Touch, brakes: WayPastHer.Brakes,
		her: Her) -> bool:
	var level := clampf((her.middle() - piece.place(0.0)).dot(piece.heading()), first, last)
	var gap := piece.place(level).distance_to(her.middle()) - touch.reach() - her.reach()
	return gap > 0.0 and brakes.stands_in(gap / Tuning.RUN_SPEED) >= WayPastHer.FASTEST

func _touched_at(place: Piece, touch: Touch, her: Her, going: Vector2) -> float:
	if not _touched.has(place):
		_touched[place] = _seconds_at(place, 0.0, touch, her, going, 0.0)
	return _touched[place]

static func _seconds_at(piece: Piece, on: float, touch: Touch, her: Her, going: Vector2,
		sooner_no: float) -> float:
	var at := piece.place(on)
	if touch.side_touched(at, piece.heading(), her) == VehicleTouch.Touched.BACK:
		return INF
	return maxf(sooner_no, touch.seconds_until_touched(at, piece.heading(), her, going))

func _tightest(piece: Piece, first: float, last: float, at_last: float, touch: Touch, brakes: WayPastHer.Brakes, her: Her,
		going: Vector2, sooner_no: float) -> float:
	var near := first
	var far := last
	var before := piece.begins_after()
	if brakes.stands_in(at_last) >= brakes.stands_within(before + far):
		return brakes.stands_in(at_last)
	_met[&"tightest"] = true
	for _halving in WayPastHer.HALVINGS if far > near else 0:
		var between := (near + far) * 0.5
		if brakes.stands_in(_seconds_at(piece, between, touch, her, going, sooner_no)) >= brakes.stands_within(before + between):
			near = between
		else:
			far = between
	return brakes.stands_within(before + near)

func _before_she_is_in_front(piece: Piece, over: Vector2, touch: Touch, brakes: WayPastHer.Brakes, her: Her,
		going: Vector2, sooner_no: float) -> float:
	var near := over.x
	var far := over.y
	_met[&"behind"] = true
	if _stands_before_her(piece, far, touch, brakes, her, going, sooner_no):
		return INF
	for _halving in WayPastHer.HALVINGS if far > near else 0:
		var between := (near + far) * 0.5
		if _stands_before_her(piece, between, touch, brakes, her, going, sooner_no):
			near = between
		else:
			far = between
	return brakes.stands_within(piece.begins_after() + near)

static func _stands_before_her(piece: Piece, on: float, touch: Touch, brakes: WayPastHer.Brakes, her: Her,
		going: Vector2, sooner_no: float) -> bool:
	var there := maxf(sooner_no, touch.seconds_until_in_front(piece.place(on), piece.heading(), her, going))
	return brakes.stands_in(there) >= brakes.stands_within(piece.begins_after() + on)

static func _walks_off(way: Way, touch: Touch, her: Her, going: Vector2) -> bool:
	var here := way.pieces()[0]
	var side := here.heading().orthogonal()
	return touch.clear_beside(here.place(0.0), here.heading(), her) > 0.0 \
			and (her.middle() - here.place(0.0)).dot(side) * going.dot(side) > 0.0
