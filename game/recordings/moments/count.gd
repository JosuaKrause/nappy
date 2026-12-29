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
## - `row:<id>:<phase>`: a live event of the catalogue row `<id>`, in the phase it keeps itself
##   (`EventInstance.Phase`); the one drawn as a pelican is `row:pelican:<phase>`.
## - `behaviour:<name> <id>`: one of the things an event does, seen doing it.
## - `car:<state>`, `walker:<state>`, `park:<state>`, `her:<state>`, `baby:<state>`, `badge:<state>`,
##   `arrow:<name>`, `closure:seen <kind>`, `seal:near`, `wall:near`, `door:near`: states asked each step.
## - `her:touched`, `baby:fed_by_others`: whether anything but the ground has moved, held or stopped her yet, and whether
##   anything but herself has fed the meter: until then step 1's game, with nobody in it, is held to the same walk.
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
## Here a state is only read; what is said of it is said by `signs.gd`, beside this file. `count.sh check` tries the
## column `not_by` of the list: for each moment one case in which it must not come (`_check_the_signs()`).
##
## **It can look on beside another recorder too** (`look_on()`), which plays the game itself: so the walks both games are
## compared on are counted as they were recorded (`count.sh compared`).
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
## - `MOMENTS_CHECK`: 1 to try each moment's `not_by`, with no game, and quit with 1 where one does not hold.

const MAIN := preload("res://scenes/main.tscn")
const MainScript := preload("res://src/main.gd")
const Signs := preload("res://game/recordings/moments/signs.gd")
const LIST := "res://game/recordings/moments.tsv"
const PLANS_EVERY := 10
const LAST_COUNT := 1000000
## The kinds of the run log's lines that say how long the machine took.
const TIMED_KINDS: Array[String] = ["texture", "frame"]
const NO_BUDGET_USEC := 1 << 40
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
## Where a recorder plays the game and this only looks on: the path to write beside, and the step of its walk.
var _beside := ""
var _step_of_the_walk := Callable()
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
## The tile she stood on a step ago, and whether it was calm ground.
var _last_tile := ""
var _was_on_calm := false
## For how many steps in a row she has gone along each thing she met.
var _alongside: Dictionary[String, int] = {}
## The baby's state a step ago, and how much sleep it had.
var _baby_was := ""
var _slept := -1.0
## Where each car and walker was a step ago, which way along which street, and which was put down anew out of her sight and
## has not been seen since.
var _places: Dictionary[int, Vector2] = {}
var _ways: Dictionary[int, Vector3i] = {}
var _put_down: Dictionary[int, bool] = {}
## How fast each car went a step ago and how far from her it was, and which has stopped for her since it was put down.
var _paces: Dictionary[int, float] = {}
var _distances: Dictionary[int, float] = {}
var _stopped_for_her: Dictionary[int, bool] = {}
## Which walkers she touched a step ago, how long each still makes way, and whether it is she he makes way for.
var _touched: Dictionary[int, bool] = {}
var _makes_way_for: Dictionary[int, float] = {}
var _makes_way_for_her: Dictionary[int, bool] = {}
## The way each long vehicle went a step ago.
var _ways_of_events: Dictionary[int, Vector2] = {}
## When each of the park's people in sight moves next, by their own clock.
var _park_clocks: Dictionary[int, float] = {}


## A run log that writes nothing on disk and tells the counter every line written into it.
class Heard extends "res://tests/recording_log.gd":
	var tell: Callable

	## Overrides Telemetry.note.
	func note(kind: String, text: String) -> void:
		if is_active():
			tell.call(kind, text)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = 1000
	if OS.get_environment("MOMENTS_CHECK") == "1":
		_check_the_signs()
		return
	_open_the_answers()
	if _beside != "":
		_listen()
		return
	_cap = OS.get_environment("MOMENTS_STEPS").to_int()
	var from_log := OS.get_environment("MOMENTS_LOG")
	if from_log != "":
		_read_a_log(from_log)
		get_tree().quit()
		return
	_listen()
	get_tree().node_added.connect(_stop_the_clocks)
	var heard := Heard.new()
	heard.tell = hear_the_log
	heard.begin_run(0)
	_main = MAIN.instantiate() as MainScript
	_main.use_run_log(heard)
	add_child(_main)


