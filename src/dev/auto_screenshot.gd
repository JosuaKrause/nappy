class_name AutoScreenshot
extends Node
## Dev tool: let the game run for a while, save the viewport to a PNG, quit.
##
## A headless run calls `_draw()` but its dummy renderer makes no pixels, so a clean headless boot
## says nothing about whether the game looks right. This gives a windowed run a way to produce a
## checkable image.
##
##     godot --path . -- --screenshot out.png [--after 4.0]
##                                            [--walk north|south|east|west|1s5e|3@45@2e]
##                                            [--flee [delay]]
##
## `--after` is in SECONDS, not frames. It counted frames at first, which was quietly
## useless for checking anything time-based: a windowed run here draws ~110fps, so waiting
## "240 frames" for a 2.6s telegraph to end still caught it mid-telegraph.
##
## `--walk` holds a direction down for the whole run. The crowd and the events are built around the
## player and the director only puts something in front of her while she is *going somewhere*, so a
## tool that can only photograph a standing player cannot photograph the game: no cat ever crosses
## her path, nothing ever streams in, and nothing at the screen edge is ever closing. It presses the
## real input
## actions rather than writing to the rig, so everything downstream — the gait, the run excess,
## the baby — behaves exactly as it does for a person holding the key.
##
## **A bare direction holds it for the whole run, which walks the rig into the first building on
## that heading and leaves it there** — the doorstep is a notch with one exit, so every direction
## but the one the notch opens onto stops within a body-width. `1s5e` is the other shape: a script
## of timed steps, read left to right and run in order before the node lets go of the last one.
## Each step is a duration and either a letter (`n`/`s`/`e`/`w`, one of `--walk`'s own words) or a
## bearing in whole degrees clockwise from north between a pair of `@`s — `3@45@2e` is three
## seconds at 45° then two seconds east, and the `@`s are what let a bearing's own digits sit next
## to the next step's without either swallowing the other, the same way a letter already ends a
## step's digits without a separator.
##
## **The letters are shorthand for four particular bearings, not a second mechanism.** Every step
## — lettered or angled — presses through `TouchControls.set_axis()`, the exact call the real
## touch scheme presses `move_left`/`move_right` and `move_up`/`move_down` through, at the step's
## own fractional strength: a 45° step presses both axes at 0.707 each rather than one axis at
## 1.0, so the vector stays unit length and the rig still walks at `Tuning.WALK_SPEED` (92px/s)
## like every other press in the game — a step that pressed a shorter vector would reintroduce the
## slow walk M82 deleted. A letter's own bearing (0°, 90°, 180° or 270°) presses exactly one axis
## at full strength, which is the same press a bare direction already makes — nothing downstream
## can tell a scripted press from a held key, whichever shape asked for it. It is what makes a
## rig's trail worth photographing instead of a speck: a route with a turn in it, deterministic
## over the same seed, so the same script is reproducible evidence rather than one run that
## happened to go somewhere.
##
## **`--smooth-walk` turns a script's corners instead of snapping them**, and is the one scripted
## exception to the unit length above: through a turn the press blends from the old step's vector
## to the new one's, shorter than one in the middle, and lands her exactly where the abrupt script
## does once the turn is over — `WalkPlan` says how, and why the shorter press is scripted only.
## *(2026-10-10, dotted-wombat: "in general when running a movement script we should have a smooth
## option".)* A smooth script is pressed from `_physics_process()`, one input per physics tick on
## the tick count a scene recipe uses, rather than on `_process()`'s frame clock, since the turn's
## window is placed tick by tick; it needs a script, and with a bare direction there is no turn to
## smooth.
##
## `--flee` turns round and runs **when something starts chasing her**, and it exists for exactly
## one thing: the game has one encounter with a **right answer**, and a rig that can only hold a
## direction can only ever demonstrate the wrong one. Every trace of the day-3 dog taken with
## `--walk` ends in a hard fail, which is the mechanic working and says nothing about whether the
## answer is affordable. It presses the real actions too, so the run costs what a player's run
## costs.
##
## It waits for the pursuit rather than taking a timestamp, and the first version did take one. That
## is worth writing down, because the failure was not a bad reading, it was a *reversed* one: the
## director sites what it owes in front of the direction she is actually travelling, so a rig that
## started running before the dog was placed had the dog placed in front of the **run** — and then
## sprinted into it at 168px/s. Three traces of a lethal dog "arriving from nowhere" were a rig
## running at it.
##
## An optional delay in seconds is how long she dithers first, which is the axis worth measuring:
## the price of the right answer is what it costs to give it late.
##
## `--press <action> <seconds>` taps one input action once, and it exists for the class of bug
## nothing else here can see. A pause screen can pass a green suite and a screenshot and **never
## open once** — a guard reading `visible` on a `CanvasLayer` is true from the moment the node is
## added — because nothing in either has ever *pressed a key*. This can:
##
##     tools/shot.sh pause.png 4 --press pause 3
##
## It may be given more than once, and it takes a **bare key** as `key:<name>` as well as an input
## action. Both for the same reason as the flag itself: one tap can only ever photograph one screen,
## and the keys a screen's own shortcuts are made of — `q` to quit, `r` to start the run again — are
## keycodes rather than actions, so an action-only `--press` cannot reach the two keys the pause
## screen is mostly made of.
##
##     tools/shot.sh restart.png 6 --press pause 2 --press key:r 3.5
##
## `--tap X Y` sends one synthetic tap at the raw screen position `(X, Y)`, the moment the run
## starts — `TouchControls` reads it as a real `InputEventScreenTouch` (see its own `_input()`),
## which is what makes the direction it sets photographable. `X` and `Y` are in whatever box the
## window is actually presenting — the unrotated 1280x720 one by default, or the rotated 720x1280
## one under `RESOLUTION=720x1280 ... --touch`, in which case give a point `ScreenOrientation
## .to_presented_space()` already maps one from, the same box a real touch would arrive in.
##
##     tools/shot.sh tap.png 4 --touch --tap 900 500

