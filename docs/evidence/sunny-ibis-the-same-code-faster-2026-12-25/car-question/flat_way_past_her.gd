class_name FlatWayPastHer
extends RefCounted
## WayPastHer's question as one object with its numbers in packed arrays and its own fields, and one call for a place where
## the classes make some 25: the same sums in the same order. A trial of what the calls cost.
const NOTICES := 2.0 / 30.0
const RUN := Tuning.RUN_SPEED
const NEARS := Tuning.RUN_SPEED / 2.0
const SHORT := 6.0
const FASTEST := Tuning.CAR_SPEED.y
const BODY := Tuning.PLAYER_BODY_RADIUS
const TURNS_AT := 12.0
const SEES := 0.6
var _vehicle := Vector2.ZERO
var _rounding := 0.0
var _up := 1.0
var _reach := 0.0
var _hard := 0.0
var _gently := 0.0
var _crawl := 0.0
var _count := 0
var _from := PackedVector2Array()
var _head := PackedVector2Array()
var _long := PackedFloat64Array()
var _begins := PackedFloat64Array()
var _core := PackedVector2Array()
var _half := PackedVector2Array()
var _touched := PackedFloat64Array()
var _length := 0.0
var _arcs := Rect2()
var _has_arcs := false
var _onto_up := false
var _onto_across := false
var _at := Vector2.ZERO
var _pram := Vector2.INF
var _pram_radius := 0.0
var _has_pram := false
var _her_reach := 0.0
var _pram_off := 0.0
var _faces := Vector2.ZERO
var _going := Vector2.ZERO
var _going_way := Vector2.ZERO
var _grounds: Array[Rect2] = []
var _runs_up := PackedByteArray()
var _hers_in := PackedFloat64Array()
var _wants := PackedByteArray()
var _on_it := PackedByteArray()
var _pace := INF
var _room := INF
var _holds := false
var _has_no_pace := false
var _may_set_off := true

func use_vehicle(core: Vector2, rounding: float, up: float, hard: float, gently: float, crawl: float) -> void:
	_vehicle = core
	_rounding = rounding
	_up = up
	_reach = core.length() + rounding
	_hard = hard
	_gently = gently
	_crawl = crawl

func begin() -> void:
	_from.clear()
	_head.clear()
	_long.clear()
	_begins.clear()
	_core.clear()
	_half.clear()
	_touched.clear()
	_grounds.clear()
	_runs_up.clear()
	_hers_in.clear()
	_wants.clear()
	_on_it.clear()
	_length = 0.0
	_has_arcs = false
	_onto_up = false
	_onto_across = false
	_pace = INF
	_room = INF
	_holds = false
	_has_no_pace = false
	_may_set_off = true

func goes_straight(from: Vector2, heading: Vector2, length: float) -> void:
	var pace := heading.length() / Vector2(heading.x, heading.y / _up).length() if heading != Vector2.ZERO else 1.0
	var core := Vector2(_vehicle.x * pace, _vehicle.y * (1.0 * _up) / pace)
	_from.append(from)
	_head.append(heading)
	_long.append(length)
	_begins.append(_length)
	_core.append(core)
	_half.append(core + Vector2(_rounding, _rounding))
	_touched.append(-1.0)
	_length += length

func passes(at: Vector2, heading: Vector2) -> void:
	_arcs = _arcs.expand(at) if _has_arcs else Rect2(at, Vector2.ZERO)
	_has_arcs = true
	goes_straight(at, heading, 0.0)
	_length += DrivenWay.PLACES_EVERY

func turns_onto(runs_up: bool) -> void:
	_onto_up = _onto_up or runs_up
	_onto_across = _onto_across or not runs_up

func length() -> float:
	return _length

func her_at(at: Vector2, pram: Vector2, pram_radius: float, going: Vector2) -> void:
	_at = at
	_pram = pram
	_pram_radius = pram_radius
	_has_pram = pram != Vector2.INF
	_pram_off = at.distance_to(pram) if _has_pram else 0.0
	_her_reach = maxf(BODY, _pram_off + pram_radius) if _has_pram else BODY
	_faces = at.direction_to(pram) if _has_pram else Vector2.ZERO
	_going = going
	_going_way = going.normalized()

func comes_near(ground: Rect2, runs_up: bool, hers_in: float, wants: bool, is_on_it: bool) -> void:
	_grounds.append(ground)
	_runs_up.append(1 if runs_up else 0)
	_hers_in.append(hers_in)
	_wants.append(1 if wants else 0)
	_on_it.append(1 if is_on_it else 0)