## Counts what comes in `main`, which somebody else plays and whose clocks he stops: the answers are written beside `path`,
## with the step `step` gives. Asked before this is in the tree.
func look_on(main: MainScript, path: String, step: Callable) -> void:
	_main = main
	_beside = path
	_step_of_the_walk = step


## Takes up what stood at the dawn and the end of the walk before, from the `.stands.json` written of it, for a walk begun
## on the run that one left: the morning finds it as one that comes up in the same sitting does. An empty path is none.
func goes_on_from(path: String) -> void:
	if path.is_empty():
		return
	var stood: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_walked_day = roundi(stood["day"] as float)
	_ended = roundi(stood["ended"] as float)
	_at_dawn = stood["dawn"]
	_at_the_end = stood["end"]


## A line of the run log.
func hear_the_log(kind: String, text: String) -> void:
	if kind not in TIMED_KINDS:
		_see("log:%s %s" % [kind, text])


## Takes the machine's time out of what `node`, just added, decides by it: with a clock that stands no
## budget is ever spent, so each piece of work is done on the step it is asked for.
func _stop_the_clocks(node: Node) -> void:
	if node is EventManager:
		(node as EventManager).use_clock(func() -> int: return 0, Engine.get_process_frames)
	elif node is SceneryResidency:
		(node as SceneryResidency).budget_usec = NO_BUDGET_USEC


## Every moment of the list, as its line's cells by the names of the columns; none where the list cannot be read.
static func _read_the_list() -> Array[Dictionary]:
	var moments: Array[Dictionary] = []
	var list := FileAccess.open(LIST, FileAccess.READ)
	if list == null:
		push_error("moments: cannot read %s" % LIST)
		return moments
	var columns := PackedStringArray()
	while not list.eof_reached():
		var line := list.get_line()
		if line.is_empty() or line.begins_with("#"):
			continue
		var cells := line.split("\t")
		if columns.is_empty():
			columns = cells
			continue
		if cells.size() != columns.size():
			push_error("moments: a line without its columns: %s" % line)
			continue
		var moment := {}
		for i in columns.size():
			moment[columns[i]] = cells[i]
		var pattern := RegEx.new()
		if pattern.compile(cells[columns.find("told_by")]) != OK:
			push_error("moments: %s has a pattern that does not compile" % cells[0])
			continue
		moment["pattern"] = pattern
		moments.append(moment)
	return moments


## Reads the list once a process, and opens the two files the answers go into.
func _open_the_answers() -> void:
	if _loaded:
		return
	_loaded = true
	_unmet = _read_the_list()
	if _unmet.is_empty():
		get_tree().quit(2)
		return
	var out := _beside if _beside != "" else OS.get_environment("MOMENTS_OUT")
	if out == "":
		out = "user://moments"
	_met_file = FileAccess.open(out + ".met.tsv", FileAccess.WRITE)
	_facts_file = FileAccess.open(out + ".facts.tsv", FileAccess.WRITE)


