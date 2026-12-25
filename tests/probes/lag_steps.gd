extends Node
## What a step of the crowd asks again and again: replays the way of a phone's frame record in the
## real main scene, headless, and either times the parts of an agent's step or counts how often what a
## part answers differs from the tick before for the same agent.
##
## Run: `godot --headless --fixed-fps 60 --path . res://tests/probes/lag_steps.tscn -- --no-save`, with
## `STEPS_WAY` (a json of [tick, x, y]), `STEPS_SEED`, `STEPS_DAY`, `STEPS_OUT` (the folder and the
## beginning of the files' names), `STEPS_UNTIL` (the last tick), `STEPS_MODE`:
## `whole` times the live tick in one block, `time` one part of the step a tick, in turns, with the cost
## of the timer itself beside it, `blocks` the tick's own parts round the steps, `census` counts and times nothing, `live` leaves everything alone (for
## the script profiler). `turns` lets the builds behind `CrowdTiming.variant` take turns inside one run.
##
## `_begin_a_walker()`, `_begin_a_car()`, `_step()` and `_end()` are `LaneMover.step()`, the strategies'
## `begin_frame()` and `CrowdAgent.end_the_frame()` written out with a mark round each part, so a change
## there has to be made here before the probe is run again.

const MainScript := preload("res://src/main.gd")

class Ticker extends Node:
	var of: Callable
	func _physics_process(delta: float) -> void:
		of.call(delta)

## The parts of a step; the first is no part, for the whole step untimed.
const PARTS: Array[String] = ["none", "empty", "w_curb", "w_begin_rest", "propose", "give_way", "keep_out", "commit", "after",
		"look_same_tile", "look_new_tile", "tail_checks", "divert", "recycle", "excite", "view_test", "unseen_picture", "seen_picture",
		"c_picture", "c_give_way", "c_berth", "c_turn", "c_pocket", "c_room_to_stop", "c_figure", "c_beside_her", "c_follow",
		"whole_step", "velocity", "w_curb_holds"]

var _main: MainScript
var _title: TitleScreen
var _player: Stroller
var _crowd: Crowd
var _way: Array = []
var _tick := -1
var _at := 0
var _until := 1000000
var _mode := "whole"
var _out := ""
var _rows: Array[String] = []
var _wholes: Array[String] = []

## The part timed in this tick, its time (µs) and calls: walkers unseen, walkers seen, cars unseen, cars seen.
var _part := 0
var _spent := PackedFloat64Array([0, 0, 0, 0])
var _calls := PackedInt32Array([0, 0, 0, 0])
var _group := 0

## The census: a name to [walkers unseen, seen, cars unseen, seen], over the ticks of the walk with cars let in.
var _tally: Dictionary[String, PackedInt64Array] = {}
var _last: Dictionary[int, Dictionary] = {}
var _census_ticks := 0
var _before := {}

## The halo's own frame, timed whole in the modes that time: a frame's time (µs) and its candidates.
var _halo: ExcitementHalo
var _halo_rows: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -1000000
	_mode = OS.get_environment("STEPS_MODE")
	_out = OS.get_environment("STEPS_OUT")
	if OS.has_environment("STEPS_UNTIL"):
		_until = int(OS.get_environment("STEPS_UNTIL"))
	_way = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("STEPS_WAY")))
	var scene: PackedScene = load("res://scenes/main.tscn")
	_main = scene.instantiate() as MainScript
	_main.use_save(GameSave.new("user://lag_steps.json"))
	var flags := PackedStringArray(["--no-save", "--no-telemetry", "--seed", OS.get_environment("STEPS_SEED"), "--no-focus-pause", "--invincible"])
	if OS.has_environment("STEPS_DAY"):
		flags.append_array(["--day", OS.get_environment("STEPS_DAY")])
	_main.configure(RunConfig.parse(flags, "", true))
	add_child(_main)
	_play()