const DEFAULT_SECONDS := 1.5

const _DIRECTIONS := {
	"north": "move_up", "south": "move_down", "east": "move_right", "west": "move_left",
}
## The same four bearings a `@`-step could name (0°, 90°, 180°, 270°), keyed by the single letter
## a script step ends in — `1s5e`'s `s` and `e` rather than `--walk`'s own words, so a script is
## not a second vocabulary to learn. Written as the exact unit vector rather than routed through
## `_bearing_to_direction()`'s trig, so a letter step presses precisely one axis at strength 1.0 —
## bit-for-bit what a bare direction already presses — and the M64 density figures and evidence
## captures taken with `1s5e` keep reproducing exactly rather than merely closely.
const _LETTERS := {
	"n": Vector2.UP, "s": Vector2.DOWN, "e": Vector2.RIGHT, "w": Vector2.LEFT,
}
## The keys a held `--press key:<name>` stands for: each is the key `project.godot` binds to the
## action, so a `key:d` that is held presses `move_right`. A rig's `RigLock` erases every action's
## bindings, so a key event alone moves nobody there; the action is pressed beside it.
const _KEY_ACTIONS := {
	KEY_W: &"move_up", KEY_UP: &"move_up", KEY_S: &"move_down", KEY_DOWN: &"move_down",
	KEY_A: &"move_left", KEY_LEFT: &"move_left", KEY_D: &"move_right", KEY_RIGHT: &"move_right",
	KEY_SHIFT: &"run",
}
const _OPPOSITE := {
	"move_up": "move_down", "move_down": "move_up",
	"move_left": "move_right", "move_right": "move_left",
}

