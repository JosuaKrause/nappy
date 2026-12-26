class_name FrameRecorder
extends Node
## Keeps every frame's time by system for the last few minutes of play, and gets the record off
## the device. *(2026-10-03, inbox #510, asked which frames to break down and how the record
## should get off the phone: "Every frame, slow ones marked" and "Download plus readout line".)*
##
## Built by `main` under `--frame-record` or the page's `?framerecord=1`. It marks the engine's
## phases for `FrameLedger`: its own physics and process callbacks run first in their step
## (`PRIORITY_FIRST`), a child's process callback runs last (`PRIORITY_LAST`), the renderer's
## pre-draw callback ends `draw` and its post-draw callback ends `render`. The named systems mark
## themselves through the `FrameTiming` they are handed (`FrameRecord`, here). **The game's own
## `_draw()` calls are counted here, by listening**: the recorder connects the `draw` signal of
## every node that is counted, found by its class (`_draw_kind()`) in the tree as it stands at
## `setup()` and as nodes enter it, so no drawing node reads a switch and a page without the record
## connects nothing.
##
## **On the web, a button the page itself draws saves the record** through the browser's own
## download: a DOM element over the canvas rather than a game control, so a tap on it never also
## steers her, and the download starts inside the tap that asked for it, which is what a phone's
## browser requires. **On the desktop the record is written in the folder `main` hands to `setup()`**
## (the game's is `user://frame-records/`; a suite hands a scratch folder) on every scene exit,
## the same file each time, so a quit or a restart leaves the whole record: the
## file's path is kept on the `Sitting` `main` hands in, which outlives the restart's reload.
##
## Frames are kept while a day is being played — not paused, not the title, not a summary — and
## while day 1's opening shot runs, whose rows say so (`FrameLedger.OPENING_SHOT`);
## every frame is timed, so the phases stay in step across a pause. The record survives a
## restart (the `FrameRecord` and its ledger are the `Sitting`'s), so a recording that caught a
## stutter is not lost to the restart that followed it. **The timing runs only while a recorder is
## in the tree**: the escape builds none, so leaving the day switches the record off and hides the page's
## button, and the next day's recorder switches both back on.

const PRIORITY_FIRST := -1000000000
const PRIORITY_LAST := 1000000000
## How many enter/leave pairs `_calibrate()` times, once, at setup.
const CALIBRATION_PAIRS := 2000
## How many clock steps `_clock_resolution()` watches, once, at setup.
const RESOLUTION_STEPS := 50
## The readout's width in design pixels: `Status` starts at x=960 in the 1280-wide design box and
## does not clip, so 320px less its 5px outline and a margin. Measured at the 12px fallback font.
const READOUT_WIDTH := 310.0
const READOUT_FONT_SIZE := 12

## The child whose process callback runs after every other one.
class ProcessEnd extends Node:
	var recorder: FrameRecorder

	func _process(_delta: float) -> void:
		recorder.at_process_end()

## The child whose physics callback runs after every other one.
class PhysicsEnd extends Node:
	var recorder: FrameRecorder

	func _physics_process(_delta: float) -> void:
		recorder.at_physics_end()

var ledger: FrameLedger
## The record this recorder runs: the sitting's, handed in by `setup()`.
var _record: FrameRecord
## Whether the title is up, asked of whoever runs the screen and handed in by `setup()`: a frame
## behind the title is not kept, since nobody is playing it.
var _in_the_title: Callable
## Whether day 1's opening shot is running, asked and handed in the same way: its frames are kept and
## marked, though the title's mode and the paused tree stand behind it.
var _in_the_opening_shot: Callable
var _events: EventManager
var _crowd: Crowd
## How the ground is scheduled this run, written into a record's metadata: `Mode.ONE` until
## `setup()` hands it one.
var _ground_mode := SceneryGround.Mode.ONE
## How many pictures of the harbor's water this frame draws (`SceneryGround.water_pictures()`), handed in by `setup()`.
var _water_pictures: Callable
var _player: Stroller
var _day: DayController
## The run whose seed names the record and whose calendar day each frame carries, handed in by
## `setup()`.
var _run: RunState
var _metadata: Dictionary = {}
## The window's viewport, whose render time the engine measures while the record is on.
var _viewport: RID

