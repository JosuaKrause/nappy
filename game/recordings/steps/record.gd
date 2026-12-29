extends Node
## **Plays one walk of the old game and writes it down step by step**, in the form of `README.md` beside this file. It boots
## the game from `main.tscn` under this node, with the same dev flags, read by `main` itself. `record.sh` runs it and says
## how; what it sets in the environment:
##
## - `STEPS_OUT`: the file. `STEPS_WALK`: the walk's name. `STEPS_FLAGS`: the dev flags, for the head.
## - `STEPS_LAST`: after how many steps of the day the walk ends; 0 where the day ends it.
## - `STEPS_WHOLE`: `FROM-TO`, the steps written whole. `STEPS_OF`: how many steps the whole walk has, where the recording
##   may stop behind the last whole one.
## - `STEPS_ALONE`: 1 to play the walk with nothing heard and nothing put on, and to read the last step alone: what
##   the last step says then is what it says with the recorder.
## - `STEPS_LOG`: a file for the lines of the run log, where they are asked for.
## - `STEPS_RUN`: a file with a save, whose day is walked as the game walks it once a run was sent back to its checkpoint:
##   on what the save says and nothing else. A save that stands in the escape is taken up as the game goes on into it from a
##   won day 14, at the brief of its section. Without it a fresh run of the flags' seed.
## - `STEPS_MOMENTS`: a path beside which `game/recordings/moments/count.gd` writes which moments the walk comes to, where that is
##   asked for. `STEPS_MOMENTS_AFTER`: what it wrote as `.stands.json` of the walk before, for a walk on its run.
## - `STEPS_THEN`, `STEPS_THEN_FROM`: keys that take over from the rig that walks her (`heard/keys.gd`).
## - `STEPS_PAST`: past how many screens the walk goes on: that of a section of the escape that was lost, whose continue
##   tries it again.
##
## Beside the file `.plans.txt` is written, all the day has planned anywhere in the city and all ground that is shut, as the
## walk begins and as it ends: of what is far from her no step says anything.
##
## Where the day is walked to its end the run it leaves is written beside the file, as `.run.json`, in the form of a save.
##
## **It only reads, but for the machine's clocks**, which stand still, or a busy machine would play another walk than an idle
## one. What no state tells is heard by the subclasses in `heard/`, put on the living things as they come into the tree.
##
## A step is noted at its beginning (a child that runs before every other node), right after the camera's place (a last
## child of the stroller) and at its end (this node, which runs after every other). **What is drawn of it is asked for as the
## next step begins**: a canvas is drawn on between the two.
##
## **The escape is one walk**: what stands between the building and the city, and between a section that was lost and the same
## again, are no steps, and it ends as she is in the tunnel or across the bridge.

const MAIN := "res://scenes/main.tscn"
const MainScript := preload("res://src/main.gd")
const Book := preload("res://game/recordings/steps/book.gd")
const State := preload("res://game/recordings/steps/state.gd")
const Notes := preload("res://game/recordings/steps/heard/notes.gd")
const Her := preload("res://game/recordings/steps/heard/her.gd")
const Blocked := preload("res://game/recordings/steps/heard/blocked.gd")
const Listeners := preload("res://game/recordings/steps/heard/listeners.gd")
const Canvas := preload("res://game/recordings/steps/heard/canvas.gd")
const Rig := preload("res://game/recordings/steps/heard/rig.gd")
const Walker := preload("res://game/recordings/steps/heard/walker.gd")
const Counter := preload("res://game/recordings/moments/count.gd")
const NOTES_WHAT_IS_GIVEN := "NotesWhatIsGiven"
## The generators that draw at dawn alone, by their holder: what they drew is in the recordings of the cities.
const OF_DAWN: Array[String] = ["_rng of park_layout.gd"]
const NO_BUDGET_USEC := 1 << 40
## What the clock says to whoever asks how long a thing took.
const LAST := 2147483647
## How long a screen stands before its continue is pressed, in pictures: a rig that presses it itself does so in the next one.
const A_SCREEN_STANDS := 3
## The questions that are asked of something made for the one question or through a `static` function, which nobody can
## stand in front of.
const UNHEARD: Array[String] = ["just_out_of_sight of a warning", "is_open_way of a warning",
		"comes_to_her of a warning, and what its own way-finder answers"]
