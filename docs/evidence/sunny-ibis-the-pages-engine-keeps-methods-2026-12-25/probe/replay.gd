extends Node
## Puts her on the way of a phone's frame record in the real game, day 1, and reports the scratch timers
## (`PT`) and the game's own frame record. On a page: `?way=a&until=N`; natively PT_WAY, PT_UNTIL, PT_OUT.
const MainScript := preload("res://src/main.gd")
var _main: MainScript
var _title: TitleScreen
var _player: Stroller
var _crowd: Crowd
var _way: Array = []
var _tick := -1
var _at := 0
var _until := 1000000
var _out := ""
var _builds := 0
var _full := 34
var _force := -1
var _digests: Dictionary[String, PackedInt64Array] = {"her": PackedInt64Array(), "people": PackedInt64Array(), "cars": PackedInt64Array(), "events": PackedInt64Array(), "rims": PackedInt64Array()}
var _halo: ExcitementHalo
var _whole: Dictionary = {}

func _asked(name: String, otherwise: String) -> String:
	if OS.get_name() == "Web":
		var got: Variant = JavaScriptBridge.eval("new URLSearchParams(location.search).get('%s')||''" % name)
		return str(got) if str(got) != "" else otherwise
	var env := "PT_" + name.to_upper()
	return OS.get_environment(env) if OS.has_environment(env) else otherwise

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -1000000
	var which := _asked("way", "a")
	_until = int(_asked("until", "1000000"))
	_out = _asked("out", "")
	_builds = int(_asked("builds", "0"))
	_force = int(_asked("force", "-1"))
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://pt/way-%s.json" % which))
	_way = file["way"]
	var scene: PackedScene = load("res://scenes/main.tscn")
	_main = scene.instantiate() as MainScript
	_main.use_save(GameSave.new("user://pt_replay.json"))
	var flags := PackedStringArray(["--no-save", "--no-telemetry", "--seed", str(int(file["seed"])), "--no-focus-pause", "--frame-record"])
	if _asked("day", "") != "":
		flags.append_array(["--day", _asked("day", "")])
	_main.configure(RunConfig.parse(flags, "", true, false, {}, OS.get_name() != "Web"))
	if OS.get_name() != "Web":
		_main.use_frame_records_dir(_out + "-records")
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
	for _settle in 60:
		await get_tree().physics_frame
	_title.start_requested.emit(ControlsMode.Mode.TAP, true, ControlsMode.Side.LEFT)
	while not _player.is_in_group("player") or _player.is_led():
		await get_tree().physics_frame
	print("[pt] plays at ", _player.global_position)
	_player.set_physics_process(false)
	_tick = 0
	PT.on = true

func _physics_process(delta: float) -> void:
	if _tick < 0:
		return
	_tick += 1
	var cars := 0
	for agent in _crowd.agents():
		cars += int(agent.is_car())
	var turn := floori(_tick / 24.0)
	if _force >= 0:
		PT.variant = _force
		_digest()
	PT.timed = _asked("timed", "") != ""
	if _builds > 0:
		var round_of := turn % (2 * _builds)
		PT.variant = round_of if round_of < _builds else 2 * _builds - 1 - round_of
		PT.slot = PT.variant if cars >= _full else 4
		if _tick % 24 < 6:
			PT.slot = 5
		if _asked("turn", "") == "plans":
			# The same code, with plans and without: Crowd.use_plans() is read as a day starts, so each is told.
			for agent in _crowd.agents():
				agent.call(&"use_plans", PT.variant == 1)
			PT.variant = 0
	else:
		# Coarse, the kinds of body told apart, and every part: 24 ticks each.
		PT.fine = turn % 3 == 2
		PT.kinds = turn % 3 == 1
		PT.slot = (0 if cars == 0 else 3) + turn % 3 if cars == 0 or cars >= _full else 6
	if _builds == 0 and _asked("plain", "") != "":
		PT.fine = false
		PT.kinds = false
	PT.ticks[PT.slot] += 1
	while _at < _way.size() - 1 and (_way[_at] as Array)[0] < _tick:
		_at += 1
	var one: Array = _way[_at]
	var to := Vector2(one[1] as float, one[2] as float)
	if _at > 0:
		var before: Array = _way[_at - 1]
		var span := maxf(1.0, (one[0] as float) - (before[0] as float))
		to = Vector2(before[1] as float, before[2] as float).lerp(to, clampf((_tick - (before[0] as float)) / span, 0.0, 1.0))
	var going := (to - _player.global_position) / delta
	if going.length() > 400.0:
		going = Vector2.ZERO
	var baby := _player.get_node("Baby") as Baby
	baby._excitement = minf(baby._excitement, 45.0)
	_player.velocity = going
	_player._physics_process(delta)
	_player.velocity = going
	_player.global_position = to
	if (_at == _way.size() - 1 and _tick > (one[0] as float)) or _tick > _until:
		_write()

## What everybody does and what is drawn over them on this tick, as one number.
func _digest() -> void:
	var her: Array = [_player.global_position, (_player.get_node("Baby") as Baby)._excitement]
	var people: Array = []
	var cars: Array = []
	for agent in _crowd.agents():
		var all: Array = cars if agent.is_car() else people
		all.append_array([agent.position, agent.heading(), agent.speed()])
		if agent.is_car():
			all.append(agent.mood().caret_strength())
	var placed: Array = []
	var rims: Array = []
	var events := _main.find_children("*", "EventManager", true, false)[0] as EventManager
	for instance in events.instances():
		placed.append_array([instance.row().id(), instance.position, instance.source().caret_strength(), instance.source().landed(),
				instance.source().expected_impact_at(_player.global_position)])
		var rim := instance.source().rim()
		if rim != null and rim.is_held():
			rims.append_array([instance.row().id(), rim.held_halo()._target_alpha, rim.held_halo()._target_colour])
	_note("her", her)
	_note("people", people)
	_note("cars", cars)
	_note("events", placed)
	_note("rims", rims)

func _note(what: String, all: Array) -> void:
	var kept := _digests[what]
	kept.append(hash(var_to_str(all)))
	_digests[what] = kept

func _process(_delta: float) -> void:
	if _tick > 0:
		PT.pictures[PT.slot] += 1

func _write() -> void:
	set_physics_process(false)
	PT.on = false
	var pair := PT.pair_cost()
	var said := JSON.stringify({"spent": PT.spent, "calls": PT.calls, "ticks": PT.ticks, "pictures": PT.pictures, "pair": pair, "tick": _tick, "digests": _digests, "sizes": [_crowd.agents().size()]})
	var recorder := _main.find_children("*", "FrameRecorder", true, false)[0] as FrameRecorder
	var record := recorder._report_text()
	if OS.get_name() == "Web":
		JavaScriptBridge.eval("window.__lag.blobs.push(%s);window.__lag.blobs.push(%s);" % [JSON.stringify(said), JSON.stringify(record)])
		print("[pt] done")
		return
	var file := FileAccess.open(_out + "-pt.json", FileAccess.WRITE)
	file.store_string(said)
	file.close()
	file = FileAccess.open(_out + "-frames.json", FileAccess.WRITE)
	file.store_string(record)
	file.close()
	print("[pt] done")
	get_tree().quit()
