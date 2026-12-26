class_name PtShaped
extends RefCounted
## A trial of the plan's shape: the question split over the classes it has today, each keeping its own rule, with what is the
## same for a whole question worked out once, no small object made in it, and each rule's innermost sums written out in the one
## method that owns them. Same sums in the same order as WayPastHer. Throwaway.

## HerGround, with how she goes in it and what is asked of it over and over worked out as it is made.
class Her extends RefCounted:
	var _at: Vector2
	var _pram_at: Vector2
	var _pram_radius: float
	var _going: Vector2
	var _has_pram: bool
	var _pram_off: float
	var _reach: float
	var _faces: Vector2

	func _init(at: Vector2, pram_at: Vector2, pram_radius: float, going: Vector2) -> void:
		_at = at
		_pram_at = pram_at
		_pram_radius = pram_radius
		_going = going
		_has_pram = pram_at != Vector2.INF
		_pram_off = at.distance_to(pram_at) if _has_pram else 0.0
		_reach = maxf(Tuning.PLAYER_BODY_RADIUS, _pram_off + pram_radius) if _has_pram else Tuning.PLAYER_BODY_RADIUS
		_faces = at.direction_to(pram_at) if _has_pram else Vector2.ZERO

	func middle() -> Vector2:
		return _at

	func has_stroller() -> bool:
		return _has_pram

	func stroller() -> Vector2:
		return _pram_at

	func stroller_radius() -> float:
		return _pram_radius

	func reach() -> float:
		return _reach

	func going() -> Vector2:
		return _going

	func seconds_to_reach(way: float, toward: Vector2) -> float:
		var turned := absf((_faces if _has_pram else toward).angle_to(toward))
		var pace := clampf(_going.dot(toward), 0.0, Tuning.RUN_SPEED)
		var quickness := Tuning.quickness(_going, toward)
		var now := maxf(Tuning.PLAYER_BODY_RADIUS, _pram_off * cos(maxf(0.0, turned)) + _pram_radius) if _has_pram else Tuning.PLAYER_BODY_RADIUS
		if now >= way:
			return 0.0
		var speeds_for := (Tuning.RUN_SPEED - pace) / quickness
		var speeding_covers := (pace + Tuning.RUN_SPEED) * 0.5 * speeds_for
		var soonest := _seconds_to_cover(way - _reach, pace, quickness, speeds_for, speeding_covers)
		var latest := _seconds_to_cover(way - now, pace, quickness, speeds_for, speeding_covers)
		for _halving in 6:
			var between := (soonest + latest) * 0.5
			var speeding := minf(between, speeds_for)
			var reaches := pace * speeding + quickness * speeding * speeding * 0.5 + Tuning.RUN_SPEED * (between - speeding)
			if _has_pram:
				reaches += maxf(Tuning.PLAYER_BODY_RADIUS, _pram_off * cos(maxf(0.0, turned - HerGround.TURNS_AT * between)) + _pram_radius)
			else:
				reaches += Tuning.PLAYER_BODY_RADIUS
			if reaches >= way:
				latest = between
			else:
				soonest = between
		return soonest

	func _seconds_to_cover(way: float, pace: float, quickness: float, speeds_for: float, speeding_covers: float) -> float:
		if way <= 0.0:
			return 0.0
		if way >= speeding_covers:
			return speeds_for + (way - speeding_covers) / Tuning.RUN_SPEED
		return (sqrt(pace * pace + 2.0 * quickness * way) - pace) / quickness