## **Tries for each moment the case in which it must not come** (its `not_by`), and says each that does not hold. A case is
## a fact as it stands, or `read:<kind>` with what is read on a made-up step, handed to `Signs`: `what=value`, and for one
## thing at least `what=value>other`, which does not come to the moment with the first and does with the other.
func _check_the_signs() -> void:
	var wrong := PackedStringArray()
	var moments := _read_the_list()
	for moment in moments:
		var named: String = moment["name"]
		var pattern: RegEx = moment["pattern"]
		var cases: String = moment["not_by"]
		for case: String in cases.split(" | "):
			if not case.begins_with("read:"):
				if case.strip_edges().is_empty() or not case.contains(":"):
					wrong.append("%s: no case in which it must not come" % named)
				elif pattern.search(case) != null:
					wrong.append("%s comes by '%s'" % [named, case])
				continue
			var words := case.trim_prefix("read:").split(" ", false)
			var without := {}
			var with := {}
			for word in words.slice(1):
				var what := word.get_slice("=", 0)
				var values := word.substr(what.length() + 1).split(">")
				without[what] = _as_read(values[0])
				with[what] = _as_read(values[values.size() - 1])
			if words[0] not in Signs.kinds() or not case.contains(">"):
				wrong.append("%s: a case that cannot be tried: %s" % [named, case])
				continue
			if _any_tells(pattern, Signs.of(words[0], without)):
				wrong.append("%s comes on the step it must not: %s" % [named, case])
			if not _any_tells(pattern, Signs.of(words[0], with)):
				wrong.append("%s does not come on the step it must: %s" % [named, case])
	for line in wrong:
		print("WRONG %s" % line)
	print("%d moments tried, %d wrong" % [moments.size(), wrong.size()])
	get_tree().quit(0 if wrong.is_empty() and not moments.is_empty() else 1)


## A value of a made-up step as the game would hand it: a yes, a number, or a word with a `~` for each space.
static func _as_read(word: String) -> Variant:
	if word == "yes":
		return true
	if word == "no":
		return false
	if word.is_valid_float():
		return word.to_float()
	return word.replace("~", " ")


static func _any_tells(pattern: RegEx, facts: PackedStringArray) -> bool:
	for fact in facts:
		if pattern.search(fact) != null:
			return true
	return false


func _see_all(facts: PackedStringArray) -> void:
	for fact in facts:
		_see(fact)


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
		if _beside != "":
			var stood := FileAccess.open(_beside + ".stands.json", FileAccess.WRITE)
			stood.store_line(JSON.stringify({"day": arguments[0], "ended": result, "dawn": _at_dawn, "end": _at_the_end}))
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
	_step = _step_of_the_walk.call() if _step_of_the_walk.is_valid() else _step + 1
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
	# A scene recipe's escape walks without a screen to continue from, in the mode it booted in.
	var walks := mode == RunFlow.Mode.WALKING \
			or (mode == RunFlow.Mode.BOOTING and flow.plays_an_authored_scene())
	var player: Stroller = _main.get("_player") as Stroller
	if player == null or not is_instance_valid(player) or not player.is_inside_tree():
		walks = false
	var pause: PauseScreen = _main.get("_pause") as PauseScreen
	var paused := walks and pause != null and pause.is_open()
	_is_walking = walks and not get_tree().paused
	_see_all(Signs.walk({"mode": str(RunFlow.Mode.keys()[mode]).to_lower(), "walks": walks, "pause_open": paused,
			"was_paused": _was_paused and _is_walking}))
	if not _is_walking:
		_was_paused = walks and (_was_paused or paused)
		return
	_was_paused = false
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
	if _step % PLANS_EVERY == 0:
		_ask_about_the_closures(view)


## What the run holds that a day may leave behind: the scars, the posters torn, the tasks done.
func _what_stands() -> Dictionary:
	var run: RunState = _main.get("_run") as RunState
	return {"nerves": run.header().nerves(), "tasks": run.resistance().progress(),
			"spent": JSON.stringify(JSON.parse_string(JSON.stringify(run.attempt_spend().to_data())))}


## Says once at the first step of a walk after another what it finds of the one before.
func _ask_what_was_carried_on() -> void:
	if _ended < 0:
		if _at_dawn.is_empty():
			_at_dawn = _what_stands()
		_walked_day = _day
		return
	var now := _what_stands()
	_see_all(Signs.carried({"day": _day, "walked": _walked_day, "won": _ended == GameEnums.DayResult.WON,
			"spent": now["spent"], "tasks": now["tasks"], "dawn_spent": _at_dawn["spent"], "dawn_tasks": _at_dawn["tasks"],
			"end_spent": _at_the_end["spent"]}))
	_ended = -1
	_at_dawn = now
	_walked_day = _day
	_last_at = Vector2.INF
	_excited = -1.0
	_slept = -1.0
	_baby_was = ""
	_badges_up = {}
	_places = {}
	_put_down = {}


