C='crowd/crowd.gd'
for l,k in [('_map.course_keepers().gather()','crowd.gather'),('_tick_the_car_free_start(delta)','crowd.car_free_start'),
 ('_keep_room_for_the_turning(lanes)','crowd.queues_room'),('_index_the_queues(lanes)','crowd.queues_index'),('_book_the_turns()','crowd.book'),
 ('_tell_the_cars_of_her(delta)','crowd.cars_of_her'),('_tell_the_cars_of_the_people()','crowd.cars_of_people'),('_give_way_at_junctions()','crowd.junctions'),
 ('_stop_for_gates(delta)','crowd.gates'),('_hold_walkers_at_doors(delta)','crowd.doors')]: line(C,l,k)
sub(C,'\tvar lanes := _resolve_the_queues()\n\t_keep','\tvar _pt_q := Time.get_ticks_usec()\n\tvar lanes := _resolve_the_queues()\n\tPT.a(&"crowd.queues_resolve", _pt_q)\n\t_keep') if '\tvar lanes := _resolve_the_queues()\n\t_keep' in (src/C).read_text() else sub(C,'\tvar lanes := _resolve_the_queues()\n','\tvar _pt_q := Time.get_ticks_usec()\n\tvar lanes := _resolve_the_queues()\n\tPT.a(&"crowd.queues_resolve", _pt_q)\n')
sub(C,'\t_advance_the_world(delta)\n\t_follow_the_focus()\n\t_meet_the_player()\n\t_step_the_agents(delta)\n','''	var _pt_t := Time.get_ticks_usec()
	_advance_the_world(delta)
	PT.a(&"crowd.world_all", _pt_t)
	_pt_t = Time.get_ticks_usec()
	_follow_the_focus()
	_meet_the_player()
	PT.a(&"crowd.meet_her", _pt_t)
	_pt_t = Time.get_ticks_usec()
	_step_the_agents(delta)
	PT.a(&"crowd.steps_all", _pt_t)
''')
if 'goes_on_quietly' not in (src/C).read_text(): sub(C,'\t\tagent.step(delta)\n','''\t\tif PT.fine:
			var _pt_s := Time.get_ticks_usec()
			agent.step(delta)
			PT.a(&"step.car" if agent.is_car() else &"step.walker", _pt_s)
		else:
			agent.step(delta)
''')
# events tick
E='events/simulation/event_manager.gd'
for l,k in [('step_the_repeats(delta)','ev.repeats'),('step_what_is_ahead(delta)','ev.ahead_all'),('_watch_the_encounters(delta)','ev.watch_encounters'),
 ('_warnings.run(delta, world.player().global_position)','ev.warnings'),('step_the_encounters(delta)','ev.encounters_all'),('_warnings.warn_about_the_ground_she_is_on()','ev.warn_ground'),
 ('step_the_doors(delta)','ev.doors'),('check_hard_fails()','ev.hard_fails'),('_streaming.stream_around(world.player().global_position)','ev.stream_around'),
 ('_ahead.site_what_is_on_her_way(delta)','ev.site_ahead'),('_ahead.place_what_is_owed_ahead(delta)','ev.owed_ahead'),('_tell_them_where_she_is()','ev.tell_them'),('_step_them(delta)','ev.step_them'),
 ('_have_her_meet_them()','ev.meet_them'),('_set_off.watch(world.player().global_position)','ev.set_off'),('_look_through_the_camera()','ev.camera'),
 ('_spawner.summon_what_has_been_sighted(delta, _walk_events.plans_that_call_in())','ev.summon')]: line(E,l,k)
sub(E,'\t\t\tinstance.step(delta)\n','''\t\t\tif PT.fine:
				var _pt_s := Time.get_ticks_usec()
				var _pt_id := StringName("row." + str(instance.row().id()) if instance.row().has_method(&"id") else "row." + str(instance.row().get(&"id")))
				instance.step(delta)
				PT.a(_pt_id, _pt_s)
			else:
				instance.step(delta)
''')
# every _process and _physics_process of the game, timed as a whole
for p in src.rglob('*.gd'):
    if p.name in('pt.gd','frame_recorder.gd'): continue
    t=p.read_text(); stem=p.stem; many=stem in('crowd_agent','event_instance','entity_halo','building','park_figure')
    for fn,s in(('_physics_process','P'),('_process','F')):
        m=re.search(r'^func '+fn+r'\((\w+): float\) -> void:\n',t,re.M)
        if not m: continue
        arg=m.group(1); key=f'{s}.{stem}'
        body=f'func {fn}(_pt_delta: float) -> void:\n\tvar _pt_since := Time.get_ticks_usec()\n\t_pt{fn}(_pt_delta)\n\tPT.a(&"{key}", _pt_since)\n\n'
        t=t[:m.start()]+body+f'func _pt{fn}({arg}: float) -> void:\n'+t[m.end():]
    p.write_text(t)
