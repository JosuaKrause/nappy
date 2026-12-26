extends Node
## The walking people of the trial (`trials/rust-and-typescript/README.md`), timed in the page's own engine: what a page
## with `?debug=1&trial=walking` does once its title is seen. The trial's start page holds the game in a frame, hands it the
## ground and how to measure, and writes down what is told here; it is the player's third figure beside Rust and TypeScript.
##
## **The game is gone while the people are timed**: the scene is taken off before the first step, so that no city, crowd or
## sound of its own runs beside them. A page nobody hands anything, one opened by hand, keeps its title and is the game.
##
## **Loaded by `main._hand_over_to_the_walking_trial()` alone**, and `walking_slice.gd` by this: no other boot reads either.

const Slice := preload("res://src/dev/walking_slice.gd")
## Steps in a second of the slice, and in the minute the trial's proofs hold.
const A_SECOND := 30
const A_MINUTE := 60 * A_SECOND

var _streets: StreetLattice
var _page: Page
var _take_the_game_off: Callable
var _ground := PackedByteArray()
var _slice: Slice = null

## `take_the_game_off` is what takes the game off the tree, `streets` how the game's are laid out, `page` whom the trial tells
## and asks: the page's own window.
func _init(take_the_game_off: Callable, streets: StreetLattice, page := Page.new()) -> void:
	_take_the_game_off = take_the_game_off
	_streets = streets
	_page = page
	name = "WalkingTrial"
	# The title it waits for has the tree paused.
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	# As the other two take it: the title is drawn at the end of the frame it opened in, and two frames later it is seen.
	await _two_frames()
	_page.tell({"title_seen_ms": _page.now(), "engine_age_ms": Time.get_ticks_usec() / 1000.0})
	while _ground.is_empty():
		await get_tree().process_frame
		_ground = _page.ground()
	_take_the_game_off.call()
	await _two_frames()
	var how := _page.how_to_measure()
	for people: int in how["counts"]:
		_page.tell({"comes_to": people})
		await _two_frames()
		# The crowd steps in a physics tick, where moving a node costs what it costs there.
		await get_tree().physics_frame
		var measured := _measure(people, how)
		var from := Time.get_ticks_usec()
		# The browser says now whether the page was hidden meanwhile.
		await _two_frames()
		measured["two_frames_after_ms"] = (Time.get_ticks_usec() - from) / 1000.0
		_page.tell(measured)
	_page.tell({"over": true})

func _two_frames() -> void:
	await get_tree().process_frame
	await get_tree().process_frame

## The steps of `people` from the start, in measurements the clock can tell, as `run()` of the trial's `shared/page.ts`
## takes them, and then where everybody stands.
func _measure(people: int, how: Dictionary) -> Dictionary:
	var in_one := _how_many_in_one(people, how)
	_begin(people)
	_step(int(how["warm_steps"]))
	var steps: Array[float] = []
	var most := int(how["most_steps"])
	var longest := float(how["longest_ms"]) * 1000.0
	var done := 0
	var began := Time.get_ticks_usec()
	while done < most and Time.get_ticks_usec() - began < longest:
		var from := Time.get_ticks_usec()
		_step(in_one)
		steps.append((Time.get_ticks_usec() - from) / 1000.0 / in_one)
		done += in_one
	if _slice.ticks() > A_MINUTE:
		_begin(people)
		_step(A_MINUTE)
	_step(posmod(-_slice.ticks(), A_SECOND))
	return {"people": people, "steps_ms": steps, "steps_in_one": in_one, "steps_measured": done,
			"second": int(_slice.ticks() / float(A_SECOND)), "places": Marshalls.raw_to_base64(_places())}

## A slice of its own with `people` at their start.
func _begin(people: int) -> void:
	if _slice:
		_slice.free()
	_slice = Slice.new()
	add_child(_slice)
	_slice.lay(_ground, _streets)
	_slice.people(people)

func _step(times: int) -> void:
	for i in times:
		_slice.step()

func _how_many_in_one(people: int, how: Dictionary) -> int:
	var enough := float(how["block_ms"]) * 1000.0
	var most := int(how["most_in_one"])
	_begin(people)
	_step(int(how["warm_steps"]))
	var times := 10
	while true:
		var from := Time.get_ticks_usec()
		_step(times)
		var took := Time.get_ticks_usec() - from
		if took >= enough or times >= most:
			return clampi(ceili(times * enough / maxf(took, 1.0)), 1, most)
		times *= 2
	return 1

func _places() -> PackedByteArray:
	var places := PackedFloat32Array()
	for walker in _slice.walkers():
		places.append(walker.position.x)
		places.append(walker.position.y)
	return places.to_byte_array()

## The window the game runs in, and the start page round it.
class Page extends RefCounted:
	## The browser's clock, from the moment this page was asked for. A run off the web has no such page, and stays the game.
	func now() -> float:
		var now: Variant = JavaScriptBridge.eval("performance.now()")
		return now if now is float else 0.0

	func tell(what: Dictionary) -> void:
		JavaScriptBridge.eval("parent.postMessage({godot: %s}, location.origin)" % JSON.stringify(what))

	## The trial's `slice.bin` as the start page left it on the window, or nothing yet.
	func ground() -> PackedByteArray:
		var bytes: Variant = JavaScriptBridge.eval("window.nappyTrial ? window.nappyTrial.ground : null")
		return bytes if bytes is PackedByteArray else PackedByteArray()

	## `HOW_TO_MEASURE` of the trial's `shared/record.ts`.
	func how_to_measure() -> Dictionary:
		var how: String = JavaScriptBridge.eval("JSON.stringify(window.nappyTrial.how)")
		return JSON.parse_string(how)