func pace() -> float:
	return _pace

func room() -> float:
	return _room

func holds_before_the_junction() -> bool:
	return _holds

func may_set_off() -> bool:
	return _may_set_off

## HerGround.seconds_to_reach(), with its three calls a halving written in.
func _to_reach(way: float, toward: Vector2) -> float:
	var turned := absf((_faces if _has_pram else toward).angle_to(toward))
	var pace := clampf(_going.dot(toward), 0.0, RUN)
	var quickness := Tuning.ACCELERATION if _going == Vector2.ZERO \
			else lerpf(Tuning.FRICTION, Tuning.ACCELERATION, maxf(_going_way.dot(toward.normalized()), 0.0))
	var now := maxf(BODY, _pram_off * cos(maxf(0.0, turned)) + _pram_radius) if _has_pram else BODY
	if now >= way:
		return 0.0
	var speeds_for := (RUN - pace) / quickness
	var speeding_covers := (pace + RUN) * 0.5 * speeds_for
	var left := way - _her_reach
	var soonest := 0.0
	if left > 0.0:
		soonest = speeds_for + (left - speeding_covers) / RUN if left >= speeding_covers \
				else (sqrt(pace * pace + 2.0 * quickness * left) - pace) / quickness
	left = way - now
	var latest := 0.0
	if left > 0.0:
		latest = speeds_for + (left - speeding_covers) / RUN if left >= speeding_covers \
				else (sqrt(pace * pace + 2.0 * quickness * left) - pace) / quickness
	for _halving in 6:
		var between := (soonest + latest) * 0.5
		var speeding := minf(between, speeds_for)
		var covered := pace * speeding + quickness * speeding * speeding * 0.5 + RUN * (between - speeding)
		if covered + (maxf(BODY, _pram_off * cos(maxf(0.0, turned - TURNS_AT * between)) + _pram_radius) if _has_pram else BODY) >= way:
			latest = between
		else:
			soonest = between
	return soonest

## Whether her circle at `middle`, `radius` round it, touches the vehicle at `at` turned by `angle`: 0 no, 1 its back, 2 its front
## or side.
func _side(middle: Vector2, radius: float, at: Vector2, angle: float, core: Vector2) -> int:
	var local := (middle - at).rotated(-angle)
	var beyond := local.abs() - core
	var outside := beyond.max(Vector2.ZERO).length()
	if (outside if outside > 0.0 else minf(0.0, maxf(beyond.x, beyond.y))) - _rounding - radius > 1.0:
		return 0
	return 1 if local.x < -core.x - _rounding else 2

## WayPastHer._seconds_at() for piece `i`, `on` px along it.
func _seconds(i: int, on: float, sooner_no: float) -> float:
	var heading := _head[i]
	var at := _from[i] + heading * on
	var core := _core[i]
	var angle := heading.angle()
	var local := (_at - at).rotated(-angle)
	var beyond := local.abs() - core
	var outside := beyond.max(Vector2.ZERO).length()
	var touches := 0
	if (outside if outside > 0.0 else minf(0.0, maxf(beyond.x, beyond.y))) - _rounding - BODY <= 1.0:
		touches = 1 if local.x < -core.x - _rounding else 2
	if _has_pram and touches != 2:
		touches = maxi(touches, _side(_pram, _pram_radius, at, angle, core))
	if touches == 1:
		return INF
	var nearest := at + local.clamp(-core, core).rotated(angle) - _at
	return maxf(sooner_no, _to_reach(nearest.length() - _rounding - 1.0, nearest.normalized()))

func _over(i: int, ground: Rect2) -> Vector2:
	var heading := _head[i]
	var from := _from[i]
	var half := _half[i]
	var along := heading.abs()
	var reaches := Vector2(along.x * half.x + along.y * half.y, along.y * half.x + along.x * half.y)
	if _long[i] == 0.0:
		return Vector2.ZERO if Rect2(ground.position - reaches, ground.size + reaches * 2.0).has_point(from) else Vector2(0.0, -1.0)
	var enters := 0.0
	var leaves := _long[i]
	var low := ground.position.x - reaches.x
	var high := ground.end.x + reaches.x
	if absf(heading.x) < 0.001:
		if from.x <= low or from.x >= high:
			return Vector2(0.0, -1.0)
	else:
		var one := (low - from.x) / heading.x
		var other := (high - from.x) / heading.x
		enters = maxf(enters, minf(one, other))
		leaves = minf(leaves, maxf(one, other))
	low = ground.position.y - reaches.y
	high = ground.end.y + reaches.y
	if absf(heading.y) < 0.001:
		if from.y <= low or from.y >= high:
			return Vector2(0.0, -1.0)
	else:
		var one := (low - from.y) / heading.y
		var other := (high - from.y) / heading.y
		enters = maxf(enters, minf(one, other))
		leaves = minf(leaves, maxf(one, other))
	return Vector2(enters, leaves)

