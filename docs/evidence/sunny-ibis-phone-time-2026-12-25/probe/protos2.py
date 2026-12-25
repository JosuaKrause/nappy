# round 2, on the plans: where the asks about her and about the people go, and three more prototypes behind PT.variant == 1
CC='crowd/car_strategy.gd'
line(CC,'_keep_over_for(her.ground(), her.going())','wp.1keep_over')
line(CC,'var way := its_way()','wp.2lay_way')
line(CC,'var answer := WayPastHer.of(way, _touch, _brakes, her.ground(), her.going(), near)','wp.3of')
sub(CC,'\tif sets_off and answer.pace() > 0.0:\n','\tif PT.on:\n\t\tPT.count(&"wp.answers_nothing" if answer.pace() >= _mover.cruise_now() and answer.room() == INF and not answer.holds_before_the_junction() else &"wp.answers_something")\n\t\tif sets_off:\n\t\t\tPT.count(&"wp.sets_off")\n\tif sets_off and answer.pace() > 0.0:\n')
sub(L,'func junction_ahead() -> Vector2i:\n','func cruise_now() -> float:\n\treturn _cruise\n\nfunc junction_ahead() -> Vector2i:\n')
WP='world/way_past_her.gd'
sub(WP,'\tvar is_past_her := true\n','\tif PT.on:\n\t\tPT.count(&"wp.crossing_far" if brakes.stands_in(sooner_no) >= FASTEST and not crossing.wants_to_cross() and not crossing.steps_out() else &"wp.crossing_near")\n\tif PT.variant == 1 and brakes.stands_in(sooner_no) >= FASTEST and not crossing.wants_to_cross() and not crossing.steps_out():\n\t\treturn\n\tvar is_past_her := true\n')
PR='crowd/people_on_the_road.gd'
sub(PR,'\tvar key := _key(junction, runs_up)\n\tif not _on_it.has(key):\n\t\treturn\n','\tvar key := _key(junction, runs_up)\n\tif not _on_it.has(key):\n\t\tPT.count(&"people.nobody")\n\t\treturn\n\tPT.count(&"people.somebody")\n')
# a projection asks only the samples at which the two are within the silent distance
X='world/excitement_source.gd'
sub(X,'\tvar integral := 0.0\n\t# Where it stands','''	var first := 0
	var past := steps
	if PT.variant == 1:
		var silent := _projection_silent_squared()
		if silent < INF:
			var offset := player_position - _body.global_position
			var closing := _player_velocity - velocity
			var a := closing.length_squared()
			var b := offset.dot(closing)
			var c := offset.length_squared() - (silent * 1.01 + 1.0)
			if a > 0.0001:
				var under := b * b - a * c
				if under <= 0.0:
					past = 0
				else:
					var root := sqrt(under)
					first = clampi(floori((-b - root) / a / dt) - 1, 0, steps)
					past = clampi(ceili((-b + root) / a / dt) + 1, 0, steps)
			_series_sampled.fill(0.0)
	PT.count(&"halo.samples_asked")
	var integral := 0.0
	# Where it stands''')
sub(X,'\tfor i in steps:\n\t\tvar t := float(i + 1) * dt\n\t\tvar its_place','\tfor i in range(first, past):\n\t\tvar t := float(i + 1) * dt\n\t\tvar its_place')
p=src/'events/simulation/event_excitement.gd'; t=p.read_text(); p.write_text(t+'''
func _projection_silent_squared() -> float:
	if _event.is_on_its_way_out() or not _event.birds().is_empty():
		return INF
	var reach := _row.silent_beyond()
	return reach * reach
''')
# the halo's walkers: those who could come near her within half a second are looked for once in that time
CS='crowd/crowd_sources.gd'
sub(CS,'func every_source_with_anything_for(into: Array, her_at: Vector2, her_velocity: Vector2) -> void:\n','''var _pt_near: Array[CrowdAgent] = []
var _pt_left := 0
var _pt_from := Vector2.INF
var _pt_tick := -1
func every_source_with_anything_for(into: Array, her_at: Vector2, her_velocity: Vector2) -> void:
	if PT.variant == 1:
		var tick := Engine.get_physics_frames()
		if tick - _pt_tick >= 15 or _pt_from.distance_squared_to(her_at + her_velocity * 5.0) > 6400.0:
			_pt_tick = tick
			_pt_from = her_at + her_velocity * 5.0
			_pt_near.clear()
			var bound := 5.0 * maxf(Tuning.PEDESTRIAN_SPEED.y * WalkerStrategy.YIELD_HURRY, Tuning.RUN_SPEED) + 400.0
			bound *= bound
			for agent in _crowd.agents():
				if agent.is_car() or agent.position.distance_squared_to(_pt_from) <= bound or agent.mood().rim() != null and agent.mood().rim().is_held():
					_pt_near.append(agent)
		for agent in _pt_near:
			var mood := agent.mood()
			if mood.has_anything_for(her_at, her_velocity):
				into.append(mood)
		return
''')
