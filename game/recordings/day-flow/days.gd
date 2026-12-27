extends Node
## **Plays short days of the old game and writes down what the flow did in every step**: `ask.sh` runs it, one boot of the
## game for each case. It boots the game from `main.tscn` under this node, as `recordings/steps/record.gd` does, and plays
## a case's script through it: the title's press, a press that skips, the baby put to sleep, woken or made to cry, what
## hits her, her put down somewhere, a screen's continue, the window left, Escape, the screen turned, a run picked up
## from a save. Set in the environment:
##
## - `DAYS_OUT`: the file. `DAYS_CASE`: the case's name, in `CASES`.
##
## A line is a kind and then words; a number is the 8 bytes of a `float` in hex. In the two lines written each step, `S`
## and `V`, a `.` stands for the number the last such line had in that place. The tests of the part read them
## (`crates/day-flow/tests/old_game/days.rs`), which says what each kind holds.

const MAIN := "res://scenes/main.tscn"
const MainScript := preload("res://src/main.gd")
const Book := preload("res://game/recordings/steps/book.gd")
const Notes := preload("res://game/recordings/steps/heard/notes.gd")
const Her := preload("res://game/recordings/steps/heard/her.gd")
const LAST := 2147483647
## The steps after which a case that has not ended is taken as stuck.
const MOST_STEPS := 6000

