"""count.py CHECKOUT: scratch counters for the design sunny-ibis-what-she-means-to-a-car. Counts, on a replayed walk
(tests/probes/lag_steps.gd), what each ask of WayPastHer answers and which early answer would have known it without the
way: E1 (no crossing is hers in time), E2 (nor can she be on one in time, and she wants none), E6 (or the car is still so
far from it that coming down gently is enough), E0 (its way is over none of her ground, by the box round its pieces), and for
one asked whether it sets off E7 (she is and stays clear of the band its sides sweep). It also sums the native us of the
parts of an ask. Run once on a clean tree; nothing here is for a build."""
import pathlib, sys
root = pathlib.Path(sys.argv[1]); src = root / 'src'
def sub(f, old, new):
    p = root / f; t = p.read_text(); assert t.count(old) == 1, (f, old, t.count(old)); p.write_text(t.replace(old, new))
W = 'src/world/way_past_her.gd'
sub(W, 'var _pace := INF\n', '''static var pt: Dictionary[String, int] = {}
static func n(key: String, by := 1) -> void:
	pt[key] = pt.get(key, 0) + by

var _pace := INF
''')
sub(W, '''	if comes_over_it == INF:
		return
''', '''	n("crossing.asked")
	if comes_over_it == INF:
		n("crossing.way_not_over_it")
		return
''')
sub(W, '''	if hers_in == INF:
		return
''', '''	if hers_in == INF:
		n("crossing.never_hers")
		return
''')
sub(W, '''	if hers_in > 0.0 and brakes.stands_in(hers_in) >= FASTEST:
		return
''', '''	if hers_in > 0.0 and brakes.stands_in(hers_in) >= FASTEST:
		n("crossing.hers_too_late")
		return
	n("crossing.pieces_looked_at")
''')
sub(W, '''	var at := piece.place(on)
	if touch.side_touched(at, piece.heading(), her) == VehicleTouch.Touched.BACK:''', '''	n("place.seconds_at")
	var at := piece.place(on)
	if touch.side_touched(at, piece.heading(), her) == VehicleTouch.Touched.BACK:''')
sub(W, '''	var there := maxf(sooner_no, touch.seconds_until_in_front''', '''	n("place.stands_before_her")
	var there := maxf(sooner_no, touch.seconds_until_in_front''')
sub(W, '''	_may_set_off = not _meets_her(way, touch, her, going, road)
''', '''	n("set_off.asked")
	_may_set_off = not _meets_her(way, touch, her, going, road)
	if not _may_set_off:
		n("set_off.may_not")
''')
H = 'src/her_ground.gd'
sub(H, '''	var faces := toward if _pram_at == Vector2.INF else _at.direction_to(_pram_at)
''', '''	WayPastHer.n("her.seconds_to_reach")
	var faces := toward if _pram_at == Vector2.INF else _at.direction_to(_pram_at)
''')
C = 'src/crowd/car_strategy.gd'
sub(C, """	_keep_over_for(her.ground(), her.going())
	var speed := _mover.speed()""", """	var _pt0 := Time.get_ticks_usec()
	_keep_over_for(her.ground(), her.going())
	var _pt1 := Time.get_ticks_usec()
	var speed := _mover.speed()""")