func _play() -> void:
	while _title == null:
		await get_tree().process_frame
		for child in _main.get_children():
			if child is TitleScreen:
				_title = child
	_player = _main.find_children("*", "Stroller", true, false)[0] as Stroller
	_crowd = _main.find_children("*", "Crowd", true, false)[0] as Crowd
	if _mode != "live":
		_crowd.set_physics_process(false)
		var ticker := Ticker.new()
		ticker.of = _crowd_tick
		_crowd.add_child(ticker)
		_halo = _main.find_children("*", "ExcitementHalo", true, false)[0] as ExcitementHalo
	for _settle in 200:
		await get_tree().physics_frame
	_title.start_requested.emit(ControlsMode.Mode.TAP, true, ControlsMode.Side.LEFT)
	while not _player.is_in_group("player") or _player.is_led():
		await get_tree().physics_frame
	print("[steps] plays at ", _player.global_position)
	_tick = 0


func _process(delta: float) -> void:
	if _tick < 1 or _halo == null or _mode == "census":
		return
	_halo.set_process(false)
	var from := Time.get_ticks_usec()
	_halo._process(delta)
	_halo_rows.append("%d,%d,%d" % [_tick, Time.get_ticks_usec() - from, _halo._candidates.size()])


func _physics_process(delta: float) -> void:
	if _tick < 0:
		return
	_tick += 1
	while _at < _way.size() - 1 and (_way[_at] as Array)[0] < _tick:
		_at += 1
	var one: Array = _way[_at]
	var to := Vector2(one[1] as float, one[2] as float)
	if _at > 0:
		var before: Array = _way[_at - 1]
		var span := maxf(1.0, (one[0] as float) - (before[0] as float))
		to = Vector2(before[1] as float, before[2] as float).lerp(to, clampf((_tick - (before[0] as float)) / span, 0.0, 1.0))
	_player.set_physics_process(false)
	_player.velocity = (to - _player.global_position) / delta
	if _player.velocity.length() > 400.0:
		_player.velocity = Vector2.ZERO
	_player.global_position = to
	if (_at == _way.size() - 1 and _tick > (one[0] as float)) or _tick > _until:
		_write()


func _write() -> void:
	set_physics_process(false)
	if _mode == "time":
		_store("parts", "tick,part,us_wu,us_ws,us_cu,us_cs,n_wu,n_ws,n_cu,n_cs", _rows)
	if _mode == "blocks":
		_store("blocks", "tick,cars,whole,gather,refresh,queues,index,her,people,junctions,gates_doors,focus,meet,steps", _rows)
	if _mode != "live":
		_store("whole", "tick,agents,cars,us,part", _wholes)
		_store("halo", "tick,us,candidates", _halo_rows)
	if _mode == "census":
		var lines: Array[String] = []
		for named in _tally:
			var of := _tally[named]
			lines.append("%s;%d;%d;%d;%d" % [named, of[0], of[1], of[2], of[3]])
		_store("census", "what;wu;ws;cu;cs;%d" % _census_ticks, lines)
	get_tree().quit()


func _store(what: String, header: String, lines: Array[String]) -> void:
	var file := FileAccess.open("%s-%s.csv" % [_out, what], FileAccess.WRITE)
	file.store_line(header)
	for line in lines:
		file.store_line(line)
	file.close()


func _crowd_tick(delta: float) -> void:
	if not _crowd.can_process():
		return
	if _mode == "turns" and _tick >= 1:
		_take_a_turn(delta)
		return
	if _tick < 1 or _mode == "whole":
		var began := Time.get_ticks_usec()
		_crowd._tick_the_crowd(delta)
		if _tick >= 1:
			_wholes.append("%d,%d,%d,%d,0" % [_tick, _crowd.agent_count(), _crowd._cars.size(), Time.get_ticks_usec() - began])
			if _tick % 200 == 0:
				_say_where_they_are()
		return
	_part = _tick % PARTS.size() if _mode == "time" else 0
	_spent.fill(0.0)
	_calls.fill(0)
	var c := _crowd
	if _mode == "blocks":
		_tick_in_blocks(c, delta)
		return
	var from := Time.get_ticks_usec()
	c._advance_the_world(delta)
	c._follow_the_focus()
	c._meet_the_player()
	var counts := _mode == "census" and not c._cars.is_empty()
	if counts:
		_census_ticks += 1
		_census_of_the_tick(c)
	for agent: CrowdAgent in c._agents.duplicate():
		if counts:
			_look_before(agent)
		_step(agent, delta)
		if counts:
			_look_after(agent)
	if c._entry_hold.holds():
		c._park_the_held_cars()
	elif c._entry_hold.holds_a_patch():
		c._park_the_cars_in_the_patch()
	_wholes.append("%d,%d,%d,%d,%d" % [_tick, c.agent_count(), c._cars.size(), Time.get_ticks_usec() - from, _part])
	if _mode == "time":
		_rows.append("%d,%s,%f,%f,%f,%f,%d,%d,%d,%d" % [_tick, PARTS[_part], _spent[0], _spent[1], _spent[2], _spent[3], _calls[0], _calls[1], _calls[2], _calls[3]])