## The badges at the screen's edge and the two arrows of the HUD.
func _ask_about_the_screen() -> void:
	var edge: DangerEdge = _main.get("_edge") as DangerEdge
	var up: Dictionary[String, bool] = {}
	if edge != null and is_instance_valid(edge):
		for badge: EdgeBadges.Badge in edge.badges().announcing():
			up[badge.logged_name()] = true
	for named: String in up.keys() + _badges_up.keys():
		_see_all(Signs.badges({"id": named, "up": up.has(named), "was_up": _badges_up.has(named)}))
	_badges_up = up
	var hud: Node = _main.get("_hud") as Node
	if hud != null and is_instance_valid(hud):
		for arrow: String in ["_home_arrow", "_task_arrow"]:
			var shown: HomeArrow = hud.get(arrow) as HomeArrow
			_see_all(Signs.badges({"id": arrow.trim_prefix("_").trim_suffix("_arrow"),
					"arrow_shown": shown != null and shown.visible and shown.active}))


func _ask_about_her(player: Stroller, at: Vector2) -> void:
	if _day != _last_day:
		_last_day = _day
		_last_at = Vector2.INF
		_last_tile = ""
	var covered := at.distance_to(_last_at) if _last_at != Vector2.INF else INF
	var went: Vector2 = player.get("_went")
	went *= get_physics_process_delta_time()
	var pushed := (at - _last_at - went).length() if _last_at != Vector2.INF else 0.0
	_last_at = at
	var presses := player.input_she_moves_by()
	var shove: Vector2 = player.get("_shove")
	var focused: bool = player.get("_camera_focused")
	var tile := ""
	var on_calm := false
	var city: City = _main.get("_city") as City
	if city != null and is_instance_valid(city) and city.map() != null:
		var type := city.map().tile_type_at_world(at)
		tile = str(GameEnums.TileType.keys()[type]).to_lower()
		on_calm = Tile.is_calm(type)
	var read := {"covered": covered, "section": _section, "detained": player.is_detained(), "led": player.is_led(),
			"hidden": not player.visible, "carrying": player.is_carrying(), "shoved": shove != Vector2.ZERO,
			"camera_focused": focused, "alert": str(Stroller.Alert.keys()[player.alert_level()]).to_lower(),
			"own": went.length(), "pushed": pushed, "runs": player.run_excess_ratio() > 0.0, "idle": player.is_idle(),
			"pressed": presses != Vector2.ZERO, "tile": tile, "came_from": _last_tile, "on_calm": on_calm,
			"was_on_calm": _was_on_calm, "off": rad_to_deg(absf(presses.angle_to(went)))}
	_see_all(Signs.her(read))
	var alongside: Dictionary[String, int] = {}
	for i in player.get_slide_collision_count():
		var contact := player.get_slide_collision(i)
		var met := _what_she_met(contact.get_collider())
		read["met"] = met
		read["into"] = -contact.get_normal().dot(presses.normalized())
		if Signs.goes_along(read):
			alongside[met] = _alongside.get(met, 0) + 1
		read["slid_for"] = float(alongside.get(met, 0))
		_see_all(Signs.her(read))
	_alongside = alongside
	_last_tile = tile
	_was_on_calm = on_calm
	var baby: Baby = _main.get("_baby") as Baby
	if baby != null and is_instance_valid(baby):
		var excited := baby.excitement_level()
		var slept := baby.sleepiness_level()
		var state := str(GameEnums.BabyState.keys()[baby.condition()]).to_lower()
		var by_herself: float = baby.get("_last_self_incoming")
		_see_all(Signs.baby({"state": state, "was": _baby_was, "cue": str(Baby.Cue.keys()[baby.cue()]).to_lower(),
				"stall": baby.stall_reason(), "sleep_falls": _slept > slept, "held": player.is_detained() or player.is_led(),
				"on_calm": on_calm, "self_incoming": by_herself, "falls": _excited > excited}))
		_excited = excited
		_slept = slept
		_baby_was = state