sub(C, """	var way := its_way()
	var answer := WayPastHer.of(way, _touch, _brakes, her.ground(), her.going(), near)
""", """	var _pt2 := Time.get_ticks_usec()
	var way := its_way()
	var _pt3 := Time.get_ticks_usec()
	var answer := WayPastHer.of(way, _touch, _brakes, her.ground(), her.going(), near)
	var _pt4 := Time.get_ticks_usec()
""")
sub(C, '''	if sets_off and answer.pace() > 0.0:
		answer.ask_to_set_off(way, _touch, her.ground(), her.going(), reach)
	return answer
''', '''	if sets_off and answer.pace() > 0.0:
		answer.ask_to_set_off(way, _touch, her.ground(), her.going(), reach)
	var _pt5 := Time.get_ticks_usec()
	WayPastHer.n("us.1keep_over", _pt1 - _pt0)
	WayPastHer.n("us.2filter", _pt2 - _pt1)
	WayPastHer.n("us.3way", _pt3 - _pt2)
	WayPastHer.n("us.4of", _pt4 - _pt3)
	WayPastHer.n("us.5set_off", _pt5 - _pt4)
	WayPastHer.n("us.all", _pt5 - _pt0)
	_pt_count(way, answer, her, near, sets_off, reach, _pt5 - _pt2)
	return answer

func _pt_count(way: DrivenWay, answer: WayPastHer, her: HerOnTheStreet, near: Array[HerCrossing], sets_off: bool, reach: float, took: int) -> void:
	var fastest := WayPastHer.FASTEST
	var quiet := answer.room() == INF and not answer.holds_before_the_junction() and answer.may_set_off()
	var bit := quiet and answer.pace() == INF
	var fast := quiet and answer.pace() >= fastest
	var effect := quiet and answer.pace() >= _lane.cruise_speed()
	var ground := her.ground()
	var e1 := true
	var e2 := true
	var e6 := true
	var e0 := true
	var e02 := true
	var e06 := true
	# The box round the middles of its pieces, and the furthest its ground reaches from one along each axis.
	var box := Rect2(way.pieces()[0].place(0.0), Vector2.ZERO)
	var reaches := Vector2.ZERO
	var clear := INF
	var same_side := true
	for piece in way.pieces():
		box = box.expand(piece.place(0.0)).expand(piece.place(piece.length()))
		var half := _touch.half_extents(piece.heading())
		var along := piece.heading().abs()
		reaches = reaches.max(Vector2(along.x * half.x + along.y * half.y, along.y * half.x + along.x * half.y))
		if piece.begins_after() <= reach:
			var side := piece.heading().orthogonal()
			for circle in ground.circles():
				var now := (Vector2(circle.x, circle.y) - piece.place(0.0)).dot(side)
				var then := (Vector2(circle.x, circle.y) + her.going() * VehicleTouch.SEES_HER_COME - piece.place(0.0)).dot(side)
				same_side = same_side and now * then > 0.0
				clear = minf(clear, minf(absf(now), absf(then)) - half.y - circle.z - VehicleTouch.TOUCHES_WITHIN)
	var e7 := clear > 0.0 and same_side
	for crossing in near:
		var whole := crossing.ground_with(ground)
		var zero := not Rect2(whole.position - reaches, whole.size + reaches * 2.0).intersects(box, true)
		var hers_in := crossing.seconds_until_hers(way.is_turning_onto(crossing.runs_up()))
		var one := hers_in == INF or (hers_in > 0.0 and _brakes.stands_in(hers_in) >= fastest)
		var to_it := crossing.nearest_to(ground.middle()) - ground.middle()
		var sooner := maxf(hers_in, 0.0 if to_it == Vector2.ZERO \\
				else ground.seconds_to_reach(maxf(0.0, to_it.length() - ground.reach()), to_it.normalized(), her.going()))
		var idle := not crossing.wants_to_cross() and not crossing.steps_out()
		var two := one or (idle and _brakes.stands_in(sooner) >= fastest)
		var lean := her.leans_over(crossing)
		var off := maxf(0.0, (_mover.position.clamp(lean.position, lean.end) - _mover.position).length() - _touch.reach())
		var six := two or (idle and sooner > WayPastHer.NOTICES_WITHIN \\
				and minf(_brakes.comes_down_to(_brakes.stands_in(sooner), off), _brakes.stands_within(off)) >= fastest)
		e1 = e1 and one
		e2 = e2 and two
		e6 = e6 and six
		e0 = e0 and zero
		e02 = e02 and (zero or two)
		e06 = e06 and (zero or six)
	var kind := "drives" if VehicleTouch.moves(_mover.speed()) else "stands"
	for early: Array in [["E0", e0], ["E0or2", e02], ["E0or6", e06]]:
		var skipped: bool = (early[1] as bool) and not near.is_empty() and (not sets_off or e7)
		WayPastHer.n("us.way_and_question." + (early[0] as String) + (".needs_no_way" if skipped else ".still_asked"), took)
	for key: String in ["all", kind, "turns" if _lane.turn() != null else "straight"]:
		var k := "ask." + key
		WayPastHer.n(k)
		WayPastHer.n(k + ".crossings", near.size())
		WayPastHer.n(k + ".pieces", way.pieces().size())
		if sets_off: WayPastHer.n(k + ".sets_off")
		if near.is_empty(): WayPastHer.n(k + ".no_crossing")
		if bit: WayPastHer.n(k + ".answers_nothing_to_the_bit")
		if fast: WayPastHer.n(k + ".answers_no_pace_under_the_fastest")
		if effect: WayPastHer.n(k + ".answers_nothing_it_feels")
		if sets_off and e7:
			WayPastHer.n(k + ".sets_off.E7_clear_of_its_band")
			if not answer.may_set_off():
				WayPastHer.n(k + ".sets_off.E7.BUT_MAY_NOT_SET_OFF")
		for early: Array in [["E1", e1], ["E2", e2], ["E6", e6], ["E0", e0], ["E0or2", e02], ["E0or6", e06]]:
			var name: String = k + "." + (early[0] as String)
			if not (early[1] as bool) or near.is_empty():
				continue
			WayPastHer.n(name)
			if sets_off and not e7:
				WayPastHer.n(name + ".but_sets_off_and_not_clear")
				continue
			WayPastHer.n(name + ".and_needs_no_way")
			if not bit: WayPastHer.n(name + ".not_nothing_to_the_bit")
			if not fast: WayPastHer.n(name + ".HAS_A_PACE_UNDER_THE_FASTEST")
			if not effect: WayPastHer.n(name + ".THE_CAR_FEELS_IT")
			if not quiet: WayPastHer.n(name + ".HOLDS_OR_ROOM")
''')
K = 'src/crowd/crowd.gd'
sub(K, '''		if agent.global_position.distance_squared_to(here) > reach:
			agent.lane().strategy().be_told_of_her(nobody)
''', '''		WayPastHer.n("crowd.car_ticks")
		if agent.global_position.distance_squared_to(here) > reach:
			WayPastHer.n("crowd.far")
			agent.lane().strategy().be_told_of_her(nobody)
''')
sub(K, '''	var asked := 0
	var standing := PackedInt32Array()
''', '''	WayPastHer.n("crowd.ticks")
	var asked := 0
	var standing := PackedInt32Array()
''')
sub(K, '''	strategy.be_told_of_her(answer)
	return answer.is_worked_out()''', '''	strategy.be_told_of_her(answer)
	WayPastHer.n("crowd.asked_worked_out" if answer.is_worked_out() else "crowd.asked_no_way_needed")
	return answer.is_worked_out()''')
P = 'tests/probes/lag_steps.gd'
sub(P, '''	print("[steps] she bumped into somebody %d times" % _bumps)
''', '''	print("[steps] she bumped into somebody %d times" % _bumps)
	var keys := WayPastHer.pt.keys()
	keys.sort()
	for key: String in keys:
		print("[pt] %-60s %d" % [key, WayPastHer.pt[key]])
''')
print('patched')