## The signals of the bus that `ports::Told` has no line for.
const NOT_TOLD: Array[String] = ["sleepiness_changed", "excitement_changed", "day_time_changed"]
## Those whose whole number is the number of a kind, which says nothing about whom it was.
const OF_A_KIND: Array[String] = ["baby_state_changed", "run_ended", "tutorial_place_entered", "escape_out"]

var _main: MainScript
var _silent: SilentLog
var _book := Book.new()
var _state: State
var _steps := 0
## The day that is walked: the run is a day further once it is won.
var _day := 0
var _seed := 0
## The save the walk begins on, `-` for a fresh run.
var _begun_on := "-"
var _last := 0
var _alone := false
## Whether the step under way counts: she walks the day and the tree was not paused before it.
var _counts := false
var _given := []
var _over := false
## The step that has been taken waits for its picture before it is written.
var _waits_for_its_picture := false
var _view := Rect2()
## Past how many screens it is yet to go on, and for how many pictures the one that is up has stood.
var _past := 0
var _stood := 0
## The section the step under way was taken in: at the building's exit the next one stands before the step is written.
var _section := 0
## Whether she was led out of the city already as the step began: the one she is won in has no picture.
var _was_led_out := false
var _plans: Array[String] = []
## The section, and whether it was over, as the plans were written last.
var _planned := [-1, false]


## A child that calls back in its turn of the step.
class InItsTurn extends Node:
	var calls: Callable

	func _init(callback: Callable, first: bool) -> void:
		calls = callback
		if first:
			process_physics_priority = -LAST
			process_mode = Node.PROCESS_MODE_ALWAYS

	func _physics_process(_delta: float) -> void:
		calls.call()


## A run log that writes nothing on disk by itself. It is open, so that the log's own look at the step asks what it asks. Its
## lines are laid out as the real log lays them, and kept only where somebody asks for them.
class SilentLog extends "res://tests/recording_log.gd":
	var keeps := false
	var tell := Callable()

	## Overrides Telemetry.note.
	func note(kind: String, text: String) -> void:
		if tell.is_valid():
			tell.call(kind, text)
		if keeps:
			lines.append("%6.1f  %-8s %s" % [clock(), kind, text])


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = LAST
	_alone = OS.get_environment("STEPS_ALONE") == "1"
	_last = OS.get_environment("STEPS_LAST").to_int()
	_past = OS.get_environment("STEPS_PAST").to_int()
	var whole := OS.get_environment("STEPS_WHOLE")
	var from := whole.get_slice("-", 0).to_int()
	var to := whole.get_slice("-", 1).to_int() if whole.contains("-") else -1
	if not _book.open(OS.get_environment("STEPS_OUT"), from, to):
		push_error("steps: cannot write %s" % OS.get_environment("STEPS_OUT"))
		get_tree().quit(2)
		return
	add_child(InItsTurn.new(_begin_the_step, true))
	get_tree().node_added.connect(_node_came)
	Notes.read_the_table(Book.ANSWERS)
	if not _alone:
		_listen()
		if not Canvas.listen():
			_fail("not everything that draws can be heard")
			return
	_silent = SilentLog.new()
	_silent.keeps = not OS.get_environment("STEPS_LOG").is_empty()
	_silent.begin_run(0)
	_main = (load(MAIN) as PackedScene).instantiate() as MainScript
	_main.use_run_log(_silent)
	_state = State.new(_main)
	_count_the_moments()
	if not _take_up_the_run(OS.get_environment("STEPS_RUN")):
		_fail("no run could be read from %s" % OS.get_environment("STEPS_RUN"))
		return
	add_child(_main)


## Stops the clocks a node has, and hears it where something has to be heard.
func _node_came(node: Node) -> void:
	if node is EventManager:
		(node as EventManager).use_clock(func() -> int: return 0, Engine.get_process_frames)
	elif node is SceneryResidency:
		(node as SceneryResidency).budget_usec = NO_BUDGET_USEC
	_state.node_came(node)
	if node is RouteRig:
		_put_on(node, Rig)
	elif node is BuildingWalker:
		_put_on(node, Walker)
	if _alone:
		return
	Canvas.node_came(node)
	if node is Sitting:
		_put_on((node as Sitting).atlas(), Canvas.Sinks.NamingLibrary)
	var listener := Listeners.of_a_node(node)
	if listener != null:
		_put_on(node, listener)
	if node is Stroller:
		_put_on(node, Her)
		node.ready.connect(func() -> void:
			var notes := InItsTurn.new(_note_what_is_given, false)
			notes.name = NOTES_WHAT_IS_GIVEN
			node.add_child(notes), CONNECT_ONE_SHOT)