## The sitting that keeps where a native record is written (`Sitting.frame_record_file()`), handed
## in by `setup()`: chosen by the first save of the sitting, so every scene exit rewrites the same
## file and a restart, which builds a new recorder, does not start a second.
var _sitting: Sitting
## The folder a desktop record is written in, handed in by `setup()`: the recorder never names the
## player's own folder, so whoever builds one chooses where its records go.
var _records_dir := ""
## The page button's callback into the recorder, held for the recorder's life. See
## `_add_page_button()`.
var _save_callback: JavaScriptObject

func setup(in_the_title: Callable, in_the_opening_shot: Callable, events: EventManager, crowd: Crowd,
		ground_mode: SceneryGround.Mode, water_pictures: Callable, player: Stroller, day: DayController,
		run: RunState, sitting: Sitting, records_dir: String) -> void:
	_run = run
	_records_dir = records_dir
	_sitting = sitting
	_in_the_title = in_the_title
	_in_the_opening_shot = in_the_opening_shot
	_events = events
	_crowd = crowd
	_ground_mode = ground_mode
	_water_pictures = water_pictures
	_player = player
	_day = day
	name = "FrameRecorder"
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = PRIORITY_FIRST
	process_physics_priority = PRIORITY_FIRST
	var refresh := _refresh_hz()
	var budget_usec := roundi(1000000.0 / (refresh if refresh > 0.0 else 60.0))
	var resolution := _clock_resolution()
	var pair := _calibrate()
	_record = _sitting.kept_frame_timing() as FrameRecord
	_record.start(_record.frame_ledger() if _record.frame_ledger() != null
			else FrameLedger.new(FrameLedger.CAPACITY, budget_usec))
	ledger = _record.frame_ledger()
	_listen_for_draws()
	_metadata = {"refresh_hz": refresh, "refresh_assumed": refresh <= 0.0,
		"display_budget_usec": budget_usec, "timer_pair_usec": pair,
		"timer_resolution_usec": resolution}
	var end := ProcessEnd.new()
	end.name = "ProcessEnd"
	end.recorder = self
	end.process_mode = Node.PROCESS_MODE_ALWAYS
	end.process_priority = PRIORITY_LAST
	add_child(end)
	var physics_end := PhysicsEnd.new()
	physics_end.name = "PhysicsEnd"
	physics_end.recorder = self
	physics_end.process_mode = Node.PROCESS_MODE_ALWAYS
	physics_end.process_physics_priority = PRIORITY_LAST
	add_child(physics_end)
	RenderingServer.frame_pre_draw.connect(_at_pre_draw)
	RenderingServer.frame_post_draw.connect(_at_post_draw)
	_viewport = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_viewport, true)
	if OS.get_name() == "Web":
		_add_page_button()

func _physics_process(_delta: float) -> void:
	ledger.physics_step(Time.get_ticks_usec())

## The last physics callback of a step: the time from here to the next callback is the engine's own
## (`physics_tail`).
func at_physics_end() -> void:
	ledger.physics_end(Time.get_ticks_usec())

func _process(_delta: float) -> void:
	ledger.process_start(Time.get_ticks_usec())

## The last process callback of the frame: the frame's world counters, whether it is kept, and
## the start of drawing. The counters are read here, before the clock moves to `draw`, so their
## own cost is the process step's.
func at_process_end() -> void:
	var in_the_shot: bool = _in_the_opening_shot.call()
	ledger.keep_this_frame(in_the_shot
			or (not get_tree().paused and not _in_the_title.call() and _day.is_running()))
	if ledger.is_keeping():
		var here := _player.global_position
		ledger.set_counter(FrameLedger.CROWD_AGENTS, _crowd.agent_count())
		ledger.set_counter(FrameLedger.LIVE_EVENTS, _events.active_count())
		ledger.set_counter(FrameLedger.PLAYER_X, roundi(here.x))
		ledger.set_counter(FrameLedger.PLAYER_Y, roundi(here.y))
		ledger.set_counter(FrameLedger.DAY, _run.header().day())
		ledger.set_counter(FrameLedger.PROCESS_FRAME, Engine.get_process_frames())
		ledger.set_counter(FrameLedger.OPENING_SHOT, int(in_the_shot))
		var water: int = _water_pictures.call()
		ledger.set_counter(FrameLedger.WATER_PICTURES, water)
	ledger.process_end(Time.get_ticks_usec())

