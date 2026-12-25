extends Node
## Whether a change to the crowd's step moves anybody, draws anybody otherwise, and what the tick costs:
## replays the way of a phone's frame record in the real main scene, headless.
##
## Run: `godot --headless --fixed-fps 60 --path . res://tests/probes/lag_steps.tscn -- --no-save`, with
## `STEPS_WAY` (a json of [tick, x, y]), `STEPS_SEED`, `STEPS_DAY`, `STEPS_OUT` (the folder and the
## beginning of the files' names), `STEPS_UNTIL` (the last tick), `STEPS_MODE`:
## - `whole` times the live tick in one block, and every 100 ticks prints a digest of where everybody is,
##   how fast and which way, which two builds that walk the crowd alike print alike.
## - `picture` also holds each walker's drawn sector, and whether it walks or stands, against a look told
##   of every tick, seen or not, and counts where they differ on a tick the walker is on the screen.
## - `turns` lets two or more builds take turns inside one run, so that the machine's load falls on all
##   alike: it sets a static `variant` on `CrowdTiming`, which nothing checked in has. Give the code under
##   test one for the run of a comparison, read it where the builds differ, and take it out again.
##   `STEPS_BUILDS` (2 unless set) says how many builds there are; 0 is the build as it was.
## - `plans` lets the crowd that lays plans (`Crowd.use_plans()`, build 1) and the one that lays none (build 0) take
##   turns the same way, with nothing set anywhere.
## - `each` times every step of a walker nobody sees by itself, and says how many there are a tick of each kind and what one
##   costs: on a plan with nobody asked, on a plan and asked, whole with a plan laid after it, and whole with none laid, by the
##   reason.
##
## `STEPS_PLANS=0` has nobody lay a plan, in every mode but `plans`: the digests are the same with it and without.
##
## `STEPS_TRUCK` is the tick from which on a fire truck is called to where she stands, as a fire she sees calls it in, and with
## each digest the place it has come to is said.
##
## The times of a tick are written to `<STEPS_OUT>-whole.csv`, the last column the build.

const MainScript := preload("res://src/main.gd")

class Ticker extends Node:
	var of: Callable
	func _physics_process(delta: float) -> void:
		of.call(delta)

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
var _wholes: Array[String] = []
var _is_called := false
var _bumps := 0

## `picture`'s looks told of every tick, by walker, whether each was off the screen the tick before, and
## what was counted: walker ticks seen, those with another sector, those walking in one and standing in
## the other, ticks a walker came back onto the screen, those with another sector, and those standing.
var _shadows: Dictionary[int, WalkerLook] = {}
var _was_unseen: Dictionary[int, bool] = {}
var _pictures := PackedInt64Array([0, 0, 0, 0, 0, 0])
var _lays_plans := true
## `each`'s sums: its ticks, and by what kind of step a walker nobody sees took, how many there were and their us.
var _each_ticks := 0
var _each_count: Dictionary[String, int] = {}
var _each_us: Dictionary[String, int] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -1000000
	_mode = OS.get_environment("STEPS_MODE")
	_out = OS.get_environment("STEPS_OUT")
	_lays_plans = OS.get_environment("STEPS_PLANS") != "0"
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
	_crowd.set_physics_process(false)
	var ticker := Ticker.new()
	ticker.of = _crowd_tick
	_crowd.add_child(ticker)
	for _settle in 200:
		await get_tree().physics_frame
	_title.start_requested.emit(ControlsMode.Mode.TAP, true, ControlsMode.Side.LEFT)
	while not _player.is_in_group("player") or _player.is_led():
		await get_tree().physics_frame
	print("[steps] plays at ", _player.global_position)
	_tick = 0
	EventBus.crowd_bumped.connect(func(_at: Vector2) -> void: _bumps += 1)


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
	if not _is_called and OS.has_environment("STEPS_TRUCK") and _tick >= int(OS.get_environment("STEPS_TRUCK")):
		_is_called = _events()._spawner._summon_the_sighted_row(Shipped.rows().by_id("burning_building"), to)
	if (_at == _way.size() - 1 and _tick > (one[0] as float)) or _tick > _until:
		_write()