## What a body her step met is: `event <row>`, `building`, `edge` for the walls round the map or round a scene's stretch of it, or
## `thing <class>` for all else that stands.
func _what_she_met(collider: Object) -> String:
	var node := collider as Node
	var named := ""
	var wall := collider as Node2D
	var city := wall.get_parent() as City if wall != null else null
	if city != null and (wall.name == &"VoidEdge"
			or not Rect2(Vector2.ZERO, city.map().world_size()).has_point(wall.global_position)):
		return "edge"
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
	# A badge whose thing is not in the world yet is its warning.
	var warned_of := _badges_up.duplicate()
	for instance: EventInstance in events.instances():
		if not is_instance_valid(instance) or instance.is_gone():
			continue
		var named := instance.logged_name()
		var has_a_badge := instance.was_warned_of() and _badges_up.has(named)
		if has_a_badge:
			warned_of.erase(named)
		var hears := instance.field_reaches(at) and instance.current_intensity() > 0.0
		var in_sight := _is_in_sight(instance, view)
		if not hears and not in_sight and not has_a_badge:
			continue
		var kept: EventInstance.Phase = instance.get("_phase")
		var phase := str(EventInstance.Phase.keys()[kept]).to_lower()
		_see_all(Signs.event({"id": named, "phase": phase, "in_sight": in_sight, "heard": hears, "badge": has_a_badge,
				"section": _section}))
		if hears:
			_see_all(Signs.baby({"state": "", "hears": instance.row_id(), "incoming": instance.source().contribution_at(at),
					"fed_by_others": true}))
		if hears or in_sight:
			_ask_what_it_does(instance, phase)
	for named: String in warned_of:
		_see_all(Signs.event({"id": named, "phase": "warning", "badge": true, "section": _section}))
	if _step % PLANS_EVERY == 0:
		for plan: EventPlan in events.plans():
			var stands: Vector2 = plan.get("_position")
			var is_a_seal: bool = plan.get("_is_a_seal")
			_see_all(Signs.plan({"in_view": view.sees(stands), "spent": plan.is_spent(), "seal": is_a_seal,
					"wall": plan.is_in_the_wall(), "door": plan.is_door()}))


## Whether what went `before` goes another way `now`, both under way.
static func _heads_off(before: Vector2, now: Vector2) -> bool:
	return before != Vector2.ZERO and now != Vector2.ZERO and absf(before.angle_to(now)) > 0.001