func _stands_in(seconds: float) -> float:
	return _crawl + _hard * (seconds - NOTICES) if seconds > NOTICES else 0.0

func _stands_within(road: float) -> float:
	if road <= 0.0:
		return 0.0
	var notices := _hard * NOTICES
	return sqrt(notices * notices + _crawl * _crawl + 2.0 * _hard * road) - notices

func _stands_before_her(i: int, on: float, sooner_no: float) -> bool:
	var core := _core[i]
	var heading := _head[i]
	var at := _from[i] + heading * on
	var angle := heading.angle()
	var nearest := at + (_at - at).rotated(-angle).clamp(Vector2(0.0, -core.y), core).rotated(angle) - _at
	return _stands_in(maxf(sooner_no, _to_reach(nearest.length() - _rounding - 1.0, nearest.normalized()))) >= _stands_within(_begins[i] + on)

func _before_she_is_in_front(i: int, over: Vector2, sooner_no: float) -> float:
	var near := over.x
	var far := over.y
	if _stands_before_her(i, far, sooner_no):
		return INF
	for _halving in 6 if far > near else 0:
		var between := (near + far) * 0.5
		if _stands_before_her(i, between, sooner_no):
			near = between
		else:
			far = between
	return _stands_within(_begins[i] + near)

func _tightest(i: int, first: float, last: float, at_last: float, sooner_no: float) -> float:
	var near := first
	var far := last
	var before := _begins[i]
	if _stands_in(at_last) >= _stands_within(before + far):
		return _stands_in(at_last)
	for _halving in 6 if far > near else 0:
		var between := (near + far) * 0.5
		if _stands_in(_seconds(i, between, sooner_no)) >= _stands_within(before + between):
			near = between
		else:
			far = between
	return _stands_within(before + near)

func ask() -> void:
	var steps_out := false
	for which in _grounds.size():
		_ask(which)
		steps_out = steps_out or _on_it[which] == 1
	if not steps_out and _crawl > 0.0 and (_has_no_pace or _pace < _crawl) and not _meets_her(_length):
		_pace = maxf(_pace, _crawl)
		_has_no_pace = false
	_holds = _holds or _has_no_pace

func ask_to_set_off(road: float) -> void:
	_may_set_off = not _meets_her(road)