# the step of one body in parts
L='crowd/lane_mover.gd'
t=(src/L).read_text(); i=t.index('func step(delta: float) -> void:'); j=t.index('\nvar _move := MoveProposal.new(true)'); body=t[i:j]
def mark(b,anchor,key,after=False):
    if anchor not in b: miss.append((L,anchor)); return b
    ins=f'\tif PT.fine:\n\t\tPT.a(StringName(_pt_k + "{key}"), _pt_c)\n\t\t_pt_c = Time.get_ticks_usec()\n'
    return b.replace(anchor,anchor+ins if after else ins+anchor,1)
body=body.replace('func step(delta: float) -> void:\n','func step(delta: float) -> void:\n\tvar _pt_c := Time.get_ticks_usec() if PT.fine else 0\n\tvar _pt_k := "c." if PT.fine and _kind == Kind.CAR else "w."\n',1)
if '\tif not _tile_ground.has_point(position):' in body and '\tvar stood_on := _tile\n' in body:
    body=mark(body,'\tif not _tile_ground.has_point(position):','1begin')
    body=mark(body,'\tif _map.course_keepers().has_any():','2propose')
    body=mark(body,'\t_held_by_a_body = false\n','3give_way_figures')
    body=mark(body,'\tvar stood_at := position\n','4keep_out')
    body=mark(body,'\tif _turned_in.x >= 0','5commit_after')
    body=mark(body,'\tif _field.has_stretch()','6look_ahead')
    k=body.rindex('\tend_the_frame(delta)'); body=body[:k]+'\tif PT.fine:\n\t\tPT.a(StringName(_pt_k + "7tail"), _pt_c)\n\t\t_pt_c = Time.get_ticks_usec()\n\tend_the_frame(delta)\n\tif PT.fine:\n\t\tPT.a(StringName(_pt_k + "8end_frame"), _pt_c)\n'+body[k+len('\tend_the_frame(delta)'):]