func _ask_what_it_does(instance: EventInstance, phase: String) -> void:
	var composed: EventBehaviours = instance.get("_composed") as EventBehaviours
	if composed == null:
		return
	var read := {"id": instance.row_id(), "phase": phase, "pace": instance.pace_in_the_last_tick()}
	var post := composed.barrier_post()
	if post != null:
		read["left_its_barrier"] = post.has_left_its_body()
		read["far_guard_walks"] = post.where_the_far_guard_walks() != Vector2.INF
	var bump := composed.bump()
	if bump != null:
		var aside: Vector2 = bump.get("_aside")
		read["aside"] = aside != Vector2.ZERO
	var car := composed.car()
	if car != null:
		read["drives"] = true
		var travelled: float = car.get("_travelled")
		read["has_driven"] = travelled > 0.0
		# What the car itself goes by as it checks its step: it stands, and does not set off for her.
		read["stands_for_her"] = car.call("_stands_on_for_her", instance.global_position)
		var berth: EventCarBerth = car.get("_berth") as EventCarBerth
		read["over"] = berth != null and berth.beside() != Vector2.ZERO
	var route := composed.route()
	if route != null:
		read["on_a_route"] = true
		var queue: EventDoorQueue = route.get("_queue") as EventDoorQueue
		if queue != null:
			var state: EventDoorQueue.State = queue.get("_state")
			read["waits_at_a_hut"] = state == EventDoorQueue.State.WAITING
		if route.get("_back") as TrailingBack != null:
			read["is_long"] = true
			var walks := instance.travel_velocity()
			read["its_back_swings"] = _heads_off(_ways_of_events.get(instance.get_instance_id(), walks) as Vector2, walks)
			_ways_of_events[instance.get_instance_id()] = walks
	read["is_a_flock"] = composed.flock() != null and instance.row_id() == "pigeon_flock"
	var grab := composed.grab()
	if grab != null:
		read["holds_somebody"] = grab.is_holding()
		read["runs_at_somebody"] = grab.is_running()
	var hold := composed.hold()
	read["holds_her"] = hold != null and hold.is_running()
	var investigation := composed.investigation()
	read["has_men_out"] = investigation != null and not investigation.its_officers().is_empty()
	var on_foot := composed.on_foot()
	read["walks_back"] = on_foot != null and on_foot.walks_back()
	if composed.pursuit() != null:
		read["chases"] = instance.is_chasing()
		read["gave_up"] = instance.has_given_up()
		# A hut's hold ends its guard's chase the way an outrun one ends.
		read["outrun"] = instance.row_id() != "door_guard"
	var seen_warning := composed.seen_warning()
	if seen_warning != null:
		read["warns_once_seen"] = true
		read["warning_is_over"] = seen_warning.is_over()
	read["has_a_trail"] = composed.trail() != null
	var ticking: Array[EventBehaviour] = composed.get("_ticking")
	for behaviour: EventBehaviour in ticking:
		if behaviour is EventSetOffRun:
			read["is_set_off"] = true
		elif behaviour is EventNoticeRun:
			read["notices_her"] = true
	_see_all(Signs.does(read))


func _ask_about_the_crowd(crowd: Crowd, at: Vector2, view: VisibleView) -> void:
	for agent: CrowdAgent in crowd.agents():
		if not is_instance_valid(agent):
			continue
		var place := agent.global_position
		var which := agent.get_instance_id()
		var lane := agent.lane()
		var strategy := lane.strategy()
		var door := ""
		if not agent.is_car():
			var state: WalkerStrategy.DoorState = strategy.get("_door_state")
			door = str(WalkerStrategy.DoorState.keys()[state]).to_lower()
		var way := Vector3i(lane.corridor_index(), int(lane.is_vertical()), int(signf(lane.direction())))
		var back := false
		var covered := INF
		var in_sight := view.sees_any(agent.picture_box())
		var refuses_a_door := false
		if _places.has(which):
			covered = _places[which].distance_to(place)
			if Signs.is_put_down(covered, door):
				_put_down.erase(which)
				_stopped_for_her.erase(which)
				if not in_sight:
					_put_down[which] = true
			else:
				back = Signs.turned_back(_ways[which], way, covered)
				refuses_a_door = back and not agent.is_car() and _refuses_a_door(lane, place, _ways[which])
		_places[which] = place
		_ways[which] = way
		var hears: float = agent.mood().call("_field", at)
		if hears > 0.0:
			_see("baby:fed_by_others")
		var distance := place.distance_to(at)
		var read := {"speed": agent.velocity().length(), "distance": distance, "turned_back": back, "covered": covered,
				"in_sight": in_sight}
		if agent.is_car():
			_remember_a_car(agent, strategy as CarStrategy, distance, read)
		else:
			_remember_a_walker(agent, strategy as WalkerStrategy, at, read)
		if hears <= 0.0 and not agent.is_touched() and not in_sight:
			continue
		read["put_down"] = in_sight and _put_down.erase(which)
		if agent.is_car():
			_ask_about_a_car(agent, crowd, lane, strategy as CarStrategy, read)
		else:
			read["door"] = door
			read["refuses_a_door"] = refuses_a_door
			_ask_about_a_walker(agent, strategy as WalkerStrategy, read)