var _path := ""
var _seconds_to_wait := DEFAULT_SECONDS
var _elapsed := 0.0
## Whether Godot's movie writer is recording the run — see `_draw_covered_recording_frame()`.
var _recording := false
## A recipe's movement and screenshot share physics time; ordinary rigs retain their own clock.
## Handed in by `use_simulation_clock()`.
var _simulation_clock: Callable
## What runs just before the picture is taken, handed in by `use_before_capture()`; none, and
## nothing does.
var _before_capture: Callable
var _holding := ""
## The script's own currently-pressed direction, or `Vector2.ZERO` when no script step is
## holding anything — see `_hold_direction()` / `_release_direction()`. A separate field from
## `_holding` rather than a reuse of it: `_holding` is a `move_*` action name and a script step
## presses two axes at once, so there is no single action name to hold it in.
var _holding_direction := Vector2.ZERO
## A script of timed steps — `[{ "direction": Vector2, "seconds": float }]`, in the order `1s5e`
## or `3@45@2e` gave them. Empty for a bare direction, which is still held by `_holding` alone;
## see `_advance_script`.
var _script: Array[Dictionary] = []
var _script_index := 0
## `_elapsed` at the moment the current script step started, so each step is timed against the
## one clock the rest of the node already uses rather than a second one of its own.
var _script_step_started := 0.0
## `--smooth-walk`: the script's turns are smoothed, and `_plan` presses it tick by tick from
## `_physics_process()` in place of `_advance_script()`.
var _smooth := false
var _plan: WalkPlan
## The ground she covers in this run, which the plan's walk is over (`GroundRule.travel()`).
var _travel: UnshortenedGround
## How many times as fast she goes in this run (`RunConfig.her_speed()`).
var _her_speed := 1.0
## Physics ticks since the smooth script started, the clock `_plan` is read on.
var _plan_tick := 0
## Whether to answer a pursuit by running, and how long to dither before doing it.
var _flees := false
var _dither := 0.0
## The clock reading at which to turn, once something is chasing. `INF` until it is.
var _flee_at := INF
var _fled := false
## What to tap and when: `[{ "what": String, "at": float, "done": bool }]`, in the order the flags
## were given. See `--press`.
var _presses: Array[Dictionary] = []
## Where `--tap X Y` asks for a synthetic tap, or `Vector2.INF` for none given. See `_tap_screen()`.
var _tap_at := Vector2.INF
## What `--press` is holding rather than tapping, `[{ "action": StringName, "key": InputEventKey or
## null }]`, until the capture has been taken. See `_hold_press()`.
var _held_presses: Array[Dictionary] = []

## Returns a configured instance for a screenshot, or for a timed, capture-free run — a frame
## trace, a frame record or a recording bounded by `--after` (`RunConfig.screenshot_rig()`).
## Returns null without one of those requests, which is always outside a debug build:
## `config.dev_flag_words()` is empty there. `--walk`, `--smooth-walk`, `--flee`, `--press` and
## `--tap` are parsed here, from those gated words, because this file owns what they do; the
## picture's path and `--after`'s wait are the configuration's (`screenshot_path()`,
## `rig_after()`), worked out once for every rig that reads them, so `--after` that is no number
## is not given here as everywhere else.
##
## **No release page reaches this.** What it drives is scripted input (`--walk`, `--flee`,
## `--press` can drive any action or bare key, including `key:r` and `key:q`) and a PNG written
## straight to disk — automation built for the person who already has the source, not a capability
## to hand a public build's visitor through an address bar. The entry point is a debug build.
static func from_config(config: RunConfig) -> AutoScreenshot:
	if not config.screenshot_rig():
		return null
	var args := config.dev_flag_words()
	var node := AutoScreenshot.new()
	node._path = config.screenshot_path()
	node._travel = config.ground_rule().travel()
	node._her_speed = config.her_speed()
	node._recording = config.records_a_movie()
	var after := config.rig_after()
	if after != -1.0:
		node._seconds_to_wait = after
	var walk := args.find("--walk")
	if walk != -1 and walk + 1 < args.size():
		var word: String = args[walk + 1]
		if _DIRECTIONS.has(word):
			node._holding = String(_DIRECTIONS[word])
		else:
			node._script = parse_script(word)
			if node._script.is_empty():
				push_warning("unknown --walk direction '%s'" % word)
	if "--smooth-walk" in args:
		if node._script.is_empty():
			push_warning("--smooth-walk smooths the turns of a --walk script, and there is none")
		else:
			node._smooth = true
	var flee := args.find("--flee")
	if flee != -1:
		node._flees = true
		# The next argument is a delay only if it is a number; `--flee` on its own is "at once",
		# and `--flee --seed 4242` must not read the flag after it as one.
		if flee + 1 < args.size() and args[flee + 1].is_valid_float():
			node._dither = float(args[flee + 1])
	# Every occurrence, not the first: one tap can only ever demonstrate a screen, and what usually
	# has to be checked is a *sequence* — `--press pause 2 --press key:r 3.5` is Esc and then the
	# key the pause screen offers.
	for i in args.size():
		if args[i] != "--press" or i + 2 >= args.size():
			continue
		var what := args[i + 1]
		if not what.begins_with(KEY_PREFIX) and not InputMap.has_action(what):
			push_warning("unknown --press action '%s'" % what)
			continue
		node._presses.append({"what": what, "at": float(args[i + 2]), "done": false})
	var tap := args.find("--tap")
	if tap != -1 and tap + 2 < args.size():
		node._tap_at = Vector2(float(args[tap + 1]), float(args[tap + 2]))
	return node

