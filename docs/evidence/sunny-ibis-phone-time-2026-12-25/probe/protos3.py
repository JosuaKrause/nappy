# round 3, on the plans: who takes a quiet tick, a planned one and a whole one, and, behind PT.variant == 1, what a car out of
# reach of her costs with nothing asked but what the crowd feeds it (an upper bound of step 3: it does not check that nothing is ahead)
sub(C,'''		if not agent.goes_on_quietly(delta, keepers, inside, drawn):
			agent.step(delta)
''','''		if not PT.timed:
			if not agent.goes_on_quietly(delta, keepers, inside, drawn):
				agent.step(delta)
			continue
		var _pt_s := Time.get_ticks_usec()
		if agent.goes_on_quietly(delta, keepers, inside, drawn):
			PT.a(&"sa.1quiet", _pt_s)
			continue
		var _pt_was := agent.is_on_a_plan()
		agent.step(delta)
		if agent.is_car():
			PT.a(&"sa.4car_far" if agent.position.distance_squared_to(_player.global_position) > _asks_within * _asks_within else &"sa.5car_near", _pt_s)
		else:
			PT.a(&"sa.2planned_asked" if _pt_was and agent.is_on_a_plan() else &"sa.3whole", _pt_s)
''')
sub(C,'func _tell_the_cars_of_her(delta: float) -> void:\n','func _tell_the_cars_of_her(delta: float) -> void:\n\tif _player:\n\t\tPT.her = _player.global_position\n\t\tPT.far2 = _asks_within * _asks_within\n')
K2='crowd/car_strategy.gd'
def early(name,answer,sig='() -> '):
    p=src/K2; t=p.read_text(); m=re.search(r'^func '+name+r'\([^)]*\) -> \w+:\n',t,re.M)
    if not m: miss.append((K2,name)); return
    p.write_text(t[:m.end()]+f'\tif pt_far:\n\t\treturn{answer}\n'+t[m.end():])
early('_room_to_stop_in',' INF'); early('_distance_to_a_figure',' INF'); early('_room_to_turn_round_beside_her',' INF'); early('blocked_by_a_figure',' false'); early('give_way_on_the_step','')

p=src/K2; q=p.read_text(); p.write_text(q+"\n## Set once a tick where the crowd finds the car out of reach of her.\nvar pt_far := false\n")
p=src/'crowd/lane_strategy.gd'; q=p.read_text(); p.write_text(q+"\nfunc pt_be_far(_now: bool) -> void:\n\tpass\n")
p=src/K2; q=p.read_text(); p.write_text(q+"\nfunc pt_be_far(now: bool) -> void:\n\tpt_far = now and not _mover.is_turning()\n")
sub(C,"\t\t\tagent.lane().strategy().be_told_of_her(nobody)\n","\t\t\tagent.lane().strategy().be_told_of_her(nobody)\n\t\t\tagent.lane().strategy().pt_be_far(PT.variant == 1)\n\t\t\tcontinue\n\t\tagent.lane().strategy().pt_be_far(false)\n")
sub(C,"\t\t\tcontinue\n\t\tagent.lane().strategy().pt_be_far(false)\n\t\telif not","\t\t\tcontinue\n\t\tagent.lane().strategy().pt_be_far(false)\n\t\tif not")
sub(C,'PT.a(&"sa.2planned_asked" if _pt_was and agent.is_on_a_plan() else &"sa.3whole", _pt_s)','PT.a(&"sa.2planned_asked" if _pt_was and agent.is_on_a_plan() else (&"sa.3seen" if not agent._picture_is_stale else (&"sa.3then_a_plan" if agent.is_on_a_plan() else &"sa.3no_plan")), _pt_s)')