## Whether two builds walk the crowd alike: a sum over where everybody is, to be compared between logs.
func _say_where_they_are() -> void:
	var walkers := Vector2.ZERO
	var cars := Vector2.ZERO
	for agent in _crowd.agents():
		if agent.is_car():
			cars += agent.position
		else:
			walkers += agent.position
	print("[steps] at tick %d walkers %.1f %.1f cars %.1f %.1f" % [_tick, walkers.x, walkers.y, cars.x, cars.y])


## The builds in turns inside one run, 24 ticks each, so that the machine's load falls on all alike: it
## asks for a build whose `CrowdTiming` has a `variant` the changes under test read (0 is as it was).
func _take_a_turn(delta: float) -> void:
	var turn := _tick / 24
	var which := [0, 1, 2, 2, 1, 0][turn % 6] as int
	(load("res://src/crowd/crowd_timing.gd") as GDScript).set("variant", which)
	var began := Time.get_ticks_usec()
	_crowd._tick_the_crowd(delta)
	var took := Time.get_ticks_usec() - began
	if _tick % 24 >= 8:
		var go_on := 0
		for agent in _crowd.agents():
			go_on += int((agent.get("_coasts") as int) > 0)
		_wholes.append("%d,%d,%d,%d,%d" % [_tick, go_on, _crowd._cars.size(), took, which])


## `Crowd._tick_the_crowd()` written out, a time after each part.
func _tick_in_blocks(c: Crowd, delta: float) -> void:
	var at := PackedInt64Array([Time.get_ticks_usec()])
	c._map.course_keepers().gather()
	at.append(Time.get_ticks_usec())
	if c._signals:
		c._signals.advance(delta)
	if c._curbs:
		c._curbs.refresh()
	if c._gap:
		c._gap.refresh()
	c._pockets.refresh(c._map)
	if c._ground != null:
		c._ground.refresh(c._map)
	c._tick_the_car_free_start(delta)
	at.append(Time.get_ticks_usec())
	var lanes := c._resolve_the_queues()
	at.append(Time.get_ticks_usec())
	c._keep_room_for_the_turning(lanes)
	c._index_the_queues(lanes)
	c._book_the_turns()
	at.append(Time.get_ticks_usec())
	c._tell_the_cars_of_her(delta)
	at.append(Time.get_ticks_usec())
	c._tell_the_cars_of_the_people()
	at.append(Time.get_ticks_usec())
	c._give_way_at_junctions()
	at.append(Time.get_ticks_usec())
	c._stop_for_gates(delta)
	c._hold_walkers_at_doors(delta)
	at.append(Time.get_ticks_usec())
	c._follow_the_focus()
	at.append(Time.get_ticks_usec())
	c._meet_the_player()
	at.append(Time.get_ticks_usec())
	c._step_the_agents(delta)
	at.append(Time.get_ticks_usec())
	var took := PackedStringArray()
	for i in range(1, at.size()):
		took.append(str(at[i] - at[i - 1]))
	_rows.append("%d,%d,%d,%s" % [_tick, c._cars.size(), at[at.size() - 1] - at[0], ",".join(took)])
	_wholes.append("%d,%d,%d,%d,0" % [_tick, c.agent_count(), c._cars.size(), at[at.size() - 1] - at[0]])


