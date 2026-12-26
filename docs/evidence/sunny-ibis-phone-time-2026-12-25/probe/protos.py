# prototypes, each behind PT.variant == 1: what the saving is, not how it would be built
ES='events/simulation/event_streaming.gd'
sub(ES,'func stream_around(at: Vector2) -> void:\n','''var _pt_near: Array[EventPlan] = []
var _pt_near_at := Vector2.INF
var _pt_near_of := -1

func _pt_plans(at: Vector2) -> Array[EventPlan]:
	var all := _walk.plans()
	if PT.variant != 1:
		return all
	if _pt_near_of != all.size() or _pt_near_at.distance_squared_to(at) > 128.0 * 128.0:
		_pt_near_of = all.size()
		_pt_near_at = at
		_pt_near.clear()
		var within := _stream_radius + Tuning.EVENT_STREAM_HYSTERESIS + 128.0
		for plan in all:
			if _state.has(plan) or plan.streaming_distance_from(at) <= within:
				_pt_near.append(plan)
	return _pt_near

func stream_around(at: Vector2) -> void:
''')
sub(ES,'\tfor plan in _walk.plans():\n\t\t# One question','\tfor plan in _pt_plans(at):\n\t\t# One question')
EE='events/simulation/event_excitement.gd'
p=src/EE; t=p.read_text(); p.write_text(t+'''
func _projection_silent_squared() -> float:
	if PT.variant != 1 or _event.is_on_its_way_out() or not _event.birds().is_empty():
		return INF
	var reach := _row.silent_beyond()
	return reach * reach
''')
CS='crowd/crowd_sources.gd'
sub(CS,'func every_source_with_anything_for(into: Array, her_at: Vector2, her_velocity: Vector2) -> void:\n','''func every_source_with_anything_for(into: Array, her_at: Vector2, her_velocity: Vector2) -> void:
	if PT.variant == 1:
		var window := ExcitementSource._sample_window(Tuning.EXPECTED_IMPACT_HORIZON)
		var ends := her_at + her_velocity * window
		var fastest := maxf(Tuning.PEDESTRIAN_SPEED.y * WalkerStrategy.YIELD_HURRY, her_velocity.length())
		var silent := Tuning.PEDESTRIAN_OUTER_RADIUS / (1.0 - Tuning.FIELD_ECCENTRICITY_MAX)
		var bound := fastest * window + sqrt(silent * silent * 1.01 + 1.0)
		bound *= bound
		for agent in _crowd.agents():
			var mood := agent._excitement
			if agent.position.distance_squared_to(ends) > bound and mood._landed_history.is_empty() \\
					and not mood._car and (mood._rim == null or not mood._rim.is_held()) and mood._jolt <= 0.0:
				continue
			if mood.has_anything_for(her_at, her_velocity):
				into.append(mood)
		return
''')
CL='crowd/car_look.gd'
p=src/CL; t=p.read_text(); p.write_text(t+'''
var _pt_owed := 0.0
func advance_unseen(covered: Vector2) -> void:
	if PT.variant != 1:
		advance(covered)
		return
	_pt_owed += covered.length()
func goes_unseen() -> void:
	if PT.variant != 1:
		super.goes_unseen()
''')
sub(CL,'func picture(moving: Vector2) -> Vector3i:\n','func picture(moving: Vector2) -> Vector3i:\n\tif _pt_owed > 0.0:\n\t\t_travelled = wrapf(_travelled + _pt_owed, 0.0, RollingWheels.CYCLE)\n\t\t_pt_owed = 0.0\n')
sub(E,'\t\tif instance.is_gone() or not instance.is_solid():\n\t\t\tcontinue\n\t\tif stretch.intersects','\t\tif PT.variant == 1 and instance.position.distance_squared_to(stretch.position) > 360000.0:\n\t\t\tcontinue\n\t\tif instance.is_gone() or not instance.is_solid():\n\t\t\tcontinue\n\t\tif stretch.intersects')
LK='events/simulation/views/event_look.gd'
p=src/LK; t=p.read_text(); p.write_text(t+'''
func _pt_rests_off_screen(at: Vector2) -> bool:
	return _picture_is_stale and _drawn_view.has_screen() and not _drawn_view.box().grow(500.0).has_point(at)
''')
sub(I,'\t_take_the_layer_it_warns_on()\n\tif _timing.is_on():','\tif PT.variant == 1 and _look._pt_rests_off_screen(position) and _def.flock() == null:\n\t\treturn\n\t_take_the_layer_it_warns_on()\n\tif _timing.is_on():')