else: miss.append((L,'step shape'))
(src/L).write_text(t[:i]+body+t[j:])
K='crowd/car_strategy.gd'
line(K,'_mover.advance_the_picture(_mover.velocity() * delta)','cb.picture',True)
line(K,'_give_way(delta)','cb.give_way',True)
line(K,'_follow_the_turn(delta)','cb.turn',True)
sub(K,'\tif not is_in_a_pocket():\n\t\treturn false\n','\tvar _pt_p := Time.get_ticks_usec() if PT.fine else 0\n\tvar _pt_in := is_in_a_pocket()\n\tif PT.fine:\n\t\tPT.a(&"cb.pocket", _pt_p)\n\tif not _pt_in:\n\t\treturn false\n')
for l,k in [('var blockage := _room_to_stop_in()','cg.room_to_stop'),('var beside_her := _room_to_turn_round_beside_her()','cg.beside_her'),('var figure := _distance_to_a_figure()','cg.figure'),('wanted = minf(wanted, _following_speed())','cg.following')]: line(K,l,k,True)
line('crowd/walker_strategy.gd','_at_the_curb.advance(delta, _detour_left <= 0.0 and not _body_detour_held, _yield_left <= 0.0)','wb.curb',True)
H='ui/excitement_halo.gd'
line(H,'set.every_source_with_anything_for(_candidates, here, player_velocity)','halo.1list')
line(H,'var picked := _select_sources(_candidates, here)','halo.2select')
sub(H,'\tfor source: ExcitementSource in _candidates:\n\t\t# Every candidate','\tvar _pt_l := Time.get_ticks_usec()\n\tfor source: ExcitementSource in _candidates:\n\t\t# Every candidate')
sub(H,'\tvar total_landing := 0.0\n','\tPT.a(&"halo.3project", _pt_l)\n\tvar total_landing := 0.0\n\t_pt_l = Time.get_ticks_usec()\n')
sub(H,'\t_holders = holders\n','\t_holders = holders\n\tPT.a(&"halo.4rims", _pt_l)\n')
sub(H,'\t\tsource.expected_gross_at(here)\n','\t\tvar _pt_g := Time.get_ticks_usec() if PT.fine else 0\n\t\tsource.expected_gross_at(here)\n\t\tif PT.fine:\n\t\t\tPT.a(&"halo.gross_crowd" if source is CrowdExcitement else &"halo.gross_event", _pt_g)\n')
# second level
sub(C,'\t_wish.follow(delta, here, _player.velocity)\n','\tvar _pt_w := Time.get_ticks_usec()\n\t_wish.follow(delta, here, _player.velocity)\n\tPT.a(&"her.wish", _pt_w)\n')
sub(C,'\tvar answer := strategy.way_past(her)\n','\tvar _pt_w := Time.get_ticks_usec()\n\tvar answer := strategy.way_past(her)\n\tPT.a(&"her.asked_worked_out" if answer.is_worked_out() else &"her.asked_not_near", _pt_w)\n')
line(C,'_people.refresh()','people.refresh'); line(C,'_people.ask(car)','people.ask')
sub(C,'\tif _share.is_asked():\n','\tPT.a(&"junc.1who_is_where", _pt_j)\n\t_pt_j = Time.get_ticks_usec()\n\tif _share.is_asked():\n')
sub(C,'\tvar occupied := {}\n','\tvar _pt_j := Time.get_ticks_usec()\n\tvar occupied := {}\n')
sub(C,'\tfor junction: Vector2i in approaching:\n','\tPT.a(&"junc.2boxes", _pt_j)\n\t_pt_j = Time.get_ticks_usec()\n\tfor junction: Vector2i in approaching:\n')
sub(C,'\t# Nor is a car put down in a box with somebody of the crowd on the road there.\n','\tPT.a(&"junc.3who_goes", _pt_j)\n')
sub(C,'''		if PT.fine:
			var _pt_s := Time''','''		if PT.fine or PT.kinds:
			var _pt_s := Time''')
A='crowd/crowd_agent.gd'
sub(A,'\t\t_look.goes_unseen()\n','\t\tvar _pt_g := Time.get_ticks_usec() if PT.fine else 0\n\t\t_look.goes_unseen()\n\t\tif PT.fine:\n\t\t\tPT.a(&"ce.goes_unseen" if is_car() else &"we.goes_unseen", _pt_g)\n')
line(A,'_excitement.advance(delta)','e.excitement_clock',True)
I='events/simulation/event_instance.gd'
sub(I,'\t_pt_process(_pt_delta)\n\tPT.a(&"F.event_instance", _pt_since)\n','\t_pt_process(_pt_delta)\n\tPT.a(&"F.event_instance", _pt_since)\n\tif PT.fine:\n\t\tPT.a(StringName("look." + _def.id()), _pt_since)\n')
sub('player/hints/hint_watch.gd','\t\tvar applies := watcher.asks(frame)\n','\t\tvar _pt_h := Time.get_ticks_usec()\n\t\tvar applies := watcher.asks(frame)\n\t\tPT.a(StringName("hint." + HintKind.id_of(watcher.kind())), _pt_h)\n')
sub(H,'''PT.a(&"halo.gross_crowd" if source is CrowdExcitement else &"halo.gross_event", _pt_g)''','''PT.a(StringName(("halo.c" if source is CrowdExcitement else "halo.e") + str(source._series_from)), _pt_g)''')
X='world/excitement_source.gd'
sub(X,'\t\t_hold_the_present(contribution_at(player_position))\n','\t\tvar _pt_h := Time.get_ticks_usec() if PT.fine else 0\n\t\t_hold_the_present(contribution_at(player_position))\n\t\tif PT.fine:\n\t\t\tPT.a(&"halo.hold_present", _pt_h)\n')
S='events/simulation/event_streaming.gd'
sub(S,'\t\tvar distance := plan.streaming_distance_from(at)\n','\t\tvar distance := plan.streaming_distance_from(at)\n\t\tif PT.fine:\n\t\t\tPT.count(&"plans.asked")\n\t\t\tif distance <= stream_out_beyond:\n\t\t\t\tPT.count(&"plans.within")\n')