## A capture that fires on the very next frame rather than after a timed `--after` wait — what
## `StillWatch` (`src/dev/still_watch.gd`, `--quit-when-still`) hands off to the moment its own
## heuristic fires, so that trigger goes through this file's one `_capture()` — the headless
## guard, the `DrawnFrame.wait()`, the save, the stdout line and the quit — rather than a second
## writer of the same picture. `_seconds_to_wait` of `0.0` means the very first `_process()` tick
## already satisfies `_elapsed >= _seconds_to_wait`, so nothing here duplicates the wait/capture
## branch already at the bottom of `_process()`.
static func immediate(path: String, recording := false) -> AutoScreenshot:
	var node := AutoScreenshot.new()
	node._path = path
	node._recording = recording
	node._seconds_to_wait = 0.0
	return node

## What marks a `--press` argument as a raw key rather than an input action.
const KEY_PREFIX := "key:"

## `1s5e` into `[{"direction": Vector2.DOWN, "seconds": 1.0}, {"direction": Vector2.RIGHT, "seconds": 5.0}]`,
## `3@45@2e` into three seconds at bearing 45° then two seconds east, or an empty array for
## anything that is not a run of `<seconds><letter>` and `<seconds>@<degrees>@` steps — which is
## also what a plain typo in a direction word (`"suth"`) parses as, so the caller warns on empty
## the same way it always warned on an unrecognised word.
##
## **Three more shapes, for a trailer shot's path of several legs** (`tools/trailer.sh`): a
## duration may carry a decimal point (`1.5s`), since a whole second is 92px of street and a turn
## wants finer placing than that; `p` stands still for its duration (`0.5p`) — she stops, sees
## the wrong street for what it is, and turns — with nothing pressed, the same as a player letting
## go; and an **upper-case** letter is that direction at a run (`2S`), `run` held for the step and
## let go when a walking step follows. Every step still presses a unit vector or nothing at all;
## only a smoothed turn (`--smooth-walk`, `WalkPlan`) presses less, between two steps.
##
## A number with no letter or `@…@` after it, a letter with no digits before it, an unknown
## letter, an `@` with no digits or no closing `@`, a second decimal point, or a zero-or-negative
## duration all fail the whole script rather than skipping the one bad step: a script that
## silently drops a step walks a different route than the one asked for, which is the exact
## failure determinism exists to rule out.
static func parse_script(word: String) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	var i := 0
	while i < word.length():
		var digits_start := i
		var points := 0
		while i < word.length() and (word[i].is_valid_int() or word[i] == "."):
			if word[i] == ".":
				points += 1
			i += 1
		if i == digits_start or i >= word.length() or points > 1:
			return []
		var number := word.substr(digits_start, i - digits_start)
		if not number.is_valid_float():
			return []
		var seconds := float(number)
		if seconds <= 0.0:
			return []
		var direction: Vector2
		var runs := false
		if word[i] == "@":
			i += 1
			var degrees_start := i
			while i < word.length() and word[i].is_valid_int():
				i += 1
			if i == degrees_start or i >= word.length() or word[i] != "@":
				return []
			direction = _bearing_to_direction(float(word.substr(degrees_start, i - degrees_start)))
			i += 1
		elif _LETTERS.has(word[i]):
			direction = _LETTERS[word[i]]
			i += 1
		elif word[i] != word[i].to_lower() and _LETTERS.has(word[i].to_lower()):
			direction = _LETTERS[word[i].to_lower()]
			runs = true
			i += 1
		elif word[i] == _STAND:
			direction = Vector2.ZERO
			i += 1
		else:
			return []
		steps.append({"direction": direction, "seconds": seconds, "run": runs})
	return steps