## Has the counter of moments look on, where somebody asked for it.
func _count_the_moments() -> void:
	var beside := OS.get_environment("STEPS_MOMENTS")
	if beside.is_empty():
		return
	var counter := Counter.new()
	counter.look_on(_main, beside, func() -> int: return _steps)
	counter.goes_on_from(OS.get_environment("STEPS_MOMENTS_AFTER"))
	_silent.tell = counter.hear_the_log
	add_child(counter)


## Puts the run of a save where the game looks for one that goes on in a new boot. True without a save too.
func _take_up_the_run(path: String) -> bool:
	if path.is_empty():
		return true
	_begun_on = FileAccess.get_file_as_string(path).strip_edges()
	var saved: Variant = JSON.parse_string(_begun_on)
	if not saved is Dictionary:
		return false
	var run := RunState.new()
	GameSave._apply(run, saved as Dictionary)
	var sitting := Sitting.new()
	sitting.name = Sitting.NODE_NAME
	sitting.use_run(run)
	# The boot that goes on into the escape reads which section it is off the run itself, and one marked as carried over would
	# begin its day again.
	if run.facts().escape_section() == DaySpec.Section.NONE:
		sitting.mark_the_run_carried_over()
	add_child(sitting)
	_main.use_sitting_home(self)
	return true


func _put_on(thing: Object, script: GDScript) -> void:
	if not Notes.put_on(thing, script):
		_fail("the recorder cannot hear %s" % script.resource_path)


func _fail(why: String) -> void:
	push_error("steps: %s" % why)
	get_tree().quit(2)


func _begin_the_step() -> void:
	if _waits_for_its_picture:
		_write_the_picture()
		if _is_the_last():
			_over = true
			_counts = false
			_finish("to the walk's end" if _is_the_walks_last() else "stopped early")
			return
	var lock: RigLock = _main.get("_rig_lock") as RigLock
	if lock != null:
		lock.set("_quit_deadline_msec", 0)
	var flow: RunFlow = _main.get("_flow") as RunFlow
	_go_on_past_a_screen(flow)
	_was_led_out = _is_led_out()
	_counts = not _over and flow != null and _state.day() != null and (_was_led_out \
			or flow.mode() == RunFlow.Mode.WALKING and not get_tree().paused and _state.day().is_running())
	_given = []
	Notes.clear()
	if not _counts:
		return
	_steps += 1
	Notes.step = _steps
	if _steps == 1:
		_day = _state.run().header().day()
		_seed = _state.run().header().run_seed()
	_section = flow.spec().section_kind()
	if _alone:
		return
	var map: CityMap = _state.crowd().get("_map") as CityMap if _state.crowd() else null
	if map != null:
		_put_on(map.get("_blocked") as Object, Blocked)
	for heard: Array in Listeners.of_the_day(_main, _state):
		_put_on(heard[0] as Object, heard[1] as GDScript)
	Listeners.get_ready(_state)
	var player := _state.her()
	var notes: Node = player.get_node(NOTES_WHAT_IS_GIVEN)
	if notes.get_index() < player.get_child_count() - 1:
		player.move_child(notes, -1)


## Presses the continue of the screen that stands between two parts of one walk, where nobody else does.
func _go_on_past_a_screen(flow: RunFlow) -> void:
	if _over or _steps == 0 or flow == null or flow.mode() not in [RunFlow.Mode.BRIEF, RunFlow.Mode.SECTION_LOST]:
		_stood = 0
		return
	# Once the beat a loss holds is over, as for a player: before it nothing takes a press.
	var is_up: bool = (_main.get("_summary") as CanvasLayer).call("is_showing")
	_stood = _stood + 1 if is_up else 0
	if _stood == A_SCREEN_STANDS:
		_stood = 0
		_main.call("_on_summary_continued", flow.mode())


