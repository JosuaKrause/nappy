extends Node
## **Plays the old game and writes down, step by step, all that its run log's observer reads and every line its log
## writes.** `ask.sh` runs it, one boot of the game for each case. It boots `main.tscn` under this node, as
## `recordings/day-flow/days.gd` does, holds the keys a case's script says, and presses the screens' buttons for it.
## Set in the environment: `LOG_OUT`, the file, and `LOG_CASE`, the case's name in `CASES`.
##
## A number is the 8 bytes of a `float` in hex. In a step a line that is as it was is left out (`_keep`); the test of
## `the-run-log` reads them (`crates/the-run-log/tests/old_game.rs`), which says what each holds. Of what the day
## placed only the rows are written (`V`), which the day's summary names.

const MAIN := "res://scenes/main.tscn"
const MainScript := preload("res://src/main.gd")
const LAST := 2147483647
const MOST_STEPS := 20000

## What each case does, in order: what is waited for (a number of steps, or a state), then what is done. `keys` holds
## these move and run actions from then on.
const CASES: Dictionary[String, Array] = {
	# A run over three days: won, lost crying, begun again, lost to a robber, begun again, lost to a car, won.
	"days": [
		["title", "press_title"], ["walking", "keys move_down"], [25, "keys move_right"], [45, "keys"],
		[45, "keys move_left run"], [20, "keys move_up"], [20, "sidewalk"], [5, "sleep"], [15, "wake"], [15, "sleep"],
		[15, "keys"], [3, "home"], ["screen", "continue"],
		["walking", "keys move_down"], [30, "keys move_left"], [60, "cry"], ["screen", "continue"],
		["walking", "keys move_down"], [30, "road"], [60, "fail robber"], ["screen", "continue"],
		["walking", "keys move_down"], [20, "keys move_right run"], [45, "car"], ["screen", "continue"],
		["walking", "keys move_down"], [20, "calm"], [45, "keys"], [45, "sidewalk"], [5, "sleep"], [5, "home"],
		["screen", "continue"], ["walking", "keys move_down"], [30, "stop"]],
	# A stand over a day's end: lost while she stands, stood on at her door, and moved on after.
	"stand": [
		["title", "press_title"], ["walking", "keys move_down"], [25, "keys"], [90, "cry"], ["screen", "continue"],
		["walking", "keys"], [135, "keys move_down"], [20, "keys"], [90, "cry"], ["screen", "continue"],
		["walking", "keys"], [300, "keys move_down"], [15, "stop"]],
	# Somebody in her way, and a horn, in the step in which a car strikes her.
	"strike": [
		["title", "press_title"], ["walking", "keys move_down"], [45, "crowded_car"], ["screen", "continue"],
		["walking", "keys move_down"], [100, "crowded_car"], ["screen", "continue"],
		["walking", "keys move_down"], [10, "stop"]],
	# A walk with turns back, a run, standing, pressing on a wall, and time to meet what is near.
	"walk": [
		["walking", "keys move_down"], [20, "keys move_right"], [66, "keys move_left"], [30, "keys move_right"],
		[30, "keys move_down run"], [40, "keys"], [40, "keys move_up"], [66, "keys move_left"], [66, "keys move_down"],
		[66, "keys move_right"], [33, "keys move_left"], [33, "stop"]],
	"long": [
		["walking", "keys move_down"], [60, "keys move_right"], [200, "keys move_left"], [90, "keys move_right"],
		[90, "keys move_down run"], [120, "keys"], [120, "keys move_up"], [200, "keys move_left"], [200, "keys move_down"],
		[200, "keys move_right"], [100, "keys move_left"], [100, "stop"]],
}

var _main: MainScript
var _lines := PackedStringArray()
var _script: Array = []
var _at := 0
var _since := 0
var _steps := 0
var _over := false
var _held: PackedStringArray = []
var _kept: Dictionary[String, String] = {}
var _logged := 0
var _told := PackedStringArray()
var _planned := false
var _numbers: Dictionary[int, int] = {}
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = LAST
	process_physics_priority = -LAST
	var named := OS.get_environment("LOG_CASE")
	_script = CASES[named.get_slice("-", 0)]
	seed(1)
	_main = (load(MAIN) as PackedScene).instantiate() as MainScript
	var flow: RunFlow = _main.get("_flow")
	flow.world_stood.connect(func(_spec: DaySpec, _world: DayWorld, _restarted: bool) -> void: _flush_log())
	# Before the session's own, so that she stands as its `start` line finds her.
	flow.day_planned.connect(_a_walk)
	_listen()
	add_child(_main)
	# After everything of the game, the observer that moves itself to the end of `main` included.
	var last := InItsTurn.new(_end_of_a_step)
	add_child(last)