func _events() -> EventManager:
	return _main.find_children("*", "EventManager", true, false)[0] as EventManager


func _write() -> void:
	set_physics_process(false)
	print("[steps] she bumped into somebody %d times" % _bumps)
	if _mode == "picture":
		print("[steps] pictures: %d walker ticks on the screen, %d with another sector, %d walking against standing; "
				% [_pictures[0], _pictures[1], _pictures[2]]
				+ "%d came back onto it (%d of them standing), %d of those with another sector"
				% [_pictures[3], _pictures[5], _pictures[4]])
	if _mode == "each":
		for what: String in _each_count:
			print("[steps] each: %s, %.2f a tick at %.2f us"
					% [what, float(_each_count[what]) / _each_ticks, float(_each_us[what]) / _each_count[what]])
	var file := FileAccess.open("%s-whole.csv" % _out, FileAccess.WRITE)
	file.store_line("tick,agents,cars,us,build")
	for line in _wholes:
		file.store_line(line)
	file.close()
	get_tree().quit()


func _crowd_tick(delta: float) -> void:
	if not _crowd.can_process():
		return
	if not _lays_plans:
		_have_them_lay_plans(false)
	if _tick < 1:
		_crowd._tick_the_crowd(delta)
		return
	match _mode:
		"turns":
			_take_a_turn(delta)
		"plans":
			_plan_in_turns(delta)
		"each":
			_time_each_step(delta)
		"picture":
			_hold_the_pictures(delta)
		_:
			_time_the_tick(delta, 0)
	if _tick % 100 == 0:
		_say_where_they_are()
		for instance in _events().instances():
			if instance.row_id() == "fire_truck":
				print("[steps] a fire truck at digest %d stands at %s" % [_tick, instance.global_position])


func _time_the_tick(delta: float, build: int) -> void:
	var began := Time.get_ticks_usec()
	_crowd._tick_the_crowd(delta)
	_wholes.append("%d,%d,%d,%d,%d" % [_tick, _crowd.agent_count(), _crowd._cars.size(), Time.get_ticks_usec() - began, build])


## The builds in turns, 24 ticks each and there and back, so that no build always follows the same one; the
## first ticks of a turn are not kept, while what a build holds on to settles.
func _take_a_turn(delta: float) -> void:
	var builds := int(OS.get_environment("STEPS_BUILDS")) if OS.has_environment("STEPS_BUILDS") else 2
	var round_of := floori(_tick / 24.0) % (2 * builds)
	var which := round_of if round_of < builds else 2 * builds - 1 - round_of
	(load("res://src/crowd/crowd_timing.gd") as GDScript).set("variant", which)
	_time_the_tick(delta, which)
	if _tick % 24 < 8:
		_wholes.pop_back()


func _have_them_lay_plans(now: bool) -> void:
	for agent in _crowd.agents():
		agent.use_plans(now)
		if not now:
			agent.end_the_plan()


## Plans on and off in turns of 24 ticks, there and back, the first ticks of a turn not kept.
func _plan_in_turns(delta: float) -> void:
	var turn := floori(_tick / 24.0) % 4
	var with_plans := turn == 1 or turn == 2
	_have_them_lay_plans(with_plans)
	_time_the_tick(delta, int(with_plans))
	if _tick % 24 < 8:
		_wholes.pop_back()


## The live tick with the clock read before and after each walker's step, which costs each about a tenth of a us.
func _time_each_step(delta: float) -> void:
	_crowd._advance_the_world(delta)
	_crowd._follow_the_focus()
	_crowd._meet_the_player()
	var keepers := (_crowd._map as CityMap).course_keepers()
	var inside := (_crowd._field as CrowdField).well_inside()
	var drawn := (_crowd._view as CrowdView).drawn_box()
	_each_ticks += 1
	for agent in _crowd.agents():
		if agent.is_car() or not agent._is_unseen():
			agent.step(delta)
			continue
		if keepers.has_a_changed_one_near(agent.position):
			_count("(a figure near changed)", 0)
		var on_a_plan := agent.is_on_a_plan()
		var began := Time.get_ticks_usec()
		var is_quiet := agent.goes_on_quietly(delta, keepers, inside, drawn)
		if not is_quiet:
			agent.step(delta)
		var took := Time.get_ticks_usec() - began
		if is_quiet:
			_count("on a plan, nobody asked", took)
		elif on_a_plan:
			_count("on a plan, asked", took)
		elif agent.is_on_a_plan():
			_count("whole, a plan laid after it", took)
		else:
			_count("whole, none laid: " + _why_no_plan(agent, delta), took)