## The renderer is about to do its own work: `draw` ends and `render` begins.
func _at_pre_draw() -> void:
	ledger.pre_draw(Time.get_ticks_usec())

func _at_post_draw() -> void:
	ledger.drawn(Time.get_ticks_usec())
	ledger.set_counter(FrameLedger.RENDER_CPU_USEC, roundi(
			RenderingServer.viewport_get_measured_render_time_cpu(_viewport) * 1000.0))
	ledger.set_counter(FrameLedger.DRAW_CALLS, FrameCost.draw_calls())
	ledger.set_counter(FrameLedger.RENDER_OBJECTS, FrameCost.objects())
	ledger.set_counter(FrameLedger.PRIMITIVES, FrameCost.primitives())

## Connects the `draw` signal of every counted node in the tree and of every one that enters it.
func _listen_for_draws() -> void:
	var tree := get_tree()
	tree.node_added.connect(_count_draws_of)
	var pending: Array[Node] = [tree.root]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		_count_draws_of(node)
		pending.append_array(node.get_children())

## Counts the `draw` signal of `node` under its kind when it is a node the record counts. A node
## that leaves the tree and comes back is connected once.
func _count_draws_of(node: Node) -> void:
	var kind := _draw_kind(node)
	if kind < 0:
		return
	var counted := _drew.bind(kind)
	var canvas := node as CanvasItem
	if not canvas.draw.is_connected(counted):
		canvas.draw.connect(counted)

## Which `FrameTiming.Draw` kind a node's `_draw()` is counted under, or -1 for a node that is not
## counted: by its class where the recorder may name it, else by the kind it declares in its
## `FrameTiming.DRAW_KIND_META`. The crowd's agents are not here: the crowd counts them itself, through its timing sink
## (`FrameRecordTiming`).
static func _draw_kind(node: Node) -> int:
	if not node is CanvasItem:
		return -1
	if node is Prop or node is Building or node is Building.RoofObject \
			or node is Building.StationStack or node is SceneryLayer or node is SceneryWater \
			or node is CityDecals or node is CityEdge or node is ParkFigure or node is FixtureSprite:
		return FrameTiming.Draw.SCENERY
	if node is EventInstance:
		return FrameTiming.Draw.EVENTS
	if node is Stroller:
		return FrameTiming.Draw.PLAYER
	if node is ParkFenceMarker or node is ClosureMarker or node is StreetFillingSprite or node is TrafficLight \
			or node is ContactPoint:
		return FrameTiming.Draw.OTHER
	return node.get_meta(FrameTiming.DRAW_KIND_META, -1)

func _drew(kind: int) -> void:
	if _record.is_on():
		_record.drew(kind)

## What one `FrameRecord.enter()`/`leave()` pair costs on this device, in microseconds, timed over
## `CALIBRATION_PAIRS` pairs on a scratch ledger through the same two calls the game makes. A
## frame's `timer_calls` times this is what the timing pairs cost in that frame: a lower bound on
## the record's own cost, since this recorder's per-frame work (its phase callbacks, the counters,
## the post-draw reads, the ring copy) is not in it. On a desktop the record on against off cost
## more than the product (docs/evidence/m159-frame-record-2026-10-04/).
static func _calibrate() -> float:
	var scratch := FrameRecord.new()
	scratch.start(FrameLedger.new(1))
	var started := Time.get_ticks_usec()
	for _i in CALIBRATION_PAIRS:
		var outer := scratch.enter(FrameRecord.CROWD)
		scratch.leave(outer)
	var elapsed := Time.get_ticks_usec() - started
	return float(elapsed) / CALIBRATION_PAIRS

## The smallest step `Time.get_ticks_usec()` takes on this device, in microseconds, the least of
## `RESOLUTION_STEPS` watched steps. A page's clock is the browser's `performance.now()` at
## reduced precision (about 100µs in Chrome, about 1ms in Safari and Firefox), so every per-frame
## value in a page's record is quantized to this, and a single short interval reads as 0 or as a
## whole step.
static func _clock_resolution() -> int:
	var least := 0
	for _i in RESOLUTION_STEPS:
		var from := Time.get_ticks_usec()
		var to := from
		while to == from:
			to = Time.get_ticks_usec()
		least = to - from if least == 0 else mini(least, to - from)
	return least

