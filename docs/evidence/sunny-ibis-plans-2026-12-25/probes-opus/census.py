"""census.py CHECKOUT: after the harness's patch.py --bare. A car asks WayPastHer as today; beside it the same is asked of the
shaped form and, where on, of the flat one, compared to the bit and timed; and a cheap look says whether she could mean anything to
it, held against the answer. Throwaway."""
import sys,pathlib,shutil
src=pathlib.Path(sys.argv[1])/'src'; here=pathlib.Path(__file__).parent
shutil.copy(here/'shaped.gd',src/'world/pt_shaped.gd')
shutil.copy(pathlib.Path(sys.argv[2]),src/'crowd/flat_way_past_her.gd')
def sub(f,o,n):
    p=src/f; t=p.read_text(); assert t.count(o)==1,(f,o,t.count(o)); p.write_text(t.replace(o,n))
C='crowd/car_strategy.gd'
sub(C,'''	if near.is_empty() and not sets_off:
		return WayPastHer.behind_one_that_stands() if queues else WayPastHer.new()
	var way := its_way()
	var answer := WayPastHer.of(way,''','''	if near.is_empty() and not sets_off:
		PT.count(&"q.near but nothing to ask")
		return WayPastHer.behind_one_that_stands() if queues else WayPastHer.new()
	var _pt_w := Time.get_ticks_usec()
	var way := its_way()
	PT.a(&"t.way", _pt_w)
	_pt_w = Time.get_ticks_usec()
	var answer := WayPastHer.of(way,''')