class InItsTurn extends Node:
	var calls: Callable

	func _init(callback: Callable) -> void:
		calls = callback
		process_mode = Node.PROCESS_MODE_ALWAYS
		process_priority = LAST

	func _process(_delta: float) -> void:
		calls.call()


func _listen() -> void:
	EventBus.return_phase_started.connect(func() -> void: _told.append("asleep"))
	EventBus.baby_state_changed.connect(func(state: int) -> void: _told.append("baby %d" % state))
	EventBus.city_went_quiet.connect(func() -> void: _told.append("quiet"))
	# Heard before anybody else of the game, so that what the crowd and the events give her is read as the signal is
	# sent, which is what the observer's line says.
	EventBus.crowd_bumped.connect(func(at: Vector2) -> void:
		_told.append("bumped %s %s" % [_n([at.x, at.y]), _given()]))
	EventBus.car_near_miss.connect(func(at: Vector2) -> void:
		_told.append("horn %s %s" % [_n([at.x, at.y]), _given()]))
	EventBus.hard_fail_triggered.connect(func(reason: String) -> void:
		if reason == "car_strike":
			_told.append("struck " + _given()))
	EventBus.day_ended.connect(func(_day: int, result: int, cause: String, _elapsed: float) -> void:
		var day: DayController = _main.get("_day")
		_told.append("ended %d|%s|%s" % [result, cause, day.loss_reason()]))


## What the crowd and the events give her where she stands.
func _given() -> String:
	var events: EventManager = _main.call("_event_source")
	var crowd: Crowd = _main.call("_crowd_now")
	var here := _player().global_position
	return _n([crowd.sources().total_at(here), events.excitement_sources().total_at(here)])


## What the day has placed, each a line where its row is new.
func _say_plans() -> void:
	var events: EventManager = _main.call("_event_source")
	var plans := events.plans()
	for i in plans.size():
		_keep("V%d" % i, "V %d %s" % [i, plans[i].row_id()])


static func _n(numbers: Array) -> String:
	var words := PackedStringArray()
	var bytes := PackedByteArray()
	bytes.resize(8)
	for number: float in numbers:
		bytes.encode_double(0, number)
		words.append(bytes.hex_encode())
	return " ".join(words)


## The lines the log has written since the last were taken.
func _flush_log() -> void:
	var run_log: Telemetry = _main.get("_run_log")
	if run_log == null or run_log.current_log() == null:
		return
	var written := run_log.current_log().recorded_lines()
	for i in range(_logged, written.size()):
		# What is said of loading, frames and scenery drawn late hangs on the machine's own times.
		if written[i].substr(8, 8).strip_edges() not in ["texture", "frame", "spike", "ahead"]:
			_lines.append("L " + written[i])
	_logged = written.size()


## A walk has begun: what heads it and what is planned in it. Its lines are taken once the session has written them.
func _a_walk(spec: DaySpec, world: DayWorld) -> void:
	var run: RunState = _main.get("_run")
	var config: RunConfig = _main.config
	var city := world.city_map()
	var day := spec.day_number()
	_kept.clear()
	_lines.append("N")
	_say_step_lines()
	_lines.append("W %d %d %d %d %s %d %d" % [day, Tuning.act_for_day(day), run.header().run_seed(),
			city.city_seed(), _n([config.day_length_for(day)]), int(spec.closes_the_streets()),
			int(spec.walks_the_tutorial())])
	var arcs: CityState = run.attempt_spend().block_arcs()
	_lines.append("M %s|%s|%s" % [world.streets().closure_summary(), city.calm_summary(arcs),
			world.events().event_summary()])
	for closure: RoadClosure in world.streets().closures():
		var key := closure.street_key()
		_lines.append("C %d %d %d %d" % [closure.kind(), key.x, key.y, key.z])
	_planned = true