## What each case does, in order: what is waited for (a number of recorded steps, or a state), then what is done, at the
## step's start what a player does with a press or a screen, in its middle, after her own step, what the world does.
const CASES: Dictionary[String, Array] = {
	"first-day": [
		["title", "press_title"], ["walking", "nothing"], [10, "road"], [3, "calm"], [3, "sidewalk"], [3, "calm"],
		[3, "place"], [3, "sidewalk"], [3, "place"], [3, "sidewalk"], [3, "calm"], [3, "sleep"], [20, "home"],
		["screen", "continue"], ["walking", "nothing"], [8, "stop"]],
	"first-day-pressed": [
		["title", "press_title"], [20, "press"], [30, "press"], ["walking", "nothing"], [5, "stop"]],
	"first-day-pressed-late": [
		["title", "press_title"], ["door", "nothing"], [5, "press"], ["walking", "nothing"], [5, "stop"]],
	"car-strikes": [
		["title", "press_title"], ["walking", "nothing"], [6, "car"], ["screen", "continue"], ["walking", "nothing"],
		[6, "stop"]],
	"other-strikes": [
		["title", "press_title"], ["walking", "nothing"], [6, "fail robber"], ["screen", "continue"],
		["walking", "nothing"], [4, "fail nobody_knows_it"], ["screen", "stop"]],
	"dusk": [
		["title", "press_title"], ["screen", "continue"], ["walking", "nothing"], [4, "stop"]],
	"dusk-in-the-city": [
		["brief", "continue"], ["walking", "nothing"], ["screen", "continue"], ["brief", "stop"]],
	"crying": [
		["title", "press_title"], ["walking", "nothing"], [9, "cry"], ["screen", "continue"], ["walking", "nothing"],
		[5, "sidewalk"], [5, "sleep"], [5, "wake"], [5, "home"], [5, "sidewalk"], [5, "sleep"], [5, "home"],
		["screen", "continue"], ["walking", "nothing"], [3, "stop"]],
	"asleep-on-the-doorstep": [
		["title", "press_title"], ["walking", "nothing"], [5, "home"], [1, "sleep"], ["screen", "stop"]],
	"last-nerve": [
		["title", "press_title"], ["walking", "nothing"], [3, "fail robber"], ["screen", "continue"],
		["walking", "nothing"], [3, "cry"], ["screen", "continue"], ["walking", "nothing"], [3, "fail car_strike"],
		["screen", "continue"], ["walking", "nothing"], [3, "fail robber"], ["screen", "continue"], ["walking", "nothing"],
		[3, "fail robber"], ["screen", "stop"]],
	"last-night": [
		["title", "press_title"], ["walking", "nothing"], [3, "tasks"], [3, "sidewalk"], [3, "sleep"], [3, "home"],
		["screen", "stop"]],
	"last-day": [
		["title", "press_title"], ["walking", "nothing"], [3, "sidewalk"], [3, "sleep"], [3, "home"],
		["screen", "continue"], ["screen", "stop"]],
	"tunnel": [
		["brief", "continue"], ["walking", "nothing"], [8, "tunnel"], ["screen", "stop"]],
	"bridge": [
		["brief", "continue"], ["walking", "nothing"], [8, "bridge"], ["screen", "stop"]],
	"building": [
		["brief", "continue"], ["walking", "nothing"], [20, "reach"], ["brief", "continue"], ["walking", "nothing"],
		[5, "stop"]],
	"lost-in-the-city": [
		["brief", "continue"], ["walking", "nothing"], [5, "fail robber"], ["screen", "continue"], ["brief", "continue"],
		["walking", "nothing"], [3, "stop"]],
	# The ends that come two at once, in one step.
	"asleep-and-struck": [
		["title", "press_title"], ["walking", "nothing"], [3, "sidewalk"], [3, "sleep+fail robber"],
		["screen", "continue"], ["walking", "nothing"], [3, "stop"]],
	"struck-and-asleep-at-home": [
		["title", "press_title"], ["walking", "nothing"], [3, "home"], [1, "fail robber+sleep"], ["screen", "stop"]],
	"asleep-at-home-and-struck": [
		["title", "press_title"], ["walking", "nothing"], [3, "home"], [1, "sleep+fail robber"],
		["screen", "continue"], ["walking", "nothing"], [3, "stop"]],
	"home-and-struck-by-a-car": [
		["title", "press_title"], ["walking", "nothing"], [3, "sidewalk"], [3, "sleep"], [5, "home+car"],
		["screen", "stop"]],
	"home-then-struck": [
		["title", "press_title"], ["walking", "nothing"], [3, "sidewalk"], [3, "sleep"], [5, "home"], [1, "car+cry"],
		["screen", "continue"], ["walking", "nothing"], [3, "stop"]],
	"asleep-and-crying": [
		["title", "press_title"], ["walking", "nothing"], [3, "calm"], [3, "sleep+cry"], ["screen", "stop"]],
	"asleep-and-woken": [
		["title", "press_title"], ["walking", "nothing"], [3, "sidewalk"], [3, "sleep+wake+home"], [9, "sleep"],
		["screen", "stop"]],
	# The window left (`leave`) and Escape (`esc`), and whether the pause opened.
	"left-day-one": [
		["title", "leave"], ["title", "esc"], ["title", "press_title"], [3, "leave"], [1, "esc"], ["shot", "leave"],
		[2, "leave"], ["door", "leave"], ["walking", "leave"], [4, "esc"], [2, "fail robber"], [5, "leave"],
		[5, "esc"], ["screen", "leave"], ["screen", "esc"], ["screen", "continue"], ["shut", "leave"], [4, "esc"],
		["walking", "nothing"], [3, "home"], [1, "sleep"], ["screen", "leave"], ["screen", "esc"], [3, "stop"]],
	"left-in-the-fade": [["title", "press_title"], [3, "leave"], ["walking", "nothing"], [3, "stop"]],
	"left-in-the-shot": [["title", "press_title"], ["shot", "nothing"], [20, "leave"], ["walking", "nothing"], [3, "stop"]],
	"esc-at-the-door": [["title", "press_title"], ["shut", "esc"], [4, "esc"], ["walking", "esc"], [3, "stop"]],
	"left-at-the-way-out": [
		["brief", "leave"], ["brief", "esc"], ["brief", "continue"], ["walking", "leave"], [2, "tunnel"], [6, "leave"],
		[2, "esc"], ["screen", "leave"], ["screen", "esc"], [1, "stop"]],
	"title-again": [
		["title", "press_title"], [4, "press_title"], [4, "press_title"], ["walking", "nothing"], [3, "stop"]],
	"key-held": [
		["title", "press_title"], ["shot", "echo"], [1, "echo"], [1, "press"], [1, "echo"], [1, "echo"], [12, "echo"],
		["walking", "nothing"], [3, "stop"]],
	# A run picked up from a save, behind its brief (`resume`).
	"resumed": [
		["title", "resume"], ["title", "press_title"], ["brief", "leave"], ["brief", "esc"], ["brief", "continue"],
		["walking", "nothing"], [3, "stop"]],
	"resumed-pressed": [
		["title", "resume"], ["title", "press_title"], ["brief", "continue"], [7, "press"], [9, "press"],
		["walking", "nothing"], [3, "stop"]],
	"won": [
		["title", "press_title"], ["walking", "nothing"], [3, "sidewalk"], [3, "sleep"], [3, "home"],
		["screen", "continue"], ["walking", "nothing"], [3, "stop"]],
	# A loss with an event behind it: of those that stand, the nearest or the farthest one does it, or one that goes
	# in that step (`struck` by its reach, `cried` by what it landed).
	"event-near": [
		["title", "press_title"], ["walking", "nothing"], [6, "struck near"], ["screen", "continue"],
		["walking", "nothing"], [3, "stop"]],
	"event-far": [["title", "press_title"], ["walking", "nothing"], [6, "struck far"], ["screen", "stop"]],
	"event-gone": [["title", "press_title"], ["walking", "nothing"], [6, "struck gone"], ["screen", "stop"]],
	"event-cries": [["title", "press_title"], ["walking", "nothing"], [6, "cried near"], ["screen", "stop"]],
	"event-cries-far": [["title", "press_title"], ["walking", "nothing"], [6, "cried far"], ["screen", "stop"]],
	"event-cries-gone": [["title", "press_title"], ["walking", "nothing"], [6, "cried gone"], ["screen", "stop"]],
	# The screen turned under the beat and back behind the summary.
	"turned": [
		["title", "press_title"], ["walking", "nothing"], [3, "fail robber"], [20, "turn"], ["screen", "turn_back"],
		[2, "stop"]],
	"no-loss": [
		["title", "press_title"], ["walking", "nothing"], [3, "fail robber"], [3, "cry"], [3, "wake"],
		[3, "sidewalk"], [3, "sleep"], [3, "home"], ["screen", "continue"], ["walking", "nothing"], [3, "stop"]],
	"dusk-asleep": [
		["title", "press_title"], ["walking", "sleep"], ["screen", "continue"], ["walking", "nothing"], [3, "stop"]],
}
## Done in the middle of a step, after her own; all others at its start.
const IN_THE_MIDDLE: Array[String] = ["sleep", "wake", "cry", "fail", "car", "home", "road", "calm", "sidewalk",
		"place", "tunnel", "bridge", "reach", "tasks", "struck", "cried"]

