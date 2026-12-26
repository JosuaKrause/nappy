extends Node
## **Counts which of the moments in `game/recordings/moments.tsv` a run of the old game comes to.**
## The new game is proven by walks the old one writes down, and a walk proves only what happens on it.
##
## It boots the game from `main.tscn` under this node (the same dev flags, read by `main` itself),
## or, with `MOMENTS_LOG`, reads a run log already written. Everything that happens is put into words,
## one "fact" each, and a moment is met by the first fact its `told_by` pattern finds:
##
## - `log:<kind> <text>`: a line of the run log, as handed to the log.
## - `signal:<name> <args>`: a signal of `EventBus`; a node among the args is its row's id, a place
##   is left out.
## - `row:<id>:<phase>`: a live event of the catalogue row `<id>` near her (`NEAR_PX`, `WARNED_PX`
##   while it warns, or her in its field): `waiting`, `warning`, `active`, `stopped`, `leaving`, `parked`, `spent`.
## - `behaviour:<name> <id>`: one of the things an event does, seen doing it near her.
## - `car:<state>`, `walker:<state>`, `her:<state>`, `baby:<state>`, `flow:<mode>`, `seal:near`,
##   `wall:near`, `door:near`: states asked each step.
## - `escape:<section>:row:<id>:<phase>`: a row again while she is in the escape, 1 its building,
##   2 its city, for the moments of its rooms.
##
## **It only reads.** A private variable is read by `get()`, so nothing of the game is changed for it.
##
## Set by the environment (`count.sh` sets them):
## - `MOMENTS_OUT`: the path the answers are written beside, as `<path>.met.tsv` (moment, step, day,
##   fact) and `<path>.facts.tsv` (fact, step, day: every distinct fact, for writing patterns).
## - `MOMENTS_STEPS`: physics steps after which the game is quit; 0, the default, lets it end itself.
## - `MOMENTS_LOG`: a run log to read in place of a run.

const MAIN := preload("res://scenes/main.tscn")
const MainScript := preload("res://src/main.gd")
const LIST := "res://game/recordings/moments.tsv"
const NEAR_PX := 480.0
## A warning is given from far off, so a warning counts from this far.
const WARNED_PX := 1000.0
const CAR_CLOSE_PX := 128.0
const WALKER_CLOSE_PX := 40.0
const FAST_PX_PER_SECOND := 80.0
const MOVED_PX := 48.0
const PLANS_EVERY := 10
const LOOK_UP_EVERY := 15
const SKIPPED_SIGNALS: Array[String] = ["sleepiness_changed", "excitement_changed",
		"day_time_changed"]

## Kept by the script rather than the node, so that a reload of the scene (a checkpoint, the
## escape's hand-over) carries on the same count.
static var _step := 0
static var _day := 0
static var _seen: Dictionary = {}
static var _unmet: Array[Dictionary] = []
static var _loaded := false
static var _met_file: FileAccess
static var _facts_file: FileAccess

var _main: MainScript
## The escape section she is in (`DaySpec.Section`), 0 on a day.
var _section := 0
var _cap := 0
var _event_managers: Array[Node] = []
var _crowds: Array[Node] = []
var _last_at := Vector2.INF
var _last_day := -1


## A run log that writes nothing on disk and tells the counter every line written into it.
class Heard extends "res://tests/recording_log.gd":
	var tell: Callable

	## Overrides Telemetry.note.
	func note(kind: String, text: String) -> void:
		if is_active():
			tell.call("log:%s %s" % [kind, text])


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = 1000
	_open_the_answers()
	_cap = OS.get_environment("MOMENTS_STEPS").to_int()
	var from_log := OS.get_environment("MOMENTS_LOG")
	if from_log != "":
		_read_a_log(from_log)
		get_tree().quit()
		return
	_listen()
	var heard := Heard.new()
	heard.tell = _see
	heard.begin_run(0)
	_main = MAIN.instantiate() as MainScript
	_main.use_run_log(heard)
	add_child(_main)