## The step letter that stands still for its duration rather than pressing a direction.
const _STAND := "p"

## The unit vector `degrees` clockwise from north (-y) points along — the inverse of what
## `RunTrace.compass()` reads back off a vector, and the same convention: +y is south, so 0°
## is north, 90° is east, 180° is south and 270° is west. `.normalized()` on the way out is what
## makes "a step must never press a vector shorter than one" true by construction rather than by
## trusting `sin`/`cos` to land on exactly 1.0.
static func _bearing_to_direction(degrees: float) -> Vector2:
	var radians := deg_to_rad(degrees)
	return Vector2(sin(radians), -cos(radians)).normalized()

## Hands the rig the clock a recipe's movement and screenshot share: a `Callable` answering the
## physics seconds the authored scene has run. `main` hands a scene played by script its own,
## before the rig enters the tree; a rig handed none keeps its own.
func use_simulation_clock(clock: Callable) -> void:
	_simulation_clock = clock

## Hands the rig what to run just before it takes the picture: `main` hands a scene played by
## script its own preparation, before the rig enters the tree.
func use_before_capture(prepare: Callable) -> void:
	_before_capture = prepare

func _ready() -> void:
	if _smooth:
		_plan = WalkPlan.make(_script, Engine.physics_ticks_per_second, true, _travel, _her_speed)
		# After the stroller's own physics tick, the way a recipe's playback presses, so the input
		# pressed on tick `n` is the one she reads on tick `n + 1`.
		process_physics_priority = 100
		_press_plan(0)
	elif not _script.is_empty():
		_start_step(_script[0])
	elif _holding != "":
		Input.action_press(_holding)
	if _flees:
		EventBus.event_telegraphed.connect(_on_telegraphed)
	if _tap_at != Vector2.INF:
		_send_tap_once_the_camera_has_positioned()

## Keeps Godot's movie writer supplied with a current viewport texture when macOS occludes its
## no-focus window. Physics and `_process()` continue under occlusion, but the ordinary render loop
## stops drawing; without this call the writer repeats the last texture while the recipe advances.
## `_process()` requests the draw directly after every node's ordinary update. Deferring this call
## leaves it behind the movie writer's capture boundary: a covered native run advances its recipe
## while hundreds of output frames repeat the last texture. A visible recording stays on the
## engine's render path, and non-recording runs never force a draw.
func _draw_covered_recording_frame() -> void:
	if recording_frame_needs_force(_recording, DisplayServer.window_can_draw()):
		RenderingServer.force_draw(false)

## The recording-only gate above as a pure question, so the scope contract can be checked without
## opening a real window in the headless suite.
static func recording_frame_needs_force(recording: bool, window_can_draw: bool) -> bool:
	return recording and not window_can_draw