var _main: MainScript
var _lines := PackedStringArray()
var _script: Array = []
var _at := 0
var _since := 0
var _steps := 0
var _shot_said: Object = null
var _loss_said: Object = null
var _wait_said := false
## The morning fade from its first picture to its last: `main` lets go of it at black, and it lifts by itself.
var _fade: MorningFade = null
var _over := false
## The words of the line of each kind said last, for those of which only what changed is written.
var _last: Dictionary[String, PackedStringArray] = {}


class InItsTurn extends Node:
	var calls: Callable

	func _init(callback: Callable) -> void:
		calls = callback
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _physics_process(_delta: float) -> void:
		calls.call()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = LAST
	_script = CASES[OS.get_environment("DAYS_CASE")]
	# Before any node's turn of the step, as a press or a touch arrives: what such a one builds runs in this very step.
	get_tree().physics_frame.connect(_start_of_a_step)
	var last := InItsTurn.new(_end_of_a_step)
	last.process_physics_priority = LAST
	add_child(last)
	get_tree().node_added.connect(_node_came)
	Notes.read_the_table(Book.ANSWERS)
	_listen()
	_main = (load(MAIN) as PackedScene).instantiate() as MainScript
	var flow: RunFlow = _main.get("_flow")
	flow.day_planned.connect(_a_day_is_planned)
	flow.brief_opened.connect(func(_spec: DaySpec) -> void: _say("T", ["brief_opened"]))
	add_child(_main)


func _node_came(node: Node) -> void:
	if node is EventManager:
		(node as EventManager).use_clock(func() -> int: return 0, Engine.get_process_frames)
	elif node is SceneryResidency:
		(node as SceneryResidency).budget_usec = 1 << 40
	elif node is Stroller:
		if not Notes.put_on(node, Her):
			_fail("her orders cannot be heard")
		node.ready.connect(func() -> void: node.add_child(InItsTurn.new(_middle_of_a_step)), CONNECT_ONE_SHOT)