## How many pixels the page draws, as the record's environment and the readout say it:
## `window_width`/`window_height` is the window the page has (CSS pixels on a page, pixels on the
## desktop), `device_pixel_ratio` is how many device pixels a CSS pixel is, and `drawn_width`/
## `drawn_height` is the size the engine actually draws (the canvas's backing store on a page).
## Without it a phone's frame cost cannot be read against the pixels behind it.
static func _view_size() -> Dictionary:
	var drawn := DisplayServer.window_get_size()
	var window := Vector2(drawn)
	var ratio := DisplayServer.screen_get_scale()
	if OS.get_name() == "Web":
		# What the page cannot say is recorded as unknown, -1, rather than as the desktop's
		# answer to the same question.
		window = Vector2(-1.0, -1.0)
		ratio = -1.0
		var reading: Variant = JavaScriptBridge.eval(
				"[window.innerWidth, window.innerHeight, window.devicePixelRatio]")
		if reading is JavaScriptObject:
			var numbers: JavaScriptObject = reading
			var width: Variant = numbers.get("0")
			var height: Variant = numbers.get("1")
			var scale: Variant = numbers.get("2")
			if width is float and height is float and scale is float and scale > 0.0:
				window = Vector2(width, height)
				ratio = scale
	return {"window_width": roundi(window.x), "window_height": roundi(window.y),
		"device_pixel_ratio": snappedf(ratio, 0.01),
		"drawn_width": drawn.x, "drawn_height": drawn.y}

## The two readout lines for `_view_size()`, in the readout's own fixed-width style.
static func view_lines() -> Array[String]:
	var view := _view_size()
	var window := "unknown"
	if view["device_pixel_ratio"] > 0.0:
		window = "%dx%d @%.2f" % [view["window_width"], view["window_height"],
			view["device_pixel_ratio"]]
	return [
		"window      %s" % window,
		"drawn       %dx%d" % [view["drawn_width"], view["drawn_height"]],
	]

## The readout's line. See `FrameLedger.readout_line()`.
func readout_line() -> String:
	return ledger.readout_line(_fits_the_readout)

## Whether `line` fits the readout at its own font. The readout uses the engine's fallback font,
## since the project sets no theme.
static func _fits_the_readout(line: String) -> bool:
	return ThemeDB.fallback_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1,
			READOUT_FONT_SIZE).x <= READOUT_WIDTH

## The whole record as the file's text.
func _report_text() -> String:
	var report := ledger.report(EventsAhead.WORK_AHEAD_BUDGET_USEC)
	report["schema"] = "nappy-frame-record"
	report["schema_version"] = 2
	report["gpu_time"] = "not measured: a phone's browser offers no GPU timing, so draw_usec + " \
			+ "render_usec is the CPU side of drawing only"
	report["clock"] = "every microsecond value is quantized to environment.timer_resolution_usec, "\
			+ "which on a page is the browser's reduced-precision clock"
	report["buckets"] = _bucket_notes()
	report["render_cpu_usec"] = "the engine's own measured CPU time for the window's last render " \
			+ "(RenderingServer.viewport_get_measured_render_time_cpu), in microseconds; 0 in " \
			+ "every row means this build does not report it (see environment." \
			+ "render_cpu_reported)"
	report["draws"] = "draws_* count the game's own _draw() calls in the frame by kind: crowd, " \
			+ "events, halos (EntityHalo rims), scenery, badges (DangerEdge), player, other; " \
			+ "counts, not times"
	var metadata := _metadata.duplicate()
	metadata["build"] = BuildInfo.build_text()
	metadata["run_seed"] = _run.header().run_seed()
	metadata["ground_mode"] = int(_ground_mode)
	metadata["scenery_budget_usec"] = SceneryResidency.BUDGET_USEC
	metadata["unit_draw_budget_usec"] = EventsAhead.WORK_AHEAD_BUDGET_USEC
	metadata["engine"] = Engine.get_version_info()
	metadata["renderer"] = RenderingServer.get_current_rendering_method()
	metadata["rendering_driver"] = RenderingServer.get_current_rendering_driver_name()
	metadata["video_adapter"] = RenderingServer.get_video_adapter_name()
	metadata["display_server"] = DisplayServer.get_name()
	metadata["main_thread_is_render_thread"] = RenderingServer.is_on_render_thread()
	metadata["render_cpu_reported"] = _render_cpu_reported()
	metadata.merge(_view_size(), true)
	metadata["saved_at"] = Time.get_datetime_string_from_system()
	if OS.get_name() == "Web":
		var agent: Variant = JavaScriptBridge.eval("navigator.userAgent")
		metadata["user_agent"] = agent if agent is String else ""
	report["environment"] = metadata
	return JSON.stringify(report)

