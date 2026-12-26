"""native.py CHECKOUT: a car asks WayPastHer's question of the engine module (NativeWayPastHer) where PT.variant is 1, and with
PT.timed of both and counts where they differ. Run after patch.py."""
import sys,pathlib,shutil
src=pathlib.Path(sys.argv[1])/'src'
shutil.copy(pathlib.Path(__file__).parent/'flat_way_past_her.gd',src/'crowd/flat_way_past_her.gd')
def sub(f,o,n):
    p=src/f; t=p.read_text(); assert t.count(o)==1,(f,o,t.count(o)); p.write_text(t.replace(o,n))
sub('crowd/car_strategy.gd','''	var way := its_way()
	var answer := WayPastHer.of(way,''','''	if PT.variant == 1:
		return _way_past_natively(her, near, sets_off, reach)
	if PT.variant == 2:
		return _way_past_flatly(her, near, sets_off, reach)
	var _pt_w := Time.get_ticks_usec()
	var way := its_way()
	PT.a(&"of.1way", _pt_w)
	_pt_w = Time.get_ticks_usec()
	var answer := WayPastHer.of(way,''')
sub('crowd/car_strategy.gd','''		answer.ask_to_set_off(way, _touch, her.ground(), her.going(), reach)
	return answer
''','''		answer.ask_to_set_off(way, _touch, her.ground(), her.going(), reach)
	PT.a(&"of.2question", _pt_w)
	if PT.timed:
		var other := _way_past_natively(her, near, sets_off, reach)
		var is_same := other.pace() == answer.pace() and other.room() == answer.room() and other.may_set_off() == answer.may_set_off() \\
				and other.holds_before_the_junction() == answer.holds_before_the_junction()
		PT.count(&"same" if is_same else &"differs")
		PT.count(&"has a pace" if answer.pace() < INF else &"has none")
		if not answer.may_set_off():
			PT.count(&"may not set off")
		var flat := _way_past_flatly(her, near, sets_off, reach)
		var is_flat := flat.pace() == answer.pace() and flat.room() == answer.room() and flat.may_set_off() == answer.may_set_off() \\
				and flat.holds_before_the_junction() == answer.holds_before_the_junction()
		PT.count(&"flat same" if is_flat else &"flat differs")
		if not is_flat:
			print("[pt] flat differs ", [answer.pace(), flat.pace(), answer.room(), flat.room(), answer.may_set_off(), flat.may_set_off()])
		if not is_same:
			print("[pt] differs ", [answer.pace(), other.pace(), answer.room(), other.room(), answer.may_set_off(), other.may_set_off()])
	return answer

static var _native: NativeWayPastHer = null

func _way_past_natively(her: HerOnTheStreet, near: Array[HerCrossing], sets_off: bool, reach: float) -> WayPastHer:
	var _pt_w := Time.get_ticks_usec()
	if _native == null:
		_native = NativeWayPastHer.new()
		_native.use_vehicle(_car._core, _car._rounding, Tuning.PICTURES_UP_THE_SCREEN, Tuning.CAR_BRAKE, CAR_ZEBRA_APPROACH_BRAKE, CRAWLS_AT)
	var asks := _native
	asks.begin()
	var turn := _lane.turn()
	if _lane.has_just_turned_in():
		asks.turns_onto(_lane.is_vertical())
	if turn == null:
		_lay_its_lane_natively(asks, _straight_ahead())
	else:
		if turn.exits_vertically() != _lane.is_vertical():
			asks.turns_onto(turn.exits_vertically())
		if not _lane.is_in_the_arc():
			_lay_its_lane_natively(asks, _lane.turn_run_up())
			turn.begin_at(_lane.lane_centre() - _curb_side() * _berth.over_after(_lane.turn_run_up()))
		var left := turn.length() - turn.distance_travelled()
		for i in ceili(left / DrivenWay.PLACES_EVERY):
			asks.passes(turn.place_further_on(i * DrivenWay.PLACES_EVERY), turn.heading_further_on(i * DrivenWay.PLACES_EVERY))
		asks.goes_straight(turn.lands_at(), turn.landing_heading(), Tuning.CAR_ZEBRA_SIGHT)
	PT.a(&"of.1way", _pt_w)
	_pt_w = Time.get_ticks_usec()
	var ground := her.ground()
	asks.her_at(ground._at, ground._pram_at, ground._pram_radius, her.going())
	for crossing in near:
		asks.comes_near(crossing._ground, crossing._runs_up, crossing._hers_in, crossing._wants, crossing._is_on_it)
	asks.ask()
	if sets_off and asks.pace() > 0.0:
		asks.ask_to_set_off(reach)
	var answer := WayPastHer.new()
	answer._is_worked_out = true
	answer._pace = asks.pace()
	answer._room = asks.room()
	answer._holds = asks.holds_before_the_junction()
	answer._may_set_off = asks.may_set_off()
	PT.a(&"of.2question", _pt_w)
	return answer

func _lay_its_lane_natively(way: NativeWayPastHer, length: float) -> void:
	var heading := _mover.heading()
	_berth.lay_natively(way, _mover.position - LaneBerth.toward_the_middle(heading) * _berth.over(), heading, length)
''')
p=src/'world/lane_berth.gd'; t=p.read_text(); i=t.index('func lay(way: DrivenWay'); j=t.index('\n\n',i)
p.write_text(t+'\n'+t[i:j].replace('func lay(way: DrivenWay','func lay_natively(way: NativeWayPastHer')+'\n')

p=src/'crowd/car_strategy.gd'; t=p.read_text(); i=t.index('static var _native: NativeWayPastHer'); j=t.index('## **It keeps over for `her`',i)
body=t[i:j].replace('NativeWayPastHer','FlatWayPastHer').replace('_way_past_natively','_way_past_flatly').replace('_native','_flat').replace('natively','flatly')
p.write_text(t+'\n'+body+'\n')
p=src/'world/lane_berth.gd'; t=p.read_text(); i=t.index('func lay_natively'); p.write_text(t+'\n'+t[i:].replace('natively','flatly').replace('NativeWayPastHer','FlatWayPastHer'))