sub(C,'''		answer.ask_to_set_off(way, _touch, her.ground(), her.going(), reach)
	return answer
''','''		answer.ask_to_set_off(way, _touch, her.ground(), her.going(), reach)
	PT.a(&"t.question today", _pt_w)
	_pt_census(her, near, sets_off, reach, way, answer, queues)
	return answer

static var _pt_way: PtShaped.Way = null
static var _pt_flat: FlatWayPastHer = null

func _pt_census(her: HerOnTheStreet, near: Array[HerCrossing], sets_off: bool, reach: float, way: DrivenWay, answer: WayPastHer, queues: bool) -> void:
	var g := her.ground()
	var own := _lane.cruise_speed()
	var speed := _mover.speed()
	# --- the shaped form
	if _pt_way == null:
		_pt_way = PtShaped.Way.new(_car)
	var hers := PtShaped.Her.new(g._at, g._pram_at, g._pram_radius, her.going())
	var grounds: Array[Rect2] = []
	for crossing in near:
		grounds.append(crossing.ground_with(g))
	var w := Time.get_ticks_usec()
	_pt_way.begin()
	if way.is_turning_onto(true):
		_pt_way.turns_onto(true)
	if way.is_turning_onto(false):
		_pt_way.turns_onto(false)
	for piece in way.pieces():
		if piece.length() == 0.0 and way.turns_after() <= piece.begins_after():
			_pt_way.passes(piece._from, piece._heading)
		else:
			_pt_way.goes_straight(piece._from, piece._heading, piece._length)
	PT.a(&"t.shaped way laid from today's", w)
	w = Time.get_ticks_usec()
	var shaped := PtShaped.of(_pt_way, _brakes, hers, near, grounds)
	if sets_off and shaped.pace() > 0.0:
		shaped.ask_to_set_off(_pt_way, hers, reach)
	PT.a(&"t.question shaped", w)
	var same := shaped.pace() == answer.pace() and shaped.room() == answer.room() and shaped.may_set_off() == answer.may_set_off() \\
			and shaped.holds_before_the_junction() == answer.holds_before_the_junction()
	PT.count(&"shaped same" if same else &"shaped DIFFERS")
	if not same:
		print("[pt] differs ", [answer.pace(), shaped.pace(), answer.room(), shaped.room(), answer.may_set_off(), shaped.may_set_off()])
	# --- the shaped form told how fast it would go, asked of its setting off only where that can hold it
	var begun0 := speed < VehicleTouch.MOVES_FROM or (_has_only_begun and speed < own - 1.0)
	w = Time.get_ticks_usec()
	var early := PtShaped.of(_pt_way, _brakes, hers, near, grounds, own)
	if sets_off and early.pace() > 0.0 and not (speed >= own and not begun0):
		early.ask_to_set_off(_pt_way, hers, reach)
	PT.a(&"t.question shaped, its own speed told", w)
	PT.count(&"early same" if minf(early.pace(), own) == minf(answer.pace(), own) and early.room() == answer.room() \\
			and (early.may_set_off() == answer.may_set_off() or speed >= own and not begun0) \\
			and early.holds_before_the_junction() == answer.holds_before_the_junction() else &"early DIFFERS")
	if minf(early.pace(), own) != minf(answer.pace(), own):
		print("[pt] early differs ", [answer.pace(), early.pace(), own])
	PT.count(&"speed over its own" if speed > own else &"speed within its own")
	PT.count(&"a way with an arc" if way.turns_after() < INF else &"a way with none")
	PT.count(StringName("pieces %d" % way.pieces().size()))
	# --- the flat form
	if _pt_flat == null:
		_pt_flat = FlatWayPastHer.new()
		_pt_flat.use_vehicle(_car._core, _car._rounding, Tuning.PICTURES_UP_THE_SCREEN, Tuning.CAR_BRAKE, CAR_ZEBRA_APPROACH_BRAKE, CRAWLS_AT)
	_pt_flat.begin()
	if way.is_turning_onto(true):
		_pt_flat.turns_onto(true)
	if way.is_turning_onto(false):
		_pt_flat.turns_onto(false)
	for piece in way.pieces():
		if piece.length() == 0.0 and way.turns_after() <= piece.begins_after():
			_pt_flat.passes(piece._from, piece._heading)
		else:
			_pt_flat.goes_straight(piece._from, piece._heading, piece._length)
	w = Time.get_ticks_usec()
	_pt_flat.her_at(g._at, g._pram_at, g._pram_radius, her.going())
	for crossing in near:
		_pt_flat.comes_near(crossing._ground, crossing._runs_up, crossing._hers_in, crossing._wants, crossing._is_on_it)
	_pt_flat.ask()
	if sets_off and _pt_flat.pace() > 0.0:
		_pt_flat.ask_to_set_off(reach)
	PT.a(&"t.question flat", w)
	PT.count(&"flat same" if _pt_flat.pace() == answer.pace() and _pt_flat.room() == answer.room() and _pt_flat.may_set_off() == answer.may_set_off() \\
			and _pt_flat.holds_before_the_junction() == answer.holds_before_the_junction() else &"flat DIFFERS")
	# --- who is asked, and for what
	var who := "drives" if VehicleTouch.moves(speed) else "stands"
	var begun := speed < VehicleTouch.MOVES_FROM or (_has_only_begun and speed < own - 1.0)
	var goes_free := speed >= own and not begun
	var turn := _lane.turn() != null
	var nothing := answer.pace() >= own and answer.room() == INF and not answer.holds_before_the_junction() and (answer.may_set_off() or goes_free)
	PT.count(StringName("q." + who + (" turning" if turn else " straight") + (" gets nothing" if nothing else " gets something")))
	if sets_off:
		PT.count(StringName("s." + who + " asked to set off" + (", at its own speed" if goes_free else "") + ("" if answer.may_set_off() else ": may not")))
	if near.is_empty():
		PT.count(StringName("q." + who + " asked only to set off"))
	for i in near.size():
		var comes := false
		for piece in way.pieces():
			var over := piece.over(grounds[i], _touch.half_extents(piece.heading()))
			comes = comes or over.x <= over.y
		PT.count(StringName("c.a crosswalk " + ("not under its way" if not comes else "she wants" if near[i].wants_to_cross() else "she does not want")))
	# --- the cheap look
	w = Time.get_ticks_usec()
	var asks := _pt_may_mean(hers, near, grounds, sets_off and not goes_free, reach, own)
	PT.a(&"t.the cheap look", w)
	if not asks:
		PT.count(&"l.said nothing" if nothing else &"l.said nothing and was WRONG")
		if not nothing:
			print("[pt] look wrong ", [answer.pace(), own, answer.room(), answer.holds_before_the_junction(), answer.may_set_off(), speed])
	else:
		PT.count(&"l.asks for something" if not nothing else StringName("l.asks for nothing, " + who + (" turning" if turn else " straight")))
	if queues:
		PT.count(&"q.queues")

## Whether she could mean anything to it, by one rectangle a straight stretch: false only where the whole question answers nothing.
func _pt_may_mean(her: PtShaped.Her, near: Array[HerCrossing], grounds: Array[Rect2], sets_off: bool, reach: float, own: float) -> bool:
	if _lane.turn() != null:
		return true
	var heading := _mover.heading()
	var half := _touch.half_extents(heading)
	var along := heading.abs()
	var here := _mover.position
	var side := LaneBerth.toward_the_middle(heading)
	var on_its_line := here - side * _berth.over()
	var over := maxf(_berth.over(), _over_for_her)
	var swath := Rect2(here, Vector2.ZERO).expand(on_its_line).expand(on_its_line + side * over)
	var length := _straight_ahead()
	swath = swath.merge(Rect2(swath.position + heading * length, swath.size))
	swath = swath.grow_individual(along.x * half.x + along.y * half.y, along.y * half.x + along.x * half.y, along.x * half.x + along.y * half.y, along.y * half.x + along.x * half.y)
	var middle := her.middle()
	var off := middle.distance_to(middle.clamp(swath.position, swath.end)) - her.reach() - VehicleTouch.TOUCHES_WITHIN
	if sets_off and off <= her.going().length() * VehicleTouch.SEES_HER_COME:
		return true
	var there := maxf(0.0, off) / Tuning.RUN_SPEED
	for i in near.size():
		if not swath.intersects(grounds[i], true):
			continue
		if near[i].wants_to_cross():
			return true
		if there <= WayPastHer.NOTICES_WITHIN:
			return true
		var ground := grounds[i].merge(near[i].ground()).grow(her.reach() + WayPastHer.STANDS_SHORT)
		var road := maxf(0.0, maxf((ground.position - here).dot(heading), (ground.end - here).dot(heading)) - along.dot(ground.size) - half.x)
		var stands := _brakes.stands_in(there)
		var by_road := _brakes.stands_within(road)
		if by_road < own + 10.0 and stands < own + 10.0 or _brakes.comes_down_to(stands, road) < own:
			return true
	return false
''')