## Reads the list once a process, and opens the two files the answers go into.
func _open_the_answers() -> void:
	if _loaded:
		return
	_loaded = true
	var list := FileAccess.open(LIST, FileAccess.READ)
	if list == null:
		push_error("moments: cannot read %s" % LIST)
		get_tree().quit(2)
		return
	var told := -1
	while not list.eof_reached():
		var line := list.get_line()
		if line.is_empty() or line.begins_with("#"):
			continue
		var cells := line.split("\t")
		if told < 0:
			told = cells.find("told_by")
			continue
		if cells.size() <= told:
			push_error("moments: a line without its columns: %s" % line)
			continue
		var pattern := RegEx.new()
		if pattern.compile(cells[told]) != OK:
			push_error("moments: %s has a pattern that does not compile" % cells[0])
			continue
		_unmet.append({"name": cells[0], "pattern": pattern})
	var out := OS.get_environment("MOMENTS_OUT")
	if out == "":
		out = "user://moments"
	_met_file = FileAccess.open(out + ".met.tsv", FileAccess.WRITE)
	_facts_file = FileAccess.open(out + ".facts.tsv", FileAccess.WRITE)


## Says `fact` happened now: written once, and matched against every moment not met yet.
func _see(fact: String) -> void:
	if _seen.has(fact):
		return
	_seen[fact] = true
	var written := fact.replace("\t", " ").replace("\n", " ")
	_facts_file.store_line("%s\t%d\t%d" % [written, _step, _day])
	_facts_file.flush()
	for i in range(_unmet.size() - 1, -1, -1):
		var pattern: RegEx = _unmet[i]["pattern"]
		if pattern.search(fact) != null:
			var moment: String = _unmet[i]["name"]
			_met_file.store_line("%s\t%d\t%d\t%s" % [moment, _step, _day, written])
			_unmet.remove_at(i)
	_met_file.flush()