func _count(what: String, took: int) -> void:
	_each_us[what] = _each_us.get(what, 0) + took
	_each_count[what] = _each_count.get(what, 0) + 1


## The first of the reasons `LaneMover._lay_a_plan()` and `WalkerStrategy.lay_a_plan()` lay none for, in their order.
func _why_no_plan(agent: CrowdAgent, delta: float) -> String:
	var kind := agent._strategy as WalkerStrategy
	var lane := kind._lane
	if not agent._is_unseen():
		return "he is seen now"
	if kind._stands_at_the_curb() and kind._at_the_curb.rests():
		return "he rests at a curb"
	if agent._held_by_a_body:
		return "held at a body"
	if agent._blocked_in <= agent._acts_within:
		return "something ahead that he acts on"
	if kind._detour_left > 0.0:
		return "steps aside for somebody"
	if kind._yield_left > 0.0:
		return "hurries or waits for somebody"
	if kind._door_state != WalkerStrategy.DoorState.WALKING or kind._door_hold != null or kind._refused_hut != null or lane.door_ahead() != null:
		return "a hut"
	if lane.corridor_crossed() != lane.junction_index():
		return "comes to another corridor"
	if agent.steering_added_to(Vector2.ZERO) != Vector2.ZERO:
		return "steers to his line"
	var covered := kind.paced(agent.speed()) * delta
	if covered < 0.0:
		return "steps back"
	if covered > 0.0 and lane.ticks_on_this_ground(covered) <= 0:
		return "the edge of his tile or corridor is a step away"
	return "a figure is a step away"


## Whether two builds walk the crowd alike: a digest of every agent's place, speed and heading, in the
## crowd's order, with the sums of the places beside it, to be compared between logs.
func _say_where_they_are() -> void:
	var walkers := Vector2.ZERO
	var cars := Vector2.ZERO
	var places := PackedVector2Array()
	var speeds := PackedFloat32Array()
	for agent in _crowd.agents():
		if agent.is_car():
			cars += agent.position
		else:
			walkers += agent.position
		places.append(agent.position)
		places.append(agent.heading())
		speeds.append(agent.speed())
	print("[steps] at tick %d digest %d %d walkers %.1f %.1f cars %.1f %.1f" % [_tick,
			hash(places.to_byte_array()), hash(speeds.to_byte_array()), walkers.x, walkers.y, cars.x, cars.y])


## One tick, and the walkers' pictures held against what a look told of every tick would draw.
func _hold_the_pictures(delta: float) -> void:
	var stood: Dictionary[int, Vector2] = {}
	for agent in _crowd.agents():
		if agent.is_car():
			continue
		var id := int(agent.get_instance_id())
		stood[id] = agent.position
		if not _shadows.has(id):
			var made := WalkerLook.new(agent)
			made.view = (agent._look as WalkerLook).view
			_shadows[id] = made
	_crowd._tick_the_crowd(delta)
	for agent in _crowd.agents():
		var id := int(agent.get_instance_id())
		if agent.is_car() or not stood.has(id):
			continue
		var shadow := _shadows[id]
		var covered := agent.position - stood[id]
		if covered.length() > 40.0:
			shadow.restart()
		else:
			shadow.advance(covered)
		var drawn := shadow.picture(agent.velocity())
		var unseen := agent._picture_is_stale
		var came_back: bool = not unseen and _was_unseen.get(id, false)
		_was_unseen[id] = unseen
		if unseen:
			continue
		var look := agent._look as WalkerLook
		_pictures[0] += 1
		_pictures[1] += int(look.view != drawn.x)
		_pictures[2] += int(look._walking != shadow._walking)
		if came_back:
			_pictures[3] += 1
			_pictures[4] += int(look.view != drawn.x)
			_pictures[5] += int(not shadow._walking)