func _listen() -> void:
	EventBus.return_phase_started.connect(func() -> void: _say("T", ["return_phase_started"]))
	EventBus.baby_state_changed.connect(func(state: int) -> void: _say("T", ["baby_state_changed", str(state)]))
	EventBus.hard_fail_triggered.connect(func(why: String) -> void: _say("T", ["hard_fail_triggered", why]))
	EventBus.road_entered.connect(func() -> void: _say("T", ["road_entered"]))
	EventBus.calm_ground_entered.connect(func() -> void: _say("T", ["calm_ground_entered"]))
	EventBus.tutorial_place_entered.connect(func(place: int) -> void:
		_say("T", ["tutorial_place_entered", str(place)]))
	EventBus.day_ended.connect(func(day: int, result: int, cause: String, elapsed: float) -> void:
		_say("T", ["day_ended", str(day), str(result), "cause=" + cause, _hex([elapsed])]))


func _fail(why: String) -> void:
	push_error("days: %s" % why)
	get_tree().quit(2)


static func _hex(numbers: Array) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8 * numbers.size())
	for i in numbers.size():
		bytes.encode_double(8 * i, float(numbers[i]))
	return bytes.hex_encode()


func _say(kind: String, words: Array) -> void:
	_lines.append(kind if words.is_empty() else "%s %s" % [kind, " ".join(words)])


func _say_numbers(kind: String, numbers: Array) -> void:
	_lines.append("%s %s" % [kind, _hex(numbers)])


## A line written each step: a number that is as it was in the last line of its kind is a `.`.
func _say_changed(kind: String, numbers: Array) -> void:
	var words := PackedStringArray()
	var before: PackedStringArray = _last.get(kind, PackedStringArray())
	var said := PackedStringArray()
	for i in numbers.size():
		var word := _hex([numbers[i]])
		words.append(word)
		said.append("." if i < before.size() and before[i] == word else word)
	_last[kind] = words
	_say(kind, said)


func _player() -> Stroller:
	return _main.get("_player")


func _day() -> DayController:
	return _main.get("_day")


func _run() -> RunState:
	return _main.get("_run")


func _flow() -> RunFlow:
	return _main.get("_flow")


func _city() -> City:
	return _main.get("_city")


## The walk about to start, told as its plan stands and she is put down: what the new `Day` is made of.
func _a_day_is_planned(spec: DaySpec, _world: DayWorld) -> void:
	var at := _player().global_position
	var exits := []
	for kind: int in spec.exit_points():
		var point: Vector2 = spec.exit_points()[kind]
		exits.append_array([kind, point.x, point.y])
	var routed := _city() != null and _city().streets() != null and spec.walks_the_tutorial() \
			and _city().streets().tutorial_route() != null
	_say("D", [_hex([spec.day_number(), spec.section_kind(), spec.seconds_on_the_clock(), _run().header().day(),
			_run().header().nerves(), _run().header().run_seed(), at.x, at.y, int(routed),
			spec.exit_road_px(), spec.exit_row_px()]), _hex(exits) if not exits.is_empty() else "-"])
	_wait_said = false


## Whether the game stands where the script waits.
func _is_there(at: Variant) -> bool:
	if at is int:
		var steps: int = at
		return _since >= steps
	var flow := _flow()
	var waited: String = at
	match waited:
		"title":
			return flow.mode() == RunFlow.Mode.TITLE and _steps >= 3
		"brief":
			return flow.mode() == RunFlow.Mode.BRIEF and _since >= 3
		"door":
			var door: DoorOpening = _main.get("_door_opening")
			return _main.get("_opening_shot") != null and door != null and door.is_holding()
		"shot":
			return _main.get("_opening_shot") != null and _since >= 1
		"shut":
			var the_door: DoorOpening = _main.get("_door_opening")
			return _main.get("_opening_shot") == null and the_door != null and the_door.is_holding()
		"walking":
			return flow.mode() == RunFlow.Mode.WALKING and _day().is_running() and not get_tree().paused \
					and _since >= 1
		"screen":
			var summary: CanvasLayer = _main.get("_summary")
			var showing: bool = summary != null and summary.call("is_showing")
			return showing and _since >= 3 and flow.mode() != RunFlow.Mode.WALKING \
					and flow.mode() != RunFlow.Mode.BRIEF
	_fail("no such thing to wait for: %s" % waited)
	return false


func _start_of_a_step() -> void:
	_do_what_is_due(false)


func _middle_of_a_step() -> void:
	_do_what_is_due(true)


func _do_what_is_due(in_the_middle: bool) -> void:
	if _over or _main == null or _at >= _script.size() or _player() == null:
		return
	var next: Array = _script[_at]
	var what: String = next[1]
	# Several things of one step are joined by a `+`, and waited for as the first of them is.
	var words := what.split("+")[0].split(" ")
	if (words[0] in IN_THE_MIDDLE) != in_the_middle or not _is_there(next[0]):
		return
	_at += 1
	_since = 0
	for one in what.split("+"):
		_act(one.split(" "))