## The game walks her into the tunnel or over the bridge, once the city is behind her.
func _is_led_out() -> bool:
	var walk_in: EscapeWalkIn = _main.get("_walk_in") as EscapeWalkIn
	return walk_in != null and walk_in.is_walking()


func _note_what_is_given() -> void:
	if _counts:
		_given = _state.say_given()


## The end of a step. The one in which the day ends has no picture: the tree is paused, so nothing goes where the step took it.
func _physics_process(_delta: float) -> void:
	if not _counts:
		return
	if not _alone or _is_the_walks_last():
		_say_the_step()
	if _planned != [_section, _day_is_over()]:
		_planned = [_section, _day_is_over()]
		_plans.append("== step %d" % _steps)
		_plans.append_array(_state.say_plans())
	if _day_is_over() and (_goes_on_from_here() or _is_led_out() and not _was_led_out):
		if _goes_on_from_here():
			_past -= 1
			_planned = [-1, false]
		_book.end_step(_state.words)
	elif not _is_led_out() and (_day_is_over() or _alone and _is_the_walks_last()):
		_book.end_step(_state.words)
		_over = true
		_finish("to the walk's end")
	elif not _alone:
		_view = _state.what_the_picture_shows()
		_waits_for_its_picture = true


func _day_is_over() -> bool:
	return _state.day().phase() == GameEnums.DayPhase.OVER


## A section of the escape was lost, and the walk goes on as it is tried again.
func _goes_on_from_here() -> bool:
	return _past > 0 and (_main.get("_flow") as RunFlow).mode() == RunFlow.Mode.SECTION_LOST


func _is_the_walks_last() -> bool:
	return (_day_is_over() and not _is_led_out()) or (_last > 0 and _steps >= _last)


func _is_the_last() -> bool:
	var whole_to := OS.get_environment("STEPS_WHOLE").get_slice("-", 1).to_int()
	return _is_the_walks_last() or OS.get_environment("STEPS_OF").to_int() > 0 and _steps >= whole_to


func _write_the_picture() -> void:
	_waits_for_its_picture = false
	# Behind the black of the building's exit the city stands already, and nothing of the building is drawn any more.
	if (_main.get("_flow") as RunFlow).spec().section_kind() == _section:
		var words := []
		_book.say("drawn", Canvas.say(_view, words))
		_state.words["drawn"] = words
	_book.end_step(_state.words)


## A route rig that has come to where it was to go, or finds no way, quits the game in mid-day: the walk ends there.
func _exit_tree() -> void:
	if _main != null and not _over and _steps > 0:
		_over = true
		# The nodes are going already, so its last step has no picture.
		if _waits_for_its_picture:
			_book.end_step(_state.words)
		_finish("where the rig quit the game")
	# What a script still holds as the engine goes down is freed in an order nobody keeps.
	Notes.live = Callable()
	Listeners.forget()
	Canvas.forget()


func _say_the_step() -> void:
	var words := _state.words
	_book.say("given", _given)
	_book.say("her", _state.say_her())
	_book.say("camera", _state.say_camera())
	_book.say("baby", _state.say_baby())
	_book.say("day", _state.say_day())
	_book.say("orders to her", Notes.orders)
	_book.say("walkers", _state.say_walkers())
	_book.say("cars", _state.say_cars())
	_book.say("events", _state.say_events())
	_book.say("warnings", _state.say_warnings())
	_book.say("ground written", Notes.ground)
	_book.say("told", Notes.told)
	words["told"] = Notes.told
	_book.say("draws", _state.say_draws())
	if not _alone:
		_book.say_as("answers", Notes.answers_said())
		words["answers"] = Notes.asked_words.keys()
		_book.say("drawn", [])
		words["drawn"] = []
	if _steps == 1 or _alone:
		_look_for_uncounted_generators()