## Presses `direction` through the same call the real touch scheme drives —
## `TouchControls.set_axis()` on both axes, at `direction`'s own fractional strength, rather than
## `Input.action_press()` on a single `move_*` action. A diagonal step needs both axes pressed at
## once, which one action name cannot express.
func _hold_direction(direction: Vector2) -> void:
	TouchControls.set_axis(&"move_left", &"move_right", direction.x)
	TouchControls.set_axis(&"move_up", &"move_down", direction.y)
	_holding_direction = direction

## Lets go of whatever `_hold_direction()` last pressed. A no-op when nothing is held, so callers
## never need to guard it themselves.
func _release_direction() -> void:
	if _holding_direction == Vector2.ZERO:
		return
	TouchControls.set_axis(&"move_left", &"move_right", 0.0)
	TouchControls.set_axis(&"move_up", &"move_down", 0.0)
	_holding_direction = Vector2.ZERO

## Steps the script forward against `_elapsed`, the same clock `--after` and `--flee` already read,
## rather than a timer of its own. `while` and not `if`: a step shorter than one frame's delta must
## still be seen, or a script of short steps silently skips some of them on a slow machine.
##
## Stops advancing once a pursuit has taken over (`_fled`), because `_turn_and_run` has already
## repurposed `_holding_direction` for the one encounter with a right answer — a script resuming
## underneath that would fight it for the same pressed axes.
func _advance_script() -> void:
	if _fled:
		return
	while _script_index < _script.size():
		var step: Dictionary = _script[_script_index]
		if _elapsed - _script_step_started < float(step["seconds"]):
			return
		_release_direction()
		_script_step_started += float(step["seconds"])
		_script_index += 1
		if _script_index < _script.size():
			_start_step(_script[_script_index])
		elif bool(step.get("run", false)):
			Input.action_release("run")

## Presses one script step: its direction, and `run` held or let go to match the step — so a
## running step followed by a walking one slows back to a walk rather than running on.
func _start_step(step: Dictionary) -> void:
	_hold_direction(step["direction"])
	if bool(step.get("run", false)):
		Input.action_press("run")
	else:
		Input.action_release("run")

## A smooth script's own tick: the plan's next input, until the script is let go of or a pursuit
## takes over (`_fled`, the same reason `_advance_script()` stops).
func _physics_process(_delta: float) -> void:
	_hold_what_is_held()
	if not _smooth or _plan == null or _fled:
		return
	_plan_tick += 1
	_press_plan(_plan_tick)

## Presses a bare `--walk` direction and every held `--press` again each tick. The game lets go of
## movement of its own accord (the touch controls release every direction when the tree pauses,
## which a section's brief does), and a hold pressed once would be gone behind it; pressing an
## action that is already down changes nothing.
func _hold_what_is_held() -> void:
	if _holding != "" and not _smooth and _script.is_empty():
		Input.action_press(_holding)
	for held in _held_presses:
		Input.action_press(held["action"])

## Presses what `_plan` asks for at `tick`. `_holding_direction` keeps the heading as a unit vector
## (or nothing), so `_release_direction()` knows whether anything is held and `_turn_and_run()`
## still about-turns at full length from the middle of a blend.
func _press_plan(tick: int) -> void:
	var input := _plan.input_at(tick)
	WalkPlan.press(input)
	var direction: Vector2 = input.direction
	_holding_direction = direction.normalized()

func _on_telegraphed(instance: EventInstance) -> void:
	if _fled or _flee_at < INF or not instance.pursues():
		return
	_flee_at = _elapsed + _dither

func _process(delta: float) -> void:
	if _simulation_clock.is_valid():
		_elapsed = float(_simulation_clock.call())
	else:
		_elapsed += delta
	if not _smooth:
		_advance_script()
	if not _fled and _elapsed >= _flee_at:
		_fled = true
		_turn_and_run()
	for press in _presses:
		if not press["done"] and _elapsed >= float(press["at"]):
			press["done"] = true
			_tap(String(press["what"]))
	_draw_covered_recording_frame()
	if _elapsed < _seconds_to_wait:
		return
	set_process(false)
	set_physics_process(false)
	# Nothing is let go here: a direction held by `--walk` or `--press` is still held on the frame
	# the capture draws, and `_release_inputs()` runs once that frame has been read.
	if _path.is_empty():
		_release_inputs()
		get_tree().quit()
	else:
		_capture()