## Saves the record: through the browser's download on the web, into the folder `setup()` was
## handed on the desktop. Answers where it went. The frame this runs in is not kept, since building the
## file is the slowest thing in it.
func _save() -> String:
	var text := _report_text()
	ledger.keep_this_frame(false)
	if OS.get_name() == "Web":
		var file_name := "nappy-frames-seed%d-%s.json" % [_run.header().run_seed(),
			Time.get_datetime_string_from_system().replace(":", "-")]
		JavaScriptBridge.download_buffer(text.to_utf8_buffer(), file_name, "application/json")
		return file_name
	if _sitting.frame_record_file() == "":
		_sitting.keep_frame_record_file("%s/record-%s-seed%d.json" % [_records_dir,
			Time.get_datetime_string_from_system().replace(":", "-"), _run.header().run_seed()])
	var path := _sitting.frame_record_file()
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir()) != OK:
		push_error("Cannot create the frame record directory")
		return ""
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write the frame record: %s" % path)
		return ""
	file.store_string(text)
	file.close()
	var written := ProjectSettings.globalize_path(path)
	print("Frame record: %s" % written)
	return written

## Whether the engine reported a render time in any kept frame.
func _render_cpu_reported() -> bool:
	for row in ledger.rows():
		if row[FrameLedger.FIRST_COUNTER + FrameLedger.RENDER_CPU_USEC] > 0:
			return true
	return false

func _exit_tree() -> void:
	_record.stop()
	if get_tree().node_added.is_connected(_count_draws_of):
		get_tree().node_added.disconnect(_count_draws_of)
	if _viewport.is_valid():
		RenderingServer.viewport_set_measure_render_time(_viewport, false)
	if RenderingServer.frame_pre_draw.is_connected(_at_pre_draw):
		RenderingServer.frame_pre_draw.disconnect(_at_pre_draw)
	if RenderingServer.frame_post_draw.is_connected(_at_post_draw):
		RenderingServer.frame_post_draw.disconnect(_at_post_draw)
	if OS.get_name() == "Web":
		var window := JavaScriptBridge.get_interface("window")
		if window != null:
			window.call("nappyFrameRecordHide")
	else:
		_save()

## The page's own button, added once per page: a reload of the scene hands the button the new
## recorder's callback and shows it again rather than adding a second button; leaving the day
## hides it (`_exit_tree()`). Focus goes back to the canvas after
## the tap, so the keyboard keeps steering in a desktop browser. The callback is held on the
## recorder, because a callback GDScript lets go of stops answering: it answers for as long as the
## recorder lives, and the button is hidden as the recorder leaves the tree, before it is let go.
func _add_page_button() -> void:
	JavaScriptBridge.eval(_BUTTON_JS)
	_save_callback = JavaScriptBridge.create_callback(_on_page_save)
	var window := JavaScriptBridge.get_interface("window")
	if window == null:
		push_error("FrameRecorder: the page's JavaScript is not reachable, so no save button")
		return
	window.call("nappyFrameRecordButton", _save_callback)