func _put_her(at: Vector2) -> void:
	_say("A", ["put"])
	_player().global_position = at


## The first tile of the city's map that `wanted` takes, looked for in rings round where she stands.
func _tile_where(wanted: Callable) -> Vector2:
	var map := _city().map()
	var from := map.world_to_tile(_player().global_position)
	for ring in range(1, 320):
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var at := map.tile_to_world(from + Vector2i(dx, dy))
				var taken: bool = wanted.call(map, at)
				if taken:
					return at
	_fail("no such tile")
	return Vector2.ZERO


func _act(words: PackedStringArray) -> void:
	var baby: Baby = _main.get("_baby")
	match words[0]:
		"nothing":
			pass
		"stop":
			_over = true
		"press_title":
			_say("A", ["title"])
			_main.call("_on_title_start", ControlsMode.Mode.TAP, true)
		"continue":
			var mode: int = _flow().mode()
			_say("A", ["continue", str(mode)])
			_main.call("_on_summary_continued", mode)
		"press":
			_say("A", ["press"])
			var shot: OpeningShot = _main.get("_opening_shot")
			if shot == null:
				_fail("no shot to press on")
				return
			var event := InputEventKey.new()
			event.keycode = KEY_SPACE
			event.pressed = true
			shot.call("_unhandled_input", event)
		"resume":
			_say("A", ["resume"])
			_main.set("_resume", {"day_under_way": false})
		"leave":
			_main.call("_pause_on_focus_lost")
			_say_the_pause("leave")
		"esc":
			# Given to `main` itself, so not in the opening shot, which takes any key before it gets there.
			var key := InputEventKey.new()
			key.keycode = KEY_ESCAPE
			key.physical_keycode = KEY_ESCAPE
			key.pressed = true
			_main.call("_unhandled_input", key)
			_say_the_pause("esc")
		"echo":
			var held := InputEventKey.new()
			held.keycode = KEY_SPACE
			held.pressed = true
			held.echo = true
			var the_shot: OpeningShot = _main.get("_opening_shot")
			if the_shot != null:
				the_shot.call("_unhandled_input", held)
		"turn", "turn_back":
			var size := Vector2(720, 1280) if words[0] == "turn" else Vector2(1280, 720)
			var hold: LossHold = _main.get("_loss_hold")
			hold.turn(_player().camera(), size)
			_say("A", [words[0]])
		"struck", "cried":
			_events_at_the_loss(words)
		"sleep":
			baby.force_sleep()
		"wake":
			baby.call("_set_state", GameEnums.BabyState.AWAKE)
		"cry":
			_say_what_landed()
			baby.call("_set_state", GameEnums.BabyState.CRYING)
		"tasks":
			# Every task of the run done, the last night's among them, as its resistance keeps them.
			_say("A", ["tasks"])
			for step in Tuning.RESISTANCE_GOAL:
				_run().resistance().complete(step, true)
			_run().resistance().record_the_sabotage()
		"fail":
			EventBus.hard_fail_triggered.emit(words[1])
		"car":
			var crowd: Crowd = _main.call("_crowd_now")
			for agent: CrowdAgent in crowd.agents():
				if agent.is_car():
					crowd.set("_striker", agent)
					_say_numbers("C", [agent.global_position.x, agent.global_position.y])
					break
			EventBus.hard_fail_triggered.emit("car_strike")
		"home":
			_put_her(_tile_where(func(map: CityMap, at: Vector2) -> bool:
				return map.tile_type_at_world(at) == GameEnums.TileType.HOME))
		"road":
			_put_her(_tile_where(func(map: CityMap, at: Vector2) -> bool:
				return Tile.is_road(map.tile_type_at_world(at))))
		"calm":
			_put_her(_tile_where(func(map: CityMap, at: Vector2) -> bool: return map.is_calm_zone(at)))
		"sidewalk":
			_put_her(_tile_where(func(map: CityMap, at: Vector2) -> bool:
				return not map.is_calm_zone(at) and not Tile.is_road(map.tile_type_at_world(at)) \
						and map.tile_type_at_world(at) != GameEnums.TileType.HOME))
		"place":
			var route: TutorialRoute = _city().streets().tutorial_route()
			var here := route.place_at(_city().map().world_to_tile(_player().global_position))
			_put_her(_tile_where(func(map: CityMap, at: Vector2) -> bool:
				var there := route.place_at(map.world_to_tile(at))
				return there != TutorialRoute.Place.NONE and there != here))
		"tunnel", "bridge":
			var kind := CityExit.Kind.TUNNEL if words[0] == "tunnel" else CityExit.Kind.BRIDGE
			var threshold: Vector2 = _day().spec().exit_points()[kind]
			_put_her(threshold)
		"reach":
			_say("A", ["reach"])
			_day().reach_the_exit()
		_:
			_fail("no such act: %s" % words[0])


