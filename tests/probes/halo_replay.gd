extends Node
## What the halo draws and what its frame costs, over a replayed walk in the real main scene, headless.
##
## Run: `godot --headless --fixed-fps 60 --path . res://tests/probes/halo_replay.tscn -- --no-save`, with
## `HALO_OUT` (the folder and the beginning of the files' names, a path), and optionally `HALO_SEED`
## (the run's seed, 4242), `HALO_DAY` (1), `HALO_WAY` (a json file of `[tick, x, y]` she is carried
## along; without it she walks down from the doorstep and then back and forth along the street) and
## `HALO_UNTIL` (the last tick, 2100). `HALO_INVINCIBLE` set keeps her from losing the day.
##
## Every drawn frame it runs the halo itself, after everything else has had the frame, timed, and then
## writes down what a player could see of it: every rim held, with the strength and colour it was told,
## and every caret up, each at its body's place, with her excitement. Two builds that write the same
## `-drawn.txt` drew the same halos on the same bodies with the same strength on every frame, and the
## same carets. `-us.csv` holds the halo's own time, a row a frame.

const MainScript := preload("res://src/main.gd")
const WALK_FROM_DOOR_TICKS := 90
const LEG_TICKS := 60

var _main: MainScript
var _title: TitleScreen
var _player: Stroller
var _crowd: Crowd
var _events: EventManager
var _baby: Baby
var _halo: ExcitementHalo
var _way: Array = []
var _at := 0
var _tick := -1
var _until := 2100
var _out := ""
var _drawn: FileAccess
var _times := PackedStringArray()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000000
	process_physics_priority = -1000000
	_out = OS.get_environment("HALO_OUT")
	if OS.has_environment("HALO_UNTIL"):
		_until = int(OS.get_environment("HALO_UNTIL"))
	if OS.has_environment("HALO_WAY"):
		_way = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("HALO_WAY")))
	var scene: PackedScene = load("res://scenes/main.tscn")
	_main = scene.instantiate() as MainScript
	_main.use_save(GameSave.new("user://halo_replay.json"))
	var run_seed := OS.get_environment("HALO_SEED") if OS.has_environment("HALO_SEED") else "4242"
	var flags := PackedStringArray(["--no-save", "--no-telemetry", "--seed", run_seed,
			"--no-focus-pause"])
	# `--invincible` stands her meter still, so nothing lands and every rim reads at its faintest:
	# asked for only where a day has to last the whole walk.
	if OS.has_environment("HALO_INVINCIBLE"):
		flags.append("--invincible")
	if OS.has_environment("HALO_DAY"):
		flags.append_array(["--day", OS.get_environment("HALO_DAY")])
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
	for _settle in 200:
		await get_tree().physics_frame
	_title.start_requested.emit(ControlsMode.Mode.TAP, true, ControlsMode.Side.LEFT)
	while not _player.is_in_group("player") or _player.is_led():
		await get_tree().physics_frame
	_crowd = _main.find_children("*", "Crowd", true, false)[0] as Crowd
	_events = _main.find_children("*", "EventManager", true, false)[0] as EventManager
	_baby = _player.get_node("Baby") as Baby
	_halo = _main.find_children("*", "ExcitementHalo", true, false)[0] as ExcitementHalo
	_drawn = FileAccess.open(_out + "-drawn.txt", FileAccess.WRITE)
	print("[halo] plays at ", _player.global_position)
	_tick = 0


func _physics_process(delta: float) -> void:
	if _tick < 0:
		return
	_tick += 1
	_player.set_physics_process(false)
	var to := _where(delta)
	_player.velocity = (to - _player.global_position) / delta
	if _player.velocity.length() > 400.0:
		_player.velocity = Vector2.ZERO
	_player.global_position = to
	if _tick > _until or (not _way.is_empty() and _at == _way.size() - 1
			and _tick > int((_way[_at] as Array)[0] as float)):
		_write()


## Where she is on this tick: along the way handed in, or the walk of this probe's own.
func _where(delta: float) -> Vector2:
	if _way.is_empty():
		var heading := Vector2.DOWN
		if _tick >= WALK_FROM_DOOR_TICKS:
			var leg := floori(float(_tick - WALK_FROM_DOOR_TICKS) / LEG_TICKS)
			heading = Vector2.RIGHT if leg % 2 == 0 else Vector2.LEFT
		return _player.global_position + heading * Tuning.WALK_SPEED * delta
	while _at < _way.size() - 1 and ((_way[_at] as Array)[0] as float) < _tick:
		_at += 1
	var one: Array = _way[_at]
	var to := Vector2(one[1] as float, one[2] as float)
	if _at > 0:
		var before: Array = _way[_at - 1]
		var span := maxf(1.0, (one[0] as float) - (before[0] as float))
		to = Vector2(before[1] as float, before[2] as float).lerp(to,
				clampf((_tick - (before[0] as float)) / span, 0.0, 1.0))
	return to


func _process(delta: float) -> void:
	if _tick < 1 or _halo == null:
		return
	_halo.set_process(false)
	var from := Time.get_ticks_usec()
	_halo._process(delta)
	var took := Time.get_ticks_usec() - from
	_times.append("%d,%d,%d" % [_tick, took, _crowd.agent_count() + _events.instances().size()])
	_drawn.store_line(_what_is_drawn())


## One frame as a line: the tick, her excitement, then every rim held and every caret up, sorted.
func _what_is_drawn() -> String:
	var seen := PackedStringArray()
	for instance in _events.instances():
		_look_at(instance.source(), str(instance.row_id()), true, seen)
	for agent in _crowd.agents():
		_look_at(agent.mood(), "car" if agent.is_car() else "walker", agent.is_car(), seen)
	seen.sort()
	return "%d %.4f %s" % [_tick, _baby.excitement_level(), " ".join(seen)]


func _look_at(source: ExcitementSource, what: String, carries_a_caret: bool,
		into: PackedStringArray) -> void:
	var at := source.body().global_position
	var rim := source.rim()
	if rim != null and rim.is_held():
		var halo := rim.held_halo()
		if halo != null:
			into.append("rim:%s@%.2f,%.2f:%.5f:%s" % [what, at.x, at.y, halo._target_alpha,
					halo._target_colour.to_html()])
	if carries_a_caret and source.caret_strength() > 0:
		into.append("caret:%s@%.2f,%.2f:%d" % [what, at.x, at.y, source.caret_strength()])


func _write() -> void:
	set_physics_process(false)
	set_process(false)
	var file := FileAccess.open(_out + "-us.csv", FileAccess.WRITE)
	file.store_line("tick,us,sources")
	for line in _times:
		file.store_line(line)
	file.close()
	_drawn.close()
	get_tree().quit()