# ---------------------------------------------------------------- the step, written out ---

func _is_seen(a: CrowdAgent) -> bool:
	return a._view != null and a._view.drawn_box().intersects(Rect2(a.global_position + CrowdAgent.DRAWN_REACH.position, CrowdAgent.DRAWN_REACH.size))


func _mark(from: int) -> void:
	_spent[_group] += Time.get_ticks_usec() - from
	_calls[_group] += 1


func _step(a: CrowdAgent, delta: float) -> void:
	_group = (2 if a.is_car() else 0) + int(_is_seen(a))
	var p := _part
	var t := 0
	if p == 27:
		t = Time.get_ticks_usec()
		a.step(delta)
		_mark(t)
		return
	if p == 1:
		t = Time.get_ticks_usec()
		_mark(t)
	if p == 28:
		t = Time.get_ticks_usec()
		a.velocity()
		_mark(t)
	if p == 29 and not a.is_car() and (a._strategy as WalkerStrategy)._at_the_curb != null:
		var curb := (a._strategy as WalkerStrategy)._at_the_curb
		t = Time.get_ticks_usec()
		curb.holds()
		_mark(t)
	a._turn_back_hold = maxf(0.0, a._turn_back_hold - delta)
	var is_done := _begin_a_car(a, delta, p) if a.is_car() else _begin_a_walker(a, delta, p)
	if is_done:
		_end(a, delta, p)
		return
	if p == 4: t = Time.get_ticks_usec()
	if not a._tile_ground.has_point(a.position):
		a._hold_the_tile_of(a.position)
	var stood_on := a._tile
	a._propose_the_step(delta)
	if p == 4: _mark(t)
	if p == 5: t = Time.get_ticks_usec()
	if a._map.course_keepers().has_any():
		a._strategy.give_way_on_the_step(delta)
	if p == 5: _mark(t)
	if p == 6: t = Time.get_ticks_usec()
	a._keep_out_of_a_body(stood_on)
	if p == 6: _mark(t)
	if p == 7: t = Time.get_ticks_usec()
	var stood_at := a.position
	a.position = a._move.commit()
	if p == 7: _mark(t)
	if p == 8: t = Time.get_ticks_usec()
	a._strategy.after_the_step(a.position - stood_at)
	if a._turned_in.x >= 0 and a.junction_occupied() != a._turned_in:
		a._turned_in = Vector2i(-1, -1)
	if p == 8: _mark(t)
	if p == 9 or p == 10:
		var before := a._scan_at
		var faces := a._scan_direction
		var up := a._scan_vertical
		t = Time.get_ticks_usec()
		a._look_ahead()
		var took := Time.get_ticks_usec() - t
		if (before != a._scan_at or faces != a._scan_direction or up != a._scan_vertical) == (p == 10):
			_spent[_group] += took
			_calls[_group] += 1
	else:
		a._look_ahead()
	if p == 11: t = Time.get_ticks_usec()
	var off := a._field.has_stretch() and a._walks_off_the_stretch() and a._out_of_view()
	if off:
		a._recycle()
		_end(a, delta, p)
		return
	var diverts := a._blocked_in <= a._acts_within or a._strategy.blocked_by_a_figure()
	if p == 11: _mark(t)
	if diverts:
		if p == 12: t = Time.get_ticks_usec()
		a._strategy.divert(delta)
		if p == 12: _mark(t)
	if p == 11: t = Time.get_ticks_usec()
	var leaves := a._has_left_the_field() or (a._strategy.has_nowhere_to_turn() and a._out_of_view())
	if p == 11: _spent[_group] += Time.get_ticks_usec() - t
	if leaves:
		if p == 13: t = Time.get_ticks_usec()
		a._recycle()
		if p == 13: _mark(t)
	_end(a, delta, p)