## A rig that leaves the tree holds nothing, whatever ended it.
func _exit_tree() -> void:
	_release_inputs()

## Lets go of everything the rig holds: `--walk`'s direction, a script's axes, `run`, and any
## `--press` hold. Called when the run is over, after the captured frame has been read.
func _release_inputs() -> void:
	if _holding != "":
		Input.action_release(_holding)
	_release_direction()
	Input.action_release("run")
	for held in _held_presses:
		Input.action_release(held["action"])
		var key: InputEventKey = held["key"]
		if key != null:
			key.pressed = false
			Input.parse_input_event(key)
	_held_presses.clear()

## Taps an action, or a bare key, so that it **propagates** — which `--walk` does not need and this
## does.
##
## `Input.action_press()` sets the polled state and nothing else, which is all the rig ever wanted
## before: the stroller reads `Input.get_vector` every frame. A key that something answers in
## `_unhandled_input` — the pause, and anything else that is a *moment* rather than a state — needs a
## real event pushed through the tree, and that is `parse_input_event`. The first version of
## `--press` used `action_press` and produced a screenshot of the game carrying on, which looks
## exactly like the bug it was written to check.
##
## **And a bare key is not an action, which is the same lesson one level down.** `Q` quits from the
## pause screen and `R` restarts the run, and neither is in the input map — they are read as
## keycodes, the way a screen's own shortcuts usually are. Without `key:`, a rig can reach no screen
## whose shortcuts are keycodes, which is the pause screen entirely.
##
## **Tagged with `InputEvent.DEVICE_ID_EMULATION` so a locked-out rig still hears it.**
## `RigLock._input()` marks every event handled while it shuts out real input
## (`RigLock.shuts_out_real_input()`), except one carrying this exact
## device id — see `RigLock._input()` for why a tag on the event and not its class.
func _tap(what: String) -> void:
	if _held_action(what) != &"":
		_hold_press(what)
		return
	for pressed: bool in [true, false]:
		var event: InputEvent
		if what.begins_with(KEY_PREFIX):
			var key := InputEventKey.new()
			key.keycode = OS.find_keycode_from_string(what.trim_prefix(KEY_PREFIX))
			# The move bindings are `physical_keycode`-only, so a key with a `keycode` alone
			# matches no action.
			key.physical_keycode = key.keycode
			key.pressed = pressed
			event = key
		else:
			var action := InputEventAction.new()
			action.action = what
			action.pressed = pressed
			event = action
		event.device = InputEvent.DEVICE_ID_EMULATION
		Input.parse_input_event(event)

## The held action a `--press` word stands for, or `&""` when it is a tap: a movement action or
## `run` by name, or a bare key `project.godot` binds to one (`key:d`). A direction or `run` is a
## state a person holds rather than a moment, and a tap of one — a press and its release in the
## same frame — moves nobody and is gone before the frame is drawn.
func _held_action(what: String) -> StringName:
	if what.begins_with(KEY_PREFIX):
		return _KEY_ACTIONS.get(OS.find_keycode_from_string(what.trim_prefix(KEY_PREFIX)), &"")
	if _OPPOSITE.has(what) or what == "run":
		return StringName(what)
	return &""

## Presses a held `--press` and keeps it down through the capture: the action itself, and for a
## bare key the key event too, tagged like a tap's so a locked-out rig still hears it.
## `_release_inputs()` lets go after the captured frame has been read.
func _hold_press(what: String) -> void:
	var action := _held_action(what)
	var key: InputEventKey = null
	if what.begins_with(KEY_PREFIX):
		key = InputEventKey.new()
		key.keycode = OS.find_keycode_from_string(what.trim_prefix(KEY_PREFIX))
		key.physical_keycode = key.keycode
		key.pressed = true
		key.device = InputEvent.DEVICE_ID_EMULATION
		Input.parse_input_event(key)
	Input.action_press(action)
	_held_presses.append({"action": action, "key": key})

