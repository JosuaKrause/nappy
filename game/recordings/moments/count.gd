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
##   is left out. While no walk is on, only those of `TOLD_BETWEEN_WALKS`.
## - `row:<id>:<phase>`: a live event of the catalogue row `<id>`: `waiting`, `warning`, `active`,
##   `stopped`, `leaving`, `parked`, `spent`; the one drawn as a pelican is `row:pelican:<phase>`.
## - `behaviour:<name> <id>`: one of the things an event does, seen doing it.
## - `car:<state>`, `walker:<state>`, `park:<state>`, `her:<state>`, `baby:<state>`, `badge:<state>`,
##   `arrow:<name>`, `seal:near`, `wall:near`, `door:near`: states asked each step.
## - `flow:<mode>`: the screen in front of the walk, with `flow:paused` and `flow:resumed`.
## - `carried:<what>`: what a walk that goes on after a day's end finds of the day before.
## - `escape:<section>:row:<id>:<phase>`: a row again while she is in the escape, 1 its building,
##   2 its city, for the moments of its rooms.
##
## **A thing counts when a comparison can see it**, by one rule for each sense:
## - sight: some of its picture is in what she can see (`VisibleView`), or a screen-edge badge is up for it;
## - sound: its field reaches the place she stands on and is worth something there;
## - touch: her body's own step met it (a collision of her slide, a bump, a shove, a hold).
## Nothing is asked by a distance alone, and no state is asked but while a walk is on: not behind the
## title, a brief, a summary or the pause.
##
## **It only reads, but for the machine's clock.** A private variable is read by `get()`. What the game
## does by the time a machine takes would make two runs of one walk differ, so those clocks stand
## (`_stop_the_clocks()`): the budget of the work ahead of her, that of the scenery made ready round her,
## and the limit on a rig's run, which `count.sh` ends by its steps.
##
## Set by the environment (`count.sh` sets them):
## - `MOMENTS_OUT`: the path the answers are written beside, as `<path>.met.tsv` (moment, step, day,
##   fact) and `<path>.facts.tsv` (fact, step, day: every distinct fact, for writing patterns).
## - `MOMENTS_STEPS`: physics steps after which the game is quit; 0, the default, lets it end itself.
## - `MOMENTS_LOG`: a run log to read in place of a run.

const MAIN := preload("res://scenes/main.tscn")
const MainScript := preload("res://src/main.gd")
const LIST := "res://game/recordings/moments.tsv"
const CAR_CLOSE_PX := 128.0
const WALKER_CLOSE_PX := 40.0
const FAST_PX_PER_SECOND := 80.0
const MOVED_PX := 48.0
## A step that covers less than this is a stand.
const STOOD_PX := 0.25
const PLANS_EVERY := 10
const LAST_COUNT := 1000000
## The kinds of the run log's lines that say how long the machine took.
const TIMED_KINDS: Array[String] = ["texture", "frame"]
const NO_BUDGET_USEC := 1 << 40
## A car or a walker that moved further than this in one step was put down anew.
const PUT_DOWN_PX := 64.0
const LOOK_UP_EVERY := 15
const SKIPPED_SIGNALS: Array[String] = ["sleepiness_changed", "excitement_changed",
		"day_time_changed"]
## The signals that are about the run and its screens, and are heard whatever stands in front of the walk.
const TOLD_BETWEEN_WALKS: Array[String] = ["run_begun", "nerves_changed", "day_ended", "run_restarted",
		"run_ended", "run_mode_chosen", "went_back_to_a_checkpoint", "resistance_progress_changed",
		"resistance_contact_available", "city_went_quiet", "city_gone_dark", "escape_begun",
		"escape_city_entered", "escape_lost", "escape_out", "controls_chosen"]

## Kept by the script rather than the node, so that a reload of the scene (a checkpoint, the
## escape's hand-over) carries on the same count.
static var _step := 0
static var _day := 0
static var _seen: Dictionary = {}
static var _unmet: Array[Dictionary] = []
static var _loaded := false
static var _met_file: FileAccess
static var _facts_file: FileAccess
## The day the last walk was on, how it ended, and what stood at its dawn and at its end.
static var _walked_day := 0
static var _ended := -1
static var _at_dawn := {}
static var _at_the_end := {}