## DrivenWay.Piece as the vehicle on one stretch of its way: its ground as seen there is worked out once, as it is laid.
class Stretch extends RefCounted:
	var _from: Vector2
	var _heading: Vector2
	var _length: float
	var _begins: float
	var _angle: float
	var _core: Vector2
	var _half: Vector2
	var _rounding: float
	var _touched := -1.0

	func lies(from: Vector2, heading: Vector2, length: float, begins: float, core: Vector2, rounding: float) -> void:
		_from = from
		_heading = heading
		_length = length
		_begins = begins
		_angle = heading.angle()
		_core = core
		_half = core + Vector2(rounding, rounding)
		_rounding = rounding
		_touched = -1.0

	func begins_after() -> float:
		return _begins

	func length() -> float:
		return _length

	func over(ground: Rect2) -> Vector2:
		var along := _heading.abs()
		var reaches := Vector2(along.x * _half.x + along.y * _half.y, along.y * _half.x + along.x * _half.y)
		if _length == 0.0:
			return Vector2.ZERO if Rect2(ground.position - reaches, ground.size + reaches * 2.0).has_point(_from) else Vector2(0.0, -1.0)
		var enters := 0.0
		var leaves := _length
		var low := ground.position.x - reaches.x
		var high := ground.end.x + reaches.x
		if absf(_heading.x) < 0.001:
			if _from.x <= low or _from.x >= high:
				return Vector2(0.0, -1.0)
		else:
			var one := (low - _from.x) / _heading.x
			var other := (high - _from.x) / _heading.x
			enters = maxf(enters, minf(one, other))
			leaves = minf(leaves, maxf(one, other))
		low = ground.position.y - reaches.y
		high = ground.end.y + reaches.y
		if absf(_heading.y) < 0.001:
			if _from.y <= low or _from.y >= high:
				return Vector2(0.0, -1.0)
		else:
			var one := (low - _from.y) / _heading.y
			var other := (high - _from.y) / _heading.y
			enters = maxf(enters, minf(one, other))
			leaves = minf(leaves, maxf(one, other))
		return Vector2(enters, leaves)

	## Where its nose is level with her, between `over`'s two.
	func level_with(her: Her, over: Vector2) -> float:
		return clampf((her.middle() - _from).dot(_heading) - _half.x + _half.y, over.x, over.y)

	func is_past(on: float, her: Her) -> bool:
		var at := _from + _heading * on
		var rear := -_core.x - _rounding
		return (her.middle() - at).rotated(-_angle).x < rear \
				and (not her.has_stroller() or (her.stroller() - at).rotated(-_angle).x < rear)

	func gap_between(first: float, last: float, her: Her, reaches: float) -> float:
		var middle := her.middle()
		return (_from + _heading * clampf((middle - _from).dot(_heading), first, last)).distance_to(middle) - reaches - her.reach()

	## How far she is from all it covers between `first` and `last`, her whole reach off: no less than she has to go.
	func far_from(first: float, last: float, her: Her) -> float:
		var off := her.middle() - _from
		var along := off.dot(_heading)
		return Vector2(maxf(0.0, maxf(first - _half.x - along, along - last - _half.x)),
				maxf(0.0, absf(off.dot(_heading.orthogonal())) - _half.y)).length() - her.reach() - VehicleTouch.TOUCHES_WITHIN

	func seconds_until_touched(on: float, her: Her) -> float:
		var at := _from + _heading * on
		var middle := her.middle()
		var local := (middle - at).rotated(-_angle)
		var touches := _side(local, Tuning.PLAYER_BODY_RADIUS)
		if touches != 2 and her.has_stroller():
			touches = maxi(touches, _side((her.stroller() - at).rotated(-_angle), her.stroller_radius()))
		if touches == 1:
			return INF
		var nearest := at + local.clamp(-_core, _core).rotated(_angle) - middle
		return her.seconds_to_reach(nearest.length() - _rounding - VehicleTouch.TOUCHES_WITHIN, nearest.normalized())

	func place_touched(her: Her) -> float:
		if _touched < 0.0:
			_touched = seconds_until_touched(0.0, her)
		return _touched

	func seconds_until_in_front(on: float, her: Her) -> float:
		var at := _from + _heading * on
		var middle := her.middle()
		var nearest := at + (middle - at).rotated(-_angle).clamp(Vector2(0.0, -_core.y), _core).rotated(_angle) - middle
		return her.seconds_to_reach(nearest.length() - _rounding - VehicleTouch.TOUCHES_WITHIN, nearest.normalized())

	func _side(local: Vector2, radius: float) -> int:
		var beyond := local.abs() - _core
		var outside := beyond.max(Vector2.ZERO).length()
		if (outside if outside > 0.0 else minf(0.0, maxf(beyond.x, beyond.y))) - _rounding - radius > VehicleTouch.TOUCHES_WITHIN:
			return 0
		return 1 if local.x < -_core.x - _rounding else 2

	func strikes(at_her: Vector2, radius: float) -> bool:
		return _side((at_her - _from).rotated(-_angle), radius) == 2

	func comes_against(at_her: Vector2, radius: float, within: float) -> bool:
		var local := (at_her - _from).rotated(-_angle)
		var reach := _rounding + radius + VehicleTouch.TOUCHES_WITHIN
		var beside := maxf(0.0, absf(local.y) - _core.y)
		if beside > reach or local.x < -_core.x - _rounding:
			return false
		var round_of_it := sqrt(reach * reach - beside * beside)
		return local.x >= -_core.x - round_of_it and maxf(0.0, local.x - _core.x - round_of_it) <= within

	## Where she and her stroller go within SEES_HER_COME past it where it stands: two places a step.
	func where_she_walks(her: Her, reaches: float) -> PackedVector2Array:
		var walked := PackedVector2Array()
		var going := her.going()
		var middle := her.middle()
		var pram := her.stroller()
		var has_pram := her.has_stroller()
		var pram_radius := her.stroller_radius()
		var way := going.length() * VehicleTouch.SEES_HER_COME
		var slides := _is_within(middle, pram, has_pram, pram_radius, way + reaches)
		for _step in VehicleTouch.WALKS_IN_STEPS:
			var to := middle + going * (VehicleTouch.SEES_HER_COME / VehicleTouch.WALKS_IN_STEPS)
			if has_pram:
				pram = pram + (to - middle)
			middle = to
			if slides:
				for circle in 2 if has_pram else 1:
					var local := ((pram if circle == 1 else middle) - _from).rotated(-_angle)
					var beyond := local.abs() - _core
					var outside := beyond.max(Vector2.ZERO).length()
					var into := (outside if outside > 0.0 else minf(0.0, maxf(beyond.x, beyond.y))) - _rounding - (pram_radius if circle == 1 else Tuning.PLAYER_BODY_RADIUS)
					if into < 0.0:
						to = middle - VehicleTouch._straight_out(local, _core).rotated(_angle) * into
						if has_pram:
							pram = pram + (to - middle)
						middle = to
			walked.append(middle)
			walked.append(pram)
		return walked

	func _is_within(middle: Vector2, pram: Vector2, has_pram: bool, pram_radius: float, way: float) -> bool:
		return _from.distance_to(middle) <= way + Tuning.PLAYER_BODY_RADIUS or has_pram and _from.distance_to(pram) <= way + pram_radius

	func comes_within(her: Her, way: float) -> bool:
		return _is_within(her.middle(), her.stroller(), her.has_stroller(), her.stroller_radius(), way)

	func walks_off(her: Her) -> bool:
		var side := _heading.orthogonal()
		var off := (her.middle() - _from).dot(side)
		return maxf(0.0, absf(off) - _half.y - her.reach() - VehicleTouch.TOUCHES_WITHIN) > 0.0 and off * her.going().dot(side) > 0.0