func _begin_a_walker(a: CrowdAgent, delta: float, p: int) -> bool:
	var s := a._strategy as WalkerStrategy
	var t := 0
	if p == 3: t = Time.get_ticks_usec()
	if s._detour_left > 0.0:
		s._detour_left = maxf(0.0, s._detour_left - delta)
		if s._detour_left <= 0.0 and not s._body_detour_held:
			s._lane.end_the_detour()
	s._yield_left = maxf(0.0, s._yield_left - delta)
	if p == 3: _mark(t)
	if s._at_the_curb != null:
		if p == 2: t = Time.get_ticks_usec()
		s._at_the_curb.advance(delta, s._detour_left <= 0.0 and not s._body_detour_held, s._yield_left <= 0.0)
		if p == 2: _mark(t)
		if s._detour_left <= 0.0 and s._yield_left <= 0.0 and s._at_the_curb.rests():
			return true
	if not s._is_inside_a_hut():
		return false
	if s._lane.has_left_the_field():
		s._lane.be_recycled()
	return true


func _begin_a_car(a: CrowdAgent, delta: float, p: int) -> bool:
	var s := a._strategy as CarStrategy
	var t := 0
	if p >= 23 and p <= 26:
		t = Time.get_ticks_usec()
		match p:
			23: s._room_to_stop_in()
			24: s._distance_to_a_figure()
			25: s._room_to_turn_round_beside_her()
			26: s._following_speed()
		_mark(t)
	if p == 18: t = Time.get_ticks_usec()
	a.advance_the_picture(a.velocity() * delta)
	if p == 18: _mark(t)
	if p == 19: t = Time.get_ticks_usec()
	s._give_way(delta)
	if p == 19: _mark(t)
	if p == 20: t = Time.get_ticks_usec()
	if not s._lane.is_in_the_arc():
		s._berth.keep(s._over_for_her)
		s._berth.drives(a.speed() * delta)
		s._lane.keep_off_its_line(-s._curb_side() * s._berth.over())
	if p == 20: _mark(t)
	if a.is_turning():
		if p == 21: t = Time.get_ticks_usec()
		s._follow_the_turn(delta)
		s._claim_the_turn()
		if p == 21: _mark(t)
		return true
	if p == 22: t = Time.get_ticks_usec()
	var pocketed := s.is_in_a_pocket()
	if p == 22: _mark(t)
	if not pocketed:
		return false
	if s._lane.is_out_of_view():
		s._lane.be_recycled()
	return true


func _end(a: CrowdAgent, delta: float, p: int) -> void:
	var t := 0
	if p == 14: t = Time.get_ticks_usec()
	a._excitement.advance(delta)
	if p == 14: _mark(t)
	if p == 15: t = Time.get_ticks_usec()
	var has_a_screen := a._view != null and a.is_inside_tree()
	var covers := Rect2()
	if has_a_screen:
		covers = Rect2(a.global_position + CrowdAgent.DRAWN_REACH.position, CrowdAgent.DRAWN_REACH.size)
	var unseen := has_a_screen and not a._view.drawn_box().intersects(covers)
	if p == 15: _mark(t)
	if unseen:
		if p == 16: t = Time.get_ticks_usec()
		a._look.goes_unseen(a.velocity())
		a._picture_is_stale = true
		a._drawn_every_frame = false
		if p == 16: _mark(t)
		return
	if p == 17: t = Time.get_ticks_usec()
	_show(a, has_a_screen, covers)
	if p == 17: _mark(t)


func _show(a: CrowdAgent, has_a_screen: bool, covers: Rect2) -> void:
	var picture := a._look.picture(a.velocity())
	var drawn_heading := a._look.heading_key()
	var changed := a._picture_is_stale or picture != a._picture or drawn_heading != a._drawn_heading
	a._picture = picture
	a._drawn_heading = drawn_heading
	a._picture_is_stale = false
	a._drawn_every_frame = a._look.changes_between_ticks() and (not has_a_screen or a._view.shown_box().intersects(covers))
	if a._drawn_every_frame:
		a.set_process(true)
		return
	if changed:
		a._was_marked = a._carets and a._excitement.caret_strength() > 0
		a.queue_redraw()
		a._cast_shadow()
		return
	if a._carets and (a._excitement.caret_strength() > 0 or a._was_marked):
		a._was_marked = a._excitement.caret_strength() > 0
		a.queue_redraw()


# ---------------------------------------------------------------- how often an answer differs ---