var _main: MainScript
## The escape section she is in (`DaySpec.Section`), 0 on a day.
var _section := 0
var _cap := 0
var _event_managers: Array[Node] = []
var _crowds: Array[Node] = []
var _last_at := Vector2.INF
var _last_day := -1
## Whether a walk is on, as of this step, and whether the pause stood in front of it the step before.
var _is_walking := false
var _was_paused := false
var _badges_up: Dictionary[String, bool] = {}
var _excited := -1.0
## Where each car and walker was a step ago, and which was put down anew and not seen since.
var _places: Dictionary[int, Vector2] = {}
var _put_down: Dictionary[int, bool] = {}
## When each of the park's people in sight moves next, by their own clock.
var _park_clocks: Dictionary[int, float] = {}


## A run log that writes nothing on disk and tells the counter every line written into it.
class Heard extends "res://tests/recording_log.gd":
	var tell: Callable

	## Overrides Telemetry.note.
	func note(kind: String, text: String) -> void:
		if is_active() and kind not in TIMED_KINDS:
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
	get_tree().node_added.connect(_stop_the_clocks)
	var heard := Heard.new()
	heard.tell = _see
	heard.begin_run(0)
	_main = MAIN.instantiate() as MainScript
	_main.use_run_log(heard)
	add_child(_main)


## Takes the machine's time out of what `node`, just added, decides by it: with a clock that stands no
## budget is ever spent, so each piece of work is done on the step it is asked for.
func _stop_the_clocks(node: Node) -> void:
	if node is EventManager:
		(node as EventManager).use_clock(func() -> int: return 0, Engine.get_process_frames)
	elif node is SceneryResidency:
		(node as SceneryResidency).budget_usec = NO_BUDGET_USEC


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
	if signal_name == "day_ended":
		var result: int = arguments[1]
		_ended = result
		_at_the_end = _what_stands()
	if not _is_walking and signal_name not in TOLD_BETWEEN_WALKS:
		return
	var words := PackedStringArray()
	for argument: Variant in arguments:
		if argument is EventInstance:
			words.append((argument as EventInstance).row_id())
		elif argument is Vector2 or argument is Vector2i:
			continue
		elif argument is float:
			var number: float = argument
			words.append("%.0f" % number)
		elif argument is int and absi(argument as int) > LAST_COUNT:
			# A node by its instance id, which is another in every run.
			continue
		else:
			words.append(str(argument))
	_see("signal:%s %s" % [signal_name, " ".join(words)])


# ------------------------------------------------------------------- states ---

func _physics_process(_delta: float) -> void:
	if _main == null:
		return
	_step += 1
	var lock: RigLock = _main.get("_rig_lock") as RigLock
	if lock != null:
		lock.set("_quit_deadline_msec", 0)
	if _cap > 0 and _step >= _cap:
		get_tree().quit()
		return
	var run: RunState = _main.get("_run") as RunState
	if run != null:
		_day = run.header().day()
		_section = run.facts().escape_section()
	var flow: RunFlow = _main.get("_flow") as RunFlow
	if flow == null:
		return
	var mode := flow.mode()
	_see("flow:%s" % str(RunFlow.Mode.keys()[mode]).to_lower())
	# A scene recipe's escape walks without a screen to continue from, in the mode it booted in.
	var walks := mode == RunFlow.Mode.WALKING \
			or (mode == RunFlow.Mode.BOOTING and flow.plays_an_authored_scene())
	var player: Stroller = _main.get("_player") as Stroller
	if player == null or not is_instance_valid(player) or not player.is_inside_tree():
		walks = false
	var pause: PauseScreen = _main.get("_pause") as PauseScreen
	var paused := walks and pause != null and pause.is_open()
	if paused:
		_see("flow:paused")
	_is_walking = walks and not get_tree().paused
	if not _is_walking:
		_was_paused = _was_paused or paused
		return
	if _was_paused:
		_was_paused = false
		_see("flow:resumed")
	_ask_what_was_carried_on()
	var at := player.global_position
	_ask_about_her(player, at)
	_ask_about_the_screen()
	if _step % LOOK_UP_EVERY == 1 or _event_managers.is_empty():
		_event_managers = _main.find_children("*", "EventManager", true, false)
		_crowds = _main.find_children("*", "Crowd", true, false)
	var view: VisibleView = null
	for node: Node in _event_managers:
		if is_instance_valid(node):
			var events := node as EventManager
			if events.can_process():
				view = events.visible_view()
				_ask_about_events(events, at, view)
	if view == null:
		return
	for node: Node in _crowds:
		if is_instance_valid(node):
			_ask_about_the_crowd(node as Crowd, at, view)
	_ask_about_the_parks_people(view)