func _read_a_log(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("moments: cannot read %s" % path)
		return
	while not file.eof_reached():
		var line := file.get_line()
		_step += 1
		if line.begins_with("begin_day "):
			_day = line.get_slice(" ", 1).to_int()
		var clock := line.get_slice(" ", 0)
		if clock.is_valid_float():
			var said := line.substr(clock.length() + 1)
			_see("log:" + said)
			# A line of the log does not carry its day, which a moment of a day's end needs.
			if said.begins_with("home "):
				_see("log:day %d: %s" % [_day, said])


# ------------------------------------------------------------------ signals ---

func _listen() -> void:
	for described: Dictionary in EventBus.get_signal_list():
		var signal_name: String = described["name"]
		# The bus is a node, and a node's own signals are not the game's.
		if signal_name in SKIPPED_SIGNALS or ClassDB.class_has_signal("Node", signal_name) \
				or ClassDB.class_has_signal("Object", signal_name):
			continue
		var arguments: Array = described["args"]
		var handler: Callable
		match arguments.size():
			0: handler = _heard_0.bind(signal_name)
			1: handler = _heard_1.bind(signal_name)
			2: handler = _heard_2.bind(signal_name)
			3: handler = _heard_3.bind(signal_name)
			4: handler = _heard_4.bind(signal_name)
			5: handler = _heard_5.bind(signal_name)
			_:
				push_error("moments: %s has more arguments than are heard" % signal_name)
				continue
		EventBus.connect(signal_name, handler)


func _heard_0(signal_name: String) -> void:
	_heard(signal_name, [])


func _heard_1(a: Variant, signal_name: String) -> void:
	_heard(signal_name, [a])


func _heard_2(a: Variant, b: Variant, signal_name: String) -> void:
	_heard(signal_name, [a, b])


func _heard_3(a: Variant, b: Variant, c: Variant, signal_name: String) -> void:
	_heard(signal_name, [a, b, c])


func _heard_4(a: Variant, b: Variant, c: Variant, d: Variant, signal_name: String) -> void:
	_heard(signal_name, [a, b, c, d])


func _heard_5(a: Variant, b: Variant, c: Variant, d: Variant, e: Variant,
		signal_name: String) -> void:
	_heard(signal_name, [a, b, c, d, e])


func _heard(signal_name: String, arguments: Array) -> void:
	var words := PackedStringArray()
	for argument: Variant in arguments:
		if argument is EventInstance:
			words.append((argument as EventInstance).row_id())
		elif argument is Vector2 or argument is Vector2i:
			continue
		elif argument is float:
			var number: float = argument
			words.append("%.0f" % number)
		else:
			words.append(str(argument))
	_see("signal:%s %s" % [signal_name, " ".join(words)])


# ------------------------------------------------------------------- states ---

func _physics_process(_delta: float) -> void:
	if _main == null:
		return
	_step += 1
	if _cap > 0 and _step >= _cap:
		get_tree().quit()
		return
	var run: RunState = _main.get("_run") as RunState
	if run != null:
		_day = run.header().day()
		_section = run.facts().escape_section()
	var flow: RunFlow = _main.get("_flow") as RunFlow
	if flow != null:
		_see("flow:%s" % str(RunFlow.Mode.keys()[flow.mode()]).to_lower())
	var player: Stroller = _main.get("_player") as Stroller
	if player == null or not is_instance_valid(player) or not player.is_inside_tree():
		return
	var at := player.global_position
	_ask_about_her(player, at)
	if _step % LOOK_UP_EVERY == 1 or _event_managers.is_empty():
		_event_managers = _main.find_children("*", "EventManager", true, false)
		_crowds = _main.find_children("*", "Crowd", true, false)
	for node: Node in _event_managers:
		if is_instance_valid(node):
			_ask_about_events(node as EventManager, at)
	for node: Node in _crowds:
		if is_instance_valid(node):
			_ask_about_the_crowd(node as Crowd, at)


func _ask_about_her(player: Stroller, at: Vector2) -> void:
	if _day != _last_day:
		_last_day = _day
		_last_at = Vector2.INF
	if _last_at != Vector2.INF and at.distance_to(_last_at) > MOVED_PX:
		_see("her:moved")
	_last_at = at
	if player.is_detained():
		_see("her:detained")
	if player.is_led():
		_see("her:led")
	if not player.visible:
		_see("her:hidden")
	if player.is_carrying():
		_see("her:carrying")
	var shove: Vector2 = player.get("_shove")
	if shove != Vector2.ZERO:
		_see("her:shoved")
	var focused: bool = player.get("_camera_focused")
	if focused:
		_see("her:camera_focused")
	var alert: int = player.alert_level()
	if alert != Stroller.Alert.NONE:
		_see("her:alert:%s" % str(Stroller.Alert.keys()[alert]).to_lower())
	if player.run_excess_ratio() > 0.0:
		_see("her:running")
	elif player.is_idle():
		_see("her:standing")
	else:
		_see("her:walking")
	var pressed := player.input_she_moves_by()
	if pressed != Vector2.ZERO and not player.is_idle() \
			and absf(pressed.angle_to(player.velocity)) > 0.5:
		_see("her:slides")
	if pressed != Vector2.ZERO and player.is_idle() and not player.is_detained():
		_see("her:blocked")
	var city: City = _main.get("_city") as City
	if city != null and is_instance_valid(city) and city.map() != null:
		var tile := city.map().tile_type_at_world(at)
		_see("her:on:%s" % str(GameEnums.TileType.keys()[tile]).to_lower())
	var baby: Baby = _main.get("_baby") as Baby
	if baby != null and is_instance_valid(baby):
		_see("baby:%s" % str(GameEnums.BabyState.keys()[baby.condition()]).to_lower())
		var cue: int = baby.cue()
		_see("baby:cue:%s" % str(Baby.Cue.keys()[cue]).to_lower())
		if baby.stall_reason() != "":
			_see("baby:stall:%s" % baby.stall_reason())
		if baby.self_landed() > 0.0:
			_see("baby:fed_by_her_own_running_or_the_alley")


func _ask_about_events(events: EventManager, at: Vector2) -> void:
	for instance: EventInstance in events.instances():
		if not is_instance_valid(instance) or instance.is_gone():
			continue
		var reaches := instance.field_reaches(at)
		var near := WARNED_PX if instance.is_telegraphing() else NEAR_PX
		if instance.global_position.distance_to(at) > near and not reaches:
			continue
		var id := instance.row_id()
		var phase := "active"
		if instance.is_waiting():
			phase = "waiting"
		elif instance.has_stopped_her():
			phase = "stopped"
		elif instance.is_on_its_way_out():
			phase = "leaving"
		elif instance.has_parked():
			phase = "parked"
		elif instance.is_telegraphing():
			phase = "warning"
		var composed: EventBehaviours = instance.get("_composed") as EventBehaviours
		if composed != null and composed.barrier_post() != null \
				and composed.barrier_post().is_spent():
			phase = "spent"
		_see("row:%s:%s" % [id, phase])
		if _section != 0:
			_see("escape:%d:row:%s:%s" % [_section, id, phase])
		if instance.is_drawn_as_a_pelican():
			_see("row:pelican:%s" % phase)
		if reaches and instance.current_intensity() > 0.0:
			_see("baby:fed_by_row:%s" % id)
		if composed != null:
			_ask_what_it_does(instance, composed, id)
	if _step % PLANS_EVERY == 0:
		for plan: EventPlan in events.plans():
			var stands: Vector2 = plan.get("_position")
			if stands.distance_to(at) > NEAR_PX:
				continue
			var is_a_seal: bool = plan.get("_is_a_seal")
			if is_a_seal:
				_see("seal:near")
			if plan.is_in_the_wall():
				_see("wall:near")
			if plan.is_door():
				_see("door:near")


func _ask_what_it_does(instance: EventInstance, composed: EventBehaviours, id: String) -> void:
	var moving := instance.pace_in_the_last_tick() > 0.0
	var post := composed.barrier_post()
	if post != null:
		if post.has_left_its_body():
			_see("behaviour:barrier_post %s" % id)
		if post.has_the_far_guard_left():
			_see("behaviour:roadblock_far_guard %s" % id)
	var bump := composed.bump()
	if bump != null:
		var aside: Vector2 = bump.get("_aside")
		if aside != Vector2.ZERO:
			_see("behaviour:bump %s" % id)
	var car := composed.car()
	if car != null:
		if moving:
			_see("behaviour:car_driving %s" % id)
		var standing: bool = car.get("_standing")
		var travelled: float = car.get("_travelled")
		if standing and travelled > 0.0:
			_see("behaviour:car_stands_for_her %s" % id)
		var berth: EventCarBerth = car.get("_berth") as EventCarBerth
		if berth != null and berth.beside() != Vector2.ZERO:
			_see("behaviour:car_berth %s" % id)
	if composed.departure() != null and instance.is_on_its_way_out():
		_see("behaviour:departure %s" % id)
	var route := composed.route()
	if route != null:
		if moving:
			_see("behaviour:route_walk %s" % id)
		var queue: EventDoorQueue = route.get("_queue") as EventDoorQueue
		if queue != null:
			var state: int = queue.get("_state")
			if state != 0:
				_see("behaviour:door_queue %s" % id)
		var back: TrailingBack = route.get("_back") as TrailingBack
		if back != null and moving:
			_see("behaviour:trailing_back %s" % id)
	if composed.flock() != null and id == "pigeon_flock" and instance.is_past_its_warning():
		_see("behaviour:flock %s" % id)
	var grab := composed.grab()
	if grab != null:
		if grab.is_holding():
			_see("behaviour:grab_holding %s" % id)
		elif grab.is_running():
			_see("behaviour:grab_running %s" % id)
	var hold := composed.hold()
	if hold != null and hold.is_running():
		_see("behaviour:hold %s" % id)
	var investigation := composed.investigation()
	if investigation != null and not investigation.its_officers().is_empty():
		_see("behaviour:investigation %s" % id)
	var on_foot := composed.on_foot()
	if on_foot != null:
		if on_foot.has_stopped_her():
			_see("behaviour:officer_stops_her %s" % id)
		if on_foot.walks_back():
			_see("behaviour:officer_walks_back %s" % id)
	if composed.pursuit() != null:
		if instance.is_chasing():
			_see("behaviour:pursuit %s" % id)
		if instance.has_given_up():
			_see("behaviour:pursuit_given_up %s" % id)
	var seen_warning := composed.seen_warning()
	if seen_warning != null and seen_warning.is_over():
		_see("behaviour:seen_warning %s" % id)
	if composed.trail() != null and moving:
		_see("behaviour:trail %s" % id)
	var ticking: Array[EventBehaviour] = composed.get("_ticking")
	for behaviour: EventBehaviour in ticking:
		if behaviour is EventSetOffRun:
			_see("behaviour:set_off_run %s" % id)
		elif behaviour is EventUnreachable:
			var closing: float = behaviour.get("_not_closing_for")
			if closing > 0.0:
				_see("behaviour:unreachable %s" % id)
		elif behaviour is EventNoticeRun and instance.is_past_its_warning():
			_see("behaviour:notice_run %s" % id)


func _ask_about_the_crowd(crowd: Crowd, at: Vector2) -> void:
	for agent: CrowdAgent in crowd.agents():
		if not is_instance_valid(agent):
			continue
		var distance := agent.global_position.distance_to(at)
		if distance > NEAR_PX:
			continue
		var strategy: Object = agent.get("_strategy") as Object
		if strategy == null:
			continue
		if agent.is_car():
			_ask_about_a_car(agent, strategy, distance)
		else:
			_ask_about_a_walker(agent, strategy, distance)


func _ask_about_a_car(agent: CrowdAgent, strategy: Object, distance: float) -> void:
	_see("car:near")
	var speed := agent.speed()
	var stops_for_her: bool = strategy.get("_stopped_for_her")
	if speed < 1.0:
		_see("car:standing")
	if stops_for_her:
		_see("car:brakes_for_her")
	elif distance < CAR_CLOSE_PX and speed > FAST_PX_PER_SECOND:
		_see("car:passes_her_without_braking")
	var waits_for_people: bool = strategy.get("_waits_for_people")
	if waits_for_people:
		_see("car:waits_for_people")
	var at_red: bool = strategy.get("_is_at_red")
	if at_red and speed < 1.0:
		_see("car:waits_at_a_red_light")
	if agent.get("_turn") != null:
		_see("car:turns")
	var turned_round: int = strategy.get("_turn_round_cause")
	if turned_round != 0:
		_see("car:turns_round")
	if agent.junction_hold < INF:
		_see("car:gives_way_at_a_junction")
	if agent.gate_hold < INF:
		_see("car:waits_at_a_gate")
	if agent.leader_speed < speed and speed > 0.0:
		_see("car:queues_behind_another")
	if agent.mood().is_startled():
		_see("car:sounds_its_horn")


func _ask_about_a_walker(agent: CrowdAgent, strategy: Object, distance: float) -> void:
	_see("walker:near")
	if distance < WALKER_CLOSE_PX:
		_see("walker:close")
	var door_state: int = strategy.get("_door_state")
	if door_state != 0:
		_see("walker:door:%s" % str(WalkerStrategy.DoorState.keys()[door_state]).to_lower())
	if strategy.get("_at_the_curb") != null:
		_see("walker:waits_at_the_curb")
	var yields: float = strategy.get("_yield_left")
	if yields > 0.0:
		_see("walker:steps_aside")
	var hurries: bool = strategy.get("_yield_hurry")
	if hurries:
		_see("walker:hurries_out_of_the_way")
	var detour: float = strategy.get("_detour_left")
	if detour > 0.0:
		_see("walker:detours")
	var shut: bool = strategy.get("_way_shut")
	if shut:
		_see("walker:finds_the_way_shut")
	if agent.mood().is_startled():
		_see("walker:startled")
	if agent.velocity().length() < 1.0:
		_see("walker:stands")