## Whether the walker who turned at `place` out of the way he went, `before`, had a door before him he will not go through.
## A walker holds no other street for shut (`WalkerStrategy.may_stand_on()`): what else turns him stands in his way.
func _refuses_a_door(lane: LaneMover.Lane, place: Vector2, before: Vector3i) -> bool:
	var city: City = _main.get("_city") as City
	if city == null or not is_instance_valid(city):
		return false
	var ahead := Vector2(0.0, before.z) if before.y == 1 else Vector2(before.z, 0.0)
	for tiles in 3:
		if lane.street_is_shut_at(city.map().world_to_tile(place + ahead * float(tiles * Tuning.TILE_SIZE))):
			return true
	return false


## Keeps what a car was a step ago, near her or not, and hands it to `read`.
func _remember_a_car(agent: CrowdAgent, strategy: CarStrategy, distance: float, read: Dictionary) -> void:
	var which := agent.get_instance_id()
	var stops_for_her: bool = strategy.get("_stopped_for_her")
	read["stops_for_her"] = stops_for_her
	read["speed"] = agent.speed()
	read["speed_before"] = _paces.get(which, 0.0)
	read["distance_before"] = _distances.get(which, INF)
	if stops_for_her:
		_stopped_for_her[which] = true
	read["has_stopped_for_her"] = _stopped_for_her.has(which)
	_paces[which] = agent.speed()
	_distances[which] = distance


## Keeps whom a walker makes way for, near her or not. The game asks him for her and for each figure of an event in the same
## words (`WalkerStrategy.make_way_for()`) and keeps no name. **It is she, where she bumped into him, or where she comes
## toward him within his notice and no such figure is.** Asked on every step his clock is set anew.
func _remember_a_walker(agent: CrowdAgent, strategy: WalkerStrategy, at: Vector2, read: Dictionary) -> void:
	var which := agent.get_instance_id()
	var sidestep: float = strategy.get("_detour_left")
	var yields: float = strategy.get("_yield_left")
	var left := maxf(sidestep, yields)
	if left <= 0.0:
		_makes_way_for.erase(which)
		_makes_way_for_her.erase(which)
	elif left >= _makes_way_for.get(which, 0.0):
		_makes_way_for_her[which] = agent.is_touched() or _she_comes_toward(agent, strategy, at)
	if left > 0.0:
		_makes_way_for[which] = left
	read["sidestep"] = sidestep
	read["yields_for"] = yields
	read["for_her"] = _makes_way_for_her.get(which, false)
	read["touched"] = agent.is_touched()
	read["was_touched"] = _touched.has(which)
	if agent.is_touched():
		_touched[which] = true
	else:
		_touched.erase(which)


func _she_comes_toward(agent: CrowdAgent, strategy: WalkerStrategy, at: Vector2) -> bool:
	var player: Stroller = _main.get("_player") as Stroller
	var offset := agent.global_position - at
	if player.is_idle() or offset.dot(player.velocity) <= 0.0 or offset.length() > Tuning.CROWD_YIELD_DISTANCE:
		return false
	var map: WorldMap = strategy.get("_map") as WorldMap
	for keeper: SeparationPass.Keeper in map.course_keepers().walker_keepers_near(agent.global_position):
		if keeper.at.distance_to(agent.global_position) <= SeparationPass.NOTICE_REACH:
			return false
	return true


## The closed streets some of whose barriers' ground is in view.
func _ask_about_the_closures(view: VisibleView) -> void:
	var city: City = _main.get("_city") as City
	if city == null or not is_instance_valid(city):
		return
	for closure in city.streets().closures():
		var in_view := false
		for mouth in closure.mouth_rects():
			in_view = in_view or view.sees_any(city.map().tile_rect_to_world(mouth))
		_see_all(Signs.closure({"id": RoadClosure.display_name(closure.kind()).to_lower(), "in_view": in_view}))