func _player() -> Stroller:
	return _main.get("_player")


## A line of this step, written where it differs from the last of its key.
func _keep(key: String, line: String) -> void:
	if _kept.get(key, "") != line:
		_kept[key] = line
		_lines.append(line)


## What the observer reads, as it stands after its own turn in this step.
func _say_step_lines() -> void:
	var day: DayController = _main.get("_day")
	var her := _player()
	var baby: Baby = _main.get("_baby")
	var events: EventManager = _main.call("_event_source")
	if day == null or her == null or baby == null or events == null or day.spec() == null:
		return
	var here := her.global_position
	var city: City = _main.get("_city")
	var map := city.map()
	_keep("D", "D %d %s" % [int(day.is_running() and not get_tree().paused), _n([day.seconds_total(), day.seconds_left()])])
	var facing := her.facing_direction()
	var way := her.input_she_moves_by()
	_keep("P", "P " + _n([here.x, here.y, facing.x, facing.y, her.velocity.x, her.velocity.y, way.x, way.y,
			her.run_excess_ratio(), her.alert_level(), int(her.is_detained())]))
	_keep("B", "B " + _n([baby.excitement_level(), baby.sleepiness_level(), int(baby.is_asleep()),
			baby.last_frame_incoming()]))
	var order := PackedStringArray()
	for instance: EventInstance in events.instances():
		# The engine's own number of an object differs from play to play: here they are numbered as they come.
		var id := str(_numbers.get_or_add(instance.get_instance_id(), _numbers.size()))
		order.append(id)
		var flags := [instance.is_gone(), instance.ends_the_day(), instance.pursues(),
				instance.is_after_a_passer_by(), instance.is_waiting(), instance.warns_by_radius(),
				instance.is_telegraphing(), instance.has_given_up(), instance.has_stopped_her(),
				instance.is_on_its_way_out(), instance.drives() and instance.closes_on(here),
				instance.field_reaches(here)]
		var bits := ""
		for flag: bool in flags:
			bits += "1" if flag else "0"
		_keep(id, "E %s %s %s %s %s" % [id, instance.row_id(), instance.logged_name(), bits,
				_n([instance.global_position.x, instance.global_position.y])])
	_keep("O", "O " + " ".join(order))
	var crowd: Crowd = _main.call("_crowd_now")
	_keep("X", "X " + _n([events.excitement_sources().total_at(here), crowd.sources().total_at(here)]))
	var streets: DayStreets = city.streets()
	var tree: RouteTree = streets.route_tree() if streets else null
	if tree != null:
		var tile := map.world_to_tile(here)
		_keep("Q", "Q %d %s" % [int(tree.corridor().depth(tile) == 0), " ".join(PackedStringArray(
				tree.branches_on(tile).map(func(branch: int) -> String: return str(branch))))])
	var edge: DangerEdge = _main.get("_edge")
	var badges := PackedStringArray()
	if edge != null and edge.badges() != null:
		for badge in edge.badges().announcing():
			badges.append("%s %s" % [badge.logged_name(), _n([badge.distance(), badge.approach()])])
	_keep("G", "G " + "|".join(badges))
	_say_plans()
	var resistance: ResistanceDirector = _main.get("_resistance")
	if resistance != null:
		var at := resistance.contact_position()
		_keep("K", "K " + _n([at.x, at.y]))


func _end_of_a_step() -> void:
	if _main == null or _player() == null or _over:
		return
	_steps += 1
	_since += 1
	if _steps > MOST_STEPS:
		push_error("log: the case does not end")
		get_tree().quit(2)
		return
	_take_a_walks_lines()
	_lines.append("S " + _n([get_process_delta_time()]))
	_say_step_lines()
	for told in _told:
		_lines.append("T " + told)
	_told.clear()
	_flush_log()
	_do_what_is_due()
	_take_what_the_act_told()
	_take_a_walks_lines()


## What an act of the script had the game say at once: heard under `H`, with all as the act left it.
func _take_what_the_act_told() -> void:
	if _planned:
		# What a new walk tells as it is set up reaches no line: the day does not go on yet.
		_told.clear()
	if _told.is_empty():
		return
	_lines.append("H")
	_say_step_lines()
	for told in _told:
		_lines.append("T " + told)
	_told.clear()
	_flush_log()