## DrivenWay laid for a vehicle, its stretches kept from one laying to the next.
class Way extends RefCounted:
	var _vehicle: VehicleFootprint
	var _reach: float
	var _kept: Array[Stretch] = []
	var _pieces: Array[Stretch] = []
	var _count := 0
	var _length := 0.0
	var _arcs := Rect2()
	var _has_arcs := false
	var _onto_up := false
	var _onto_across := false
	var _core_of := Vector2.INF
	var _core := Vector2.ZERO

	func _init(vehicle: VehicleFootprint) -> void:
		_vehicle = vehicle
		_reach = vehicle.reach()

	func begin() -> void:
		_pieces.clear()
		_count = 0
		_length = 0.0
		_has_arcs = false
		_onto_up = false
		_onto_across = false

	func goes_straight(from: Vector2, heading: Vector2, length: float) -> void:
		if heading != _core_of:
			_core_of = heading
			_core = _vehicle.core_extents(heading)
		if _count == _kept.size():
			_kept.append(Stretch.new())
		var piece := _kept[_count]
		piece.lies(from, heading, length, _length, _core, _vehicle._rounding)
		_pieces.append(piece)
		_count += 1
		_length += length

	func passes(at: Vector2, heading: Vector2) -> void:
		_arcs = _arcs.expand(at) if _has_arcs else Rect2(at, Vector2.ZERO)
		_has_arcs = true
		goes_straight(at, heading, 0.0)
		_length += DrivenWay.PLACES_EVERY

	func turns_onto(runs_up: bool) -> void:
		_onto_up = _onto_up or runs_up
		_onto_across = _onto_across or not runs_up

	func is_turning_onto(runs_up: bool) -> bool:
		return _onto_up if runs_up else _onto_across

	func reach() -> float:
		return _reach

	func length() -> float:
		return _length

	func here() -> Stretch:
		return _pieces[0]

	func pieces_near(ground: Rect2) -> Array[Stretch]:
		if not _has_arcs or _arcs.grow(_reach).intersects(ground):
			return _pieces
		var straight: Array[Stretch] = []
		for piece in _pieces:
			if piece._length > 0.0:
				straight.append(piece)
		return straight

	func touches(middle: Vector2, her: Her, pram: Vector2, road: float) -> bool:
		var has_pram := her.has_stroller()
		for piece in _pieces:
			var left := minf(piece._length, road - piece._begins)
			if left < 0.0:
				return false
			if piece.comes_against(middle, Tuning.PLAYER_BODY_RADIUS, left) or has_pram and piece.comes_against(pram, her.stroller_radius(), left):
				return true
		return false