func _tell(what: String) -> void:
	if not _tally.has(what):
		_tally[what] = PackedInt64Array([0, 0, 0, 0])
	_tally[what][_group] += 1


## Counts `what` when `value` is not what it was a tick ago for this agent.
func _differs(was: Dictionary, now: Dictionary, what: String, value: Variant) -> bool:
	now[what] = value
	if was.has(what) and was[what] != value:
		_tell("differs: " + what)
		return true
	return false


## What the traffic's own pass answered each car this tick: her, the people, the junction, the queue.
func _census_of_the_tick(c: Crowd) -> void:
	for car in c._cars:
		_group = 2 + int(_is_seen(car))
		var s := car._strategy as CarStrategy
		var id := -int(car.get_instance_id())
		var was: Dictionary = _last.get(id, {})
		var now := {}
		var past := s.past_her()
		_differs(was, now, "T her: worked out", past.is_worked_out())
		_differs(was, now, "T her: pace, room, hold or set off", [snappedf(past.pace(), 0.5), snappedf(past.room(), 1.0) if past.room() < INF else INF, past.holds_before_the_junction(), past.may_set_off()])
		_differs(was, now, "T her: does anything", past.pace() < s._lane.cruise_speed() or past.room() < INF or past.holds_before_the_junction() or not past.may_set_off())
		if past.is_worked_out():
			_tell("T her: is worked out")
		_differs(was, now, "T people: is there room to stop in", s._room_before_people < INF)
		_differs(was, now, "T junction: holds", car.junction_hold < INF)
		_differs(was, now, "T junction: which is ahead", car.junction_ahead())
		_differs(was, now, "T junction: box held", car.box_held())
		_differs(was, now, "T queue: lane key", car.lane_key())
		_differs(was, now, "T queue: has a leader", car._gap_ahead < INF)
		_differs(was, now, "T queue: gap over a px", roundi(car._gap_ahead) if car._gap_ahead < INF else -1)
		_differs(was, now, "T queue: leader's speed", car.leader_speed)
		_last[id] = now


func _look_before(a: CrowdAgent) -> void:
	_group = (2 if a.is_car() else 0) + int(_is_seen(a))
	_tell("agent ticks")
	_before = {"scan": [a._scan_at, a._scan_vertical, a._scan_direction], "at": a.position}
	if a.is_car():
		var s := a._strategy as CarStrategy
		var brake := 2.0 * CarStrategy.CAR_ZEBRA_APPROACH_BRAKE
		var stops := s._room_to_stop_in()
		var beside := s._room_to_turn_round_beside_her()
		var figure := s._distance_to_a_figure()
		var terms: Array[float] = [a._cruise,
				sqrt(brake * a.junction_hold) if a.junction_hold < INF else INF,
				sqrt(brake * a.gate_hold) if a.gate_hold < INF else INF,
				sqrt(Tuning.CAR_TURN_SPEED * Tuning.CAR_TURN_SPEED + brake * a._turn_run_up) if a.is_turning() else INF,
				sqrt(brake * stops) if stops < INF else INF,
				sqrt(brake * s._room_before_people) if s._room_before_people < INF and not s._waits_for_people else INF,
				sqrt(brake * beside) if beside < INF else INF,
				sqrt(brake * figure) if figure < INF else INF,
				s._following_speed(),
				s._past_her.pace(),
				0.0 if not s._past_her.may_set_off() else INF]
		var least := 0
		for i in terms.size():
			if terms[i] < terms[least]:
				least = i
		_before["by"] = ["cruise", "junction", "gate", "turn", "blockage", "people", "beside her", "figure", "leader", "her pace", "her set off"][least]
		_before["figure"] = figure
		_before["stops"] = stops
		return
	var curb := (a._strategy as WalkerStrategy)._at_the_curb
	_before["counts"] = true
	if curb == null:
		return
	_before["counts"] = curb._asks_in > 0
	if curb._asks_in > 0:
		_tell("curb: counts down")
	elif curb._settled and curb._stands and curb._aside_left <= 0.0:
		_tell("curb: looks for a gap")
	else:
		_tell("curb: works out where he stands to it")