func _take_a_walks_lines() -> void:
	if _planned:
		_planned = false
		_flush_log()


func _is_there(at: Variant) -> bool:
	if at is int:
		var steps: int = at
		return _since >= steps
	var flow: RunFlow = _main.get("_flow")
	var day: DayController = _main.get("_day")
	match at as String:
		"title":
			return flow.mode() == RunFlow.Mode.TITLE and _steps >= 3
		"walking":
			# A day begun by the dev flags stands behind its title or its brief.
			if _since > 3 and flow.mode() == RunFlow.Mode.TITLE:
				_since = 0
				_act(PackedStringArray(["press_title"]))
			elif _since > 3 and flow.mode() == RunFlow.Mode.BRIEF:
				_since = 0
				_act(PackedStringArray(["continue"]))
			return flow.mode() == RunFlow.Mode.WALKING and day.is_running() and not get_tree().paused and _since >= 1
		"screen":
			var summary: CanvasLayer = _main.get("_summary")
			var showing: bool = summary != null and summary.call("is_showing")
			return showing and _since >= 3 and flow.mode() != RunFlow.Mode.WALKING
	return false


func _do_what_is_due() -> void:
	if _at >= _script.size():
		_finish()
		return
	var next: Array = _script[_at]
	if not _is_there(next[0]):
		return
	_at += 1
	_since = 0
	var what: String = next[1]
	_act(what.split(" "))


func _put_her(wanted: Callable) -> void:
	var city: City = _main.get("_city")
	var map := city.map()
	var from := map.world_to_tile(_player().global_position)
	for ring in range(1, 320):
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var at := map.tile_to_world(from + Vector2i(dx, dy))
				var taken: bool = wanted.call(map, at)
				if taken:
					_player().global_position = at
					return


func _act(words: PackedStringArray) -> void:
	var baby: Baby = _main.get("_baby")
	var flow: RunFlow = _main.get("_flow")
	match words[0]:
		"stop":
			_finish()
		"keys":
			for action in _held:
				Input.action_release(action)
			_held = words.slice(1)
			for action in _held:
				Input.action_press(action)
		"press_title":
			_main.call("_on_title_start", ControlsMode.Mode.TAP, true)
		"continue":
			_act(PackedStringArray(["keys"]))
			_main.call("_on_summary_continued", flow.mode())
		"sleep":
			baby.force_sleep()
		"wake":
			baby.call("_set_state", GameEnums.BabyState.AWAKE)
		"cry":
			baby.call("_set_state", GameEnums.BabyState.CRYING)
		"fail":
			EventBus.hard_fail_triggered.emit(words[1])
		"car":
			var crowd: Crowd = _main.call("_crowd_now")
			for agent: CrowdAgent in crowd.agents():
				if agent.is_car():
					crowd.set("_striker", agent)
					break
			EventBus.hard_fail_triggered.emit("car_strike")
		"crowded_car":
			# Both are told ahead of the strike, in its step, as a crossing with people on it does by itself.
			EventBus.crowd_bumped.emit(_player().global_position)
			EventBus.car_near_miss.emit(_player().global_position)
			_act(PackedStringArray(["car"]))
		"home":
			_put_her(func(map: CityMap, at: Vector2) -> bool:
				return map.tile_type_at_world(at) == GameEnums.TileType.HOME)
		"road":
			_put_her(func(map: CityMap, at: Vector2) -> bool: return Tile.is_road(map.tile_type_at_world(at)))
		"calm":
			_put_her(func(map: CityMap, at: Vector2) -> bool: return map.is_calm_zone(at))
		"sidewalk":
			_put_her(func(map: CityMap, at: Vector2) -> bool:
				return not map.is_calm_zone(at) and not Tile.is_road(map.tile_type_at_world(at)) \
						and map.tile_type_at_world(at) != GameEnums.TileType.HOME)


func _finish() -> void:
	if _over:
		return
	_over = true
	var file := FileAccess.open(OS.get_environment("LOG_OUT"), FileAccess.WRITE)
	file.store_string("\n".join(_lines) + "\n")
	file.close()
	print("log: %d steps, %d lines" % [_steps, _lines.size()])
	get_tree().paused = false
	get_tree().quit()