## Whether the pause is open, said and then closed again, so that the case goes on.
func _say_the_pause(why: String) -> void:
	var pause: Node = _main.get("_pause")
	var is_open: bool = pause.call("is_open")
	_say("U", [why, str(int(is_open))])
	if is_open:
		pause.call("_close")


## Ends the day by one of the events that stand: the nearest or the farthest from her, one `gone` set to go in this
## step. `E` is every event (its two names, whether it is over, its place and what it landed), `X` the one that struck.
func _events_at_the_loss(words: PackedStringArray) -> void:
	var events: EventManager = _main.call("_event_source")
	var all: Array[EventInstance] = events.instances()
	var her := _player().global_position
	var one: EventInstance = null
	for instance in all:
		if instance.is_gone():
			continue
		var away := instance.global_position.distance_to(her)
		if one == null or (away > one.global_position.distance_to(her)) == (words[1] == "far"):
			one = instance
	if one == null:
		_fail("no event stands")
		return
	if words[0] == "cried":
		one.source().accumulate_landed(400.0)
	if words[1] == "gone":
		one.set("_phase", EventInstance.Phase.DONE)
	var said := []
	for instance in all:
		said.append_array([instance.logged_name(), instance.logged_name_at_a_loss(), str(int(instance.is_gone())),
				_hex([instance.global_position.x, instance.global_position.y, instance.source().landed()])])
	_say("E", said)
	_say_what_landed()
	if words[0] == "struck":
		_say("X", [str(all.find(one))])
		events.set("_hard_failed", true)
		events.set("_struck_by", one.logged_name_at_a_loss())
		events.set("_striker", one)
		EventBus.hard_fail_triggered.emit(one.loss_cause())
	else:
		(_main.get("_baby") as Baby).call("_set_state", GameEnums.BabyState.CRYING)


## What `DayDirector` reads of what landed on the baby, for a day that is about to be lost by crying.
func _say_what_landed() -> void:
	var director: DayDirector = _main.call("_new_director")
	var landed: Dictionary = director.call("_landed_by_group")
	var said := []
	for named: String in landed:
		var points: float = landed[named]
		said.append_array([named, _hex([points])])
	_say("L", said)


func _camera_of(holder: Object) -> Camera2D:
	return holder.get("_camera") as Camera2D


func _end_of_a_step() -> void:
	if _main == null or _player() == null or _day() == null:
		return
	_steps += 1
	_since += 1
	if _steps > MOST_STEPS:
		_fail("the case does not end")
		return
	var pause: Node = _main.get("_pause")
	if pause.call("is_open"):
		_say_the_pause("owed")
	_say_the_step(get_physics_process_delta_time())


## The end of a frame: what is asked and told once a picture, her door and the morning fade, which run on after the
## frame's steps.
func _process(delta: float) -> void:
	if _main == null or _player() == null or _steps == 0:
		return
	var home_door: City.HomeDoor = _city().home_door() if _city() else null
	var covers := 0
	var is_open := 0
	if home_door != null:
		covers = int(_player().draws_over(home_door.doorway()))
		is_open = int(home_door.picture in [City.OPEN_DOOR_TEXTURE, City.SEALED_OPEN_DOOR_TEXTURE])
	_say_orders()
	_say_changed("V", [delta, is_open, covers])
	_say_the_fade()
	if _over:
		_finish()


func _say_the_fade() -> void:
	var begun: MorningFade = _main.get("_morning_fade")
	if begun != null:
		_fade = begun
	if is_instance_valid(_fade) and not _fade.is_queued_for_deletion():
		var clock: MorningFadeClock = _fade.get("_clock")
		var cover := clock.cover()
		_say_numbers("F", [cover.r, cover.g, cover.b, cover.a, int(clock.phase() == MorningFadeClock.Phase.DONE)])