## The button sits at the top of the page, its left edge 64 CSS pixels right of the centre: the
## day's clock is centred at the top of the canvas in a box 120 design pixels wide, and a button
## centred over it would cover the time left. 64px clears the clock's box when the canvas is drawn
## at its design size, and the clock's digits when it is drawn at up to about two and a half times
## that. Its width is capped at what is left of the page to its right, less a margin, and its label
## wraps within that, so the file name stays readable on a narrow phone.
const _BUTTON_JS := """window.nappyFrameRecordHide = function () {
	var shown = document.getElementById('nappy-frame-record');
	if (shown) { shown.style.display = 'none'; }
};
window.nappyFrameRecordSent = function (name) {
	var button = document.getElementById('nappy-frame-record');
	if (!button) { return; }
	button.textContent = 'sent to your browser: ' + name;
	clearTimeout(window.nappyFrameRecordTimer);
	window.nappyFrameRecordTimer = setTimeout(function () {
		button.textContent = 'save frames';
	}, 6000);
};
window.nappyFrameRecordButton = function (save) {
	window.nappyFrameRecordSave = save;
	var shown = document.getElementById('nappy-frame-record');
	if (shown) { shown.style.display = ''; return; }
	var button = document.createElement('button');
	button.id = 'nappy-frame-record';
	button.textContent = 'save frames';
	button.style.cssText = 'position:fixed;top:4px;left:calc(50% + 64px);'
		+ 'z-index:10;font:13px sans-serif;padding:6px 10px;opacity:0.75;'
			+ 'max-width:calc(50vw - 64px - 8px);box-sizing:border-box;'
			+ 'white-space:normal;overflow-wrap:anywhere;text-align:left;';
	button.addEventListener('click', function (event) {
		event.stopPropagation();
		window.nappyFrameRecordSave();
		var canvas = document.querySelector('canvas');
		if (canvas) { canvas.focus(); }
	});
	document.body.appendChild(button);
};"""

## The tap's answer: the button's label says the file was handed to the browser, with its name,
## for six seconds. It does not say the download finished, which the page cannot observe.
func _on_page_save(_arguments: Array) -> void:
	var file_name := _save()
	var window := JavaScriptBridge.get_interface("window")
	if window != null and file_name != "":
		window.call("nappyFrameRecordSent", file_name)

func _refresh_hz() -> float:
	if DisplayServer.get_name() == "headless":
		return -1.0
	return DisplayServer.screen_get_refresh_rate()

## What each bucket holds, written into the file so it reads without this source beside it.
static func _bucket_notes() -> Dictionary:
	return {
		"physics_rest": "physics callbacks' work no named system claims: her movement and every "
			+ "other physics callback that is not timed on its own",
		"rig": "the dev route rig's own work (RouteRig._physics_process()): planning and steering "
			+ "the walk of --route; zero in play",
		"resistance": "the resistance's day: ResistanceDirector.start_day() (the dawn's first "
			+ "contact), tick() and the touch of a mark (_on_contact_completed(), which places the "
			+ "task it unlocks)",
		"unit_draw": "the day's units drawn as she comes near them and the draws worked out ahead of "
			+ "their turn, up to environment.unit_draw_budget_usec a frame: "
			+ "EventsAhead.draw_what_comes_near(), which the events' tick runs; its time is not in "
			+ "events",
		"physics_tail": "after the last physics callback of a step until the next callback: the "
			+ "deferred calls the callbacks queued, the _draw() callbacks they queued, and the "
			+ "physics server's step",
		"process_rest": "process work no named system claims: main, HUD, day clock, "
			+ "scenery animation, the debug readout",
		"scenery": "SceneryResidency.update(): the scenery queue under its 2ms budget, guard "
			+ "preparations included, and the first draws its jobs left to the "
			+ "deferred flush (also counted as scenery_deferred_usec); the renderer's own work on "
			+ "the new pictures is draw's",
		"crowd": "the crowd's tick: Crowd._physics_process(), every agent's step inside it (LaneMover.step())",
		"influence": "the baby's influence sweep: Baby._physics_process()",
		"events": "event updates: EventManager._physics_process() and every "
			+ "EventInstance._process()",
		"cues": "danger cues: ExcitementHalo._process() and DangerEdge._process()",
		"draw": "from the last _process() to the renderer's pre-draw callback: deferred calls, the "
			+ "game's _draw() callbacks (but the scenery queue's) and the engine's scene "
			+ "preparation; counted per kind in draws_*",
		"render": "from the renderer's pre-draw callback to its post-draw callback: the "
			+ "renderer's own work and any GPU wait; no GPU time of its own; on a native window "
			+ "with VSync, the buffer swap's wait; draw + render is the whole CPU side of drawing",
		"wait": "after the post-draw callback until the next frame: idle until the refresh, "
			+ "plus input and window events; not a cost",
	}