var _pace := INF
var _holds := false
var _has_no_pace := false
var _room := INF
var _may_set_off := true

func pace() -> float:
	return _pace

func room() -> float:
	return _room

func holds_before_the_junction() -> bool:
	return _holds

func may_set_off() -> bool:
	return _may_set_off

func ask_to_set_off(way: Way, her: Her, road: float) -> void:
	_may_set_off = not _meets_her(way, her, road)

static func _meets_her(way: Way, her: Her, road: float) -> bool:
	if way.touches(her.middle(), her, her.stroller(), road):
		return true
	var pace := her.going().length()
	if not VehicleTouch.moves(pace):
		return false
	var here := way.here()
	var walked := here.where_she_walks(her, way.reach())
	var comes_to_it := here.comes_within(her, pace * VehicleTouch.SEES_HER_COME + way.reach() + VehicleTouch.TOUCHES_WITHIN)
	var steps := walked.size() >> 1
	for i in steps:
		if comes_to_it and (here.strikes(walked[2 * i], Tuning.PLAYER_BODY_RADIUS)
				or her.has_stroller() and here.strikes(walked[2 * i + 1], her.stroller_radius())) \
				or (i % 3 == 2 or i == steps - 1) and way.touches(walked[2 * i], her, walked[2 * i + 1], road):
			return true
	return false

## `own` is the fastest it would go with nobody there: a pace of hers above that is none.
static func of(way: Way, brakes: WayPastHer.Brakes, her: Her, crossings: Array[HerCrossing], grounds: Array[Rect2], own := INF) -> PtShaped:
	var answer := PtShaped.new()
	var steps_out := false
	for i in crossings.size():
		answer._ask(way, brakes, her, crossings[i], grounds[i], own)
		steps_out = steps_out or crossings[i].steps_out()
	if not steps_out and brakes.slowest() > 0.0 and (answer._has_no_pace or answer._pace < brakes.slowest()) \
			and not _meets_her(way, her, way.length()):
		answer._pace = maxf(answer._pace, brakes.slowest())
		answer._has_no_pace = false
	answer._holds = answer._holds or answer._has_no_pace
	return answer

## Whether she leaves it its own pace over a stretch from `road` px on, `far` px from all it covers there: she is not there
## before it stood, or it has not come so far. `SPARE` is what the halvings may be off by.
static func _leaves_it_its_pace(brakes: WayPastHer.Brakes, far: float, road: float, hers_in: float, own: float) -> bool:
	var there := maxf(hers_in, far / Tuning.RUN_SPEED)
	if there <= WayPastHer.NOTICES_WITHIN:
		return false
	var stands := brakes.stands_in(there)
	return (stands >= own + 10.0 or brakes.stands_within(road) >= own) and brakes.comes_down_to(stands, road) >= own