## What the run holds that a day may leave behind: the scars, the posters torn, the tasks done.
func _what_stands() -> Dictionary:
	var run: RunState = _main.get("_run") as RunState
	return {"nerves": run.header().nerves(), "tasks": run.resistance().progress(),
			"spent": var_to_str(run.attempt_spend().to_data())}


## Says once at the first step of a walk after another what it finds of the one before.
func _ask_what_was_carried_on() -> void:
	if _ended < 0:
		if _at_dawn.is_empty():
			_at_dawn = _what_stands()
		_walked_day = _day
		return
	var now := _what_stands()
	if _ended == GameEnums.DayResult.WON and _day == _walked_day + 1:
		_see("carried:the_next_day")
		if now["spent"] != _at_dawn["spent"]:
			_see("carried:what_the_day_left")
		if now["tasks"] != _at_dawn["tasks"]:
			_see("carried:the_tasks_done")
	elif _ended != GameEnums.DayResult.WON and _day == _walked_day:
		_see("carried:the_day_again")
		if _at_the_end["spent"] != _at_dawn["spent"] and now["spent"] == _at_dawn["spent"]:
			_see("carried:what_a_lost_day_gives_back")
	_ended = -1
	_at_dawn = now
	_walked_day = _day
	_last_at = Vector2.INF
	_excited = -1.0


## The badges at the screen's edge and the two arrows of the HUD.
func _ask_about_the_screen() -> void:
	var edge: DangerEdge = _main.get("_edge") as DangerEdge
	var up: Dictionary[String, bool] = {}
	if edge != null and is_instance_valid(edge):
		for badge: EdgeBadges.Badge in edge.badges().announcing():
			up[badge.logged_name()] = true
			_see("badge:up %s" % badge.logged_name())
			_see("row:%s:warning" % badge.logged_name())
	for named: String in _badges_up:
		if not up.has(named):
			_see("badge:down %s" % named)
	_badges_up = up
	var hud: Node = _main.get("_hud") as Node
	if hud != null and is_instance_valid(hud):
		for arrow: String in ["_home_arrow", "_task_arrow"]:
			var shown: HomeArrow = hud.get(arrow) as HomeArrow
			if shown != null and shown.visible and shown.active:
				_see("arrow:%s" % arrow.trim_prefix("_").trim_suffix("_arrow"))


func _ask_about_her(player: Stroller, at: Vector2) -> void:
	if _day != _last_day:
		_last_day = _day
		_last_at = Vector2.INF
	var covered := at.distance_to(_last_at) if _last_at != Vector2.INF else INF
	if covered > MOVED_PX and covered < INF:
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
	# A slide or a stand is hers only where her own step met something: not while the game holds or
	# leads her, when the last step's collisions are old.
	var pressed := player.input_she_moves_by()
	if pressed != Vector2.ZERO and not player.is_detained() and not player.is_led():
		for i in player.get_slide_collision_count():
			var met := _what_she_met(player.get_slide_collision(i).get_collider())
			_see("her:%s %s" % ["blocked" if covered < STOOD_PX else "slides", met])
	var on_calm := false
	var city: City = _main.get("_city") as City
	if city != null and is_instance_valid(city) and city.map() != null:
		var tile := city.map().tile_type_at_world(at)
		_see("her:on:%s" % str(GameEnums.TileType.keys()[tile]).to_lower())
		on_calm = Tile.is_calm(tile)
	var baby: Baby = _main.get("_baby") as Baby
	if baby != null and is_instance_valid(baby):
		_see("baby:%s" % str(GameEnums.BabyState.keys()[baby.condition()]).to_lower())
		var cue: int = baby.cue()
		_see("baby:cue:%s" % str(Baby.Cue.keys()[cue]).to_lower())
		if baby.stall_reason() != "":
			_see("baby:stall:%s" % baby.stall_reason())
		if baby.self_landed() > 0.0:
			_see("baby:fed_by_her_own_running_or_the_alley")
		var excited := baby.excitement_level()
		if on_calm and baby.is_awake() and _excited > excited:
			_see("baby:soothed_awake_on_calm_ground")
		_excited = excited


