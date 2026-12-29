"""question_turns.py CHECKOUT BEFORE: into CHECKOUT, patched once by patch.py --bare, the cars' question as it reads in the commit
BEFORE beside the one it has, under names of its own (Was...), and a timer round the crowd's telling its cars of her. PT.variant 0
asks the one before, 1 the one there is; what both need and only one would make is made outside the timer."""
import re, subprocess, sys, pathlib
root, before = pathlib.Path(sys.argv[1]), sys.argv[2]; src = root / 'src'
def was(f): return subprocess.run(['git', '-C', str(root), 'show', f'{before}:src/{f}'], capture_output=True, text=True, check=True).stdout
NAMES = ['HerGround', 'VehicleTouch', 'DrivenWay', 'WayPastHer', 'HerOnTheStreet']
def renamed(t):
    for n in NAMES: t = re.sub(r'\b' + n + r'\b', 'Was' + n, t)
    return t
def sub(f, a, b):
    p = src / f; t = p.read_text(); assert t.count(a) == 1, (f, a[:80], t.count(a)); p.write_text(t.replace(a, b))
for f in ['her_ground', 'vehicle_touch', 'world/driven_way', 'world/way_past_her', 'world/her_on_the_street']:
    t = renamed(was(f + '.gd')).replace('ground_with(', 'was_ground_with(')
    p = src / f; (p.parent / f'was_{p.name}.gd').write_text(t)
def func(t, name):
    m = re.search(r'^(static )?func ' + name + r'\(.*?(?=^\S|\Z)', t, re.S | re.M); return m.group(0).rstrip() + '\n'
def add(f, t): p = src / f; p.write_text(p.read_text().rstrip('\n') + '\n\n' + t)
add('world/her_crossing.gd', renamed(func(was('world/her_crossing.gd'), 'ground_with')).replace('func ground_with', 'func was_ground_with'))
add('world/lane_berth.gd', renamed(func(was('world/lane_berth.gd'), 'lay')).replace('func lay', 'func was_lay'))
c = was('crowd/car_strategy.gd')
way = renamed(func(c, 'its_way')).replace('func its_way', 'func was_its_way').replace('_lay_its_lane', '_was_lay_its_lane')
lane = renamed(func(c, '_lay_its_lane')).replace('func _lay', 'func _was_lay').replace('_berth.lay(', '_berth.was_lay(')
ask = renamed(func(c, 'way_past')).replace('func way_past(her: WasHerOnTheStreet)', 'func was_way_past(her: WasHerOnTheStreet, now: HerOnTheStreet)')
ask = ask.replace('_her = her', '_her = now').replace('_keep_over_for(her.ground(), her.going())', '_keep_over_for(now.ground(), now.going())')
ask = ask.replace('its_way()', 'was_its_way()').replace('_touch', '_was_touch').replace('_brakes', '_was_brakes').replace('-> WasWayPastHer', '-> WayPastHer')
ask = re.sub(r'return (WasWayPastHer\.\w+\(\)(?: if queues else WasWayPastHer\.new\(\))?|answer)\n', r'return _as_now(\1)\n', ask)
add('crowd/car_strategy.gd', ask + '\n' + way + '\n' + lane + '''
var _was_touch := WasVehicleTouch.new(_car)
var _was_brakes := WasWayPastHer.Brakes.new(Tuning.CAR_BRAKE, CAR_ZEBRA_APPROACH_BRAKE, CRAWLS_AT)

func _as_now(was: WasWayPastHer) -> WayPastHer:
	var answer := WayPastHer.new()
	answer._pace = was._pace
	answer._holds = was._holds
	answer._room = was._room
	answer._may_set_off = was._may_set_off
	answer._is_worked_out = was._is_worked_out
	return answer
''')
C = 'crowd/crowd.gd'
sub(C, '	var her := HerOnTheStreet.new(_player.ground(), _player.velocity, _wish.crossings(), _horn_time)\n', '''	var ground := _player.ground()
	var _pt_made := Time.get_ticks_usec()
	var her := HerOnTheStreet.new(ground, _player.velocity, _wish.crossings(), _horn_time)
	_pt_made = Time.get_ticks_usec() - _pt_made
	if PT.variant == 1:
		_was_her = null
		PT.a(&"tell.her", Time.get_ticks_usec() - _pt_made)
	else:
		_pt_made = Time.get_ticks_usec()
		_was_her = WasHerOnTheStreet.new(WasHerGround.new(ground._at, ground._pram_at, ground._pram_radius), _player.velocity, _wish.crossings(), _horn_time)
		PT.a(&"tell.her", _pt_made)
	var _pt_tell := Time.get_ticks_usec()
	_tell_them(her, here)
	PT.a(&"tell.cars", _pt_tell)

var _was_her: WasHerOnTheStreet = null

func _tell_them(her: HerOnTheStreet, here: Vector2) -> void:
''')
sub(C, '	var answer := strategy.way_past(her)\n', '''	var _pt_one := Time.get_ticks_usec()
	var answer := strategy.way_past(her) if _was_her == null else (strategy as CarStrategy).was_way_past(_was_her, her)
	if answer.is_worked_out():
		PT.a(&"tell.one_worked_out", _pt_one)
''')
sub(C, 'func _physics_process(delta: float) -> void:\n', '''func _physics_process(delta: float) -> void:
	var _pt_tick := Time.get_ticks_usec()
	_pt_physics_process(delta)
	PT.a(&"crowd.tick", _pt_tick)

func _pt_physics_process(delta: float) -> void:
''')