func _say_the_step(delta: float) -> void:
	var her := _player()
	var day := _day()
	var facing := her.facing_direction()
	_say_orders()
	var door: DoorOpening = _main.get("_door_opening")
	var step_out: DoorStepOut = _main.get("_step_out")
	var shot: OpeningShot = _main.get("_opening_shot")
	var home_door: City.HomeDoor = _city().home_door() if _city() else null
	var stage: int = step_out.get("_stage") if step_out != null else 0
	if not _wait_said and stage == DoorStepOut.Stage.WAITS:
		_wait_said = true
		var doorway: Rect2 = home_door.doorway()
		var turned: Vector2 = step_out.get("_facing")
		var down_to: float = step_out.get("_down_to")
		_say_numbers("W", [doorway.position.x, doorway.position.y, doorway.size.x, doorway.size.y, her.global_position.x,
				down_to, turned.x, turned.y])
	var looks := Vector2.ZERO
	var shot_running := shot != null and is_instance_valid(shot) and shot.is_running()
	if shot_running:
		looks = _camera_of(shot).global_position
		if shot != _shot_said:
			_shot_said = shot
			_say_the_shot(shot)
	var loss: LossHold = _main.get("_loss_hold")
	var frame := Vector2.ZERO
	var zoom := 0.0
	var loss_state := 0
	if loss != null and is_instance_valid(loss) and _camera_of(loss) != null:
		var camera := _camera_of(loss)
		frame = camera.global_position
		zoom = camera.zoom.x
		loss_state = 1 if loss.is_running() else 2
		if loss != _loss_said:
			_loss_said = loss
			_say_the_loss(loss, camera)
	var walk_in: EscapeWalkIn = _main.get("_walk_in")
	_say_changed("S", [delta, _flow().mode(), int(get_tree().paused), int(day.is_running()), day.phase(),
			day.seconds_left(), her.global_position.x, her.global_position.y, facing.x, facing.y,
			int(shot_running), looks.x, looks.y, int(door != null and door.is_holding()), loss_state, frame.x, frame.y,
			zoom, int(walk_in != null and walk_in.is_walking()), _run().header().nerves(), _run().header().day()])


func _say_orders() -> void:
	for i in range(0, Notes.orders.size(), 5):
		_say_numbers("O", Notes.orders.slice(i, i + 5))
	Notes.orders = []
	Notes.ground = []
	Notes.told = []
	Notes.questions.clear()
	Notes.asked_words.clear()


func _say_the_shot(shot: OpeningShot) -> void:
	var route: TutorialRoute = _city().streets().tutorial_route()
	var lattice: StreetLattice = _main.get("_lattice")
	var line := OpeningShot.line_for(route, lattice)
	var picture: Rect2 = shot.get("_picture")
	var way: Array = shot.get("_line")
	var her_view: Vector2 = way[way.size() - 1]
	var numbers := [her_view.x, her_view.y, picture.position.x, picture.position.y, picture.size.x, picture.size.y]
	for point in line:
		numbers.append_array([point.x, point.y])
	_say_numbers("P", numbers)
	shot.car_patch_changed.connect(_say_the_patch)


func _say_the_patch(patch: HeldGround) -> void:
	var area: Rect2 = patch.get("_area")
	var drive: float = patch.get("_drive")
	_say_numbers("H", [area.position.x, area.position.y, area.size.x, area.size.y, drive])


func _say_the_loss(loss: LossHold, camera: Camera2D) -> void:
	var her: Vector2 = loss.get("_her")
	var cause: Vector2 = loss.get("_cause")
	var from: Vector2 = loss.get("_from_centre")
	var from_zoom: float = loss.get("_from_zoom")
	var words_end: float = loss.get("_words_end")
	var view := get_viewport().get_visible_rect().size
	_say_numbers("K", [from.x, from.y, from_zoom, camera.global_rotation, view.x, view.y, her.x, her.y, cause.x, cause.y,
			words_end])


func _finish() -> void:
	var file := FileAccess.open(OS.get_environment("DAYS_OUT"), FileAccess.WRITE)
	file.store_string("\n".join(_lines) + "\n")
	file.close()
	print("days: %d steps, %d lines" % [_steps, _lines.size()])
	_main = null
	get_tree().paused = false
	get_tree().quit()