func _look_after(a: CrowdAgent) -> void:
	var id := int(a.get_instance_id())
	var was: Dictionary = _last.get(id, {})
	var now := {}
	var moved: Vector2 = a.position - (_before["at"] as Vector2)
	var causes := PackedStringArray()
	if moved.length() > 40.0:
		causes.append("recycled")
	_differs(was, now, "S tile", a._tile)
	if _before["scan"] != [a._scan_at, a._scan_vertical, a._scan_direction]:
		_tell("look ahead: scanned")
	_differs(was, now, "S blocked in", a._blocked_in)
	_differs(was, now, "S corridor crossed", a._lane_view.corridor_crossed())
	_differs(was, now, "S left the field", a._has_left_the_field())
	_differs(was, now, "S seen", _group % 2)
	_differs(was, now, "S sector", a._look.view)
	if _differs(was, now, "S street", [a._vertical, a._corridor]):
		causes.append("turned into another street")
	elif _differs(was, now, "S direction", a._direction):
		causes.append("turned round")
	if a._strategy.blocked_by_a_figure():
		_tell("S blocked by a figure")
	if a.is_car():
		_differs(was, now, "S is turning", a.is_turning())
		if _differs(was, now, "S speed", snappedf(a._speed, 0.01)):
			_tell("speed moves, by: " + str(_before["by"]))
		else:
			_tell("speed stands, by: " + str(_before["by"]))
			if a._speed == 0.0:
				_tell("speed is nought")
		if _differs(was, now, "S what decides its speed", _before["by"]):
			causes.append("decided by " + str(_before["by"]))
		if _differs(was, now, "S takes or ends a turn", a._turn):
			causes.append("a turn taken or ended")
		_differs(was, now, "S a figure is ahead", _before["figure"] < INF)
		_differs(was, now, "S a blockage is ahead", _before["stops"] < INF)
	else:
		var s := a._strategy as WalkerStrategy
		var curb := s._at_the_curb
		if curb != null:
			if _differs(was, now, "S curb: stands, set out or turns", [curb._stands, curb._set_out, curb._turns, curb.holds()]):
				causes.append("the curb: stands, sets out or is over")
			_differs(was, now, "S curb: pace", curb.goes())
			if curb._is_at_it:
				_tell("curb: is at it")
			if not bool(_before["counts"]) and curb._asks_in == 0:
				_tell("curb asks again next tick: " + ("no road there" if not curb._is_a_road else "is out on the road" if curb._set_out else "stands" if curb._stands else "comes to it"))
			if curb.holds():
				_tell("curb: is held")
			if curb.rests():
				_tell("curb: rests")
		if _differs(was, now, "S yields", s._yield_left > 0.0):
			causes.append("yields to a figure or to her")
		if _differs(was, now, "S steps aside", s._detour_left > 0.0):
			causes.append("steps aside for a figure or her")
		if _differs(was, now, "S goes round a body", s._body_detour_held):
			causes.append("goes round a body")
		if _differs(was, now, "S line", snappedf(a._lane_centre + a._detour, 0.01)) and causes.is_empty():
			causes.append("the curb's line" if curb != null and curb._steers else "another line")
		if _differs(was, now, "S pace", snappedf(s.paced(a._speed), 0.01)) and causes.is_empty():
			causes.append("the curb's pace")
		if s._yield_left > 0.0:
			_tell("yields")
		if s._detour_left > 0.0:
			_tell("steps aside")
		var near := a._map.course_keepers().walker_keepers_near(a.position)
		if not near.is_empty():
			_tell("give way: somebody in its cell")
			for keeper: SeparationPass.Keeper in near:
				if keeper.at.distance_squared_to(a.position) <= WalkerStrategy._FIGURE_NOTICE_SQUARED:
					_tell("give way: somebody within notice")
					break
	if moved == Vector2.ZERO:
		_tell("did not move")
	_last[id] = now
	if was.is_empty():
		return
	if causes.is_empty():
		_tell("PLAN HOLDS")
	else:
		_tell("PLAN BREAKS")
		_tell("breaks: " + causes[0])