## What a body her step met is: `event <row>`, `building`, or `thing <class>` for all else that stands.
func _what_she_met(collider: Object) -> String:
	var node := collider as Node
	var named := ""
	while node != null and node != _main:
		if node is EventInstance:
			return "event %s" % (node as EventInstance).row_id()
		if node is Building:
			return "building"
		var script := node.get_script() as Script
		if named == "" and script != null:
			named = script.get_global_name()
		node = node.get_parent()
	return "thing %s" % named


## Whether some of `instance`'s picture is in sight, as `DangerEdge` asks it.
static func _is_in_sight(instance: EventInstance, view: VisibleView) -> bool:
	if not instance.visible:
		return false
	var box := instance.drawn_box()
	return view.sees(instance.global_position) or (box.has_area()
			and view.sees_any(Rect2(instance.global_position + box.position, box.size)))


func _ask_about_events(events: EventManager, at: Vector2, view: VisibleView) -> void:
	for instance: EventInstance in events.instances():
		if not is_instance_valid(instance) or instance.is_gone():
			continue
		var reaches := instance.field_reaches(at) and instance.current_intensity() > 0.0
		if not reaches and not _is_in_sight(instance, view):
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
		_see("row:%s:%s" % ["pelican" if instance.is_drawn_as_a_pelican() else id, phase])
		if _section != 0:
			_see("escape:%d:row:%s:%s" % [_section, id, phase])
		if reaches:
			_see("baby:fed_by_row:%s" % id)
		if composed != null:
			_ask_what_it_does(instance, composed, id)
	if _step % PLANS_EVERY == 0:
		for plan: EventPlan in events.plans():
			var stands: Vector2 = plan.get("_position")
			if not view.sees(stands):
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


func _ask_about_the_crowd(crowd: Crowd, at: Vector2, view: VisibleView) -> void:
	for agent: CrowdAgent in crowd.agents():
		if not is_instance_valid(agent):
			continue
		var place := agent.global_position
		var which := agent.get_instance_id()
		if _places.has(which) and _places[which].distance_to(place) > PUT_DOWN_PX:
			_put_down[which] = true
		_places[which] = place
		var hears: float = agent.mood().call("_field", at)
		if hears <= 0.0 and not agent.is_touched() and not view.sees_any(agent.picture_box()):
			continue
		var strategy: Object = agent.get("_strategy") as Object
		if strategy == null:
			continue
		if _put_down.has(which):
			_put_down.erase(which)
			_see("%s:comes_into_the_street" % ("car" if agent.is_car() else "walker"))
		var distance := place.distance_to(at)
		if agent.is_car():
			_ask_about_a_car(agent, strategy, distance)
		else:
			_ask_about_a_walker(agent, strategy, distance)


## The people of the parks, who are neither crowd nor events, and those the cordon walks out.
func _ask_about_the_parks_people(view: VisibleView) -> void:
	var city: City = _main.get("_city") as City
	if city == null or not is_instance_valid(city):
		return
	for figure: ParkFigure in city.park_people_within(view.camera_view()):
		if not figure.residence().is_resident() or not view.sees(figure.global_position):
			continue
		_see("park:%s" % str(ParkPeople.Pose.keys()[figure.look().kind()]).to_lower())
		var clock: ParkPersonClock = figure.get("_clock") as ParkPersonClock
		var which := figure.get_instance_id()
		if _park_clocks.has(which) and _park_clocks[which] != clock.next_change():
			_see("park:moves")
		_park_clocks[which] = clock.next_change()
	if _step % PLANS_EVERY == 0:
		for node: Node in _main.find_children("*", "ParkLeaver", true, false):
			if view.sees((node as Node2D).global_position):
				_see("park:walks_out")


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
	# A car that waits stands, and stands for the first of these that holds it.
	if speed < 1.0 and not stops_for_her:
		var waits_for_people: bool = strategy.get("_waits_for_people")
		var at_red: bool = strategy.get("_is_at_red")
		if agent.lane().gap_ahead() < INF and agent.lane().leader_speed() < 1.0:
			_see("car:queues_behind_another")
		elif at_red:
			_see("car:waits_at_a_red_light")
		elif agent.lane().gate_hold() < INF:
			_see("car:waits_at_a_gate")
		elif waits_for_people:
			_see("car:waits_for_people")
		elif agent.lane().junction_hold() < INF:
			_see("car:gives_way_at_a_junction")
	if agent.get("_turn") != null:
		_see("car:turns")
	var turned_round: int = strategy.get("_turn_round_cause")
	if turned_round != 0:
		_see("car:turns_round")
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