func _ask(which: int) -> void:
	var bare := _grounds[which]
	var ground := bare
	var up := _runs_up[which] == 1
	if _on_it[which] == 1:
		var along := Vector2.DOWN if up else Vector2.RIGHT
		var middle := _at.clamp(bare.position, bare.end) * (Vector2.ONE - along) + _at * along
		ground = ground.expand(middle - along * BODY).expand(middle + along * BODY)
		if _has_pram:
			middle = _pram.clamp(bare.position, bare.end) * (Vector2.ONE - along) + _pram * along
			ground = ground.expand(middle - along * _pram_radius).expand(middle + along * _pram_radius)
	var comes_over_it := INF
	var leans_over := bare.grow(_her_reach + SHORT)
	var with_places := not _has_arcs or _arcs.grow(_reach).intersects(leans_over)
	var count := _from.size()
	for i in count:
		if not with_places and _long[i] == 0.0:
			continue
		var over := _over(i, ground)
		if over.x <= over.y:
			comes_over_it = _begins[i] + over.x
			break
	if comes_over_it == INF:
		return
	var hers_in := 0.0 if (_onto_up if up else _onto_across) else _hers_in[which]
	if hers_in == INF or hers_in > 0.0 and _stands_in(hers_in) >= FASTEST:
		return
	var to_it := _at.clamp(bare.position, bare.end) - _at
	var sooner_no := maxf(hers_in, 0.0 if to_it == Vector2.ZERO else _to_reach(maxf(0.0, to_it.length() - _her_reach), to_it.normalized()))
	var is_past_her := true
	var no_pace := false
	var goes_on_at := 0.0
	for i in count:
		var is_a_place := _long[i] == 0.0
		var begins := _begins[i]
		if is_a_place and (not with_places or begins < goes_on_at):
			continue
		var over := _over(i, leans_over)
		if over.x > over.y:
			continue
		var heading := _head[i]
		var from := _from[i]
		var core := _core[i]
		var half := _half[i]
		var ahead := (_at - from).dot(heading)
		var level := clampf(ahead - half.x + half.y, over.x, over.y)
		var first := from + heading * over.x
		var angle := heading.angle()
		var rear := -core.x - _rounding
		if (_at - first).rotated(-angle).x < rear and (not _has_pram or (_pram - first).rotated(-angle).x < rear):
			_pace = minf(_pace, _before_she_is_in_front(i, over, sooner_no))
			continue
		is_past_her = false
		var gap := (from + heading * clampf(ahead, over.x, level)).distance_to(_at) - _reach - _her_reach
		if gap > 0.0 and _stands_in(gap / RUN) >= FASTEST:
			continue
		var soonest := 0.0
		if is_a_place:
			if _touched[i] < 0.0:
				_touched[i] = _seconds(i, 0.0, 0.0)
			soonest = maxf(sooner_no, _touched[i])
		else:
			soonest = _seconds(i, level, sooner_no)
		no_pace = no_pace or soonest <= NOTICES
		var stands := _crawl + _hard * (soonest - NOTICES) if soonest > NOTICES else 0.0
		_pace = minf(_pace, sqrt(stands * stands + 2.0 * _gently * (begins + level)))
		if is_a_place:
			var needs := NOTICES + maxf(0.0, minf(_pace, FASTEST) - _crawl) / _hard
			goes_on_at = begins + (soonest - needs) * NEARS if soonest < INF else 0.0
		elif maxf(stands, _stands_within(begins + over.x)) < minf(_pace, FASTEST):
			_pace = minf(_pace, _tightest(i, over.x, level, soonest, sooner_no))
	if is_past_her or hers_in > 0.0:
		return
	_holds = _holds or _wants[which] == 1
	_has_no_pace = _has_no_pace or no_pace
	if _on_it[which] == 1:
		var side := _head[0].orthogonal()
		var off := (_at - _from[0]).dot(side)
		if not (maxf(0.0, absf(off) - _half[0].y - _her_reach - 1.0) > 0.0 and off * _going.dot(side) > 0.0):
			_room = minf(_room, maxf(0.0, comes_over_it - SHORT))

func _way_touches(at_her: Vector2, pram: Vector2, road: float) -> bool:
	for i in _from.size():
		var left := minf(_long[i], road - _begins[i])
		if left < 0.0:
			return false
		var core := _core[i]
		var angle := _head[i].angle()
		for circle in 2 if _has_pram else 1:
			var local := ((pram if circle == 1 else at_her) - _from[i]).rotated(-angle)
			var reach := _rounding + (_pram_radius if circle == 1 else BODY) + 1.0
			var beside := maxf(0.0, absf(local.y) - core.y)
			if beside > reach or local.x < -core.x - _rounding:
				continue
			var round_of_it := sqrt(reach * reach - beside * beside)
			if local.x >= -core.x - round_of_it and maxf(0.0, local.x - core.x - round_of_it) <= left:
				return true
	return false

func _meets_her(road: float) -> bool:
	if _way_touches(_at, _pram, road):
		return true
	var pace := _going.length()
	if pace < 1.0:
		return false
	var at := _from[0]
	var core := _core[0]
	var angle := _head[0].angle()
	var nearest := at.distance_to(_at) - BODY
	if _has_pram:
		nearest = minf(nearest, at.distance_to(_pram) - _pram_radius)
	var slides := nearest <= pace * SEES + _reach
	var comes_to_it := nearest <= pace * SEES + _reach + 1.0
	var her := _at
	var pram := _pram
	for i in 10:
		var to := her + _going * (SEES / 10)
		if _has_pram:
			pram = pram + (to - her)
		her = to
		if slides:
			for circle in 2 if _has_pram else 1:
				var local := ((pram if circle == 1 else her) - at).rotated(-angle)
				var beyond := local.abs() - core
				var outside := beyond.max(Vector2.ZERO).length()
				var into := (outside if outside > 0.0 else minf(0.0, maxf(beyond.x, beyond.y))) - _rounding - (_pram_radius if circle == 1 else BODY)
				if into < 0.0:
					to = her - VehicleTouch._straight_out(local, core).rotated(angle) * into
					if _has_pram:
						pram = pram + (to - her)
					her = to
		if comes_to_it and (_side(her, BODY, at, angle, core) == 2 or _has_pram and _side(pram, _pram_radius, at, angle, core) == 2) \
				or (i % 3 == 2 or i == 9) and _way_touches(her, pram, road):
			return true
	return false