func _finish(how: String) -> void:
	var of := OS.get_environment("STEPS_OF").to_int()
	var head := [
		["walk", OS.get_environment("STEPS_WALK")], ["game", "old last-godot"], ["moved by", "keys"],
		["seed", _seed], ["day", _day], ["steps a second", Engine.physics_ticks_per_second],
		["steps", of if of > 0 else _steps], ["settings", OS.get_environment("STEPS_FLAGS")], ["run", _begun_on],
		["answers", FileAccess.get_md5(Book.ANSWERS)],
	]
	if is_inside_tree():
		_look_for_uncounted_generators()
	if not _book.close(head):
		_fail("the file could not be closed")
		return
	var sent := FileAccess.open(OS.get_environment("STEPS_OUT") + ".sent", FileAccess.WRITE)
	for line in Notes.sent:
		sent.store_line(line)
	sent.close()
	var plans := FileAccess.open(OS.get_environment("STEPS_OUT") + ".plans.txt", FileAccess.WRITE)
	for line in _plans:
		plans.store_line(line)
	plans.close()
	if _state.day() != null and _day_is_over():
		var run_file := FileAccess.open(OS.get_environment("STEPS_OUT") + ".run.json", FileAccess.WRITE)
		run_file.store_line(JSON.stringify(GameSave._file_data(_state.run(), false)))
		run_file.close()
	if _silent.keeps:
		var log_file := FileAccess.open(OS.get_environment("STEPS_LOG"), FileAccess.WRITE)
		for line in _silent.lines:
			log_file.store_line(line)
		log_file.close()
	for asked in UNHEARD:
		print("steps: NOT HEARD: %s" % asked)
	for laid: String in Canvas.surprises:
		print("steps: NOT IN drawn: %s" % laid)
	for asked: String in Notes.surprises:
		print("steps: NOT IN answers.tsv: %s" % asked)
	print("steps: %d steps of day %d, %s" % [_steps, _day, how])
	if is_inside_tree():
		get_tree().quit()


## Walks everything `main` holds and names each generator that `draws` counts under no name: one that nobody counts could draw
## otherwise and no recording would show it.
func _look_for_uncounted_generators() -> void:
	var counted := {}
	var by_name := _state.generators()
	for named: String in by_name:
		for generator: RandomNumberGenerator in by_name[named] as Array:
			counted[generator.get_instance_id()] = true
	var seen := {}
	var told := {}
	var left: Array = [[_main, "main"]]
	while not left.is_empty():
		var next: Array = left.pop_back()
		var thing: Variant = next[0]
		var holder: String = next[1]
		# A thing that is freed can be asked for nothing, its kind included.
		if typeof(thing) == TYPE_OBJECT and not is_instance_valid(thing):
			continue
		if thing is Array:
			for one: Variant in thing as Array:
				if typeof(one) in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY]:
					left.append([one, holder])
		elif thing is Dictionary:
			for one: Variant in (thing as Dictionary).values():
				if typeof(one) in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY]:
					left.append([one, holder])
		elif is_instance_valid(thing):
			var object: Object = thing
			if seen.has(object.get_instance_id()) or object == self:
				continue
			seen[object.get_instance_id()] = true
			if object is RandomNumberGenerator:
				if not counted.has(object.get_instance_id()) and not told.has(holder) and holder.get_slice(",", 0) not in OF_DAWN:
					told[holder] = true
					print("steps: NOT COUNTED in draws: %s" % holder)
				continue
			if object is Node:
				left.append([(object as Node).get_children(), holder])
			var script: Script = object.get_script() as Script
			if script == null:
				continue
			for property in object.get_property_list():
				var usage: int = property["usage"]
				var kind: int = property["type"]
				if usage & PROPERTY_USAGE_SCRIPT_VARIABLE != 0 and kind in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY, TYPE_NIL]:
					var named: String = property["name"]
					left.append([object.get(named), "%s of %s, %s" % [named, script.resource_path.get_file(),
							holder.get_slice(",", 0)]])


func _listen() -> void:
	for described: Dictionary in EventBus.get_signal_list():
		var named: String = described["name"]
		if named in NOT_TOLD or ClassDB.class_has_signal("Node", named) or ClassDB.class_has_signal("Object", named):
			continue
		EventBus.connect(named, func(...arguments: Array) -> void: _heard(named, arguments))


## Notes a signal and whom it was about: the first word it carries, a node's row, or else its first whole number.
func _heard(named: String, arguments: Array) -> void:
	if not _counts:
		return
	var about := ""
	var number := ""
	for argument: Variant in arguments:
		if about == "" and argument is EventInstance:
			about = (argument as EventInstance).row_id()
		elif about == "" and (argument is String or argument is StringName):
			about = str(argument)
		elif number == "" and argument is int and named not in OF_A_KIND:
			number = str(argument)
	Notes.told.append_array([named, about if about != "" else number])