## `TouchControls` maps a tap through `get_viewport().get_canvas_transform()`, which is the
## follow camera's own — and a `Camera2D` has not positioned itself even once on the very first
## frame its owner enters the tree, the frame this node's own `_ready()` runs on. A tap sent that
## early reads a stale, camera-less transform and lands nowhere near the player, unlike `--walk`
## and `--press`, which press actions and propagate events with no viewport question to get wrong.
## One physics frame is enough for the follow camera to have run at least once.
func _send_tap_once_the_camera_has_positioned() -> void:
	await get_tree().physics_frame
	_tap_screen(_tap_at)

## `--tap X Y`: one synthetic tap at `position`, press then release, the same shape a real finger's
## own `InputEventScreenTouch` takes — `TouchControls` reads only the press half.
func _tap_screen(position: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = position
		event.pressed = pressed
		Input.parse_input_event(event)

## The one answer the game asks for: about-turn, and hold shift. Reverses whichever of the two
## holding mechanisms is currently pressing something — a bare direction's single action, or a
## script's own axes — since a script can be mid-step when the pursuit starts. Turning round is
## the same operation either way, negating what is pressed; `_OPPOSITE` is that negation spelled
## out for a single action, and flipping `direction`'s own sign is it for two axes at once.
func _turn_and_run() -> void:
	if _holding != "":
		Input.action_release(_holding)
		_holding = String(_OPPOSITE.get(_holding, _holding))
		Input.action_press(_holding)
	elif _holding_direction != Vector2.ZERO:
		_hold_direction(-_holding_direction)
	Input.action_press("run")

## **Refuses a headless run rather than hanging in it.** `RenderingServer.frame_post_draw` fires
## after a frame is drawn, and a headless process never draws one — so the await below never
## resumes, the process sits there forever, and nothing is printed while it does. That is
## indistinguishable from a slow run, and it is reached more easily than it looks: `tools/shot.sh`
## runs Godot *without* `--headless` on purpose, so a caller with no window server to open a window
## against falls back to headless and lands here instead of failing.
##
## There is nothing to save either way — a headless viewport has no texture — so the only thing the
## await could ever buy is the wait itself.
##
## A window that exists but is not being drawn is the other half, and `DrawnFrame.wait()` is what
## answers it.
func _capture() -> void:
	if _before_capture.is_valid():
		_before_capture.call()
	if not _can_photograph(DisplayServer.get_name()):
		printerr("[AutoScreenshot] nothing to photograph: this run is headless, so no frame is " +
				"ever drawn and %s cannot be written. tools/shot.sh needs a display." % _path)
		_release_inputs()
		get_tree().quit(1)
		return
	var forced: bool = await DrawnFrame.wait(get_tree())
	var image := get_viewport().get_texture().get_image()
	_release_inputs()
	var error := image.save_png(_path)
	if error != OK:
		printerr("[AutoScreenshot] could not write %s (error %d)" % [_path, error])
	else:
		print("[AutoScreenshot] wrote %s (%dx%d) after %.1fs%s"
				% [_path, image.get_width(), image.get_height(), _elapsed,
				FORCED_FRAME_NOTE if forced else ""])
	get_tree().quit()

## What the success line adds when the picture came from a forced draw rather than the render loop,
## so a still taken from a hidden window says so.
const FORCED_FRAME_NOTE := " (window not visible, so this frame was drawn on demand)"

## Whether a run driving the display server called `display_name` has a frame to photograph.
## `"headless"` is the name Godot gives the null display server that `--headless` selects, and it is
## the name `main.gd` and `Telemetry` already compare against for the same question.
static func _can_photograph(display_name: String) -> bool:
	return display_name != "headless"