func _ask(way: Way, brakes: WayPastHer.Brakes, her: Her, crossing: HerCrossing, ground: Rect2, own: float) -> void:
	var leans_over := crossing.ground().grow(her.reach() + WayPastHer.STANDS_SHORT)
	var pieces := way.pieces_near(leans_over)
	var comes_over_it := INF
	for piece in pieces:
		var over := piece.over(ground)
		if over.x <= over.y:
			comes_over_it = piece.begins_after() + over.x
			break
	if comes_over_it == INF:
		return
	var hers_in := crossing.seconds_until_hers(way.is_turning_onto(crossing.runs_up()))
	if hers_in == INF or hers_in > 0.0 and brakes.stands_in(hers_in) >= WayPastHer.FASTEST:
		return
	var sooner_no := -1.0
	var to_it := crossing.nearest_to(her.middle()) - her.middle()
	if own == INF:
		sooner_no = maxf(hers_in, 0.0 if to_it == Vector2.ZERO \
				else her.seconds_to_reach(maxf(0.0, to_it.length() - her.reach()), to_it.normalized()))
	else:
		hers_in = maxf(hers_in, (to_it.length() - 2.0 * her.reach()) / Tuning.RUN_SPEED)
	var is_past_her := true
	var has_no_pace := false
	var goes_on_at := 0.0
	for piece in pieces:
		var is_a_place := piece.length() == 0.0
		var begins := piece.begins_after()
		if is_a_place and begins < goes_on_at:
			continue
		var over := piece.over(leans_over)
		if over.x > over.y:
			continue
		var past := piece.is_past(over.x, her)
		var level := piece.level_with(her, over)
		if own < INF:
			if _leaves_it_its_pace(brakes, piece.far_from(over.x, over.y if past else level, her), begins + over.x, hers_in, own):
				is_past_her = is_past_her and past
				continue
			if sooner_no < 0.0:
				sooner_no = maxf(crossing.seconds_until_hers(way.is_turning_onto(crossing.runs_up())), 0.0 if to_it == Vector2.ZERO \
						else her.seconds_to_reach(maxf(0.0, to_it.length() - her.reach()), to_it.normalized()))
		if past:
			_pace = minf(_pace, _before_she_is_in_front(piece, over, brakes, her, sooner_no))
			continue
		is_past_her = false
		var gap := piece.gap_between(over.x, level, her, way.reach())
		if gap > 0.0 and brakes.stands_in(gap / Tuning.RUN_SPEED) >= WayPastHer.FASTEST:
			continue
		var soonest := maxf(sooner_no, piece.place_touched(her) if is_a_place else piece.seconds_until_touched(level, her))
		has_no_pace = has_no_pace or soonest <= WayPastHer.NOTICES_WITHIN
		var stands := brakes.stands_in(soonest)
		_pace = minf(_pace, brakes.comes_down_to(stands, begins + level))
		if is_a_place:
			var needs := brakes.stands_after(minf(_pace, WayPastHer.FASTEST))
			goes_on_at = begins + (soonest - needs) * WayPastHer.NEARS_HER_AT if soonest < INF else 0.0
		elif maxf(stands, brakes.stands_within(begins + over.x)) < minf(_pace, WayPastHer.FASTEST):
			_pace = minf(_pace, _tightest(piece, over.x, level, stands, brakes, her, sooner_no))
	if is_past_her or crossing.seconds_until_hers(way.is_turning_onto(crossing.runs_up())) > 0.0:
		return
	_holds = _holds or crossing.wants_to_cross()
	_has_no_pace = _has_no_pace or has_no_pace
	if crossing.steps_out() and not way.here().walks_off(her):
		_room = minf(_room, maxf(0.0, comes_over_it - WayPastHer.STANDS_SHORT))

static func _tightest(piece: Stretch, first: float, last: float, stands_at_last: float, brakes: WayPastHer.Brakes, her: Her, sooner_no: float) -> float:
	var near := first
	var far := last
	var before := piece.begins_after()
	if stands_at_last >= brakes.stands_within(before + far):
		return stands_at_last
	for _halving in WayPastHer.HALVINGS if far > near else 0:
		var between := (near + far) * 0.5
		if brakes.stands_in(maxf(sooner_no, piece.seconds_until_touched(between, her))) >= brakes.stands_within(before + between):
			near = between
		else:
			far = between
	return brakes.stands_within(before + near)

static func _before_she_is_in_front(piece: Stretch, over: Vector2, brakes: WayPastHer.Brakes, her: Her, sooner_no: float) -> float:
	var near := over.x
	var far := over.y
	var before := piece.begins_after()
	if brakes.stands_in(maxf(sooner_no, piece.seconds_until_in_front(far, her))) >= brakes.stands_within(before + far):
		return INF
	for _halving in WayPastHer.HALVINGS if far > near else 0:
		var between := (near + far) * 0.5
		if brakes.stands_in(maxf(sooner_no, piece.seconds_until_in_front(between, her))) >= brakes.stands_within(before + between):
			near = between
		else:
			far = between
	return brakes.stands_within(before + near)