## The people of the parks, who are neither crowd nor events, and those the cordon walks out.
func _ask_about_the_parks_people(view: VisibleView) -> void:
	var city: City = _main.get("_city") as City
	if city == null or not is_instance_valid(city):
		return
	# One out of sight for a step may have moved meanwhile, so only those seen a step ago are kept.
	var clocks: Dictionary[int, float] = {}
	for figure: ParkFigure in city.park_people_within(view.camera_view()):
		if not figure.residence().is_resident() or not view.sees(figure.global_position):
			continue
		var clock: ParkPersonClock = figure.get("_clock") as ParkPersonClock
		var which := figure.get_instance_id()
		_see_all(Signs.park({"in_view": true, "gone": figure.is_gone(),
				"pose": str(ParkPeople.Pose.keys()[figure.look().kind()]).to_lower(),
				"changed": _park_clocks.has(which) and _park_clocks[which] != clock.next_change()}))
		clocks[which] = clock.next_change()
	_park_clocks = clocks
	if _step % PLANS_EVERY == 0:
		for node: Node in _main.find_children("*", "ParkLeaver", true, false):
			_see_all(Signs.park({"in_view": view.sees((node as Node2D).global_position), "walks_out": true}))


func _ask_about_a_car(agent: CrowdAgent, crowd: Crowd, lane: LaneMover.Lane, strategy: CarStrategy,
		read: Dictionary) -> void:
	var room: float = strategy.get("_room_before_people")
	var is_red: bool = strategy.get("_is_at_red")
	read["for_her"] = minf(strategy.past_her().pace(), _speed_short_of(strategy.past_her().room()))
	read["for_her_beyond"] = strategy.past_her().holds_before_the_junction()
	if lane.gap_ahead() < INF:
		read["behind_a_car"] = strategy.call("_following_speed")
		read["leader_stands"] = _stands_ahead(agent, crowd)
	read["at_a_gate"] = _speed_short_of(lane.gate_hold())
	read["at_a_junction"] = _speed_short_of(lane.junction_hold())
	read["people_first"] = strategy.waits_for_people()
	read["red"] = is_red
	if not strategy.waits_for_people():
		read["at_a_crosswalk"] = _speed_short_of(room)
	read["in_the_arc"] = lane.is_in_the_arc()
	read["about_face"] = lane.turn() != null and lane.turn().is_about_face()
	_see_all(Signs.car(read))


## Whether a car stands on `agent`'s lane where its gap ahead says one is. The gap is also told it for the place a turning car
## is to land on (`Crowd._keep_room_for_the_turning()`), where nobody stands yet.
static func _stands_ahead(agent: CrowdAgent, crowd: Crowd) -> bool:
	for other: CrowdAgent in crowd.agents():
		if other == agent or not is_instance_valid(other) or not other.is_car() or other.speed() >= Signs.STANDS_AT:
			continue
		var gap := other.queue_position() - agent.queue_position()
		if other.lane_key() == agent.lane_key() and absf(gap - agent.lane().gap_ahead()) < Signs.STOPS_WITHIN_PX:
			return true
	return false


## How fast a car goes that is to stand `room` px on, as the car reckons it (`CarStrategy._give_way()`).
static func _speed_short_of(room: float) -> float:
	return sqrt(2.0 * CarStrategy.CAR_ZEBRA_APPROACH_BRAKE * maxf(room, 0.0)) if room < INF else INF


func _ask_about_a_walker(agent: CrowdAgent, strategy: WalkerStrategy, read: Dictionary) -> void:
	var curb: WaitAtTheCurb = strategy.get("_at_the_curb") as WaitAtTheCurb
	var goes_round: bool = strategy.get("_body_detour_held")
	var hurries: bool = strategy.get("_yield_hurry")
	# One who keeps his line is on the road already, and stands there only before a car.
	read["at_the_curb"] = curb != null and curb.holds() and not curb.keeps_his_line()
	read["goes_round_a_body"] = goes_round
	read["hurries"] = hurries
	read["startled"] = agent.mood().is_startled()
	_see_all(Signs.walker(read))
